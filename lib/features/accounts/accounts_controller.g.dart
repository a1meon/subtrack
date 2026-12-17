// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accounts_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Built-in catalog + custom platforms (§13).

@ProviderFor(platforms)
final platformsProvider = PlatformsProvider._();

/// Built-in catalog + custom platforms (§13).

final class PlatformsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Platform>>,
          List<Platform>,
          Stream<List<Platform>>
        >
    with $FutureModifier<List<Platform>>, $StreamProvider<List<Platform>> {
  /// Built-in catalog + custom platforms (§13).
  PlatformsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'platformsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$platformsHash();

  @$internal
  @override
  $StreamProviderElement<List<Platform>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Platform>> create(Ref ref) {
    return platforms(ref);
  }
}

String _$platformsHash() => r'7ac20d3bb9729ef9766c822e571142451f2dc0f7';

/// Accounts on one platform (§13).

@ProviderFor(platformAccounts)
final platformAccountsProvider = PlatformAccountsFamily._();

/// Accounts on one platform (§13).

final class PlatformAccountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Account>>,
          List<Account>,
          Stream<List<Account>>
        >
    with $FutureModifier<List<Account>>, $StreamProvider<List<Account>> {
  /// Accounts on one platform (§13).
  PlatformAccountsProvider._({
    required PlatformAccountsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'platformAccountsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$platformAccountsHash();

  @override
  String toString() {
    return r'platformAccountsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<Account>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Account>> create(Ref ref) {
    final argument = this.argument as String;
    return platformAccounts(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PlatformAccountsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$platformAccountsHash() => r'f696fa49b4c3192ab7f6b7f34a3fadfeebd743ee';

/// Accounts on one platform (§13).

final class PlatformAccountsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<Account>>, String> {
  PlatformAccountsFamily._()
    : super(
        retry: null,
        name: r'platformAccountsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Accounts on one platform (§13).

  PlatformAccountsProvider call(String platformId) =>
      PlatformAccountsProvider._(argument: platformId, from: this);

  @override
  String toString() => r'platformAccountsProvider';
}
