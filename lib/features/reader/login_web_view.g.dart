// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_web_view.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The account's isolated [SessionWebView] (§7), or [fakeLoginWebView] in
/// fake-data mode (`--dart-define=SUBTRACK_FAKE_DATA=true` and widget tests).

@ProviderFor(loginWebViewBuilder)
final loginWebViewBuilderProvider = LoginWebViewBuilderProvider._();

/// The account's isolated [SessionWebView] (§7), or [fakeLoginWebView] in
/// fake-data mode (`--dart-define=SUBTRACK_FAKE_DATA=true` and widget tests).

final class LoginWebViewBuilderProvider
    extends
        $FunctionalProvider<
          LoginWebViewBuilder,
          LoginWebViewBuilder,
          LoginWebViewBuilder
        >
    with $Provider<LoginWebViewBuilder> {
  /// The account's isolated [SessionWebView] (§7), or [fakeLoginWebView] in
  /// fake-data mode (`--dart-define=SUBTRACK_FAKE_DATA=true` and widget tests).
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
    r'987b2c71732b6c749131f689c21240b5ed96b9c4';
