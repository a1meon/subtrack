import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:subtrack/reader/rule_engine/host_allowlist.dart';
import 'package:subtrack/reader/rule_engine/step_executor.dart';

/// Test-only [StepExecutor] that executes `SessionWebViewClient.runSteps`
/// steps against local `dart:io` [HttpServer] instances bound to `127.0.0.1`.
///
/// Maps logical HTTPS hostnames (e.g. `mock.chatgpt.test`) to local server
/// ports so rules and [HostAllowlist] enforcement run with real `https://`
/// URLs, real HTTP status codes, real cookies and real `302` redirects
/// without ever touching the public internet.
class LocalHttpStepExecutor implements StepExecutor {
  LocalHttpStepExecutor({required this.hostPorts});

  /// Logical lowercase host -> local `127.0.0.1` port.
  final Map<String, int> hostPorts;

  final Map<String, Map<String, String>> _cookiesBySession = {};
  final List<String> clearedSessions = [];

  /// Records any sub-frame URLs simulated during `navigate` so tests can
  /// verify sub-frames outside `allowedHosts` are NOT blocked.
  final List<Uri> loadedSubFrames = [];

  /// Optional list of cookies pre-seeded for a session.
  void setCookie(String sessionKey, String name, String value) {
    _cookiesBySession.putIfAbsent(sessionKey, () => {})[name] = value;
  }

  @override
  Future<void> clear(String sessionKey) async {
    clearedSessions.add(sessionKey);
    _cookiesBySession.remove(sessionKey);
  }

  @override
  Future<Map<String, Object?>> runSteps(
    String sessionKey,
    List<Map<String, Object?>> steps, {
    required List<String> allowedHosts,
  }) async {
    final allowlist = HostAllowlist(allowedHosts);
    final results = <String, Map<String, Object?>>{};
    final sensitive = <String, Set<String>>{};
    String? currentHtml;
    Uri? currentUrl;

    final client = HttpClient();
    try {
      for (final step in steps) {
        final stepId = step['id'] as String? ?? '';
        final type = step['type'] as String? ?? '';
        if (stepId.isEmpty || type.isEmpty) {
          throw _error('invalidSteps', null, 'step needs id and type');
        }
        sensitive[stepId] = {
          for (final s in (step['sensitive'] as List<Object?>? ?? const []))
            s.toString(),
        };

        switch (type) {
          case 'navigate':
            final resolved = _resolveUrl(
              step['url'] as String,
              stepId,
              results,
              allowlist,
            );
            final nav = await _navigate(
              client: client,
              sessionKey: sessionKey,
              url: resolved,
              stepId: stepId,
              allowlist: allowlist,
            );
            currentUrl = nav.finalUrl;
            currentHtml = nav.body;
            // Simulate embedded sub-frame (<iframe src="...">) policy check:
            // sub-frames are never blocked by HostAllowlist.
            for (final iframeUrl in _extractIframeSrcs(currentHtml)) {
              if (allowlist.allowsNavigation(iframeUrl, isMainFrame: false)) {
                loadedSubFrames.add(iframeUrl);
              }
            }
            final waitFor = step['waitFor'] as Map<String, Object?>?;
            if (waitFor != null) {
              _checkWaitFor(waitFor, currentUrl, currentHtml, stepId);
            }
            results[stepId] = {
              'url': currentUrl.toString(),
              'status': nav.status,
            };

          case 'fetchJson':
            final resolved = _resolveUrl(
              step['url'] as String,
              stepId,
              results,
              allowlist,
            );
            final method = ((step['method'] as String?) ?? 'GET').toUpperCase();
            final headers = <String, String>{};
            final rawHeaders = step['headers'] as Map<String, Object?>?;
            if (rawHeaders != null) {
              for (final e in rawHeaders.entries) {
                headers[e.key] = _template(e.value.toString(), stepId, results);
              }
            }
            final rawBody = step['body'] as String?;
            final body = rawBody == null
                ? null
                : _template(rawBody, stepId, results);
            final resp = await _sendRaw(
              client: client,
              sessionKey: sessionKey,
              url: resolved,
              method: method,
              headers: headers,
              body: body,
              stepId: stepId,
            );
            if (resp.isRedirect) {
              throw _error(
                'needsLogin',
                stepId,
                'redirect not followed',
                redirect: true,
              );
            }
            if (resp.status == 401 || resp.status == 403) {
              throw _error(
                'needsLogin',
                stepId,
                'HTTP ${resp.status}',
                status: resp.status,
              );
            }
            if (resp.status < 200 || resp.status >= 300) {
              throw _error(
                'httpError',
                stepId,
                'HTTP ${resp.status}',
                status: resp.status,
              );
            }
            final Object? json;
            try {
              json = jsonDecode(resp.body);
            } on Object {
              throw _error(
                'notJson',
                stepId,
                'response is not JSON',
                status: resp.status,
              );
            }
            final values = <String, Object?>{'_status': resp.status};
            final extract = step['extract'] as Map<String, Object?>? ?? {};
            for (final e in extract.entries) {
              values[e.key] = _evalJsonPath(e.value.toString(), json);
            }
            results[stepId] = values;

          case 'domText':
            final selector = step['selector'] as String? ?? '';
            final alias = (step['as'] as String?) ?? 'text';
            var text = _querySelectorText(currentHtml ?? '', selector);
            if (text != null) {
              text = text.trim();
              final pattern = step['regex'] as String?;
              if (pattern != null) {
                final match = RegExp(pattern).firstMatch(text);
                if (match == null) {
                  text = null;
                } else {
                  text = match.groupCount >= 1
                      ? match.group(1)
                      : match.group(0);
                }
              }
            }
            results[stepId] = {alias: text};

          case 'extract':
            final from = step['from'] as String? ?? '';
            final source = results[from];
            if (source == null) {
              throw _error('invalidSteps', stepId, 'missing source step');
            }
            final sourceHidden = sensitive[from] ?? const <String>{};
            final visible = <String, Object?>{
              for (final e in source.entries)
                if (!sourceHidden.contains(e.key)) e.key: e.value,
            };
            final values = <String, Object?>{};
            final extract = step['extract'] as Map<String, Object?>? ?? {};
            for (final e in extract.entries) {
              final path = e.value.toString();
              final firstKey = _firstKey(path);
              if (firstKey != null && sourceHidden.contains(firstKey)) {
                values[e.key] = _evalJsonPath(path, source);
                sensitive[stepId]!.add(e.key);
              } else {
                values[e.key] = _evalJsonPath(path, visible);
              }
            }
            results[stepId] = values;

          default:
            throw _error('unsupportedStep', stepId, 'unknown type $type');
        }
      }
    } finally {
      client.close(force: true);
    }

    final out = <String, Object?>{};
    for (final entry in results.entries) {
      final hidden = sensitive[entry.key] ?? const <String>{};
      out[entry.key] = <String, Object?>{
        for (final f in entry.value.entries)
          if (!hidden.contains(f.key)) f.key: f.value,
      };
    }
    return out;
  }

  Future<_NavOutcome> _navigate({
    required HttpClient client,
    required String sessionKey,
    required Uri url,
    required String stepId,
    required HostAllowlist allowlist,
  }) async {
    var current = url;
    for (var hops = 0; hops < 5; hops++) {
      if (!allowlist.allowsNavigation(current, isMainFrame: true)) {
        throw _error(
          'hostNotAllowed',
          stepId,
          'navigation to a host outside allowedHosts was blocked',
        );
      }
      final resp = await _sendRaw(
        client: client,
        sessionKey: sessionKey,
        url: current,
        method: 'GET',
        headers: const {},
        body: null,
        stepId: stepId,
      );
      if (resp.isRedirect && resp.location != null) {
        current = current.resolve(resp.location!);
        continue;
      }
      return _NavOutcome(current, resp.status, resp.body);
    }
    throw _error('navigationFailed', stepId, 'too many redirects');
  }

  Future<_RawResponse> _sendRaw({
    required HttpClient client,
    required String sessionKey,
    required Uri url,
    required String method,
    required Map<String, String> headers,
    required String? body,
    required String stepId,
  }) async {
    final port = hostPorts[url.host.toLowerCase()];
    if (port == null) {
      throw _error(
        'navigationFailed',
        stepId,
        'no local test server registered for ${url.host}',
      );
    }
    final localUri = Uri(
      scheme: 'http',
      host: InternetAddress.loopbackIPv4.address,
      port: port,
      path: url.path,
      query: url.hasQuery ? url.query : null,
    );
    final req = await client.openUrl(method, localUri);
    req.followRedirects = false;
    req.headers.set('x-forwarded-host', url.host);
    for (final e in headers.entries) {
      req.headers.set(e.key, e.value);
    }
    final cookies = _cookiesBySession[sessionKey];
    if (cookies != null && cookies.isNotEmpty) {
      req.headers.set(
        HttpHeaders.cookieHeader,
        cookies.entries.map((e) => '${e.key}=${e.value}').join('; '),
      );
    }
    if (body != null) {
      req.write(body);
    }
    final resp = await req.close();
    final text = await utf8.decodeStream(resp);
    for (final c in resp.cookies) {
      _cookiesBySession.putIfAbsent(sessionKey, () => {})[c.name] = c.value;
    }
    final isRedirect =
        resp.statusCode == 301 ||
        resp.statusCode == 302 ||
        resp.statusCode == 303 ||
        resp.statusCode == 307 ||
        resp.statusCode == 308;
    return _RawResponse(
      status: resp.statusCode,
      body: text,
      isRedirect: isRedirect,
      location: resp.headers.value(HttpHeaders.locationHeader),
    );
  }

  Uri _resolveUrl(
    String raw,
    String stepId,
    Map<String, Map<String, Object?>> results,
    HostAllowlist allowlist,
  ) {
    final templated = _template(raw, stepId, results);
    final uri = Uri.tryParse(templated);
    if (uri == null) throw _error('invalidSteps', stepId, 'invalid url');
    if (!allowlist.allows(uri)) {
      throw _error('hostNotAllowed', stepId, 'url host outside allowedHosts');
    }
    return uri;
  }

  static final _tpl = RegExp(
    r'\{\{\s*([A-Za-z0-9_-]+)\.([A-Za-z0-9_-]+)\s*\}\}',
  );

  String _template(
    String input,
    String stepId,
    Map<String, Map<String, Object?>> results,
  ) {
    return input.replaceAllMapped(_tpl, (m) {
      final ref = m.group(1)!;
      final name = m.group(2)!;
      final val = results[ref]?[name];
      if (val == null) {
        throw _error('templateError', stepId, 'missing {{$ref.$name}}');
      }
      return val.toString();
    });
  }

  void _checkWaitFor(
    Map<String, Object?> waitFor,
    Uri currentUrl,
    String html,
    String stepId,
  ) {
    final urlMatches = waitFor['urlMatches'] as String?;
    if (urlMatches != null &&
        !RegExp(urlMatches).hasMatch(currentUrl.toString())) {
      throw _error('timeout', stepId, 'waitFor urlMatches not met');
    }
    final selector = waitFor['selector'] as String?;
    if (selector != null && _querySelectorText(html, selector) == null) {
      throw _error('timeout', stepId, 'waitFor selector not found');
    }
  }

  static List<Uri> _extractIframeSrcs(String html) {
    final matches = RegExp(
      r'''<iframe\b[^>]*\bsrc=["']([^"']+)["']''',
      caseSensitive: false,
    ).allMatches(html);
    return [
      for (final m in matches)
        if (Uri.tryParse(m.group(1)!) != null) Uri.parse(m.group(1)!),
    ];
  }

  /// Minimal CSS selector matcher supporting comma-separated `#id`, `.class`,
  /// `[attr='value']`, and bare tag names for static HTML fixtures.
  static String? _querySelectorText(String html, String selectorList) {
    for (final raw in selectorList.split(',')) {
      final sel = raw.trim();
      if (sel.isEmpty) continue;
      RegExp? pattern;
      if (sel.startsWith('#')) {
        final id = RegExp.escape(sel.substring(1));
        pattern = RegExp(
          '''<([a-z0-9]+)\\b[^>]*\\bid=["']$id["'][^>]*>(.*?)</\\1>''',
          caseSensitive: false,
          dotAll: true,
        );
      } else if (sel.startsWith('.')) {
        final cls = RegExp.escape(sel.substring(1));
        pattern = RegExp(
          '''<([a-z0-9]+)\\b[^>]*\\bclass=["'][^"']*\\b$cls\\b[^"']*["'][^>]*>(.*?)</\\1>''',
          caseSensitive: false,
          dotAll: true,
        );
      } else if (sel.startsWith('[') && sel.endsWith(']')) {
        final inner = sel.substring(1, sel.length - 1);
        final eq = inner.indexOf('=');
        if (eq != -1) {
          final attr = RegExp.escape(inner.substring(0, eq).trim());
          final val = RegExp.escape(
            inner
                .substring(eq + 1)
                .trim()
                .replaceAll(RegExp("^['\"]|['\"]\$"), ''),
          );
          pattern = RegExp(
            '''<([a-z0-9]+)\\b[^>]*\\b$attr=["']$val["'][^>]*>(.*?)</\\1>''',
            caseSensitive: false,
            dotAll: true,
          );
        }
      } else {
        final tag = RegExp.escape(sel);
        pattern = RegExp(
          '<$tag\\b[^>]*>(.*?)</$tag>',
          caseSensitive: false,
          dotAll: true,
        );
      }
      if (pattern == null) continue;
      final match = pattern.firstMatch(html);
      if (match != null) {
        final inner = match.groupCount >= 2 ? match.group(2)! : match.group(1)!;
        return inner.replaceAll(RegExp(r'<[^>]+>'), ' ').trim();
      }
    }
    return null;
  }

  static Object? _evalJsonPath(String path, Object? root) {
    if (path == r'$') return root;
    Object? cur = root;
    var i = 1;
    while (i < path.length && cur != null) {
      if (path[i] == '.') {
        i++;
        final start = i;
        while (i < path.length && path[i] != '.' && path[i] != '[') {
          i++;
        }
        final key = path.substring(start, i);
        if (cur is Map) {
          cur = cur[key];
        } else {
          return null;
        }
      } else if (path[i] == '[') {
        final close = path.indexOf(']', i + 1);
        final inner = path.substring(i + 1, close);
        i = close + 1;
        final idx = int.tryParse(inner);
        if (idx != null) {
          if (cur is List) {
            final resolved = idx < 0 ? cur.length + idx : idx;
            cur = (resolved >= 0 && resolved < cur.length)
                ? cur[resolved]
                : null;
          } else {
            return null;
          }
        } else {
          final key = inner.substring(1, inner.length - 1);
          cur = cur is Map ? cur[key] : null;
        }
      } else {
        return null;
      }
    }
    return cur;
  }

  static String? _firstKey(String path) {
    if (!path.startsWith(r'$') || path.length == 1) return null;
    if (path[1] == '.') {
      var end = 2;
      while (end < path.length && path[end] != '.' && path[end] != '[') {
        end++;
      }
      return path.substring(2, end);
    }
    if (path[1] == '[') {
      final close = path.indexOf(']', 2);
      if (close == -1) return null;
      final inner = path.substring(2, close);
      if (inner.length >= 2 &&
          (inner.startsWith("'") || inner.startsWith('"'))) {
        return inner.substring(1, inner.length - 1);
      }
    }
    return null;
  }

  static PlatformException _error(
    String code,
    String? stepId,
    String message, {
    int? status,
    bool redirect = false,
  }) => PlatformException(
    code: code,
    message: message,
    details: <String, Object?>{
      'stepId': ?stepId,
      'status': ?status,
      if (redirect) 'redirect': true,
    },
  );
}

class _RawResponse {
  const _RawResponse({
    required this.status,
    required this.body,
    required this.isRedirect,
    required this.location,
  });

  final int status;
  final String body;
  final bool isRedirect;
  final String? location;
}

class _NavOutcome {
  const _NavOutcome(this.finalUrl, this.status, this.body);

  final Uri finalUrl;
  final int status;
  final String body;
}
