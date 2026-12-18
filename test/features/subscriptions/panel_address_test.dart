import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/domain/entities/platform.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_channel.dart';
import 'package:subtrack/domain/entities/subscription_snapshot.dart';
import 'package:subtrack/features/reader/view/read_confirm_view.dart';
import 'package:subtrack/features/subscriptions/panel_address.dart';
import 'package:subtrack/features/subscriptions/view/platform_picker.dart';

import '../../data/local/local_test_env.dart';
import '../../helpers/pump_app.dart';

void main() {
  test('accepts a public https host and keeps nothing else', () {
    for (final input in [
      'https://Panel.Example.com',
      ' panel.example.com ',
      'https://panel.example.com:443/#/login?token=SECRET',
      'HTTPS://panel.example.com/',
    ]) {
      expect(checkPanelAddress(input), (
        url: 'https://panel.example.com',
        error: null,
      ), reason: input);
    }
  });

  test('refuses http, IPs, local hosts, wildcards and custom ports', () {
    for (final input in [
      '',
      'http://panel.example.com',
      'ftp://panel.example.com',
      'https://panel.example.com:8443',
      'panel.example.com:8443',
      'https://*.example.com',
      'https://user:pw@panel.example.com',
      'https://localhost',
      'https://intranet',
      'https://nas.local',
      'https://192.168.1.10',
      'https://8.8.8.8',
      'https://0x7f.0x1',
      'https://[2606:4700::1111]',
      '机场',
    ]) {
      final result = checkPanelAddress(input);
      expect(result.url, isNull, reason: input);
      expect(result.error, isNotEmpty, reason: input);
    }
  });

  test(
    'a stored panel platform offers sign-in reading; others do not',
    () async {
      final env = LocalTestEnv();
      addTearDown(env.dispose);
      final panel = await env.platforms.addCustom(
        name: '面板',
        homepageUrl: 'https://panel.example.com',
        readChannel: ReadChannel.tplV2board,
      );
      final noAddress = await env.platforms.addCustom(
        name: '没网址',
        readChannel: ReadChannel.tplV2board,
      );
      final link = await env.platforms.addCustom(
        name: '链接',
        homepageUrl: 'https://panel.example.com',
        readChannel: ReadChannel.subUrl,
      );
      expect(panel.supportsWebReader, isTrue);
      expect(noAddress.supportsWebReader, isFalse);
      expect(link.supportsWebReader, isFalse);
    },
  );

  group('PlatformPicker', () {
    const builtIn = Platform(
      id: 'v2board_panel',
      name: 'V2Board 机场面板',
      monogram: 'V2',
      colorLight: '#4F46E5',
      colorDark: '#6366F1',
      category: PlatformCategory.vpn,
      readChannel: ReadChannel.tplV2board,
      supportsWebReader: true,
    );
    final panelInput = find.descendant(
      of: find.byKey(const ValueKey('custom_platform_panel_input')),
      matching: find.byType(TextField),
    );

    Future<(ProviderContainer, List<Platform>)> openForm(
      WidgetTester tester,
    ) async {
      final picked = <Platform>[];
      final c = await pumpWidgetInApp(
        tester,
        child: Scaffold(
          body: SingleChildScrollView(
            child: PlatformPicker(onPicked: picked.add),
          ),
        ),
      );
      c.read(inMemoryStoreProvider)
        ..platforms.add(builtIn)
        ..notify();
      await tester.pumpAndSettle();
      expect(panelInput, findsNothing);
      await tester.tap(find.text('V2Board 机场面板'));
      await tester.pumpAndSettle();
      return (c, picked);
    }

    Future<void> submit(WidgetTester tester) async {
      final btn = find.byKey(const ValueKey('custom_platform_submit_button'));
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();
    }

    final nameInput = find.widgetWithText(TextField, '如 自建机场 / Midjourney');

    testWidgets('the built-in V2Board entry leads to the address field; a bad '
        'address adds nothing, a good one is saved for reading', (
      tester,
    ) async {
      final (c, picked) = await openForm(tester);
      expect(picked, isEmpty);
      expect(tester.widget<TextField>(panelInput).focusNode!.hasFocus, isTrue);

      await tester.enterText(nameInput, '我的机场');
      await tester.enterText(panelInput, 'https://192.168.1.1');
      await submit(tester);
      expect(find.textContaining('不支持 IP、内网地址'), findsOneWidget);
      expect(picked, isEmpty);

      await tester.enterText(
        panelInput,
        'https://panel.example.com/#/register?code=abc',
      );
      await submit(tester);
      final p = picked.single;
      expect(p.homepageUrl, 'https://panel.example.com');
      expect(p.category, PlatformCategory.vpn);
      expect(p.readChannel, ReadChannel.tplV2board);
      expect(p.supportsWebReader, isTrue);

      final account = await c
          .read(accountRepositoryProvider)
          .create(platformId: p.id, label: '主号');
      final login = await c
          .read(readerServiceProvider)
          .prepareLogin(account.id);
      expect(login.loginUrl.host, 'panel.example.com');
    });

    testWidgets('a taken name is refused instead of dropping the address', (
      tester,
    ) async {
      final (_, picked) = await openForm(tester);
      await tester.enterText(nameInput, 'v2board 机场面板');
      await tester.enterText(panelInput, 'panel.example.com');
      await submit(tester);
      expect(find.text('已有同名平台，请换一个名称'), findsOneWidget);
      expect(picked, isEmpty);
    });
  });

  testWidgets('a new no-expiry plan can be confirmed without a due date', (
    tester,
  ) async {
    SubscriptionSnapshot? saved;
    await pumpWidgetInApp(
      tester,
      child: Scaffold(
        body: ReadConfirmView(
          snapshot: const SubscriptionSnapshot(
            planName: '不限时包',
            noExpiry: true,
          ),
          previous: null,
          onSave: (s) => saved = s,
          onEditAfter: (_) {},
        ),
      ),
    );
    expect(find.text('不限时'), findsOneWidget);
    expect(find.text('选择日期（必填）'), findsNothing);
    await tester.tap(find.text('保存'));
    expect(saved?.noExpiry, isTrue);
    expect(saved?.nextDueDate, isNull);
  });
}
