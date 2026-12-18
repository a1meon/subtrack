import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/app/app.dart';
import 'package:subtrack/app/di.dart';
import 'package:subtrack/app/router.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_reader_service.dart';
import 'package:subtrack/data/repositories/in_memory/in_memory_store.dart';
import 'package:subtrack/data/repositories/reader_service.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';
import 'package:subtrack/features/reader/login_web_view.dart';
import 'package:subtrack/features/reader/view/fake_login_web_view.dart';

/// 2026-12-17 10:00, the "today" of every widget test.
final testNow = DateTime(2026, 12, 17, 10);

/// Local calendar date matching [testNow].
final testToday = LocalDate.fromDateTime(testNow);

/// Pumps a standalone widget inside a themed [MaterialApp] + [ProviderContainer].
Future<ProviderContainer> pumpWidgetInApp(
  WidgetTester tester, {
  required Widget child,
  Size size = const Size(390, 844),
  bool seed = true,
  Brightness brightness = Brightness.dark,
  TargetPlatform platform = TargetPlatform.iOS,
  LoginWebViewBuilder? loginWebViewBuilder,
  ReaderService Function(InMemoryStore store)? readerBuilder,
  List<Object> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final clock = FixedClock(testNow);
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(clock),
      useFakeDataProvider.overrideWithValue(true),
      inMemoryStoreProvider.overrideWith((ref) {
        final store = InMemoryStore(clock: clock, seed: seed);
        ref.onDispose(store.dispose);
        return store;
      }),
      readerServiceProvider.overrideWith((ref) {
        final store = ref.watch(inMemoryStoreProvider);
        return readerBuilder?.call(store) ?? InMemoryReaderService(store);
      }),
      loginWebViewBuilderProvider.overrideWithValue(
        loginWebViewBuilder ?? fakeLoginWebView,
      ),
      ...overrides.cast(),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: appLocale,
        supportedLocales: const [appLocale],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(Brightness.light, platform: platform),
        darkTheme: buildAppTheme(Brightness.dark, platform: platform),
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Pumps the full app (router included) at [size] with a fixed clock.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String location = '/',
  bool seed = true,
  Brightness brightness = Brightness.light,
  TargetPlatform platform = TargetPlatform.iOS,
  double textScale = 1,
  FakeReadOutcome readOutcome = FakeReadOutcome.ok,
  ReaderService Function(InMemoryStore store)? readerBuilder,
  LoginWebViewBuilder? loginWebViewBuilder,
  List<Object> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final clock = FixedClock(testNow);
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(clock),
      useFakeDataProvider.overrideWithValue(true),
      inMemoryStoreProvider.overrideWith((ref) {
        final store = InMemoryStore(clock: clock, seed: seed);
        ref.onDispose(store.dispose);
        return store;
      }),
      readerServiceProvider.overrideWith((ref) {
        final store = ref.watch(inMemoryStoreProvider);
        return readerBuilder?.call(store) ??
            InMemoryReaderService(store, outcome: readOutcome);
      }),
      loginWebViewBuilderProvider.overrideWithValue(
        loginWebViewBuilder ?? fakeLoginWebView,
      ),
      ...overrides.cast(),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        locale: appLocale,
        supportedLocales: const [appLocale],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(Brightness.light, platform: platform),
        darkTheme: buildAppTheme(Brightness.dark, platform: platform),
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        routerConfig: createAppRouter(initialLocation: location),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}
