// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Appearance setting (docs/design/04 §7 外观: 深色 · 浅色 · 跟随系统;
/// V2 extends to 4 modes including scheduled, see docs/architecture.md §13 &
/// §16.13), saved per device in [DeviceSettingsStore] under `appearance` as
/// `{"mode": "dark" | "light" | "system"}`.
///
/// Factory default is [ThemeMode.dark] (Obsidian dark pro theme) when no
/// preference has been saved on this device.

@ProviderFor(Appearance)
final appearanceProvider = AppearanceProvider._();

/// Appearance setting (docs/design/04 §7 外观: 深色 · 浅色 · 跟随系统;
/// V2 extends to 4 modes including scheduled, see docs/architecture.md §13 &
/// §16.13), saved per device in [DeviceSettingsStore] under `appearance` as
/// `{"mode": "dark" | "light" | "system"}`.
///
/// Factory default is [ThemeMode.dark] (Obsidian dark pro theme) when no
/// preference has been saved on this device.
final class AppearanceProvider
    extends $NotifierProvider<Appearance, ThemeMode> {
  /// Appearance setting (docs/design/04 §7 外观: 深色 · 浅色 · 跟随系统;
  /// V2 extends to 4 modes including scheduled, see docs/architecture.md §13 &
  /// §16.13), saved per device in [DeviceSettingsStore] under `appearance` as
  /// `{"mode": "dark" | "light" | "system"}`.
  ///
  /// Factory default is [ThemeMode.dark] (Obsidian dark pro theme) when no
  /// preference has been saved on this device.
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

String _$appearanceHash() => r'89cb73586659c58c0fd4f789e6ea9f675a7bf2b8';

/// Appearance setting (docs/design/04 §7 外观: 深色 · 浅色 · 跟随系统;
/// V2 extends to 4 modes including scheduled, see docs/architecture.md §13 &
/// §16.13), saved per device in [DeviceSettingsStore] under `appearance` as
/// `{"mode": "dark" | "light" | "system"}`.
///
/// Factory default is [ThemeMode.dark] (Obsidian dark pro theme) when no
/// preference has been saved on this device.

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
