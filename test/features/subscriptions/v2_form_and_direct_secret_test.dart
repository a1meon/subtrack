import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/data/repositories/direct_secret_vault.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_direct_secret_vault.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/plan_preset.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/value_objects/cycle_unit.dart';
import 'package:subtrack/features/accounts/view/direct_secret_sheet.dart';
import 'package:subtrack/features/subscriptions/subscription_form_model.dart';
import 'package:subtrack/features/subscriptions/view/platform_picker.dart';
import 'package:subtrack/features/subscriptions/view/subscription_form.dart';
import 'package:subtrack/shared/quota_format.dart';

import '../../helpers/pump_app.dart';

class _FlakyVault extends InMemoryDirectSecretVault {
  bool failing = true;

  @override
  Future<void> writeSecret({
    required String accountId,
    required String channel,
    required String secret,
  }) async {
    if (failing) throw const DirectSecretVaultUnavailableException();
    await super.writeSecret(
      accountId: accountId,
      channel: channel,
      secret: secret,
    );
  }
}

void main() {
  const bilibiliPlatform = Platform(
    id: 'bilibili',
    name: '哔哩哔哩',
    monogram: 'B',
    colorLight: '#FB7299',
    colorDark: '#FB7299',
    category: PlatformCategory.video,
    planPresets: [
      PlanPreset(
        planName: '连续包月',
        priceMinor: 1500,
        currency: 'CNY',
        cycleUnit: CycleUnit.month,
      ),
      PlanPreset(
        planName: '年度大会员',
        priceMinor: 14800,
        currency: 'CNY',
        cycleUnit: CycleUnit.year,
      ),
    ],
  );

  const vpnPlatform = Platform(
    id: 'vpn-test',
    name: '极速机场',
    monogram: 'J',
    colorLight: '#222222',
    colorDark: '#DDDDDD',
    category: PlatformCategory.vpn,
    readChannel: ReadChannel.subUrl,
  );

  group('SubscriptionFormModel V2 fields', () {
    test('applyPlanPreset fills name, price, currency and cycle', () {
      final m = SubscriptionFormModel(today: testToday, currency: 'USD');
      m.applyPlanPreset(bilibiliPlatform.planPresets.last);
      expect(m.planName, '年度大会员');
      expect(m.currency, 'CNY');
      expect(m.priceMinor, 14800);
      expect(m.preset, CyclePreset.year);
    });

    test('switching presets undoes what the previous preset turned on', () {
      const gift = PlanPreset(
        planName: '88VIP 附赠',
        priceMinor: 0,
        currency: 'CNY',
      );
      const pack = PlanPreset(planName: '不限时流量包');
      const paid = PlanPreset(
        planName: '月付',
        priceMinor: 2800,
        currency: 'CNY',
      );
      final m = SubscriptionFormModel(today: testToday)..applyPlanPreset(gift);
      expect(m.isBundled, isTrue);
      m.applyPlanPreset(pack);
      expect((m.isBundled, m.noExpiry, m.priceText), (false, true, ''));
      m.applyPlanPreset(paid);
      expect((m.isBundled, m.noExpiry, m.autoRenew), (false, false, true));
      expect(m.priceMinor, 2800);

      // A switch the user turned on stays on.
      m
        ..isBundled = true
        ..applyPlanPreset(paid);
      expect(m.isBundled, isTrue);
    });

    test('round-trips isBundled, noExpiry and quota fields via toDraft & fromSubscription', () {
      final m = SubscriptionFormModel(today: testToday, currency: 'CNY')
        ..accountId = 'acc-1'
        ..planName = '流量包'
        ..isBundled = true
        ..bundledWith = '88VIP'
        ..noExpiry = true
        ..quotaUnit = QuotaUnit.bytes
        ..quotaUsedText = '25'
        ..quotaTotalText = '100';

      expect(m.canSave, isTrue);
      expect(m.validate(), isEmpty);

      final draft = m.toDraft(accountId: 'acc-1', today: testToday);
      expect(draft.priceMinor, 0);
      expect(draft.noExpiry, isTrue);
      expect(draft.autoRenew, isFalse);
      expect(draft.isBundled, isTrue);
      expect(draft.bundledWith, '88VIP');
      expect(draft.quotaUnit, QuotaUnit.bytes);
      expect(draft.quotaUsed, 25 * bytesPerGb);
      expect(draft.quotaTotal, 100 * bytesPerGb);

      final restored = SubscriptionFormModel.fromSubscription(
        Subscription(
          id: 's1',
          accountId: 'acc-1',
          planName: draft.planName,
          priceMinor: draft.priceMinor,
          currency: draft.currency,
          cycle: draft.cycle,
          anchorDate: draft.anchorDate,
          nextDueDate: draft.nextDueDate ?? testToday,
          autoRenew: draft.autoRenew,
          noExpiry: draft.noExpiry,
          isBundled: draft.isBundled,
          bundledWith: draft.bundledWith,
          quotaUnit: draft.quotaUnit,
          quotaUsed: draft.quotaUsed,
          quotaTotal: draft.quotaTotal,
          quotaCurrency: draft.quotaCurrency,
          localUpdatedAt: testNow,
        ),
        today: testToday,
      );
      expect(restored.isBundled, isTrue);
      expect(restored.bundledWith, '88VIP');
      expect(restored.noExpiry, isTrue);
      expect(restored.quotaUnit, QuotaUnit.bytes);
      expect(restored.quotaUsedText, '25');
      expect(restored.quotaTotalText, '100');
    });
  });

  group('V2 SubscriptionForm, PlatformPicker & DirectSecretDialog widgets', () {
    testWidgets(
      'tapping PlanPreset chip fills form and V2 toggles expand fields',
      (tester) async {
        final model = SubscriptionFormModel(today: testToday, currency: 'USD')
          ..accountId = 'acc-bili';
        final accounts = [
          Account(
            id: 'acc-bili',
            platformId: bilibiliPlatform.id,
            label: '个人',
            sessionKey: 'sess-bili',
            localUpdatedAt: testNow,
          ),
        ];

        await pumpWidgetInApp(
          tester,
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => SingleChildScrollView(
                child: SubscriptionForm(
                  model: model,
                  platform: bilibiliPlatform,
                  accounts: accounts,
                  errors: const {},
                  onChanged: () => setState(() {}),
                ),
              ),
            ),
          ),
        );

        // Tap preset chip "年度大会员"
        await tester.tap(find.byKey(const ValueKey('plan_preset_年度大会员')));
        await tester.pumpAndSettle();
        expect(model.planName, '年度大会员');
        expect(model.currency, 'CNY');
        expect(model.priceMinor, 14800);
        expect(model.preset, CyclePreset.year);

        // Toggle isBundled switch and verify bundledWith field appears
        final formScroll = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('form_is_bundled_switch')),
          200,
          scrollable: formScroll,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('form_is_bundled_switch')),
        );
        await tester.tap(find.byKey(const ValueKey('form_is_bundled_switch')));
        await tester.pumpAndSettle();
        expect(model.isBundled, isTrue);
        expect(find.text('归属权益包'), findsOneWidget);

        // Toggle noExpiry switch
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('form_no_expiry_switch')),
          200,
          scrollable: formScroll,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('form_no_expiry_switch')),
        );
        await tester.tap(find.byKey(const ValueKey('form_no_expiry_switch')));
        await tester.pumpAndSettle();
        expect(model.noExpiry, isTrue);
        expect(find.text('我知道到期日'), findsNothing);
      },
    );

    testWidgets(
      'PlatformPicker custom platform supports V2 category and ReadChannel',
      (tester) async {
        Platform? picked;
        await pumpWidgetInApp(
          tester,
          child: Scaffold(
            body: SingleChildScrollView(
              child: PlatformPicker(onPicked: (p) => picked = p),
            ),
          ),
        );

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('add_custom_platform_entry')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(
          find.byKey(const ValueKey('add_custom_platform_entry')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, '如 自建机场 / Midjourney'),
          '自建VPN',
        );
        await tester.tap(
          find.byKey(const ValueKey('custom_platform_category_picker')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('VPN 节点').last);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('custom_platform_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(picked, isNotNull);
        expect(picked!.name, '自建VPN');
        expect(picked!.category, PlatformCategory.vpn);
        expect(picked!.readChannel, ReadChannel.subUrl);
      },
    );

    testWidgets(
      'DirectSecretDialog obscures input by default and saves to DirectSecretVault',
      (tester) async {
        final vault = InMemoryDirectSecretVault();
        const rawSubUrl =
            'https://sub.example.com/api/v1/client/subscribe?token=SECRET999';

        final container = await pumpWidgetInApp(
          tester,
          overrides: [directSecretVaultProvider.overrideWithValue(vault)],
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () =>
                      openDirectSecretDialog(context, platform: vpnPlatform),
                  child: const Text('打开配置'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('打开配置'));
        await tester.pumpAndSettle();

        expect(find.textContaining('仅存本机钥匙串，绝不上云'), findsOneWidget);
        final secretField = tester.widget<TextField>(
          find.byKey(const ValueKey('direct_secret_value_input')),
        );
        expect(secretField.obscureText, isTrue);

        await tester.enterText(
          find.byKey(const ValueKey('direct_secret_value_input')),
          rawSubUrl,
        );
        await tester.tap(
          find.byKey(const ValueKey('direct_secret_save_button')),
        );
        await tester.pumpAndSettle();

        final store = container.read(inMemoryStoreProvider);
        final createdAcc = store.accounts.firstWhere(
          (a) => a.platformId == vpnPlatform.id,
        );
        expect(
          await vault.readSecret(
            accountId: createdAcc.id,
            channel: ReadChannel.subUrl.wireValue,
          ),
          rawSubUrl,
        );
      },
    );

    testWidgets(
      'unavailable Keychain: shows why, and retry reuses the account',
      (tester) async {
        final vault = _FlakyVault();
        final container = await pumpWidgetInApp(
          tester,
          overrides: [directSecretVaultProvider.overrideWithValue(vault)],
          child: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    openDirectSecretDialog(context, platform: vpnPlatform),
                child: const Text('打开配置'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('打开配置'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('direct_secret_value_input')),
          'https://sub.example.com/s?token=SECRET999',
        );
        final save = find.byKey(const ValueKey('direct_secret_save_button'));
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.textContaining('本机钥匙串当前不可用'), findsOneWidget);

        vault.failing = false;
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(save, findsNothing);
        final accounts = container
            .read(inMemoryStoreProvider)
            .accounts
            .where((a) => a.platformId == vpnPlatform.id);
        expect(accounts, hasLength(1));
      },
    );
  });
}
