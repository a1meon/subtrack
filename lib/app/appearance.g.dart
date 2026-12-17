// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Appearance setting (docs/design/04 §7 外观: 跟随系统 · 浅色 · 深色).
///
/// Kept in memory for now; persisting it needs local settings storage
/// (B1), which is not available yet.

@ProviderFor(Appearance)
final appearanceProvider = AppearanceProvider._();

/// Appearance setting (docs/design/04 §7 外观: 跟随系统 · 浅色 · 深色).
///
/// Kept in memory for now; persisting it needs local settings storage
/// (B1), which is not available yet.
final class AppearanceProvider
    extends $NotifierProvider<Appearance, ThemeMode> {
  /// Appearance setting (docs/design/04 §7 外观: 跟随系统 · 浅色 · 深色).
  ///
  /// Kept in memory for now; persisting it needs local settings storage
  /// (B1), which is not available yet.
  AppearanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceHash();

  @$internal
  @override
  Appearance create() => Appearance();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeMode>(value),
    );
  }
}

String _$appearanceHash() => r'9ff7bde19ce668d3d439c81fabd2519c1ccb54bf';

/// Appearance setting (docs/design/04 §7 外观: 跟随系统 · 浅色 · 深色).
///
/// Kept in memory for now; persisting it needs local settings storage
/// (B1), which is not available yet.

abstract class _$Appearance extends $Notifier<ThemeMode> {
  ThemeMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThemeMode, ThemeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeMode, ThemeMode>,
              ThemeMode,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
