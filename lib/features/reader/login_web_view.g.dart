// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_web_view.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The account's isolated [SessionWebView] (§7). Overridden with
/// `fakeLoginWebView` while the reader is the in-memory fake (`main.dart`)
/// and in tests.

@ProviderFor(loginWebViewBuilder)
final loginWebViewBuilderProvider = LoginWebViewBuilderProvider._();

/// The account's isolated [SessionWebView] (§7). Overridden with
/// `fakeLoginWebView` while the reader is the in-memory fake (`main.dart`)
/// and in tests.

final class LoginWebViewBuilderProvider
    extends
        $FunctionalProvider<
          LoginWebViewBuilder,
          LoginWebViewBuilder,
          LoginWebViewBuilder
        >
    with $Provider<LoginWebViewBuilder> {
  /// The account's isolated [SessionWebView] (§7). Overridden with
  /// `fakeLoginWebView` while the reader is the in-memory fake (`main.dart`)
  /// and in tests.
  LoginWebViewBuilderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loginWebViewBuilderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loginWebViewBuilderHash();

  @$internal
  @override
  $ProviderElement<LoginWebViewBuilder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LoginWebViewBuilder create(Ref ref) {
    return loginWebViewBuilder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoginWebViewBuilder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoginWebViewBuilder>(value),
    );
  }
}

String _$loginWebViewBuilderHash() =>
    r'2be4047248c633bd85cc5e0c88bfad96b84d1649';
