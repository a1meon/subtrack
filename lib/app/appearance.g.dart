// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Native system clock / time-zone change stream used by scheduled appearance
/// switching (overridable in tests).

@ProviderFor(appearanceTimeChanges)
final appearanceTimeChangesProvider = AppearanceTimeChangesProvider._();

/// Native system clock / time-zone change stream used by scheduled appearance
/// switching (overridable in tests).

final class AppearanceTimeChangesProvider
    extends $FunctionalProvider<AsyncValue<Object?>, Object?, Stream<Object?>>
    with $FutureModifier<Object?>, $StreamProvider<Object?> {
  /// Native system clock / time-zone change stream used by scheduled appearance
  /// switching (overridable in tests).
  AppearanceTimeChangesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceTimeChangesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceTimeChangesHash();

  @$internal
  @override
  $StreamProviderElement<Object?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Object?> create(Ref ref) {
    return appearanceTimeChanges(ref);
  }
}

String _$appearanceTimeChangesHash() =>
    r'f76a647efcc610960cdcef658c9e92bfbe47e030';

/// Device-level 4-mode appearance settings provider (docs/architecture.md
/// §13.2.1, §16.13): `system` (default) | `light` | `dark` | `scheduled`,
/// persisted only in [DeviceSettingsStore] under `'appearance'`.

@ProviderFor(AppearanceSettingsController)
final appearanceSettingsControllerProvider =
    AppearanceSettingsControllerProvider._();

/// Device-level 4-mode appearance settings provider (docs/architecture.md
/// §13.2.1, §16.13): `system` (default) | `light` | `dark` | `scheduled`,
/// persisted only in [DeviceSettingsStore] under `'appearance'`.
final class AppearanceSettingsControllerProvider
    extends
        $NotifierProvider<AppearanceSettingsController, AppearanceSettings> {
  /// Device-level 4-mode appearance settings provider (docs/architecture.md
  /// §13.2.1, §16.13): `system` (default) | `light` | `dark` | `scheduled`,
  /// persisted only in [DeviceSettingsStore] under `'appearance'`.
  AppearanceSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceSettingsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceSettingsControllerHash();

  @$internal
  @override
  AppearanceSettingsController create() => AppearanceSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceSettings>(value),
    );
  }
}

String _$appearanceSettingsControllerHash() =>
    r'ee26cf78014836e9bfcde7a77877586cba562f2a';

/// Device-level 4-mode appearance settings provider (docs/architecture.md
/// §13.2.1, §16.13): `system` (default) | `light` | `dark` | `scheduled`,
/// persisted only in [DeviceSettingsStore] under `'appearance'`.

abstract class _$AppearanceSettingsController
    extends $Notifier<AppearanceSettings> {
  AppearanceSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppearanceSettings, AppearanceSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppearanceSettings, AppearanceSettings>,
              AppearanceSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Effective Flutter [ThemeMode] watched by `SubTrackApp`
/// (docs/architecture.md §13.2.1, §16.13).
///
/// Factory default is [ThemeMode.system] (follows OS appearance). In
/// [AppAppearanceMode.scheduled] mode, automatically recalculates on
/// `DeviceTimeZone` updates, OS time/timezone change events, and the next
/// scheduled boundary (`dayStartMinutes` / `dayEndMinutes`).

@ProviderFor(Appearance)
final appearanceProvider = AppearanceProvider._();

/// Effective Flutter [ThemeMode] watched by `SubTrackApp`
/// (docs/architecture.md §13.2.1, §16.13).
///
/// Factory default is [ThemeMode.system] (follows OS appearance). In
/// [AppAppearanceMode.scheduled] mode, automatically recalculates on
/// `DeviceTimeZone` updates, OS time/timezone change events, and the next
/// scheduled boundary (`dayStartMinutes` / `dayEndMinutes`).
final class AppearanceProvider
    extends $NotifierProvider<Appearance, ThemeMode> {
  /// Effective Flutter [ThemeMode] watched by `SubTrackApp`
  /// (docs/architecture.md §13.2.1, §16.13).
  ///
  /// Factory default is [ThemeMode.system] (follows OS appearance). In
  /// [AppAppearanceMode.scheduled] mode, automatically recalculates on
  /// `DeviceTimeZone` updates, OS time/timezone change events, and the next
  /// scheduled boundary (`dayStartMinutes` / `dayEndMinutes`).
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

String _$appearanceHash() => r'3d87b8f721ddebd6238cf2cdbb5cc2111e29381f';

/// Effective Flutter [ThemeMode] watched by `SubTrackApp`
/// (docs/architecture.md §13.2.1, §16.13).
///
/// Factory default is [ThemeMode.system] (follows OS appearance). In
/// [AppAppearanceMode.scheduled] mode, automatically recalculates on
/// `DeviceTimeZone` updates, OS time/timezone change events, and the next
/// scheduled boundary (`dayStartMinutes` / `dayEndMinutes`).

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
