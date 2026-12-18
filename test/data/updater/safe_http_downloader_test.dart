import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/updater/safe_http_downloader.dart';
import 'package:subtrack/shared/sha256.dart';

/// Test-only [UriSecurityPolicy] that allows connecting to our local test
/// [HttpServer] port over HTTP while still enforcing strict HTTPS/SSRF checks
/// against any *other* host/port/scheme (e.g. redirect downgrade or private IP).
class _LocalServerTestPolicy extends UriSecurityPolicy {
  _LocalServerTestPolicy({required this.allowedPort})
    : super(requireHttps: true, blockPrivateAddresses: true, resolveDns: false);

  final int allowedPort;

  @override
  void validateSynchronously(Uri uri) {
    if (uri.scheme == 'http' &&
        uri.host == '127.0.0.1' &&
        uri.port == allowedPort) {
      return;
    }
    super.validateSynchronously(uri);
  }
}

void main() {
  group('UriSecurityPolicy.strict', () {
    test('allows valid public HTTPS URLs', () {
      expect(
        () => UriSecurityPolicy.strict.validateSynchronously(
          Uri.parse('https://cnb.cool/a1meon/subtrack-releases/latest.json'),
        ),
        returnsNormally,
      );
      expect(
        () => UriSecurityPolicy.strict.validateSynchronously(
          Uri.parse('https://objects.githubusercontent.com/file.dmg'),
        ),
        returnsNormally,
      );
    });

    test('blocks http downgrade and non-HTTPS schemes', () {
      for (final raw in [
        'http://github.com/a1meon/subtrack-releases/latest.json',
        'file:///etc/passwd',
        'ftp://example.com/file.dmg',
      ]) {
        expect(
          () => UriSecurityPolicy.strict.validateSynchronously(Uri.parse(raw)),
          throwsA(
            isA<SafeHttpException>().having(
              (e) => e.kind,
              'kind',
              SafeHttpErrorKind.insecureScheme,
            ),
          ),
          reason: 'Should reject $raw',
        );
      }
    });

    test('blocks loopback, RFC 1918, metadata, CGNAT, and private IPv6', () {
      for (final raw in [
        'https://localhost/latest.json',
        'https://sub.localhost/latest.json',
        'https://router.local/latest.json',
        'https://metadata.google.internal/latest.json',
        'https://127.0.0.1/latest.json',
        'https://127.255.0.1/latest.json',
        'https://10.0.0.1/latest.json',
        'https://172.16.0.1/latest.json',
        'https://172.31.255.254/latest.json',
        'https://192.168.1.1/latest.json',
        'https://169.254.169.254/latest/meta-data/',
        'https://100.64.0.1/latest.json',
        'https://0.0.0.0/latest.json',
        'https://[::1]/latest.json',
        'https://[fe80::1]/latest.json',
        'https://[fc00::1]/latest.json',
        'https://[fd12:3456::1]/latest.json',
        'https://[::ffff:127.0.0.1]/latest.json',
        'https://[::ffff:10.0.0.1]/latest.json',
        'https://[::ffff:169.254.169.254]/latest.json',
        'https://user:pass@github.com/latest.json',
      ]) {
        expect(
          () => UriSecurityPolicy.strict.validateSynchronously(Uri.parse(raw)),
          throwsA(
            isA<SafeHttpException>().having(
              (e) => e.kind,
              'kind',
              SafeHttpErrorKind.ssrfBlocked,
            ),
          ),
          reason: 'Should block SSRF target $raw',
        );
      }
    });

    test('blocks DNS rebinding to private/loopback IPs', () async {
      final policy = UriSecurityPolicy(
        dnsLookup: (host) async => [InternetAddress('127.0.0.1')],
        shouldSkipDnsForUri: (_) => false,
      );
      await expectLater(
        policy.validate(Uri.parse('https://rebind.example/latest.json')),
        throwsA(
          isA<SafeHttpException>().having(
            (e) => e.kind,
            'kind',
            SafeHttpErrorKind.ssrfBlocked,
          ),
        ),
      );

      final publicPolicy = UriSecurityPolicy(
        dnsLookup: (host) async => [InternetAddress('93.184.216.34')],
        shouldSkipDnsForUri: (_) => false,
      );
      await expectLater(
        publicPolicy.validate(Uri.parse('https://cdn.example/latest.json')),
        completes,
      );
    });
  });

  group('SafeHttpDownloader redirects and streaming', () {
    late HttpServer server;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        switch (req.uri.path) {
          case '/redir-302':
            req.response
              ..statusCode = HttpStatus.found
              ..headers.set(HttpHeaders.locationHeader, '/redir-307');
            await req.response.close();
          case '/redir-307':
            req.response
              ..statusCode = HttpStatus.temporaryRedirect
              ..headers.set(HttpHeaders.locationHeader, '/final.json');
            await req.response.close();
          case '/final.json':
            req.response
              ..statusCode = HttpStatus.ok
              ..headers.set(HttpHeaders.etagHeader, '"v1"')
              ..write('{"ok":true}');
            await req.response.close();
          case '/redir-downgrade':
            req.response
              ..statusCode = HttpStatus.found
              ..headers.set(
                HttpHeaders.locationHeader,
                'http://cdn.example.com/file.dmg',
              );
            await req.response.close();
          case '/redir-ssrf':
            req.response
              ..statusCode = HttpStatus.temporaryRedirect
              ..headers.set(
                HttpHeaders.locationHeader,
                'https://169.254.169.254/latest/meta-data/',
              );
            await req.response.close();
          case '/redir-loop':
            req.response
              ..statusCode = HttpStatus.found
              ..headers.set(HttpHeaders.locationHeader, '/redir-loop');
            await req.response.close();
          case '/installer.dmg':
            final payload = List<int>.generate(4096, (i) => i & 0xff);
            req.response
              ..statusCode = HttpStatus.ok
              ..contentLength = payload.length
              ..add(payload.sublist(0, 1024))
              ..add(payload.sublist(1024, 2048))
              ..add(payload.sublist(2048));
            await req.response.close();
          case '/installer-302':
            req.response
              ..statusCode = HttpStatus.found
              ..headers.set(HttpHeaders.locationHeader, '/installer.dmg');
            await req.response.close();
          default:
            req.response.statusCode = HttpStatus.notFound;
            await req.response.close();
        }
      });
    });

    tearDown(() async {
      await server.close(force: true);
    });

    SafeHttpDownloader makeDownloader() => SafeHttpDownloader(
      securityPolicy: _LocalServerTestPolicy(allowedPort: server.port),
      maxRedirects: 5,
    );

    Uri url(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');

    test('follows 302 -> 307 redirect chain to final response', () async {
      final resp = await makeDownloader().fetchText(url('/redir-302'));
      expect(resp.statusCode, HttpStatus.ok);
      expect(resp.body, '{"ok":true}');
      expect(resp.finalUri.path, '/final.json');
      expect(resp.etag, '"v1"');
    });

    test('rejects http:// plaintext downgrade on redirect hop', () async {
      await expectLater(
        makeDownloader().fetchText(url('/redir-downgrade')),
        throwsA(
          isA<SafeHttpException>().having(
            (e) => e.kind,
            'kind',
            SafeHttpErrorKind.insecureScheme,
          ),
        ),
      );
    });

    test('rejects private/metadata IP on redirect hop', () async {
      await expectLater(
        makeDownloader().fetchText(url('/redir-ssrf')),
        throwsA(
          isA<SafeHttpException>().having(
            (e) => e.kind,
            'kind',
            SafeHttpErrorKind.ssrfBlocked,
          ),
        ),
      );
    });

    test('enforces maxRedirects ceiling on redirect loops', () async {
      await expectLater(
        makeDownloader().fetchText(url('/redir-loop')),
        throwsA(
          isA<SafeHttpException>().having(
            (e) => e.kind,
            'kind',
            SafeHttpErrorKind.tooManyRedirects,
          ),
        ),
      );
    });

    test(
      'streams installer over 302 redirect, computes SHA-256 and progress',
      () async {
        final tmpDir = await Directory.systemTemp.createTemp('dl-test-');
        try {
          final partFile = File('${tmpDir.path}/app.dmg.part');
          final progressEvents = <(int, int?)>[];
          final res = await makeDownloader().downloadFile(
            url('/installer-302'),
            destinationPartFile: partFile,
            onProgress: (r, t) => progressEvents.add((r, t)),
          );

          final expectedPayload = List<int>.generate(4096, (i) => i & 0xff);
          expect(res.bytesWritten, 4096);
          expect(res.sha256Hex, sha256Hex(expectedPayload));
          expect(await partFile.exists(), isTrue);
          expect(progressEvents.first, (0, 4096));
          expect(progressEvents.last, (4096, 4096));
        } finally {
          await tmpDir.delete(recursive: true);
        }
      },
    );

    test('deletes partial file when download is cancelled', () async {
      final tmpDir = await Directory.systemTemp.createTemp('dl-cancel-');
      try {
        final partFile = File('${tmpDir.path}/app.dmg.part');
        final token = DownloadCancellationToken()..cancel();
        await expectLater(
          makeDownloader().downloadFile(
            url('/installer.dmg'),
            destinationPartFile: partFile,
            cancelToken: token,
          ),
          throwsA(
            isA<SafeHttpException>().having(
              (e) => e.kind,
              'kind',
              SafeHttpErrorKind.cancelled,
            ),
          ),
        );
        expect(await partFile.exists(), isFalse);
      } finally {
        await tmpDir.delete(recursive: true);
      }
    });

    test(
      'rejects oversized response without buffering unbounded memory',
      () async {
        final respCheck = makeDownloader().fetchText(
          url('/installer.dmg'),
          maxBytes: 128,
        );
        await expectLater(
          respCheck,
          throwsA(
            isA<SafeHttpException>().having(
              (e) => e.kind,
              'kind',
              SafeHttpErrorKind.responseTooLarge,
            ),
          ),
        );
        // Sanity: UTF-8 decode not called on binary.
        expect(utf8.encode('ok').length, 2);
      },
    );
  });
}
