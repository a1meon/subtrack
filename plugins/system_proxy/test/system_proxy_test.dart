import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:system_proxy/system_proxy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(SystemProxy.defaultChannel, null);
  });

  test('getProxySettings decodes valid native proxy snapshot', () async {
    messenger.setMockMethodCallHandler(SystemProxy.defaultChannel, (
      call,
    ) async {
      if (call.method != 'getProxySettings') return null;
      return <String, Object?>{
        'httpHost': '127.0.0.1',
        'httpPort': 7890,
        'httpsHost': 'proxy.corp.example',
        'httpsPort': 8443,
        'socksHost': '::1',
        'socksPort': 7891,
        'exceptions': ['*.local', '169.254/16', '  '],
        'excludeSimpleHostnames': true,
      };
    });

    final settings = await const SystemProxy().getProxySettings();
    expect(settings, isNotNull);
    expect(
      settings!.httpProxy,
      const SystemProxyEndpoint(host: '127.0.0.1', port: 7890),
    );
    expect(
      settings.httpsProxy,
      const SystemProxyEndpoint(host: 'proxy.corp.example', port: 8443),
    );
    expect(
      settings.socksProxy,
      const SystemProxyEndpoint(host: '::1', port: 7891),
    );
    expect(settings.socksProxy!.formattedHostPort, '[::1]:7891');
    expect(settings.exceptions, ['*.local', '169.254/16']);
    expect(settings.excludeSimpleHostnames, isTrue);
  });

  test('getProxySettings returns null without native handler', () async {
    expect(await const SystemProxy().getProxySettings(), isNull);
  });

  test('getProxySettings returns null on PlatformException', () async {
    messenger.setMockMethodCallHandler(
      SystemProxy.defaultChannel,
      (_) async => throw PlatformException(code: 'unavailable'),
    );
    expect(await const SystemProxy().getProxySettings(), isNull);
  });

  test('getProxySettings drops malformed hosts and invalid ports', () async {
    messenger.setMockMethodCallHandler(SystemProxy.defaultChannel, (
      call,
    ) async {
      return <String, Object?>{
        'httpHost': '127.0.0.1:7890; PROXY evil.test',
        'httpPort': 7890,
        'httpsHost': 'proxy.example.com',
        'httpsPort': 70000,
        'socksHost': 'bad host\n',
        'socksPort': 1080,
      };
    });

    final settings = await const SystemProxy().getProxySettings();
    expect(settings, isNotNull);
    expect(settings!.httpProxy, isNull);
    expect(settings.httpsProxy, isNull);
    expect(settings.socksProxy, isNull);
    expect(settings.hasHttpOrHttpsProxy, isFalse);
  });

  test(
    'getProxiesForUrl decodes resolved entries and skips bad ones',
    () async {
      messenger.setMockMethodCallHandler(SystemProxy.defaultChannel, (
        call,
      ) async {
        expect(call.method, 'getProxiesForUrl');
        expect(call.arguments, 'https://api.example.com/v1');
        return <Object?>[
          <String, Object?>{
            'type': 'https',
            'host': 'proxy.example.com',
            'port': 8443,
          },
          <String, Object?>{'type': 'http', 'host': 'bad;host', 'port': 8080},
          <String, Object?>{'type': 'none'},
        ];
      });

      final proxies = await const SystemProxy().getProxiesForUrl(
        Uri.parse('https://api.example.com/v1'),
      );
      expect(proxies, [
        const ResolvedProxy(
          type: SystemProxyType.https,
          endpoint: SystemProxyEndpoint(host: 'proxy.example.com', port: 8443),
        ),
        const ResolvedProxy(type: SystemProxyType.none),
      ]);
    },
  );

  test('getProxiesForUrl returns empty list without native handler', () async {
    final proxies = await const SystemProxy().getProxiesForUrl(
      Uri.parse('https://api.example.com'),
    );
    expect(proxies, isEmpty);
  });

  test('sanitizeProxyHost validates IPv4, IPv6, and DNS hostnames', () {
    expect(sanitizeProxyHost('127.0.0.1'), '127.0.0.1');
    expect(sanitizeProxyHost('[::1]'), '::1');
    expect(sanitizeProxyHost('2001:db8::1'), '2001:db8::1');
    expect(
      sanitizeProxyHost('proxy-1.corp.example.com'),
      'proxy-1.corp.example.com',
    );
    expect(sanitizeProxyHost(''), isNull);
    expect(sanitizeProxyHost('127.0.0.1; DIRECT'), isNull);
    expect(sanitizeProxyHost('http://proxy.test'), isNull);
    expect(sanitizeProxyHost('proxy.test\r\n'), isNull);
    expect(sanitizeProxyHost('-bad.example.com'), isNull);
    expect(sanitizeProxyHost('bad-.example.com'), isNull);
    expect(sanitizeProxyHost('[not-ipv6]'), isNull);
  });
}
