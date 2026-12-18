import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/backend_lifecycle.dart';
import 'package:subtrack/app/system_proxy_http_overrides.dart';
import 'package:system_proxy/system_proxy.dart';

void main() {
  group('SystemProxyHttpOverrides.findProxy', () {
    final fullSettings = SystemProxySettings(
      httpProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
      httpsProxy: const SystemProxyEndpoint(
        host: 'proxy.corp.example',
        port: 8443,
      ),
      exceptions: const [
        'localhost',
        '127.0.0.1',
        '*.local',
        '.internal.example',
        '169.254/16',
        '10.0.0.0/8',
        '192.168.*',
        'fe80::/10',
        'api.bypass.test:8080',
      ],
      excludeSimpleHostnames: true,
    );

    test('matches HTTP, HTTPS, WS, and WSS schemes to OS proxies', () {
      final overrides = SystemProxyHttpOverrides(initialSettings: fullSettings);

      expect(
        overrides.findProxy(Uri.parse('http://example.com/path')),
        'PROXY 127.0.0.1:7890; DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('ws://realtime.example.com/socket')),
        'PROXY 127.0.0.1:7890; DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://xyz.supabase.co/rest/v1')),
        'PROXY proxy.corp.example:8443; DIRECT',
      );
      expect(
        overrides.findProxy(
          Uri.parse('wss://xyz.supabase.co/realtime/v1/websocket'),
        ),
        'PROXY proxy.corp.example:8443; DIRECT',
      );
    });

    test('formats IPv6 proxy host with brackets', () {
      final overrides = SystemProxyHttpOverrides(
        initialSettings: SystemProxySettings(
          httpsProxy: const SystemProxyEndpoint(host: '::1', port: 8443),
        ),
      );
      expect(
        overrides.findProxy(Uri.parse('https://example.com')),
        'PROXY [::1]:8443; DIRECT',
      );
    });

    test('bypasses loopback, ExceptionsList entries, CIDRs, and suffixes', () {
      final overrides = SystemProxyHttpOverrides(initialSettings: fullSettings);

      // Loopback
      expect(overrides.findProxy(Uri.parse('http://localhost:3000')), 'DIRECT');
      expect(overrides.findProxy(Uri.parse('https://127.0.0.1/api')), 'DIRECT');
      expect(overrides.findProxy(Uri.parse('http://127.0.0.2/api')), 'DIRECT');
      expect(overrides.findProxy(Uri.parse('http://[::1]:8080/api')), 'DIRECT');

      // Wildcard subdomain `*.local`
      expect(overrides.findProxy(Uri.parse('http://printer.local')), 'DIRECT');
      expect(
        overrides.findProxy(Uri.parse('https://a.b.local/status')),
        'DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://notlocal.com')),
        'PROXY proxy.corp.example:8443; DIRECT',
      );

      // Leading-dot suffix `.internal.example` (apex + subdomain)
      expect(
        overrides.findProxy(Uri.parse('https://internal.example/v1')),
        'DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://auth.internal.example/v1')),
        'DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://evilinternal.example/v1')),
        'PROXY proxy.corp.example:8443; DIRECT',
      );

      // macOS shorthand CIDR `169.254/16` & standard CIDR `10.0.0.0/8`
      expect(
        overrides.findProxy(Uri.parse('http://169.254.169.254/latest')),
        'DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://10.42.0.1/health')),
        'DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://11.0.0.1/health')),
        'PROXY proxy.corp.example:8443; DIRECT',
      );

      // Glob pattern `192.168.*`
      expect(
        overrides.findProxy(Uri.parse('http://192.168.1.50/admin')),
        'DIRECT',
      );

      // IPv6 CIDR `fe80::/10`
      expect(
        overrides.findProxy(Uri.parse('https://[fe80::1]/status')),
        'DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://[2001:db8::1]/status')),
        'PROXY proxy.corp.example:8443; DIRECT',
      );

      // Port-scoped exception `api.bypass.test:8080`
      expect(
        overrides.findProxy(Uri.parse('https://api.bypass.test:8080/v1')),
        'DIRECT',
      );
      expect(
        overrides.findProxy(Uri.parse('https://api.bypass.test:8443/v1')),
        'PROXY proxy.corp.example:8443; DIRECT',
      );
    });

    test(
      'bypasses simple hostnames when excludeSimpleHostnames is enabled',
      () {
        final enabled = SystemProxyHttpOverrides(initialSettings: fullSettings);
        expect(enabled.findProxy(Uri.parse('http://intranet/docs')), 'DIRECT');
        expect(
          enabled.findProxy(Uri.parse('https://intranet.corp/docs')),
          'PROXY proxy.corp.example:8443; DIRECT',
        );

        final disabled = SystemProxyHttpOverrides(
          initialSettings: SystemProxySettings(
            httpProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
            excludeSimpleHostnames: false,
          ),
        );
        expect(
          disabled.findProxy(Uri.parse('http://intranet/docs')),
          'PROXY 127.0.0.1:7890; DIRECT',
        );
      },
    );

    test(
      'bypasses simple hostnames for Apple CFNetwork <local> exception entry',
      () {
        for (final entry in ['<local>', '<LOCAL>', '  <Local>  ']) {
          final overrides = SystemProxyHttpOverrides(
            initialSettings: SystemProxySettings(
              httpProxy: const SystemProxyEndpoint(
                host: '127.0.0.1',
                port: 7890,
              ),
              httpsProxy: const SystemProxyEndpoint(
                host: 'proxy.corp.example',
                port: 8443,
              ),
              exceptions: [entry],
              excludeSimpleHostnames: false,
            ),
          );

          // Simple hostnames bypass the proxy.
          expect(
            overrides.findProxy(Uri.parse('http://localhost:3000')),
            'DIRECT',
          );
          expect(
            overrides.findProxy(Uri.parse('http://intranet-box/docs')),
            'DIRECT',
          );
          expect(
            overrides.findProxy(Uri.parse('https://printer/status')),
            'DIRECT',
          );

          // Multi-level domains, public IPv4, and public IPv6 still use proxy.
          expect(
            overrides.findProxy(Uri.parse('https://abc.supabase.co/rest/v1')),
            'PROXY proxy.corp.example:8443; DIRECT',
          );
          expect(
            overrides.findProxy(Uri.parse('https://example.com/path')),
            'PROXY proxy.corp.example:8443; DIRECT',
          );
          expect(
            overrides.findProxy(Uri.parse('https://1.1.1.1/dns-query')),
            'PROXY proxy.corp.example:8443; DIRECT',
          );
          expect(
            overrides.findProxy(Uri.parse('https://[2001:db8::1]/status')),
            'PROXY proxy.corp.example:8443; DIRECT',
          );
          // Loopback IPv6 still bypasses via loopback rule.
          expect(
            overrides.findProxy(Uri.parse('https://[::1]/status')),
            'DIRECT',
          );
        }
      },
    );

    test('falls back to findProxyFromEnvironment when OS proxy is absent', () {
      final envCalls = <Uri>[];
      String fakeEnv(Uri uri, {Map<String, String>? environment}) {
        envCalls.add(uri);
        return 'PROXY env-proxy.test:3128; DIRECT';
      }

      final noSnapshot = SystemProxyHttpOverrides(
        initialSettings: null,
        findProxyFromEnvironment: fakeEnv,
      );
      final uri = Uri.parse('https://api.supabase.co');
      expect(noSnapshot.findProxy(uri), 'PROXY env-proxy.test:3128; DIRECT');
      expect(envCalls, [uri]);

      // Only HTTP proxy enabled -> HTTPS falls back to environment.
      final httpOnly = SystemProxyHttpOverrides(
        initialSettings: SystemProxySettings(
          httpProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
        ),
        findProxyFromEnvironment: fakeEnv,
      );
      expect(
        httpOnly.findProxy(Uri.parse('http://example.com')),
        'PROXY 127.0.0.1:7890; DIRECT',
      );
      expect(
        httpOnly.findProxy(Uri.parse('https://example.com')),
        'PROXY env-proxy.test:3128; DIRECT',
      );
    });

    test('rejects injected illegal host or port directives defensively', () {
      String envFallback(Uri _, {Map<String, String>? environment}) => 'DIRECT';
      final malicious = SystemProxyHttpOverrides(
        initialSettings: SystemProxySettings(
          httpProxy: const SystemProxyEndpoint(
            host: '127.0.0.1:7890; PROXY evil.test',
            port: 7890,
          ),
          httpsProxy: const SystemProxyEndpoint(
            host: 'proxy.example.com',
            port: 99999,
          ),
        ),
        findProxyFromEnvironment: envFallback,
      );

      expect(malicious.findProxy(Uri.parse('http://example.com')), 'DIRECT');
      expect(malicious.findProxy(Uri.parse('https://example.com')), 'DIRECT');
    });
  });

  group('SystemProxyHttpOverrides lifecycle & refresh', () {
    late HttpOverrides? previous;

    setUp(() {
      previous = HttpOverrides.current;
    });

    tearDown(() {
      SystemProxyHttpOverrides.resetInstalledForTest(
        previousOverrides: previous,
      );
    });

    test('isProxied follows the installed proxy and its exceptions', () async {
      final uri = Uri.parse('https://sub.example.com/sub');
      SystemProxyHttpOverrides.resetInstalledForTest(
        previousOverrides: previous,
      );
      expect(SystemProxyHttpOverrides.isProxied(uri), isFalse);

      await SystemProxyHttpOverrides.install(
        fetchSettings: () async => SystemProxySettings(
          httpsProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
          exceptions: const ['direct.example.com'],
        ),
        findProxyFromEnvironment: (_, {environment}) => 'DIRECT',
      );
      expect(SystemProxyHttpOverrides.isProxied(uri), isTrue);
      expect(
        SystemProxyHttpOverrides.isProxied(
          Uri.parse('https://direct.example.com/sub'),
        ),
        isFalse,
      );
    });

    test(
      'install prefetches settings and refreshInstalled updates them',
      () async {
        var snapshot = SystemProxySettings(
          httpsProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
        );

        final installed = await SystemProxyHttpOverrides.install(
          fetchSettings: () async => snapshot,
          findProxyFromEnvironment: (_, {environment}) => 'DIRECT',
        );
        expect(HttpOverrides.current, same(installed));
        expect(
          installed.findProxy(Uri.parse('https://supabase.co')),
          'PROXY 127.0.0.1:7890; DIRECT',
        );

        // Simulate proxy toggled to another port while app was backgrounded.
        snapshot = SystemProxySettings(
          httpsProxy: const SystemProxyEndpoint(host: '10.0.0.2', port: 9090),
        );
        await SystemProxyHttpOverrides.refreshInstalled();
        expect(
          installed.findProxy(Uri.parse('https://supabase.co')),
          'PROXY 10.0.0.2:9090; DIRECT',
        );

        // Errors during refresh are swallowed and keep the last known snapshot.
        final failing = SystemProxyHttpOverrides(
          initialSettings: snapshot,
          fetchSettings: () async => throw StateError('channel broken'),
          findProxyFromEnvironment: (_, {environment}) => 'DIRECT',
        );
        await failing.refresh();
        expect(
          failing.findProxy(Uri.parse('https://supabase.co')),
          'PROXY 10.0.0.2:9090; DIRECT',
        );
      },
    );

    testWidgets('BackendLifecycle.onResumed refreshes system proxy cache', (
      tester,
    ) async {
      var activeProxy = SystemProxySettings(
        httpsProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
      );
      final installed = await SystemProxyHttpOverrides.install(
        fetchSettings: () async => activeProxy,
        findProxyFromEnvironment: (_, {environment}) => 'DIRECT',
      );
      final events = <String>[];
      final lifecycle = BackendLifecycle(
        rollOverdue: () async {},
        purgeDeleted: () async {},
        startReminders: () async {},
        rescheduleAll: () async {},
        refreshSystemProxy: () async {
          await SystemProxyHttpOverrides.refreshInstalled();
          events.add('proxyRefreshed');
        },
        onSyncResume: () async {
          events.add(
            'sync:${installed.findProxy(Uri.parse('https://api.supabase.co'))}',
          );
        },
      );
      await lifecycle.start();

      // Switch proxy before returning to foreground.
      activeProxy = SystemProxySettings(
        httpsProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 8888),
      );
      lifecycle.onResumed();
      await tester.pump();
      await tester.pump();

      expect(
        installed.findProxy(Uri.parse('https://api.supabase.co')),
        'PROXY 127.0.0.1:8888; DIRECT',
      );
      expect(events, ['proxyRefreshed', 'sync:PROXY 127.0.0.1:8888; DIRECT']);
      lifecycle.dispose();
    });

    test(
      'concurrent refresh calls coalesce into a single native fetch',
      () async {
        var calls = 0;
        final completer = Completer<SystemProxySettings?>();
        final overrides = SystemProxyHttpOverrides(
          fetchSettings: () {
            calls++;
            return completer.future;
          },
        );

        final f1 = overrides.refresh();
        final f2 = overrides.refresh();
        expect(calls, 1);

        completer.complete(
          SystemProxySettings(
            httpProxy: const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
          ),
        );
        await Future.wait([f1, f2]);
        expect(
          overrides.findProxy(Uri.parse('http://example.com')),
          'PROXY 127.0.0.1:7890; DIRECT',
        );
      },
    );
  });
}
