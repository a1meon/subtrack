import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:updater_platform/updater_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = UpdaterPlatform.defaultChannel;

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('returns safe defaults when channel is not registered', () async {
    const platform = UpdaterPlatform();
    expect(await platform.getUpdateCacheDir(), isNull);
    expect(
      await platform.openInstaller('/tmp/subtrack-updates/a.dmg'),
      isFalse,
    );
    expect(await platform.quitForInstall(), isFalse);
    expect(
      await platform.openExternalUpdatePage(
        Uri.parse('https://testflight.apple.com/join/abc'),
      ),
      isFalse,
    );
  });

  test('forwards valid calls over app.subtrack/updater_platform', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'getUpdateCacheDir' => '/tmp/subtrack-updates',
            'openInstaller' => true,
            'quitForInstall' => true,
            'openExternalUpdatePage' => true,
            _ => null,
          };
        });

    const platform = UpdaterPlatform();
    expect(await platform.getUpdateCacheDir(), '/tmp/subtrack-updates');
    expect(
      await platform.openInstaller('/tmp/subtrack-updates/SubTrack.dmg'),
      isTrue,
    );
    expect(await platform.quitForInstall(), isTrue);
    expect(
      await platform.openExternalUpdatePage(
        Uri.parse('https://testflight.apple.com/join/abc'),
      ),
      isTrue,
    );

    expect(calls.map((c) => c.method).toList(), [
      'getUpdateCacheDir',
      'openInstaller',
      'quitForInstall',
      'openExternalUpdatePage',
    ]);
  });

  test(
    'blocks disallowed external URLs before touching platform channel',
    () async {
      var invoked = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            invoked = true;
            return true;
          });

      const platform = UpdaterPlatform();
      expect(
        await platform.openExternalUpdatePage(
          Uri.parse('http://testflight.apple.com/join/abc'),
        ),
        isFalse,
      );
      expect(
        await platform.openExternalUpdatePage(
          Uri.parse('https://evil.example/download.dmg'),
        ),
        isFalse,
      );
      expect(invoked, isFalse);
    },
  );

  test('isAllowlistedExternalUrl enforces iOS vs macOS rules', () {
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse('https://testflight.apple.com/join/abc'),
        isMacOS: false,
      ),
      isTrue,
    );
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse('https://apps.apple.com/app/id123'),
        isMacOS: false,
      ),
      isTrue,
    );
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse(
          'https://github.com/a1meon/subtrack-releases/releases/latest',
        ),
        isMacOS: false,
      ),
      isFalse,
    );
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse(
          'https://github.com/a1meon/subtrack-releases/releases/latest',
        ),
        isMacOS: true,
      ),
      isTrue,
    );
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse('https://cnb.cool/a1meon/subtrack-releases/-/releases'),
        isMacOS: true,
      ),
      isTrue,
    );
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse('https://gitee.com/a1meon_admin/subtrack-releases/releases'),
        isMacOS: true,
      ),
      isTrue,
    );
    for (final wrongNamespace in [
      'https://gitee.com/a1meon/subtrack-releases/releases',
      'https://github.com/a1meon_admin/subtrack-releases/releases',
      'https://cnb.cool/a1meon_admin/subtrack-releases/-/releases',
    ]) {
      expect(
        UpdaterPlatform.isAllowlistedExternalUrl(
          Uri.parse(wrongNamespace),
          isMacOS: true,
        ),
        isFalse,
        reason: wrongNamespace,
      );
    }
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse('https://github.com/other/repo/releases'),
        isMacOS: true,
      ),
      isFalse,
    );
    expect(
      UpdaterPlatform.isAllowlistedExternalUrl(
        Uri.parse('https://testflight.apple.com@evil.example/join'),
        isMacOS: true,
      ),
      isFalse,
    );
  });
}
