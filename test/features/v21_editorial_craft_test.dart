import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/appearance_settings.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/read_status.dart';
import 'package:subtrack/features/accounts/view/account_card.dart';
import 'package:subtrack/features/home/view/subscription_row.dart';
import 'package:subtrack/features/subscriptions/view/platform_picker.dart';
import 'package:subtrack/shared/widgets/app_card.dart';
import 'package:subtrack/shared/widgets/grouped_section.dart';
import 'package:subtrack/shared/widgets/platform_avatar.dart';
import 'package:subtrack/shared/widgets/spring_segmented_control.dart';

import '../helpers/pump_app.dart';

void main() {
  group('V2.1 Editorial & Frameless Craft acceptance', () {
    test('1. AppearanceSettings defaults to AppAppearanceMode.system', () {
      const defaults = AppearanceSettings();
      expect(defaults.mode, AppAppearanceMode.system);
      expect(
        AppearanceSettings.fromJsonOrDefault(null).mode,
        AppAppearanceMode.system,
      );
      expect(
        AppearanceSettings.fromJsonOrDefault({'mode': 'unknown'}).mode,
        AppAppearanceMode.system,
      );
      // Persisted explicit dark choice is preserved for existing users.
      expect(
        AppearanceSettings.fromJsonOrDefault({'mode': 'dark'}).mode,
        AppAppearanceMode.dark,
      );
    });

    testWidgets(
      '2. SavedLoginsPage filters out ReadStatus.never and ReadStatus.unsupported accounts',
      (tester) async {
        final c = await pumpApp(tester, location: '/settings/logins');
        final store = c.read(inMemoryStoreProvider);

        // Make one account connected, one unsupported, while others stay never.
        final workIdx = store.accounts.indexWhere(
          (a) => a.id == 'acc-chatgpt-work',
        );
        final personalIdx = store.accounts.indexWhere(
          (a) => a.id == 'acc-chatgpt-personal',
        );
        final claudeIdx = store.accounts.indexWhere(
          (a) => a.id == 'acc-claude',
        );
        store.accounts[workIdx] = store.accounts[workIdx].copyWith(
          readStatus: ReadStatus.ok,
          lastReadAt: testNow,
        );
        store.accounts[personalIdx] = store.accounts[personalIdx].copyWith(
          readStatus: ReadStatus.unsupported,
        );
        store.accounts[claudeIdx] = store.accounts[claudeIdx].copyWith(
          readStatus: ReadStatus.never,
        );
        store.notify();
        await tester.pumpAndSettle();

        expect(find.text('ChatGPT · 工作号'), findsOneWidget);
        expect(find.text('ChatGPT · 个人号'), findsNothing);
        expect(find.text('Claude · 个人'), findsNothing);
        expect(find.textContaining('未连接自动读取'), findsNothing);
        expect(find.textContaining('暂不支持自动读取'), findsNothing);
        expect(find.byType(AppCard), findsNothing);
      },
    );

    testWidgets(
      '3. SettingsPage has 3 frameless groups, system-first appearance order, and 支持 N 个平台',
      (tester) async {
        await pumpApp(tester, location: '/settings');

        expect(find.byType(AppCard), findsNothing);
        expect(find.byType(GroupedSection), findsNWidgets(3));
        expect(find.text('偏好'), findsOneWidget);
        expect(find.text('账户与隐私'), findsOneWidget);
        expect(find.text('关于'), findsOneWidget);

        // Appearance order: 跟随系统 · 浅色 · 深色 · 定时.
        final segmented = tester
            .widget<SpringSegmentedControl<AppAppearanceMode>>(
              find.byType(SpringSegmentedControl<AppAppearanceMode>),
            );
        expect(segmented.items.map((e) => (e.value, e.label)).toList(), const [
          (AppAppearanceMode.system, '跟随系统'),
          (AppAppearanceMode.light, '浅色'),
          (AppAppearanceMode.dark, '深色'),
          (AppAppearanceMode.scheduled, '定时'),
        ]);

        // Reminder summary & local logins entry without parentheses.
        expect(find.text('到期提醒'), findsOneWidget);
        expect(find.text('3天、1天前 · 09:00'), findsOneWidget);
        expect(find.text('已保存的登录'), findsOneWidget);
        expect(find.text('已保存的登录（仅本机）'), findsNothing);

        // About section: concise single-line auto-read count & zero engineering noise.
        await tester.scrollUntilVisible(find.text('检查更新'), 200);
        expect(find.text('自动读取规则'), findsOneWidget);
        expect(find.text('支持 3 个平台'), findsOneWidget);
        expect(find.textContaining('CNB'), findsNothing);
        expect(find.text('读取规则版本'), findsNothing);
        expect(find.text('上次检查规则'), findsNothing);
      },
    );

    testWidgets(
      '4. PlatformPicker at 393pt is single-column, omits 手动, renders V2Board cleanly, and opens custom sub-view',
      (tester) async {
        final c = await pumpWidgetInApp(
          tester,
          size: const Size(393, 844),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PlatformPicker(onPicked: (_) {}),
            ),
          ),
        );
        final store = c.read(inMemoryStoreProvider);
        store.platforms.addAll(const [
          Platform(
            id: 'v2board_panel',
            name: 'V2Board 机场面板',
            monogram: 'V2',
            colorLight: '#4F46E5',
            colorDark: '#6366F1',
            category: PlatformCategory.vpn,
            readChannel: ReadChannel.tplV2board,
            supportsWebReader: true,
          ),
          Platform(
            id: 'netflix_manual',
            name: 'Netflix',
            monogram: 'N',
            colorLight: '#E50914',
            colorDark: '#E50914',
            category: PlatformCategory.video,
          ),
        ]);
        store.notify();
        await tester.pumpAndSettle();

        // Single-column frameless list: zero AppCards, zero "手动".
        expect(find.byType(AppCard), findsNothing);
        expect(find.text('手动'), findsNothing);
        expect(find.text('V2Board 机场面板'), findsOneWidget);

        // Verify single-column alignment: all rows share the same left X.
        final chatgptLeft = tester.getTopLeft(find.text('ChatGPT')).dx;
        final claudeLeft = tester.getTopLeft(find.text('Claude')).dx;
        final v2boardLeft = tester.getTopLeft(find.text('V2Board 机场面板')).dx;
        expect(claudeLeft, closeTo(chatgptLeft, 0.5));
        expect(v2boardLeft, closeTo(chatgptLeft, 0.5));

        // Custom form is collapsed until tapping 添加自定义订阅….
        expect(find.text('返回平台列表'), findsNothing);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('add_custom_platform_entry')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(
          find.byKey(const ValueKey('add_custom_platform_entry')),
        );
        await tester.pumpAndSettle();

        expect(find.text('返回平台列表'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('custom_platform_submit_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '5. Home SubscriptionRow & PlatformDetail AccountCard are frameless, without pencil icon, dashed box, or double mobile padding',
      (tester) async {
        // Mobile home at 393pt: zero AppCards, zero pencil icons, exact 16px margin.
        await pumpApp(tester, size: const Size(393, 844));
        expect(find.byType(AppCard), findsNothing);
        expect(
          find.descendant(
            of: find.byType(SubscriptionRow),
            matching: find.byIcon(Icons.edit_outlined),
          ),
          findsNothing,
        );
        final firstAvatar = find
            .descendant(
              of: find.byType(SubscriptionRow).first,
              matching: find.byType(PlatformAvatar),
            )
            .first;
        expect(
          tester.getTopLeft(firstAvatar).dx,
          closeTo(16.0, 0.5),
          reason: 'Mobile list row must align to 16px page margin without double padding',
        );

        // Desktop detail view: zero AppCard, zero pencil icon in AccountCard,
        // header hosts + 添加账号 without any dashed AddAccountCard.
        final c = await pumpApp(
          tester,
          size: const Size(1180, 760),
          platform: TargetPlatform.macOS,
          location: '/platforms/chatgpt?account=acc-chatgpt-work',
        );
        final store = c.read(inMemoryStoreProvider);
        // Ensure a manual (ReadStatus.never) account exists.
        expect(
          store.accounts.any(
            (Account a) =>
                a.platformId == 'chatgpt' && a.readStatus == ReadStatus.never,
          ),
          isTrue,
        );
        expect(find.byType(AppCard), findsNothing);
        expect(find.byType(AccountCard), findsWidgets);
        expect(
          find.descendant(
            of: find.byType(AccountCard),
            matching: find.byIcon(Icons.edit_outlined),
          ),
          findsNothing,
        );
        expect(find.text('添加账号'), findsOneWidget);
      },
    );
  });
}
