// Native smoke test target. Use only with the offline fixture in a disposable
// copy of the project. No network login, account input or persistent records.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/app.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_store.dart';
import 'package:subtrack/features/reader/login_web_view.dart';
import 'package:subtrack/features/reader/open_read_flow.dart';
import 'package:subtrack/features/subscriptions/view/method_choice.dart';
import 'package:subtrack/features/subscriptions/view/open_subscription_editor.dart';

void main() => runApp(
  ProviderScope(
    overrides: [
      useFakeDataProvider.overrideWithValue(true),
      inMemoryStoreProvider.overrideWith((ref) {
        final store = InMemoryStore(clock: ref.watch(clockProvider));
        ref.onDispose(store.dispose);
        store.platforms[0] = store.platforms[0].copyWith(
          homepageUrl: 'https://offline.invalid',
        );
        return store;
      }),
      loginWebViewBuilderProvider.overrideWithValue(sessionLoginWebView),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(Brightness.light),
      home: const _Fixture(),
    ),
  ),
);

class _Fixture extends ConsumerStatefulWidget {
  const _Fixture();
  @override
  ConsumerState<_Fixture> createState() => _FixtureState();
}

class _FixtureState extends ConsumerState<_Fixture> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(
          openReadFlow(
            context,
            platformId: 'chatgpt',
            accountId: 'acc-chatgpt-work',
            relogin: true,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final platform = ref.watch(inMemoryStoreProvider).platforms.first;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('SubTrack · 离线回归'),
                  MethodChoice(
                    platform: platform,
                    onRead: () => unawaited(
                      openReadFlow(
                        context,
                        platformId: platform.id,
                        accountId: 'acc-chatgpt-work',
                        relogin: true,
                      ),
                    ),
                    onManual: () => unawaited(
                      openSubscriptionEditor(
                        context,
                        platformId: platform.id,
                        newAccount: true,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => unawaited(
                      openReadFlow(context, platformId: platform.id),
                    ),
                    child: const Text('测试准备页'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
