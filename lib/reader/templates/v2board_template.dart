import '../direct/ssrf_url_guard.dart';
import '../rule_engine/reader_rule.dart';

/// Parameterized V2Board panel reader template (`tpl_v2board`,
/// docs/architecture.md §3.3, §16.15).
///
/// Reuses the standard V2Board authenticated endpoint
/// `GET https://<panelHost>/api/v1/user/getSubscribe` inside the account's
/// isolated `SessionWebView`, injecting **only** the user's exact validated
/// `https://host` into `allowedHosts` (strictly HTTPS, zero wildcards, SSRF
/// guarded, never extracting `token` or `subscribe_url`).
abstract final class V2BoardTemplate {
  static const String templateId = 'tpl_v2board';

  /// A real domain ends in a letter-led label; this rules out IPv4 in any
  /// notation (`8.8.8.8`, `0x7f.0x1`) and IPv6, which browsers would still open.
  static final _domain = RegExp(
    r'^(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+[a-z](?:[a-z0-9-]*[a-z0-9])$',
  );

  /// Normalizes and strictly validates a user-configured V2Board panel domain
  /// or HTTPS URL, returning the exact lowercase hostname (e.g.
  /// `panel.example.com`). Throws [RuleFormatException] if invalid, non-HTTPS,
  /// wildcarded, an IP address in any notation, or a local/private host. The
  /// address may come from another device through sync, so the form's checks
  /// cannot be relied on.
  static String normalizePanelHost(String rawPanelUrlOrHost) {
    final trimmed = rawPanelUrlOrHost.trim();
    if (trimmed.isEmpty) {
      throw RuleFormatException('V2Board panel host must not be empty');
    }
    final candidate = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final guard = SsrfUrlGuard.validateUrl(candidate);
    if (!guard.isValid) {
      throw RuleFormatException(
        'Invalid V2Board panel URL: ${guard.errorReason}',
      );
    }
    final uri = guard.uri!;
    final host = uri.host.trim().toLowerCase();
    if (uri.hasPort && uri.port != 443) {
      throw RuleFormatException(
        'V2Board panel URL must use default HTTPS port 443',
      );
    }
    if (!_domain.hasMatch(host)) {
      throw RuleFormatException('V2Board panel host must be a public domain');
    }
    return host;
  }

  /// Builds a fully validated [ReaderRule] targeting [panelUrl] for
  /// [platformId] with exact single-host `allowedHosts: [host]`.
  static ReaderRule buildRule({
    required String platformId,
    required String panelUrl,
  }) {
    final host = normalizePanelHost(panelUrl);
    final escapedHost = RegExp.escape(host);

    final ruleJson = <String, Object?>{
      'schema': 2,
      'platformId': platformId,
      'version': 1,
      'minAppVersion': '0.1.0',
      'allowedHosts': <String>[host],
      'login': <String, Object?>{
        'url': 'https://$host/#/login',
        'loggedInWhen': <String, Object?>{
          'urlMatches':
              '^https://$escapedHost/(?:#/(?:dashboard|subscribe|plan|order|profile|knowledge)|dashboard|subscribe)(?:[/?#].*)?\$',
        },
      },
      'steps': <Map<String, Object?>>[
        <String, Object?>{
          'id': 'subscribe',
          'type': 'fetchJson',
          'url': 'https://$host/api/v1/user/getSubscribe',
          'method': 'GET',
          'withCredentials': true,
          'timeoutMs': 20000,
          'extract': <String, String>{
            'planId': r'$.data.plan_id',
            'planName': r'$.data.plan.name',
            'expiredAt': r'$.data.expired_at',
            'upload': r'$.data.u',
            'download': r'$.data.d',
            'transferEnable': r'$.data.transfer_enable',
          },
        },
      ],
      'output': <String, Object?>{
        'noSubscriptionWhen': <String, Object?>{
          'allOf': <Map<String, Object?>>[
            <String, Object?>{'from': 'subscribe.planId', 'isNull': true},
            <String, Object?>{'from': 'subscribe.planName', 'isNull': true},
            <String, Object?>{
              'from': 'subscribe.transferEnable',
              'in': <Object?>[null, 0],
            },
          ],
        },
        'planName': <String, Object?>{
          'from': 'subscribe.planName',
          'parse': 'string',
        },
        'nextDueDate': <String, Object?>{
          'from': 'subscribe.expiredAt',
          'parse': 'unixSeconds',
        },
        'quotaUnit': <String, Object?>{'const': 'bytes'},
        'quotaUsed': <String, Object?>{
          'sumFrom': <String>['subscribe.upload', 'subscribe.download'],
          'parse': 'int',
        },
        'quotaTotal': <String, Object?>{
          'from': 'subscribe.transferEnable',
          'parse': 'int',
        },
      },
      'unverifiedFields': const <String>[
        'login.url: verify whether custom V2Board panel uses /#/login or /login',
        'steps[subscribe].url: verify /api/v1/user/getSubscribe works with session cookie/auth on this panel fork (V2Board / Xboard)',
      ],
    };

    return ReaderRule.fromJson(ruleJson);
  }
}
