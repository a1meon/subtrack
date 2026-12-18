import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/theme/app_tokens.dart';
import 'package:subtrack/domain/entities/account.dart';
import 'package:subtrack/domain/entities/data_source.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/quota_unit.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/subscription.dart';
import 'package:subtrack/domain/entities/subscription_view.dart';
import 'package:subtrack/domain/value_objects/alert_level.dart';
import 'package:subtrack/domain/value_objects/billing_cycle.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/home/view/subscription_row.dart';
import 'package:subtrack/shared/quota_format.dart';
import 'package:subtrack/shared/widgets/vpn_quota_meter.dart';

import '../../helpers/pump_app.dart';

SubscriptionView _makeView({
  required Platform platform,
  required Subscription subscription,
  AlertLevel level = AlertLevel.ok,
  int daysLeft = 20,
}) {
  return SubscriptionView(
    subscription: subscription,
    account: Account(
      id: subscription.accountId,
      platformId: platform.id,
      label: '主力',
      sessionKey: 'sess-${subscription.accountId}',
      localUpdatedAt: testNow,
    ),
    platform: platform,
    daysLeft: daysLeft,
    alertLevel: level,
  );
}

void main() {
  const vpnPlatform = Platform(
    id: 'vpn-airport',
    name: '星链节点',
    monogram: 'V',
    colorLight: '#333333',
    colorDark: '#CCCCCC',
    category: PlatformCategory.vpn,
    readChannel: ReadChannel.subUrl,
  );
  const deepseekPlatform = Platform(
    id: 'deepseek',
    name: 'DeepSeek',
    monogram: 'D',
    colorLight: '#1E40AF',
    colorDark: '#60A5FA',
    category: PlatformCategory.aiTools,
    readChannel: ReadChannel.apiKey,
  );
  const videoPlatform = Platform(
    id: 'youku',
    name: '优酷',
    monogram: '优',
    colorLight: '#00A0FF',
    colorDark: '#00A0FF',
    category: PlatformCategory.video,
  );

  group(
    'V2 SubscriptionRow display — VPN meter, API balance, noExpiry & bundled',
    () {
      testWidgets(
        'renders 2px VpnQuotaMeter and remaining bytes text for VPN',
        (tester) async {
          final view = _makeView(
            platform: vpnPlatform,
            subscription: Subscription(
              id: 'sub-vpn',
              accountId: 'acc-vpn',
              planName: '200G 月付',
              priceMinor: 2500,
              currency: 'CNY',
              cycle: BillingCycle.monthly,
              anchorDate: LocalDate(2026, 12, 1),
              nextDueDate: LocalDate(2027, 1, 1),
              source: DataSource.subUrl,
              quotaUnit: QuotaUnit.bytes,
              quotaUsed: 185 * bytesPerGb,
              quotaTotal: 200 * bytesPerGb,
              localUpdatedAt: testNow,
            ),
          );

          await pumpWidgetInApp(
            tester,
            child: Scaffold(
              body: SubscriptionRow(
                view: view,
                expanded: true,
                onToggleExpand: () {},
                onOpen: () {},
                onEdit: () {},
              ),
            ),
          );

          expect(find.byType(VpnQuotaMeter), findsOneWidget);
          expect(find.text('余 15 GB / 200 GB'), findsWidgets);
          expect(find.text('订阅链接直读'), findsOneWidget);
        },
      );

      testWidgets(
        'renders DeepSeek prepaid balance with noExpiry (不限时) and hides 续费一期',
        (tester) async {
          final view = _makeView(
            platform: deepseekPlatform,
            daysLeft: 0,
            level: AlertLevel.muted,
            subscription: Subscription(
              id: 'sub-ds',
              accountId: 'acc-ds',
              planName: 'API 预付费',
              priceMinor: 0,
              currency: 'CNY',
              cycle: BillingCycle.monthly,
              anchorDate: LocalDate(2026, 12, 1),
              nextDueDate: LocalDate(2026, 12, 1),
              noExpiry: true,
              autoRenew: false,
              source: DataSource.apiKey,
              quotaUnit: QuotaUnit.balanceMinor,
              quotaTotal: 4250,
              quotaCurrency: 'CNY',
              localUpdatedAt: testNow,
            ),
          );

          await pumpWidgetInApp(
            tester,
            child: Scaffold(
              body: SubscriptionRow(
                view: view,
                expanded: true,
                onToggleExpand: () {},
                onOpen: () {},
                onEdit: () {},
              ),
            ),
          );

          expect(find.text('余额 ¥42.50'), findsWidgets);
          expect(find.text('不限时'), findsWidgets);
          expect(find.text('API Key 直读'), findsOneWidget);
          // Renew button hidden for noExpiry subscriptions.
          expect(find.text('续费一期'), findsNothing);
          // Swipe left should NOT trigger renew either.
          await tester.drag(
            find.byType(SubscriptionRow),
            const Offset(-140, 0),
          );
          await tester.pumpAndSettle();
          expect(find.textContaining('已续费'), findsNothing);
        },
      );

      testWidgets('renders bundled tag (附赠) and bundledWith detail', (
        tester,
      ) async {
        final view = _makeView(
          platform: videoPlatform,
          subscription: Subscription(
            id: 'sub-bundled',
            accountId: 'acc-youku',
            planName: 'VIP 会员',
            priceMinor: 0,
            currency: 'CNY',
            cycle: BillingCycle.yearly,
            anchorDate: LocalDate(2026, 1, 1),
            nextDueDate: LocalDate(2027, 1, 1),
            isBundled: true,
            bundledWith: '88VIP',
            localUpdatedAt: testNow,
          ),
        );

        await pumpWidgetInApp(
          tester,
          child: Scaffold(
            body: SubscriptionRow(
              view: view,
              expanded: true,
              onToggleExpand: () {},
              onOpen: () {},
              onEdit: () {},
            ),
          ),
        );

        expect(find.text('附赠'), findsWidgets);
        expect(find.textContaining('随 88VIP 附赠'), findsWidgets);
      });
    },
  );

  testWidgets('meter colour: >20% plain, 10–20% amber, <10% red; no overflow '
      'in a narrow row', (tester) async {
    Future<Color?> colorAt(int remaining) async {
      await pumpWidgetInApp(
        tester,
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: VpnQuotaMeter(
                key: UniqueKey(),
                quotaUsed: 1000 - remaining,
                quotaTotal: 1000,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      return tester
          .widget<ColoredBox>(
            find.descendant(
              of: find.byType(FractionallySizedBox),
              matching: find.byType(ColoredBox),
            ),
          )
          .color;
    }

    final plain = await colorAt(201);
    final c = tester.element(find.byType(VpnQuotaMeter)).tokens.colors;
    expect(plain, c.vpnFill);
    expect(await colorAt(200), c.warningFg);
    expect(await colorAt(100), c.warningFg);
    expect(await colorAt(99), c.dangerDot);
  });
}
