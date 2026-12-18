import 'dart:convert';
import 'dart:io' show HttpOverrides, HttpServer, HttpStatus, InternetAddress;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/env.dart';
import 'package:subtrack/data/local/platform_catalog_loader.dart';
import 'package:subtrack/data/remote/auth_callback_link.dart';
import 'package:subtrack/data/remote/dto/custom_platform_dto.dart';
import 'package:subtrack/data/repositories/app_update_models.dart';
import 'package:subtrack/data/repositories/app_update_state.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_device_settings_store.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_sync_service.dart';
import 'package:subtrack/data/updater/multi_source_release_client.dart';
import 'package:subtrack/data/updater/multi_source_rule_bundle_fetcher.dart';
import 'package:subtrack/data/updater/multi_source_updater_service.dart';
import 'package:subtrack/data/updater/safe_http_downloader.dart';
import 'package:subtrack/data/updater/updater_platform_bridge.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/features/settings/view/settings_page.dart';
import 'package:subtrack/features/settings/view/sync_account_page.dart';
import 'package:subtrack/features/subscriptions/view/platform_picker.dart';
import 'package:subtrack/features/subscriptions/view/subscription_editor.dart';
import 'package:subtrack/features/subscriptions/view/subscription_form.dart';
import 'package:subtrack/reader/rule_store.dart';
import 'package:subtrack/reader/rule_verifier.dart';
import 'package:subtrack/shared/widgets/grouped_section.dart';
import 'package:subtrack/shared/widgets/platform_icons.dart';

import '../data/local/local_test_env.dart';
import '../helpers/pump_app.dart';

const _loopbackPolicy = UriSecurityPolicy(
  requireHttps: false,
  blockPrivateAddresses: false,
  resolveDns: false,
);

class _StubUpdaterBridge implements UpdaterPlatformBridge {
  @override
  UpdaterTargetPlatform get platform => UpdaterTargetPlatform.macOS;

  @override
  Future<String?> getUpdateCacheDir() async => null;

  @override
  Future<bool> openInstaller(String filePath) async => true;

  @override
  Future<bool> quitForInstall() async => true;

  @override
  Future<bool> openExternalUpdatePage(Uri url) async => true;
}

class _EmptyBundleLoader implements RuleBundleLoader {
  @override
  Future<String?> loadRuleJson(String platformId) async => null;
}

void main() {
  group('V2.2 — 1. Platform icons (36 built-ins + 64 selectable + DTO)', () {
    test('all 36 built-in platforms in assets/platforms.json resolve to dedicated brand vector specs', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = await const PlatformCatalogLoader().load(rootBundle);
      expect(catalog.length, 36);
      for (final entry in catalog) {
        final platform = entry.toPlatform();
        final spec = PlatformIconRegistry.resolveForPlatform(platform);
        expect(
          spec,
          isNotNull,
          reason: 'Missing brand icon spec for ${entry.platformId}',
        );
        expect(
          spec!.brandGlyph,
          isNotNull,
          reason: 'Built-in ${entry.platformId} should have a vector glyph',
        );
      }
      expect(kSelectablePlatformIcons.length, greaterThanOrEqualTo(60));
      expect(kPlatformIconSwatches.length, greaterThanOrEqualTo(8));
    });

    test('all encoded custom icon + swatch combinations satisfy Postgres custom_platforms CHECK constraints', () async {
      for (final icon in kSelectablePlatformIcons) {
        for (final swatch in kPlatformIconSwatches) {
          final encoded = encodePlatformIcon(icon.id, swatchId: swatch.id);
          expect(
            encoded.length,
            lessThanOrEqualTo(32),
            reason: '$encoded exceeds custom_platforms_icon_emoji_chk (32)',
          );
          final decoded = decodePlatformIcon(encoded);
          expect(decoded, isNotNull);
          expect(decoded!.iconId, icon.id);
          expect(decoded.swatchId, swatch.id);
          expect(PlatformIconRegistry.resolveEncoded(encoded), isNotNull);
        }
      }

      // Persist into Drift & convert via CustomPlatformDto.
      final env = LocalTestEnv();
      addTearDown(env.dispose);
      final chosenIcon = encodePlatformIcon('net_rocket', swatchId: 'sky');
      final created = await env.platforms.addCustom(
        name: '自建节点',
        category: PlatformCategory.vpn,
        iconEmoji: chosenIcon,
      );
      expect(created.iconEmoji, chosenIcon);

      final updatedIcon = encodePlatformIcon('ai_brain', swatchId: 'violet');
      final updated = await env.platforms.updateCustom(
        id: created.id,
        iconEmoji: updatedIcon,
      );
      expect(updated.iconEmoji, updatedIcon);

      final row = await (env.db.select(
        env.db.customPlatforms,
      )..where((t) => t.id.equals(created.id))).getSingle();
      final dto = CustomPlatformDto.fromRow(row, userId: 'user-1');
      final json = dto.toRemoteJson();
      final monogram = json['monogram'] as String?;
      final iconEmoji = json['icon_emoji'] as String?;
      expect(monogram, isNotNull);
      expect(monogram!.length, inInclusiveRange(1, 8));
      expect(iconEmoji, updatedIcon);
      expect(iconEmoji!.length, lessThanOrEqualTo(32));
    });
  });

  group('V2.2 — 2. Phone bottom navigation bar & top sync capsule', () {
    testWidgets(
      'iPhone (< 600px) renders bottom bar (订阅 · centered + · 设置) and aligned top 登录同步 button',
      (tester) async {
        await pumpApp(tester, size: const Size(393, 844));

        // Bottom navigation bar exists with all 3 controls.
        final bar = find.byKey(const ValueKey('compact_bottom_nav'));
        final subTab = find.byKey(const ValueKey('bottom_tab_subscriptions'));
        final addBtn = find.byKey(const ValueKey('bottom_nav_add_button'));
        final settingsTab = find.byKey(const ValueKey('bottom_tab_settings'));
        expect(bar, findsOneWidget);
        expect(subTab, findsOneWidget);
        expect(addBtn, findsOneWidget);
        expect(settingsTab, findsOneWidget);

        // Center `+` button is strictly horizontally centered at 50% of screen width.
        final barRect = tester.getRect(bar);
        final addRect = tester.getRect(addBtn);
        expect(
          addRect.center.dx,
          closeTo(barRect.center.dx, 1.0),
          reason: 'Center + button must be horizontally centered at 50%',
        );

        // Top header has `订阅` left and clickable `登录同步` pill aligned vertically.
        final syncPill = find.byKey(const ValueKey('home_sync_capsule'));
        expect(syncPill, findsOneWidget);
        expect(find.text('登录同步'), findsOneWidget);
        final titleRect = tester.getRect(find.text('订阅').first);
        final pillRect = tester.getRect(syncPill);
        expect(pillRect.left, greaterThan(titleRect.right));
        expect(
          (pillRect.center.dy - titleRect.center.dy).abs(),
          lessThanOrEqualTo(4.0),
        );

        // Tapping `设置` bottom tab switches to Settings inline without pushing a back arrow.
        await tester.tap(settingsTab);
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(find.text('偏好'), findsOneWidget);
        expect(find.byTooltip('Back'), findsNothing);

        // Switch back to `订阅` and tap `登录同步` -> opens SyncAccountPage.
        await tester.tap(subTab);
        await tester.pumpAndSettle();
        await tester.tap(syncPill);
        await tester.pumpAndSettle();
        expect(find.byType(SyncAccountPage), findsOneWidget);
      },
    );
  });

  group('V2.2 — 3. Built-in Ed25519 keys & graceful 404 up-to-date check', () {
    test('AppEnv public keys default to valid 32-byte Ed25519 keys', () {
      expect(AppEnv.appUpdatePublicKey, isNotEmpty);
      expect(AppEnv.rulePublicKey, isNotEmpty);
      expect(AppEnv.hasAppUpdatePublicKey, isTrue);
      expect(AppEnv.hasRulePublicKey, isTrue);
      expect(
        RuleVerifier(publicKeyBase64: AppEnv.appUpdatePublicKey)
            .hasValidPublicKey,
        isTrue,
      );
      expect(
        RuleVerifier(publicKeyBase64: AppEnv.rulePublicKey).hasValidPublicKey,
        isTrue,
      );
    });

    test('when all 3 release mirrors return HTTP 404 (no published release yet), updater & RuleStore report up-to-date cleanly', () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) {
          req.response.statusCode = HttpStatus.notFound;
          req.response.write(jsonEncode({'message': 'Not Found'}));
          req.response.close();
        });

        final base = 'http://127.0.0.1:${server.port}';
        final client = MultiSourceReleaseClient(
          downloader: SafeHttpDownloader(securityPolicy: _loopbackPolicy),
          endpoints: MultiSourceEndpoints(
            cnbBaseUrl: '$base/cnb/',
            giteeDownloadBaseUrl: '$base/gitee/',
            giteeApiLatestUrl: '$base/gitee/api/latest',
            githubBaseUrl: '$base/github/',
          ),
        );

        final ruleStore = RuleStore(
          verifier: RuleVerifier(publicKeyBase64: AppEnv.rulePublicKey),
          bundleLoader: _EmptyBundleLoader(),
          bundleFetcher: MultiSourceRuleBundleFetcher(client),
          clock: FixedClock(testNow),
        );
        addTearDown(ruleStore.dispose);

        final settingsStore = InMemoryDeviceSettingsStore();
        addTearDown(settingsStore.dispose);

        final updater = MultiSourceUpdaterService(
          releaseClient: client,
          manifestVerifier: RuleVerifier(
            publicKeyBase64: AppEnv.appUpdatePublicKey,
          ),
          settingsStore: settingsStore,
          clock: FixedClock(testNow),
          checkRules: ruleStore.checkForUpdates,
          platformBridge: _StubUpdaterBridge(),
          currentVersion: '0.1.0',
          currentBuildNumber: 1,
        );
        addTearDown(updater.dispose);

        final appRes = await updater.checkAppUpdate(force: true);
        expect(appRes, isA<AppUpdateUpToDate>());
        expect(updater.currentState, isA<AppUpdateStateUpToDate>());

        final ruleRes = await updater.checkRuleUpdates(force: true);
        expect(ruleRes.notModified, isTrue);
        expect(ruleRes.skippedReason, isNull);
        expect(ruleRes.indexRejected, isFalse);
      }, _PassthroughHttpOverrides());
    });
  });

  group('V2.2 — 4. Auth callback link parsing & paste login', () {
    test('parses subtrack://, localhost:3000/#access_token, token_hash, and code links', () {
      final implicit = parseAuthCallbackLink(
        'http://localhost:3000/#access_token=AT_123&refresh_token=RT_456&expires_in=3600&token_type=bearer',
      );
      expect(implicit, isNotNull);
      expect(implicit!.hasFullImplicitSession, isTrue);
      expect(implicit.accessToken, 'AT_123');
      expect(implicit.refreshToken, 'RT_456');

      final customScheme = parseAuthCallbackLink(
        'subtrack://auth-callback#access_token=AT_9&refresh_token=RT_9',
      );
      expect(customScheme, isNotNull);
      expect(customScheme!.hasSessionTokens, isTrue);

      final tokenHash = parseAuthCallbackLink(
        'https://demo.supabase.co/auth/v1/verify?token_hash=HASH_XYZ&type=magiclink',
      );
      expect(tokenHash, isNotNull);
      expect(tokenHash!.tokenHash, 'HASH_XYZ');
      expect(tokenHash.type, 'magiclink');

      final pkce = parseAuthCallbackLink(
        'subtrack://auth-callback?code=PKCE_CODE_777',
      );
      expect(pkce, isNotNull);
      expect(pkce!.code, 'PKCE_CODE_777');
    });

    testWidgets(
      'pasting a localhost:3000 confirmation URL in SyncAccountPage signs in cleanly',
      (tester) async {
        final syncService = InMemorySyncService(
          clock: FixedClock(testNow),
          latency: Duration.zero,
        );
        addTearDown(syncService.dispose);

        await pumpApp(
          tester,
          location: '/settings/sync',
          overrides: [syncServiceProvider.overrideWithValue(syncService)],
        );

        await tester.enterText(
          find.byKey(const ValueKey('sync_email_field')),
          'user@example.com',
        );
        await tester.tap(find.byKey(const ValueKey('sync_send_otp_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('sync_otp_field')),
          'http://localhost:3000/#access_token=tok_a&refresh_token=tok_r&expires_in=3600&token_type=bearer',
        );
        await tester.tap(find.byKey(const ValueKey('sync_verify_otp_button')));
        await tester.pumpAndSettle();

        expect(find.text('user@example.com'), findsOneWidget);
        expect(find.text('已同步'), findsWidgets);
      },
    );
  });

  group('V2.2 — 5. Global margins (>= 20px mobile) & desktop modal bounds', () {
    testWidgets(
      'narrow 393pt screens enforce >= 20px horizontal margin on Settings, SavedLogins, Sync, and Add flow',
      (tester) async {
        await pumpApp(
          tester,
          size: const Size(393, 844),
          location: '/settings',
        );
        final settingsRect = tester.getRect(find.byType(GroupedSection).first);
        expect(settingsRect.left, greaterThanOrEqualTo(20.0));
        expect(393.0 - settingsRect.right, greaterThanOrEqualTo(20.0));

        await pumpApp(
          tester,
          size: const Size(393, 844),
          location: '/settings/logins',
          seed: false,
        );
        expect(find.text('暂无保存记录'), findsOneWidget);
        final emptyRect = tester.getRect(find.text('暂无保存记录'));
        expect(emptyRect.left, greaterThanOrEqualTo(20.0));

        await pumpApp(
          tester,
          size: const Size(393, 844),
          location: '/settings/sync',
        );
        final emailFieldRect = tester.getRect(
          find.byKey(const ValueKey('sync_email_field')),
        );
        expect(emailFieldRect.left, greaterThanOrEqualTo(20.0));
        expect(393.0 - emailFieldRect.right, greaterThanOrEqualTo(20.0));
      },
    );

    testWidgets(
      'wide 1440pt macOS enforces <= 540px settings width and centered <= 520px add-subscription modal with grouped picker & 3-row form',
      (tester) async {
        await pumpApp(
          tester,
          size: const Size(1440, 900),
          platform: TargetPlatform.macOS,
          location: '/settings',
        );
        final settingsRect = tester.getRect(find.byType(GroupedSection).first);
        expect(settingsRect.width, lessThanOrEqualTo(540.0));
        expect(settingsRect.center.dx, closeTo(720.0, 2.0));

        await pumpApp(
          tester,
          size: const Size(1440, 900),
          platform: TargetPlatform.macOS,
        );
        await tester.tap(find.text('添加'));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(PlatformPicker), findsOneWidget);
        final editorRect = tester.getRect(find.byType(SubscriptionEditor));
        expect(editorRect.width, lessThanOrEqualTo(520.0));
        expect(editorRect.height, lessThanOrEqualTo(640.0));
        expect(editorRect.center.dx, closeTo(720.0, 2.0));

        // Grouped section header appears in `全部` picker view (in addition to category tab).
        expect(
          find.descendant(
            of: find.byType(PlatformPicker),
            matching: find.text('AI 工具'),
          ),
          findsAtLeastNWidgets(2),
        );

        // Open form for ChatGPT -> minimalist 3 rows, `更多选项` collapsed by default.
        await tester.tap(find.text('ChatGPT').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('手动填写'));
        await tester.pumpAndSettle();

        expect(find.byType(SubscriptionForm), findsOneWidget);
        expect(find.text('金额'), findsOneWidget);
        expect(find.text('周期'), findsOneWidget);
        expect(find.text('下次扣费日'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('form_more_options_toggle')),
          findsOneWidget,
        );
      },
    );
  });
}

class _PassthroughHttpOverrides extends HttpOverrides {}
