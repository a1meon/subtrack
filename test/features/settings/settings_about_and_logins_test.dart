import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reader_service.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/features/settings/rule_status_format.dart';
import 'package:subtrack/features/settings/view/saved_logins_page.dart';
import 'package:subtrack/reader/rule_store.dart';

import '../../helpers/pump_app.dart';

class _TrackingReaderService extends InMemoryReaderService {
  _TrackingReaderService(
    super.store, {
    this.failAccountIds = const {},
    this.onLogout,
  });

  final Set<String> failAccountIds;
  final void Function(String accountId)? onLogout;

  @override
  Future<void> logout(String accountId) async {
    onLogout?.call(accountId);
    if (failAccountIds.contains(accountId)) {
      throw StateError('clear failed');
    }
    await super.logout(accountId);
  }
}

void main() {
  group('rule_status_format', () {
    test('formatRuleVersions handles null, empty, known and unknown ids', () {
      expect(formatRuleVersions(null), '加载中…');
      expect(formatRuleVersions(RuleStoreStatus()), '暂无规则');
      expect(
        formatRuleVersions(
          RuleStoreStatus(
            versions: const {
              'chatgpt': 1,
              'claude': 2,
              'runninghub': 3,
              'other': 4,
            },
          ),
        ),
        'ChatGPT v1 · Claude v2 · other v4 · RunningHub v3',
      );
      expect(
        formatRuleVersions(
          RuleStoreStatus(versions: const {'other': 4}),
          platforms: const [
            Platform(
              id: 'other',
              name: 'Other AI',
              monogram: 'O',
              colorLight: '#000000',
              colorDark: '#ffffff',
              category: PlatformCategory.aiTools,
            ),
          ],
        ),
        'Other AI v4',
      );
    });

    test('formatRuleLastChecked formats UTC timestamps in local time', () {
      final now = DateTime(2026, 12, 17, 10, 30);
      expect(formatRuleLastChecked(null, now), '尚未检查');
      expect(
        formatRuleLastChecked(DateTime(2026, 12, 17, 10, 29, 30).toUtc(), now),
        '刚刚',
      );
      expect(
        formatRuleLastChecked(DateTime(2026, 12, 17, 10, 15).toUtc(), now),
        '15 分钟前',
      );
      expect(
        formatRuleLastChecked(DateTime(2026, 12, 17, 8, 5).toUtc(), now),
        '今天 08:05',
      );
      expect(
        formatRuleLastChecked(DateTime(2026, 12, 16, 18, 30).toUtc(), now),
        '昨天 18:30',
      );
    });

    test('describeRuleRefreshReport covers all report outcomes', () {
      expect(
        describeRuleRefreshReport(
          const RuleRefreshReport(skippedReason: 'fake_data'),
        ),
        '当前为演示模式，使用内置读取规则',
      );
      expect(
        describeRuleRefreshReport(
          const RuleRefreshReport(skippedReason: 'no_remote_fetcher'),
        ),
        '当前未配置在线规则源，使用内置规则',
      );
      expect(
        describeRuleRefreshReport(
          const RuleRefreshReport(skippedReason: 'missing_public_key'),
        ),
        '当前未配置在线规则源，使用内置规则',
      );
      expect(
        describeRuleRefreshReport(
          const RuleRefreshReport(skippedReason: 'network_error'),
        ),
        '检查规则更新失败，请检查网络后重试',
      );
      expect(
        describeRuleRefreshReport(const RuleRefreshReport(indexRejected: true)),
        '规则签名校验失败，已保留当前规则',
      );
      expect(
        describeRuleRefreshReport(
          const RuleRefreshReport(updatedPlatforms: ['chatgpt', 'claude']),
        ),
        '已更新 2 个平台的读取规则',
      );
      expect(
        describeRuleRefreshReport(
          const RuleRefreshReport(
            updatedPlatforms: ['chatgpt'],
            rejectedPlatforms: ['claude'],
          ),
        ),
        '已更新 1 个平台规则，另有 1 个校验失败',
      );
      expect(
        describeRuleRefreshReport(
          const RuleRefreshReport(rejectedPlatforms: ['claude']),
        ),
        '部分规则校验失败，请稍后重试',
      );
      expect(
        describeRuleRefreshReport(const RuleRefreshReport(notModified: true)),
        '读取规则已是最新',
      );
    });
  });

  group('SettingsPage — About & RuleStore wiring', () {
    testWidgets(
      'displays rule versions, last checked time, no default currency, and fake-data safe check without touching ruleStoreProvider',
      (tester) async {
        await pumpApp(
          tester,
          location: '/settings',
          overrides: [
            // Guard: reading ruleStoreProvider in fake-data mode must fail test.
            ruleStoreProvider.overrideWith(
              (_) => throw StateError('must not open Drift in fake-data mode'),
            ),
          ],
        );

        expect(find.text('默认货币'), findsNothing);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('settings_check_rule_updates_row')),
          200,
        );
        await tester.pumpAndSettle();

        expect(find.text('版本'), findsOneWidget);
        expect(find.text('0.1.0'), findsOneWidget);
        expect(find.text('自动读取规则'), findsOneWidget);
        expect(find.text('支持 3 个平台'), findsOneWidget);
        expect(find.text('检查更新'), findsOneWidget);
        expect(find.text('读取规则版本'), findsNothing);
        expect(find.text('上次检查规则'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey('settings_check_rule_updates_row')),
        );
        await tester.pumpAndSettle();
        expect(find.text('当前为演示模式，使用内置读取规则'), findsOneWidget);
      },
    );

    testWidgets(
      'shows loading + prevents re-entrancy and reflects updated/up-to-date/error outcomes',
      (tester) async {
        final statusController = StreamController<RuleStoreStatus>.broadcast();
        addTearDown(statusController.close);

        var calls = 0;
        Completer<RuleRefreshReport>? pending;
        Future<RuleRefreshReport> nextAction() {
          calls++;
          final completer = pending;
          if (completer != null) return completer.future;
          return Future.value(const RuleRefreshReport(notModified: true));
        }

        await pumpApp(
          tester,
          location: '/settings',
          overrides: [
            ruleStoreStatusProvider.overrideWith((_) async* {
              yield RuleStoreStatus(
                versions: const {'chatgpt': 1, 'claude': 1, 'runninghub': 1},
                lastCheckedAt: DateTime(2026, 12, 17, 8, 15).toUtc(),
              );
              yield* statusController.stream;
            }),
            checkRuleUpdatesProvider.overrideWithValue(nextAction),
          ],
        );

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('settings_check_rule_updates_row')),
          200,
        );
        await tester.pumpAndSettle();
        expect(find.text('支持 3 个平台'), findsOneWidget);

        // Start in-flight check and verify re-entrancy guard.
        pending = Completer<RuleRefreshReport>();
        await tester.tap(
          find.byKey(const ValueKey('settings_check_rule_updates_row')),
        );
        await tester.pump();
        expect(find.text('检查中…'), findsOneWidget);
        expect(calls, 1);

        // Duplicate tap while loading is ignored.
        await tester.tap(
          find.byKey(const ValueKey('settings_check_rule_updates_row')),
        );
        await tester.pump();
        expect(calls, 1);

        // Complete with updated rule and new status stream emission.
        statusController.add(
          RuleStoreStatus(
            versions: const {
              'chatgpt': 2,
              'claude': 1,
              'runninghub': 1,
              'cursor': 1,
            },
            lastCheckedAt: testNow.toUtc(),
          ),
        );
        pending.complete(
          const RuleRefreshReport(updatedPlatforms: ['chatgpt']),
        );
        pending = null;
        await tester.pumpAndSettle();

        expect(find.text('已更新 1 个平台的读取规则'), findsOneWidget);
        expect(find.text('支持 4 个平台'), findsOneWidget);

        // Wait for the toast SnackBar to auto-dismiss before tapping again.
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Up-to-date outcome.
        await tester.tap(
          find.byKey(const ValueKey('settings_check_rule_updates_row')),
        );
        await tester.pumpAndSettle();
        expect(find.text('读取规则已是最新'), findsOneWidget);
      },
    );

    testWidgets('shows fallback toast when manual rule check throws', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: '/settings',
        overrides: [
          checkRuleUpdatesProvider.overrideWithValue(
            () async => throw StateError('boom'),
          ),
        ],
      );

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('settings_check_rule_updates_row')),
        200,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('settings_check_rule_updates_row')),
      );
      await tester.pumpAndSettle();
      expect(find.text('检查规则更新失败，请稍后重试'), findsOneWidget);
    });
  });

  group('SavedLoginsPage — local saved logins management', () {
    testWidgets(
      'navigates from Settings, lists readable accounts only, supports single clear & clear all',
      (tester) async {
        final loggedOutIds = <String>[];
        final c = await pumpApp(
          tester,
          location: '/settings',
          readerBuilder: (store) =>
              _TrackingReaderService(store, onLogout: loggedOutIds.add),
        );

        // Add a non-readable custom platform account; it must not appear.
        final store = c.read(inMemoryStoreProvider);
        store.platforms.add(
          const Platform(
            id: 'custom-manual',
            name: 'ManualOnly',
            monogram: 'M',
            colorLight: '#333333',
            colorDark: '#444444',
            category: PlatformCategory.other,
            supportsWebReader: false,
          ),
        );
        store.accounts.add(
          Account(
            id: 'acc-manual',
            platformId: 'custom-manual',
            label: '仅手动账号',
            sessionKey: 'sess-manual',
            localUpdatedAt: testNow,
          ),
        );
        // Mark 3 readable accounts as having active/expired web sessions;
        // acc-runninghub stays ReadStatus.never and must be filtered out.
        for (final id in [
          'acc-claude',
          'acc-chatgpt-work',
          'acc-chatgpt-personal',
        ]) {
          final idx = store.accounts.indexWhere((a) => a.id == id);
          store.accounts[idx] = store.accounts[idx].copyWith(
            readStatus: id == 'acc-chatgpt-personal'
                ? ReadStatus.needsLogin
                : ReadStatus.ok,
            lastReadAt: testNow,
          );
        }
        store.notify();
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(find.text('已保存的登录'), 200);
        expect(find.text('3 项'), findsOneWidget);
        await tester.tap(find.text('已保存的登录'));
        await tester.pumpAndSettle();

        expect(find.byType(SavedLoginsPage), findsOneWidget);
        expect(find.text('登录信息仅存本机 · 网页会话、钥匙串密码与直连凭据不会上传云端'), findsOneWidget);
        expect(find.text('ChatGPT · 工作号'), findsOneWidget);
        expect(find.text('ChatGPT · 个人号'), findsOneWidget);
        expect(find.text('Claude · 个人'), findsOneWidget);
        expect(find.text('上次读取 今天 10:00'), findsNWidgets(2));
        expect(find.textContaining('RunningHub'), findsNothing);
        expect(find.text('ManualOnly'), findsNothing);
        expect(find.text('仅手动账号'), findsNothing);

        // Single account clear: cancel keeps session.
        await tester.tap(find.byKey(const ValueKey('clear_login_acc-claude')));
        await tester.pumpAndSettle();
        expect(find.text('清除 Claude · 个人 的本机登录？'), findsOneWidget);
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        expect(loggedOutIds, isEmpty);

        // Single account clear: confirm calls logout and shows SnackBar.
        await tester.tap(find.byKey(const ValueKey('clear_login_acc-claude')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('清除登录'));
        await tester.pumpAndSettle();
        expect(loggedOutIds, ['acc-claude']);
        expect(
          store.accounts.firstWhere((a) => a.id == 'acc-claude').readStatus,
          ReadStatus.never,
        );
        expect(find.text('已清除本机登录'), findsOneWidget);

        // Dismiss toast before tapping bottom button.
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Clear all remaining connected web accounts (2 left: work + personal).
        loggedOutIds.clear();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('clear_all_local_logins_button')),
          200,
        );
        await tester.tap(
          find.byKey(const ValueKey('clear_all_local_logins_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('清除全部本机登录？'), findsOneWidget);
        await tester.tap(find.text('清除全部'));
        await tester.pumpAndSettle();
        expect(
          loggedOutIds,
          containsAll(['acc-chatgpt-work', 'acc-chatgpt-personal']),
        );
        expect(loggedOutIds, isNot(contains('acc-manual')));
        expect(loggedOutIds, isNot(contains('acc-runninghub')));
        expect(find.text('已清除全部本机登录'), findsOneWidget);
      },
    );

    testWidgets('shows error toast when clearing a login fails', (
      tester,
    ) async {
      final c = await pumpApp(
        tester,
        location: '/settings/logins',
        readerBuilder: (store) =>
            _TrackingReaderService(store, failAccountIds: const {'acc-claude'}),
      );
      final store = c.read(inMemoryStoreProvider);
      final claudeIdx = store.accounts.indexWhere((a) => a.id == 'acc-claude');
      store.accounts[claudeIdx] = store.accounts[claudeIdx].copyWith(
        readStatus: ReadStatus.ok,
        lastReadAt: testNow,
      );
      store.notify();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('clear_login_acc-claude')),
        200,
      );
      await tester.tap(find.byKey(const ValueKey('clear_login_acc-claude')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('清除登录'));
      await tester.pumpAndSettle();
      expect(find.text('清除失败，请重试'), findsOneWidget);
    });

    testWidgets('empty state when no connected logins exist', (tester) async {
      await pumpApp(tester, location: '/settings/logins', seed: false);

      expect(find.text('暂无已保存的登录'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('clear_all_local_logins_button')),
        findsNothing,
      );
    });

    for (final scale in [1.35, 2.0]) {
      testWidgets(
        'SavedLoginsPage and SettingsPage do not overflow at textScale ×$scale',
        (tester) async {
          await pumpApp(tester, location: '/settings', textScale: scale);
          expect(tester.takeException(), isNull);

          await pumpApp(tester, location: '/settings/logins', textScale: scale);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('dark theme renders SavedLoginsPage cleanly', (tester) async {
      final c = await pumpApp(
        tester,
        location: '/settings/logins',
        brightness: Brightness.dark,
      );
      final store = c.read(inMemoryStoreProvider);
      final workIdx = store.accounts.indexWhere(
        (a) => a.id == 'acc-chatgpt-work',
      );
      store.accounts[workIdx] = store.accounts[workIdx].copyWith(
        readStatus: ReadStatus.ok,
        lastReadAt: testNow,
      );
      store.notify();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('ChatGPT · 工作号'), findsOneWidget);
    });
  });
}
