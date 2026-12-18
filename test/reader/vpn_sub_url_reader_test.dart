import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_result.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/reader/direct/ssrf_url_guard.dart';
import 'package:subtrack/reader/direct/vpn_sub_url_reader_adapter.dart';

Account _vpnAccount([String id = 'acc-vpn']) => Account(
  id: id,
  platformId: 'vpn_sub_url',
  label: '主力机场',
  sessionKey: '11111111-1111-4111-8111-111111111111',
  localUpdatedAt: DateTime.utc(2026, 12, 17),
);

void main() {
  group('SsrfUrlGuard', () {
    test(
      'allows valid public https URLs and rejects http/local/private targets',
      () {
        expect(
          SsrfUrlGuard.validateUrl('https://sub.example.com/api/v1/sub?token=x')
              .isValid,
          isTrue,
        );
        expect(
          SsrfUrlGuard.validateUrl('http://sub.example.com/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://localhost/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://127.0.0.1/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://10.0.0.1/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://172.16.0.5/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://192.168.1.1/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://169.254.169.254/latest/meta-data/')
              .isValid,
          isFalse,
        );
        expect(SsrfUrlGuard.validateUrl('https://[::1]/sub').isValid, isFalse);
        expect(
          SsrfUrlGuard.validateUrl('https://[fc00::1]/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://[fe80::1]/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://[::ffff:127.0.0.1]/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://router.local/sub').isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.validateUrl('https://user:pass@sub.example.com/sub')
              .isValid,
          isFalse,
        );
        expect(
          SsrfUrlGuard.redactUriForLog(
            Uri.parse('https://sub.example.com/secret/path?token=supersecret'),
          ),
          'https://sub.example.com',
        );
      },
    );

    test('rejects IPv4 written in non-standard notation', () {
      for (final host in const [
        '127.1',
        '127.0.1',
        '10.1',
        '8.8',
        '0x7f.0x1',
        '0x7f.0.0.1',
        '0X7F.0.0.0X1',
        '127.0.0.0x1',
        '0177.0.0.1',
        '127.0.0.01',
        '010.8.8.8',
        '2130706433',
        '134744072',
        '0x7f000001',
        '017700000001',
        '127.1.',
        '127.0.0.1.',
        '127.0.0.1..',
        '127%2e1',
        '１２７.０.０.１',
        '１２７.１',
        '256.1.1.1',
        '1.2.3.4.5',
      ]) {
        expect(
          SsrfUrlGuard.validateUrl('https://$host/sub').isValid,
          isFalse,
          reason: host,
        );
      }
    });

    test('rejects IPv4-compatible and IPv4-mapped IPv6', () {
      for (final host in const [
        '::',
        '::127.0.0.1',
        '::7f00:1',
        '::8.8.8.8',
        '::ffff:127.0.0.1',
        '::ffff:7f00:1',
        '::ffff:8.8.8.8',
        '0:0:0:0:0:ffff:0808:0808',
        '::ffff:0:127.0.0.1',
        // Zone ids, which keep the address from parsing.
        '::ffff:127.0.0.1%25en0',
        '::127.0.0.1%25en0',
        '64:ff9b::10.0.0.1%25en0',
        'fe80::1%25en0',
      ]) {
        expect(
          SsrfUrlGuard.validateUrl('https://[$host]/sub').isValid,
          isFalse,
          reason: host,
        );
      }
    });

    test('rejects hosts with a percent sign or an unparsable colon', () {
      for (final host in const [
        '::ffff:127.0.0.1%en0',
        'sub%25.example.com',
        '::ffff:127.0.0.1.example.com',
        '1:2.example.com',
      ]) {
        expect(SsrfUrlGuard.isForbiddenHost(host), isTrue, reason: host);
      }
    });

    test('allows 198.18.0.0/15, the fake addresses of VPN TUN mode', () {
      for (final ip in const ['198.18.0.1', '198.19.255.254']) {
        expect(SsrfUrlGuard.isForbiddenHost(ip), isFalse, reason: ip);
        expect(
          SsrfUrlGuard.isForbiddenAddress(InternetAddress(ip)),
          isFalse,
          reason: ip,
        );
      }
    });

    test('still allows public IPs and domains that merely contain digits', () {
      for (final host in const [
        '8.8.8.8',
        '203.0.113.10',
        '[2606:4700:4700::1111]',
        '[2001:4860:4860::8.8.8.8]',
        '1.example.com',
        '0x7f.example.com',
        '127.0.0.1.example.com',
        'sub.163.com',
        'sub.example.com.',
      ]) {
        expect(
          SsrfUrlGuard.validateUrl('https://$host/sub').isValid,
          isTrue,
          reason: host,
        );
      }
    });
  });

  group('SubscriptionUserinfo parser', () {
    test(
      'parses case-insensitive fields and handles expire=0 / missing expire',
      () {
        final timed = SubscriptionUserinfo.tryParse(
          'UPLOAD=1073741824; Download=2147483648; TOTAL=107374182400; Expire=1798761600',
        );
        expect(timed, isNotNull);
        expect(timed!.upload, 1073741824);
        expect(timed.download, 2147483648);
        expect(timed.usedBytes, 3221225472);
        expect(timed.total, 107374182400);
        expect(timed.isNoExpiry, isFalse);
        expect(timed.nextDueDate, LocalDate(2027, 1, 1));

        final permanent = SubscriptionUserinfo.tryParse(
          'upload=100; download=200; total=5000; expire=0',
        );
        expect(permanent, isNotNull);
        expect(permanent!.isNoExpiry, isTrue);
        expect(permanent.nextDueDate, isNull);
        expect(permanent.usedBytes, 300);

        final missingExpire = SubscriptionUserinfo.tryParse(
          'upload=0; download=500; total=1000',
        );
        expect(missingExpire, isNotNull);
        expect(missingExpire!.isNoExpiry, isTrue);
        expect(missingExpire.nextDueDate, isNull);
      },
    );
  });

  group('VpnSubUrlReaderAdapter (local mock HTTP)', () {
    test('returns needsLogin when subscription URL is missing', () async {
      final vault = InMemoryDirectSecretVault();
      final adapter = VpnSubUrlReaderAdapter(
        platformId: 'vpn_sub_url',
        secretVault: vault,
      );
      expect(await adapter.read(_vpnAccount()), const ReadResult.needsLogin());
    });

    test('uses HEAD first and extracts Subscription-Userinfo & Content-Disposition', () async {
      final methods = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        methods.add(req.method);
        req.response
          ..statusCode = 200
          ..headers.set(
            'Subscription-Userinfo',
            'upload=1000; download=2000; total=10000; expire=1798761600',
          )
          ..headers.set(
            'content-disposition',
            "attachment; filename*=UTF-8''%E9%A6%99%E6%B8%AF%E4%B8%93%E7%BA%BF.yaml",
          );
        await req.response.close();
      });

      final vault = InMemoryDirectSecretVault();
      await vault.writeSecret(
        accountId: 'acc-vpn',
        channel: ReadChannel.subUrl.wireValue,
        secret: 'http://127.0.0.1:${server.port}/sub?token=topsecret999',
      );

      final adapter = VpnSubUrlReaderAdapter(
        platformId: 'vpn_sub_url',
        secretVault: vault,
        allowInsecureLoopbackForTesting: true,
      );
      final result = await adapter.read(_vpnAccount());
      expect(methods, ['HEAD']);
      expect(result, isA<ReadOk>());
      final snap = (result as ReadOk).snapshot;
      expect(snap.source, DataSource.subUrl);
      expect(snap.planName, '香港专线');
      expect(snap.quotaUnit, QuotaUnit.bytes);
      expect(snap.quotaUsed, 3000);
      expect(snap.quotaTotal, 10000);
      expect(snap.noExpiry, isFalse);
      expect(snap.nextDueDate, LocalDate(2027, 1, 1));
    });

    test('falls back to GET when HEAD returns 405 and handles expire=0 + aborts large body', () async {
      final methods = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        methods.add(req.method);
        if (req.method == 'HEAD') {
          req.response.statusCode = 405;
          await req.response.close();
          return;
        }
        req.response
          ..statusCode = 200
          ..headers.set(
            'subscription-userinfo',
            'upload=500; download=1500; total=50000; expire=0',
          );
        // Simulate a large node list payload; adapter should abort after headers.
        req.response.write('proxies:\n${'  - name: node\n' * 5000}');
        try {
          await req.response.close();
        } on Object {
          // Client aborted early as expected.
        }
      });

      final vault = InMemoryDirectSecretVault();
      await vault.writeSecret(
        accountId: 'acc-vpn',
        channel: ReadChannel.subUrl.wireValue,
        secret: 'http://127.0.0.1:${server.port}/sub?token=secret_abc',
      );

      final adapter = VpnSubUrlReaderAdapter(
        platformId: 'vpn_sub_url',
        secretVault: vault,
        allowInsecureLoopbackForTesting: true,
      );
      final result = await adapter.read(_vpnAccount());
      expect(methods, ['HEAD', 'GET']);
      expect(result, isA<ReadOk>());
      final snap = (result as ReadOk).snapshot;
      expect(snap.noExpiry, isTrue);
      expect(snap.nextDueDate, isNull);
      expect(snap.quotaUnit, QuotaUnit.bytes);
      expect(snap.quotaUsed, 2000);
      expect(snap.quotaTotal, 50000);
    });

    test(
      'parses fallback userinfo from first 4KB of GET body when header absent',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));

        server.listen((req) async {
          if (req.method == 'HEAD') {
            req.response.statusCode = 200;
            await req.response.close();
            return;
          }
          req.response
            ..statusCode = 200
            ..write(
              '# Subscription-Userinfo: upload=10; download=20; total=100; expire=0\n'
              'proxies:\n',
            );
          await req.response.close();
        });

        final vault = InMemoryDirectSecretVault();
        await vault.writeSecret(
          accountId: 'acc-vpn',
          channel: ReadChannel.subUrl.wireValue,
          secret: 'http://127.0.0.1:${server.port}/sub?token=secret_body',
        );

        final adapter = VpnSubUrlReaderAdapter(
          platformId: 'vpn_sub_url',
          secretVault: vault,
          allowInsecureLoopbackForTesting: true,
        );
        final result = await adapter.read(_vpnAccount());
        expect(result, isA<ReadOk>());
        final snap = (result as ReadOk).snapshot;
        expect(snap.quotaUsed, 30);
        expect(snap.quotaTotal, 100);
        expect(snap.noExpiry, isTrue);
      },
    );

    test('rejects insecure/private URL and never leaks secret token in error messages', () async {
      final vault = InMemoryDirectSecretVault();
      const secretToken = 'SUPER_SECRET_SUB_TOKEN_98765';
      await vault.writeSecret(
        accountId: 'acc-vpn',
        channel: ReadChannel.subUrl.wireValue,
        secret:
            'http://192.168.1.50/api/v1/client/subscribe?token=$secretToken',
      );

      final adapter = VpnSubUrlReaderAdapter(
        platformId: 'vpn_sub_url',
        secretVault: vault,
      );
      final result = await adapter.read(_vpnAccount());
      expect(result, isA<ReadRuleError>());
      final err = result as ReadRuleError;
      expect(err.stepId, 'sub_url_invalid');
      expect(err.message, isNot(contains(secretToken)));
      expect(err.message, isNot(contains('192.168.1.50')));
    });

    test(
      'logout deletes stored subscription URL from DirectSecretVault',
      () async {
        final vault = InMemoryDirectSecretVault();
        await vault.writeSecret(
          accountId: 'acc-vpn',
          channel: ReadChannel.subUrl.wireValue,
          secret: 'https://sub.example.com/sub?token=xyz',
        );
        final adapter = VpnSubUrlReaderAdapter(
          platformId: 'vpn_sub_url',
          secretVault: vault,
        );
        await adapter.logout(_vpnAccount());
        expect(
          await vault.readSecret(
            accountId: 'acc-vpn',
            channel: ReadChannel.subUrl.wireValue,
          ),
          isNull,
        );
      },
    );
  });

  group('VpnSubUrlReaderAdapter resolved address check', () {
    late HttpServer server;
    late List<String> requests;
    late List<String> lookups;
    late Map<String, String> redirects;

    setUp(() async {
      requests = [];
      lookups = [];
      redirects = {};
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        final host = req.headers.host!;
        requests.add('${req.method} $host');
        final target = redirects[host];
        if (target != null) {
          req.response
            ..statusCode = 302
            ..headers.set('location', target);
        } else {
          req.response.headers.set(
            'subscription-userinfo',
            'upload=1; download=2; total=10; expire=0',
          );
        }
        await req.response.close();
      });
    });

    /// Reads [url] with [dns] as the only resolver. Every connection goes to
    /// the local mock server, so nothing leaves this machine.
    Future<ReadResult> read(
      String url,
      Map<String, List<String>> dns, {
      Future<List<InternetAddress>> Function(String)? lookup,
      bool Function(Uri)? isProxied,
    }) async {
      final vault = InMemoryDirectSecretVault();
      await vault.writeSecret(
        accountId: 'acc-vpn',
        channel: ReadChannel.subUrl.wireValue,
        secret: url,
      );
      return VpnSubUrlReaderAdapter(
        platformId: 'vpn_sub_url',
        secretVault: vault,
        timeout: const Duration(seconds: 2),
        httpClientFactory: () => HttpClient()
          ..findProxy = ((_) => 'DIRECT')
          ..connectionFactory = (_, _, _) =>
              Socket.startConnect(InternetAddress.loopbackIPv4, server.port),
        isProxied: isProxied ?? (_) => false,
        hostLookup:
            lookup ??
            (host) async {
              lookups.add(host);
              final found = dns[host];
              if (found == null) throw const SocketException('no such host');
              return [for (final a in found) InternetAddress(a)];
            },
      ).read(_vpnAccount());
    }

    test('reads when every hop resolves to public addresses', () async {
      redirects['a.example.com'] = 'https://b.example.com/sub';
      final result = await read('https://a.example.com/sub', {
        'a.example.com': ['203.0.113.10', '2606:4700::1111'],
        'b.example.com': ['64:ff9b::808:808'],
      });
      expect(result, isA<ReadOk>());
      expect(requests, ['HEAD a.example.com', 'HEAD b.example.com']);
      expect(lookups, ['a.example.com', 'b.example.com']);
    });

    test('refuses a host with any non-public address, unconnected', () async {
      for (final address in const [
        '127.0.0.1',
        '0.0.0.0',
        '10.0.0.1',
        '172.16.0.1',
        '192.168.1.1',
        '169.254.169.254',
        '100.64.0.1',
        '::1',
        '::ffff:127.0.0.1',
        '::127.0.0.1',
        'fe80::1',
        'fec0::1',
        'fd00::1',
        '64:ff9b::7f00:1',
        '64:ff9b::a00:1',
      ]) {
        final result = await read('https://a.example.com/sub?token=SECRET', {
          'a.example.com': ['203.0.113.10', address],
        });
        expect(
          result,
          isA<ReadRuleError>()
              .having((e) => e.stepId, 'stepId', 'sub_url_invalid')
              .having((e) => e.message, 'message', isNot(contains('SECRET')))
              .having((e) => e.message, 'message', isNot(contains(address))),
          reason: address,
        );
      }
      expect(requests, isEmpty);
    });

    test('checks every redirect hop', () async {
      redirects['a.example.com'] = 'https://b.example.com/sub';
      redirects['b.example.com'] = 'https://c.example.com/sub';
      final result = await read('https://a.example.com/sub', {
        'a.example.com': ['203.0.113.10'],
        'b.example.com': ['203.0.113.11'],
        'c.example.com': ['192.168.1.1'],
      });
      expect((result as ReadRuleError).stepId, 'sub_url_invalid');
      expect(requests, ['HEAD a.example.com', 'HEAD b.example.com']);
    });

    test('refuses redirects to non-standard IP notation', () async {
      for (final host in const [
        '127.1',
        '0x7f.0x1',
        '0177.0.0.1',
        '2130706433',
        '[::127.0.0.1]',
      ]) {
        requests.clear();
        redirects['a.example.com'] = 'https://$host/sub';
        final result = await read('https://a.example.com/sub', {
          'a.example.com': ['203.0.113.10'],
        });
        expect((result as ReadRuleError).stepId, 'sub_url_invalid');
        expect(requests, ['HEAD a.example.com'], reason: host);
      }
    });

    test('refuses when resolution fails, is empty or hangs', () async {
      final results = [
        await read('https://a.example.com/sub', const {}),
        await read('https://a.example.com/sub', const {'a.example.com': []}),
        await read(
          'https://a.example.com/sub',
          const {},
          lookup: (_) => Completer<List<InternetAddress>>().future,
        ),
      ];
      for (final result in results) {
        expect((result as ReadRuleError).stepId, 'sub_url_network_error');
      }
      expect(requests, isEmpty);

      redirects['a.example.com'] = 'https://gone.example.com/sub';
      final hop = await read('https://a.example.com/sub', {
        'a.example.com': ['203.0.113.10'],
      });
      expect((hop as ReadRuleError).stepId, 'sub_url_network_error');
      expect(requests, ['HEAD a.example.com']);
    });

    test('reads a host resolved to a TUN mode fake address', () async {
      final result = await read('https://a.example.com/sub', {
        'a.example.com': ['198.18.0.5'],
      });
      expect(result, isA<ReadOk>());
    });

    test('behind a proxy never resolves locally', () async {
      redirects['a.example.com'] = 'https://b.example.com/sub';
      final result = await read(
        'https://a.example.com/sub',
        const {},
        isProxied: (_) => true,
      );
      expect(result, isA<ReadOk>());
      expect(requests, ['HEAD a.example.com', 'HEAD b.example.com']);
      expect(lookups, isEmpty);
    });

    test('behind a proxy still checks the host text of every hop', () async {
      for (final host in const [
        '127.1',
        '10.0.0.1',
        'localhost',
        '[::ffff:127.0.0.1%25en0]',
      ]) {
        requests.clear();
        final first = await read(
          'https://$host/sub',
          const {},
          isProxied: (_) => true,
        );
        expect((first as ReadRuleError).stepId, 'sub_url_invalid');
        expect(requests, isEmpty, reason: host);

        redirects['a.example.com'] = 'https://$host/sub';
        final hop = await read(
          'https://a.example.com/sub',
          const {},
          isProxied: (_) => true,
        );
        expect((hop as ReadRuleError).stepId, 'sub_url_invalid');
        expect(requests, ['HEAD a.example.com'], reason: host);
      }
    });

    test('checks a hop that bypasses the proxy', () async {
      redirects['a.example.com'] = 'https://b.example.com/sub';
      final result = await read('https://a.example.com/sub', {
        'b.example.com': ['10.0.0.1'],
      }, isProxied: (uri) => uri.host == 'a.example.com');
      expect((result as ReadRuleError).stepId, 'sub_url_invalid');
      expect(requests, ['HEAD a.example.com']);
      expect(lookups, ['b.example.com']);
    });

    test('a standard public IP link needs no lookup', () async {
      final result = await read('https://203.0.113.10/sub', const {});
      expect(result, isA<ReadOk>());
      expect(lookups, isEmpty);
    });
  });
}
