import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/app_update_models.dart';
import 'package:subtrack/data/repositories/app_update_state.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_credential_vault.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_multi_source_updater.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/features/settings/view/app_update_dialog.dart';
import 'package:subtrack/shared/quota_format.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('SavedLoginsPage — V2 3-section masked credential manager', () {
    testWidgets(
      'displays 3 local sections strictly masked and deletes Keychain & direct secrets',
      (tester) async {
        final credVault = InMemoryCredentialVault(clock: FixedClock(testNow));
        await credVault.saveOrUpdate(
          origin: 'https://chatgpt.com',
          username: 'alice@example.com',
          password: 'PlaintextPasswordNeverShown!',
        );
        await credVault.saveOrUpdate(
          origin: 'https://claude.ai',
          username: 'bob@example.com',
          password: 'SecondSecretNeverShown!',
        );
        final directVault = InMemoryDirectSecretVault();
        const rawVpnUrl =
            'https://sub.myvpn.example/link/SUPER_SECRET_TOKEN_XYZ';
        const rawApiKey = 'sk-deepseek-1234567890abcdef9999';

        final c = await pumpApp(
          tester,
          location: '/settings/logins',
          overrides: [
            credentialVaultProvider.overrideWithValue(credVault),
            directSecretVaultProvider.overrideWithValue(directVault),
          ],
        );

        final store = c.read(inMemoryStoreProvider);
        store.platforms.addAll(const [
          Platform(
            id: 'vpn-one',
            name: '极光节点',
            monogram: 'J',
            colorLight: '#111111',
            colorDark: '#EEEEEE',
            category: PlatformCategory.vpn,
            readChannel: ReadChannel.subUrl,
          ),
          Platform(
            id: 'deepseek',
            name: 'DeepSeek',
            monogram: 'D',
            colorLight: '#1E40AF',
            colorDark: '#60A5FA',
            category: PlatformCategory.aiTools,
            readChannel: ReadChannel.apiKey,
          ),
        ]);
        store.accounts.addAll([
          Account(
            id: 'acc-vpn',
            platformId: 'vpn-one',
            label: '主力机场',
            sessionKey: 'sess-vpn',
            localUpdatedAt: testNow,
          ),
          Account(
            id: 'acc-ds',
            platformId: 'deepseek',
            label: 'API 主号',
            sessionKey: 'sess-ds',
            localUpdatedAt: testNow,
          ),
        ]);
        await directVault.writeSecret(
          accountId: 'acc-vpn',
          channel: ReadChannel.subUrl.wireValue,
          secret: rawVpnUrl,
        );
        await directVault.writeSecret(
          accountId: 'acc-ds',
          channel: ReadChannel.apiKey.wireValue,
          secret: rawApiKey,
        );
        final claudeIdx = store.accounts.indexWhere(
          (a) => a.id == 'acc-claude',
        );
        store.accounts[claudeIdx] = store.accounts[claudeIdx].copyWith(
          readStatus: ReadStatus.ok,
          lastReadAt: testNow,
        );
        store.notify();
        await tester.pumpAndSettle();

        // Section 1: WebView sessions
        expect(find.text('网页登录会话'), findsOneWidget);

        // Section 2: Keychain autofill passwords (masked)
        await tester.scrollUntilVisible(find.text('钥匙串自动填充'), 200);
        expect(find.text('钥匙串自动填充'), findsOneWidget);
        expect(find.text('alice@example.com'), findsOneWidget);
        expect(
          find.textContaining('PlaintextPasswordNeverShown!'),
          findsNothing,
        );

        // Section 3: Direct secrets (strictly masked)
        await tester.scrollUntilVisible(find.text('直连凭据'), 200);
        expect(find.text('直连凭据'), findsOneWidget);
        expect(
          find.textContaining(
            maskSecretSummary(rawVpnUrl, channel: ReadChannel.subUrl),
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            maskSecretSummary(rawApiKey, channel: ReadChannel.apiKey),
          ),
          findsOneWidget,
        );
        // Raw URL token & raw API key MUST NEVER appear anywhere in the UI.
        expect(find.textContaining('SUPER_SECRET_TOKEN_XYZ'), findsNothing);
        expect(find.textContaining('1234567890abcdef'), findsNothing);

        // Delete one direct secret.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('delete_direct_secret_acc-vpn')),
          200,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('delete_direct_secret_acc-vpn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('delete_direct_secret_acc-vpn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('清除凭据'));
        await tester.pumpAndSettle();
        expect(
          await directVault.readSecret(
            accountId: 'acc-vpn',
            channel: ReadChannel.subUrl.wireValue,
          ),
          isNull,
        );

        // Clear all Keychain credentials.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('clear_all_credentials_button')),
          -200,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('clear_all_credentials_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('clear_all_credentials_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('清除全部密码'));
        await tester.pumpAndSettle();
        expect(await credVault.listAll(), isEmpty);
      },
    );
  });

  group('Settings About & AppUpdateDialog — W3 3-source updater', () {
    test('describeAppUpdateState handles all 8 AppUpdateState variants', () {
      final rel = AppUpdateRelease(
        version: '2.0.0',
        buildNumber: 20,
        releaseNotes: 'V2 release',
        source: UpdateSource.cnb,
      );
      expect(describeAppUpdateState(const AppUpdateState.idle()), '点击检查更新');
      expect(
        describeAppUpdateState(const AppUpdateState.checking()),
        '正在检查更新…',
      );
      expect(
        describeAppUpdateState(
          AppUpdateState.upToDate(
            currentVersion: '0.1.0',
            source: UpdateSource.gitee,
            checkedAt: testNow,
          ),
        ),
        '已是最新（Gitee）',
      );
      expect(
        describeAppUpdateState(
          AppUpdateState.available(
            release: rel,
            currentVersion: '0.1.0',
            checkedAt: testNow,
          ),
        ),
        '发现新版本 v2.0.0',
      );
      expect(
        describeAppUpdateState(
          AppUpdateState.downloading(
            release: rel,
            source: UpdateSource.cnb,
            receivedBytes: 50,
            totalBytes: 100,
            progress: 0.5,
          ),
        ),
        '正在下载 50%',
      );
      expect(
        describeAppUpdateState(
          AppUpdateState.verifying(release: rel, filePath: '/tmp/a.dmg'),
        ),
        '正在校验安装包…',
      );
      expect(
        describeAppUpdateState(
          AppUpdateState.readyToInstall(
            release: rel,
            filePath: '/tmp/a.dmg',
            sha256: 'abc',
          ),
        ),
        'v2.0.0 已就绪，可安装',
      );
      expect(
        describeAppUpdateState(
          const AppUpdateState.error(
            kind: AppUpdateErrorKind.network,
            message: '网络异常',
          ),
        ),
        '网络异常',
      );
    });

    testWidgets(
      'Settings check update opens macOS AppUpdateDialog, downloads, verifies and installs',
      (tester) async {
        final updater = InMemoryMultiSourceUpdater(
          clock: FixedClock(testNow),
          outcome: FakeUpdateOutcome.available,
          isMacOS: true,
          stepLatency: Duration.zero,
        );
        addTearDown(updater.dispose);

        await pumpApp(
          tester,
          location: '/settings',
          platform: TargetPlatform.macOS,
          overrides: [multiSourceUpdaterProvider.overrideWithValue(updater)],
        );

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('settings_check_app_update_row')),
          200,
        );
        await tester.tap(
          find.byKey(const ValueKey('settings_check_app_update_row')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('app_update_dialog')), findsOneWidget);
        expect(find.text('CNB'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('update_download_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('update_dismiss_version_btn')),
          findsOneWidget,
        );

        // Start download -> completes through verifying -> readyToInstall.
        await tester.tap(find.byKey(const ValueKey('update_download_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('update_open_installer_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('update_quit_install_btn')),
          findsOneWidget,
        );

        // 退出并安装 alone must mount the installer before quitting.
        expect(updater.installerOpened, isFalse);
        await tester.tap(find.byKey(const ValueKey('update_quit_install_btn')));
        await tester.pumpAndSettle();
        expect(updater.installerOpened, isTrue);
        expect(updater.quitRequested, isTrue);
      },
    );

    testWidgets(
      'non-force update can dismiss version, force update hides close/dismiss, iOS uses external page',
      (tester) async {
        // 1. iOS non-force update: external link + dismissVersion
        final iosUpdater = InMemoryMultiSourceUpdater(
          clock: FixedClock(testNow),
          outcome: FakeUpdateOutcome.available,
          isMacOS: false,
          stepLatency: Duration.zero,
        );
        addTearDown(iosUpdater.dispose);
        await iosUpdater.checkAppUpdate(force: true);

        await pumpWidgetInApp(
          tester,
          overrides: [multiSourceUpdaterProvider.overrideWithValue(iosUpdater)],
          child: const Scaffold(body: AppUpdateDialog(isMacOSOverride: false)),
        );

        expect(find.byKey(const ValueKey('update_download_btn')), findsNothing);
        expect(
          find.byKey(const ValueKey('update_open_external_btn')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey('update_open_external_btn')),
        );
        await tester.pumpAndSettle();
        expect(iosUpdater.lastOpenedExternalUrl, isNotNull);

        await tester.tap(
          find.byKey(const ValueKey('update_dismiss_version_btn')),
        );
        await tester.pumpAndSettle();
        expect(iosUpdater.dismissedVersion, isNotNull);

        // 2. Force update locks close & dismiss controls
        final forceUpdater = InMemoryMultiSourceUpdater(
          clock: FixedClock(testNow),
          outcome: FakeUpdateOutcome.forceUpdate,
          isMacOS: true,
          stepLatency: Duration.zero,
        );
        addTearDown(forceUpdater.dispose);
        await forceUpdater.checkAppUpdate(force: true);

        await pumpWidgetInApp(
          tester,
          overrides: [
            multiSourceUpdaterProvider.overrideWithValue(forceUpdater),
          ],
          child: const Scaffold(
            body: AppUpdateDialog(
              initialForceUpdate: true,
              isMacOSOverride: true,
            ),
          ),
        );

        expect(find.byKey(const ValueKey('update_dialog_close')), findsNothing);
        expect(
          find.byKey(const ValueKey('update_dismiss_version_btn')),
          findsNothing,
        );
        expect(find.textContaining('当前版本过旧'), findsOneWidget);
      },
    );

    test('releasePageUrl maps every mirror asset to its release page', () {
      for (final base in [
        'https://cnb.cool/a1meon/subtrack-releases/-/releases',
        'https://gitee.com/a1meon_admin/subtrack-releases/releases',
        'https://github.com/a1meon/subtrack-releases/releases',
      ]) {
        expect(
          releasePageUrl(Uri.parse('$base/download/v1.2.0/SubTrack.dmg')),
          Uri.parse('$base/tag/v1.2.0'),
        );
      }
      expect(releasePageUrl(Uri.parse('https://example.com/a.dmg')), isNull);
    });

    testWidgets(
      'iOS never offers mirror links; checksum failure offers a retry',
      (tester) async {
        final release = AppUpdateRelease(
          version: '0.3.0',
          buildNumber: 3,
          releaseNotes: '',
          source: UpdateSource.cnb,
          filename: 'SubTrack.dmg',
          sha256: 'a' * 64,
          downloadUrls: {
            UpdateSource.cnb: Uri.parse(
              'https://cnb.cool/a1meon/subtrack-releases/-/releases/download/v0.3.0/SubTrack.dmg',
            ),
          },
        );
        final updater = InMemoryMultiSourceUpdater(
          clock: FixedClock(testNow),
          stepLatency: Duration.zero,
        );
        addTearDown(updater.dispose);

        Future<void> pump(AppUpdateState state, {required bool macOS}) =>
            pumpWidgetInApp(
              tester,
              overrides: [
                multiSourceUpdaterProvider.overrideWithValue(updater),
                appUpdateStateProvider.overrideWith(
                  (ref) => Stream.value(state),
                ),
              ],
              child: Scaffold(
                body: AppUpdateDialog(key: UniqueKey(), isMacOSOverride: macOS),
              ),
            );

        await pump(
          AppUpdateState.available(
            release: release,
            currentVersion: '0.1.0',
            checkedAt: testNow,
          ),
          macOS: false,
        );
        expect(
          find.byKey(const ValueKey('update_open_external_btn')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('update_download_btn')), findsNothing);
        expect(
          find.byKey(const ValueKey('update_no_link_hint')),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox());
        await pump(
          AppUpdateState.error(
            kind: AppUpdateErrorKind.hashMismatch,
            message: '安装包 SHA-256 校验失败，已自动删除异常文件',
            release: release,
          ),
          macOS: true,
        );
        expect(find.textContaining('SHA-256 校验失败'), findsOneWidget);
        expect(find.byKey(const ValueKey('update_retry_btn')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('update_open_installer_btn')),
          findsNothing,
        );
      },
    );
  });
}
