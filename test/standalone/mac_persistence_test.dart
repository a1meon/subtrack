import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/app.dart';
import 'package:subtrack/app/appearance.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/env.dart';
import 'package:subtrack/app/router.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/local/mac_storage.dart';
import 'package:subtrack/data/remote/local_only_sync_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reminder_service.dart';
import 'package:subtrack/domain/entities/appearance_settings.dart';
import 'package:subtrack/features/settings/sync_preview.dart';
import 'package:subtrack/features/subscriptions/view/subscription_editor.dart';
import 'package:subtrack/standalone/mac_email_auth.dart';

Future<Directory> makeRoot() async {
  final root = await Directory.systemTemp.createTemp('subtrack-mac-');
  addTearDown(() => root.delete(recursive: true));
  await Directory('${root.path}/Library/Containers/$macBundleId/Data')
      .create(recursive: true);
  return root;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('fixed Mac path, no other container or redirected database', () async {
    final home = await makeRoot();
    final file = await macStoragePath(home.path);
    expect(
      file,
      endsWith(
        '/Library/Containers/$macBundleId/Data/Library/Application Support/SubTrack/subscriptions_mac.sqlite',
      ),
    );
    expect(
      await macStoragePath('${home.path}/Library/Containers/$macBundleId/Data'),
      file,
    );
    await expectLater(
      macStoragePath('${home.path}/Library/Containers/another/Data'),
      throwsStateError,
    );
    await expectLater(macStoragePath(''), throwsStateError);
    await Link(file).create('${home.path}/invalid');
    await expectLater(macStoragePath(home.path), throwsStateError);
    expect(await File('${home.path}/invalid').exists(), isFalse);
  });

  if (!AppEnv.standaloneMac) return;

  for (final width in [760.0, 1180.0]) {
    testWidgets('Mac $width add, save, check local status and restore', (
      t,
    ) async {
      t.view.physicalSize = Size(width, 760);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final root = (await t.runAsync(makeRoot))!;
      final path = (await t.runAsync(() => macStoragePath(root.path)))!;
      final db = AppDatabase(NativeDatabase(File(path)));
      const channel = MethodChannel('app.subtrack/deep_link');
      final urls = <String>[];
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method != 'openExternalUrl') return null;
        urls.add(call.arguments as String);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final authRequests = <String>[];
      final container = ProviderContainer(
        overrides: [
          emailLinksProvider.overrideWithValue(const Stream.empty()),
          macEmailApiProvider.overrideWithValue(
            MacEmailApi(
              origin: 'https://fixture.invalid',
              post: (url, body) async {
                authRequests.add(url.path);
                return {
                  'user': <String, dynamic>{
                    'id': 'fixture',
                    'email': 'local@example.invalid',
                    'aud': 'authenticated',
                    'created_at': '2020-01-01T00:00:00Z',
                  },
                  'access_token': 'fixture',
                  'refresh_token': 'fixture',
                  'expires_in': 1800,
                  'token_type': 'bearer',
                };
              },
            ),
          ),
          appDatabaseProvider.overrideWithValue(db),
          reminderServiceProvider.overrideWithValue(InMemoryReminderService()),
          reminderOpenRequestsProvider.overrideWith(
            (ref) => const Stream.empty(),
          ),
          appearanceTimeChangesProvider.overrideWith(
            (ref) => const Stream.empty(),
          ),
        ],
      );
      final router = createAppRouter();
      await t.runAsync(() async {
        await container.read(appearanceProvider.notifier).load();
        final all = await container
            .read(platformRepositoryProvider)
            .watchAll()
            .first;
        expect(all.length, 36);
        // Platform web login is available; direct links and keys are not.
        expect({
          for (final p in all)
            if (p.supportsWebReader) p.id,
        }, containsAll(['chatgpt', 'claude']));
        expect(all.any((p) => p.readChannel != null), isFalse);
        expect(
          container.read(syncServiceProvider),
          isA<LocalOnlySyncService>(),
        );
        expect(container.read(syncPreviewProvider), isNull);
        expect(container.read(useFakeDataProvider), isFalse);
        expect(
          AppEnv.hasSupabase || AppEnv.hasAnyUpdateSource || AppEnv.localTrial,
          isFalse,
        );
      });
      Future<void> settle() async {
        for (var k = 0; k < 28; k++) {
          await t.pump(const Duration(milliseconds: 50));
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 3)),
          );
        }
        expect(t.takeException(), isNull);
      }

      Future<void> tap(Finder f) async {
        expect(f.hitTestable(), findsWidgets);
        await t.tap(f.hitTestable().first);
        await settle();
      }

      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: SubTrackApp(router: router, platform: TargetPlatform.macOS),
        ),
      );
      await settle();
      Finder key(String id) => find.byKey(ValueKey(id));
      Finder nav(String name) =>
          width < 1024 ? find.byTooltip(name) : find.text(name);
      expect(find.text('平台登录'), findsNothing);
      expect(urls, isEmpty);
      expect(authRequests, isEmpty);
      await tap(find.text('添加订阅'));
      expect(find.text('Claude'), findsWidgets);
      await tap(find.byKey(const ValueKey('editor_cancel_button')));
      await tap(find.text('添加订阅'));
      await tap(find.text('Claude'));
      expect(find.text('登录并自动读取'), findsOneWidget);
      await tap(find.text('手动填写'));
      final amount = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == '必填',
      );
      const paste = MethodChannel('app.subtrack.local/billing');
      messenger.setMockMethodCallHandler(
        paste,
        (call) async => 'Claude Pro USD 28.50/month Renewing January 11, 2032',
      );
      addTearDown(() => messenger.setMockMethodCallHandler(paste, null));
      await tap(key('paste_bill'));
      await settle();
      await tap(key('open_billing'));
      expect(urls.last, 'https://claude.ai/settings/billing');
      expect(t.widget<TextField>(amount).controller!.text, '28.5');
      expect(authRequests, isEmpty);
      await tap(find.text('保存'));
      expect(find.byType(SubscriptionEditor), findsNothing);
      expect(find.textContaining('Claude'), findsWidgets);
      if (macLoginEnabled) {
        await tap(nav('登录 SubTrack'));
        expect(authRequests, isEmpty);
        await t.enterText(key('mac_email_address'), 'local@example.invalid');
        await tap(key('mac_email_submit'));
        await t.enterText(key('mac_email_proof'), '123456');
        await tap(key('mac_email_submit'));
        expect(find.text('已登录'), findsOneWidget);
        expect(container.read(syncEngineProvider), isNull);
        expect(
          container.read(syncServiceProvider),
          isA<LocalOnlySyncService>(),
        );
        await tap(key('mac_email_logout'));
        expect(authRequests, ['/auth/v1/otp', '/auth/v1/verify']);
        router.pop();
        await settle();
        expect(find.textContaining('Claude'), findsWidgets);
      }
      await tap(width < 1024 ? find.byTooltip('设置') : find.text('设置'));
      expect(find.text('这台 Mac'), findsOneWidget);
      expect(find.text('到期提醒'), findsOneWidget);
      await tap(find.text('云同步'));
      expect(find.text('仅本地模式'), findsOneWidget);
      expect(find.text('开始模拟同步'), findsNothing);
      expect(find.byKey(const ValueKey('sync_email_field')), findsNothing);
      // The UI binding controls the animation clock, while SQLite flushes
      // on the real event loop. Drive both, with a bounded wait.
      Future<void> flush(Future<void> operation) async {
        var finished = false;
        final done = operation.whenComplete(() => finished = true);
        for (var i = 0; i < 80 && !finished; i++) {
          await t.pump(const Duration(milliseconds: 10));
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 4)),
          );
        }
        expect(finished, isTrue);
        await done;
      }

      await flush(
        container
            .read(appearanceProvider.notifier)
            .setMode(AppAppearanceMode.dark),
      );
      await settle();
      await t.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
      await flush(db.close());
      await t.runAsync(() async {
        final reopened = AppDatabase(NativeDatabase(File(path)));
        final next = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(reopened),
            appearanceTimeChangesProvider.overrideWith(
              (ref) => const Stream.empty(),
            ),
          ],
        );
        try {
          await next.read(appearanceProvider.notifier).load();
          expect(next.read(appearanceProvider), ThemeMode.dark);
          final saved =
              (await next
                      .read(subscriptionRepositoryProvider)
                      .watchHome()
                      .first)
                  .single;
          expect(saved.subscription.priceMinor, 2850);
          final cloudOwned = await reopened
              .customSelect(
                'SELECT count(*) n FROM subscriptions WHERE user_id IS NOT NULL OR server_updated_at IS NOT NULL',
              )
              .getSingle();
          expect(cloudOwned.read<int>('n'), 0);
          expect(next.read(macAccountProvider), isNull);
          expect(saved.platform.name, 'Claude');
          expect(
            (await reopened.customSelect('PRAGMA integrity_check').getSingle())
                .data
                .values
                .single,
            'ok',
          );
        } finally {
          next.dispose();
          await reopened.close();
        }
      });
    });
  }
}
