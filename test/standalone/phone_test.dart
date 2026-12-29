import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/env.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/remote/local_only_sync_service.dart';
import 'package:subtrack/features/subscriptions/view/subscription_editor.dart';
import 'package:subtrack/main_local.dart' as local;
import 'package:subtrack/standalone/local_session.dart';
import 'package:subtrack/standalone/mac_email_auth.dart';

Finder key(String name) => find.byKey(ValueKey(name));
Future<void> tap(WidgetTester t, Finder f) async {
  expect(f.hitTestable(), findsOneWidget);
  await t.tap(f);
  // File open/commit callbacks run on the real event loop outside the
  // widget tester's virtual animation clock. Drain both while the UI is busy.
  for (var i = 0; i < 60; i++) {
    await t.pump(const Duration(milliseconds: 50));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    if (i > 3 && !t.binding.hasScheduledFrame) break;
  }
  await t.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 3),
  );
  expect(t.takeException(), isNull);
}

Future<void> closeSession(WidgetTester t, LocalSession s) async {
  var closed = false;
  final work = s.close().whenComplete(() => closed = true);
  for (var i = 0; i < 60 && !closed; i++) {
    await t.pump(const Duration(milliseconds: 5));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 3)),
    );
  }
  expect(closed, isTrue);
  await work;
}

void main() {
  // These tests must be run with the same isolated flags as the release IPA.
  if (!AppEnv.localTrial) {
    test(
      'trial controls stay opt-in on standard builds',
      () => expect(AppEnv.localTrial, isFalse),
    );
    return;
  }
  test('default factory blocked, remote endpoints empty', () {
    expect(AppEnv.hasAnyUpdateSource, isFalse);
    expect(AppEnv.supabaseUrl, isEmpty);
    expect(AppEnv.supabasePublishableKey, isEmpty);
    expect(AppEnv.useFakeData, isTrue);
    expect(AppDatabase.open, throwsStateError);
  });
  for (final size in const [
    Size(375, 667),
    Size(390, 844),
    Size(402, 874),
    Size(440, 956),
  ]) {
    testWidgets('$size save, account isolation and reopen', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      t.view.viewPadding = t.view.padding = size.height < 700
          ? const FakeViewPadding(top: 20)
          : const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(t.view.reset);
      final root = Directory.systemTemp.createTempSync('local-phone-');
      addTearDown(() => root.deleteSync(recursive: true));
      final catalog = (await t.runAsync(manualCatalog))!;
      expect(catalog.length, 36);
      expect(
        catalog.any((p) => p.supportsWebReader || p.readChannel != null),
        isFalse,
      );
      final session = (await t.runAsync(
        () => LocalSession.open(root, catalog),
      ))!;
      await t.pumpWidget(local.LocalPhone(session: session));
      await t.pumpAndSettle();
      expect(find.text('暂无订阅'), findsOneWidget);
      expect(
        find.text(macLoginEnabled ? '登录 SubTrack' : '模拟同步'),
        findsOneWidget,
      );
      expect(find.text('平台登录'), findsNothing);
      await tap(t, find.text('添加订阅'));
      expect(find.text('Claude').hitTestable(), findsOneWidget);
      await tap(t, key('editor_cancel_button'));
      await tap(t, find.text('添加订阅'));
      await tap(t, find.text('Claude'));
      final amount = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == '必填',
      );
      if (AppEnv.standalonePhone) {
        const channel = MethodChannel('app.subtrack.local/billing');
        final messenger = t.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          channel,
          (call) async =>
              'Claude Pro USD 25/month Next billing date 2032-05-16',
        );
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        await tap(t, key('paste_bill'));
        expect(t.widget<TextField>(amount).controller!.text, startsWith('25'));
      } else {
        await t.enterText(amount, '25');
      }
      await t.pumpAndSettle();
      await tap(t, key('editor_mobile_save_button'));
      expect(find.byType(SubscriptionEditor), findsNothing);
      expect(find.textContaining('Claude ·'), findsWidgets);
      await tap(t, key('home_sync_capsule'));
      if (AppEnv.standalonePhone) {
        expect(find.text('发送登录邮件'), findsOneWidget);
        expect(
          session.providers.read(syncServiceProvider),
          isA<LocalOnlySyncService>(),
        );
        expect(session.providers.read(syncEngineProvider), isNull);
        expect(find.text('模拟同步'), findsNothing);
        await tap(t, find.byTooltip('返回'));
      } else {
        expect(find.text('云同步 · 模拟'), findsOneWidget);
        expect(find.text('2 项更改待同步'), findsOneWidget);
        expect(key('sync_email_field'), findsNothing);
        await tap(t, key('simulate_offline'));
        await tap(t, key('simulate_connect'));
        expect(find.text('离线'), findsWidgets);
        expect(find.text('2 项'), findsOneWidget);
        await tap(t, key('simulate_offline'));
        expect(find.text('模拟同步完成'), findsOneWidget);
        expect(find.text('0 项'), findsOneWidget);
        await t.ensureVisible(key('sync_sign_out_button'));
        await t.pumpAndSettle();
        await tap(t, key('sync_sign_out_button'));
        await tap(
          t,
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('退出登录'),
          ),
        );
        await tap(t, find.byType(BackButton));
      }
      expect(find.textContaining('Claude ·'), findsWidgets);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await closeSession(t, session);
      final next = (await t.runAsync(() => LocalSession.open(root, catalog)))!;
      await t.pumpWidget(local.LocalPhone(session: next));
      await t.pumpAndSettle();
      expect(
        find.text(macLoginEnabled ? '登录 SubTrack' : '模拟同步'),
        findsOneWidget,
      );
      expect(find.text('平台登录'), findsNothing);
      expect(find.textContaining('Claude ·'), findsWidgets);
      expect(find.textContaining('25'), findsWidgets);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await closeSession(t, next);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'isolated entry rejects an unexpected storage path and forbids HTTP',
    (t) async {
      final saved = HttpOverrides.current;
      addTearDown(() => HttpOverrides.global = saved);
      const storage = MethodChannel('app.subtrack.localtest/storage');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(storage, (call) async => 'wrong-root');
      addTearDown(() => messenger.setMockMethodCallHandler(storage, null));
      await t.pumpWidget(const SizedBox.shrink());
      await local.main();
      await t.pumpAndSettle();
      expect(find.textContaining('无法打开本机数据'), findsOneWidget);
      expect(
        HttpClient.new,
        throwsA(
          isA<SocketException>().having(
            (e) => e.message,
            'reason',
            AppEnv.standalonePhone
                ? 'Network disabled in standalone build'
                : 'HTTP disabled in local trial',
          ),
        ),
      );
    },
  );
}
