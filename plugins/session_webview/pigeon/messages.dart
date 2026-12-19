import 'package:pigeon/pigeon.dart';

// Interface between Dart and the shared darwin (iOS/macOS) implementation.
// See docs/architecture.md §7. After editing, run:
//   dart run pigeon --input pigeon/messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'session_webview',
    dartOut: 'lib/src/messages.g.dart',
    swiftOut: 'darwin/session_webview/Sources/session_webview/Messages.g.swift',
  ),
)
@HostApi()
abstract class SessionWebViewHostApi {
  /// Start only after Flutter has registered the view's event listeners.
  @async
  void startLogin(int viewId);

  /// Runs declarative reader steps in an off-screen WKWebView bound to the
  /// `WKWebsiteDataStore(forIdentifier: sessionKey)` store.
  ///
  /// [stepsJson] is a JSON array of rule steps (§3.3); the result is a JSON
  /// object keyed by step id.
  @async
  String runSteps(
    String sessionKey,
    String stepsJson,
    List<String> allowedHosts,
  );

  /// Removes the data store for [sessionKey]
  /// (`WKWebsiteDataStore.remove(forIdentifier:)`).
  ///
  /// Does not clear on-device Keychain credentials; those are managed
  /// exclusively through [KeychainVaultHostApi].
  @async
  void clear(String sessionKey);

  /// Fills [username] and [password] into a visible login form in the live
  /// main frame of [viewId] after re-verifying that the current authoritative
  /// main-frame origin equals [expectedOrigin].
  ///
  /// Returns `true` if a visible password input was filled; never clicks
  /// submit.
  @async
  bool fillCredential(
    int viewId,
    String expectedOrigin,
    String username,
    String password,
  );
}

@HostApi()
abstract class KeychainVaultHostApi {
  /// Returns `true` when the on-device Data Protection Keychain is available
  /// for this build; never falls back to plaintext storage.
  @async
  bool isAvailable();

  /// Reads the UTF-8 secret stored under [key], or `null` if absent.
  @async
  String? readSecret(String key);

  /// Stores [value] under [key] with
  /// `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and
  /// `kSecAttrSynchronizable = false`.
  @async
  void writeSecret(String key, String value);

  /// Deletes the secret stored under [key] (no-op if absent).
  @async
  void deleteSecret(String key);

  /// Deletes all secrets stored by this vault service on the device.
  @async
  void deleteAllSecrets();
}

@FlutterApi()
abstract class SessionWebViewEventsApi {
  /// Login page state, with no request or error details.
  void onNavigationStatus(int viewId, String status);

  /// Reports the HTTPS origin only, never authorization parameters.
  void onUrlChanged(int viewId, String url);

  /// Called when a main-frame navigation or pop-up targets a restricted
  /// third-party OAuth host and has been blocked natively.
  void onBlockedThirdPartyAuth(int viewId, String providerHost);

  /// Called when the main frame detects or updates visibility of a login form.
  /// [origin] is constructed natively from `WKFrameInfo.securityOrigin`.
  void onLoginFormDetected(int viewId, String origin, bool hasPasswordField);

  /// Called when a main-frame login form submits a non-empty credential draft.
  /// [origin] is constructed natively from `WKFrameInfo.securityOrigin`.
  void onCredentialSubmitted(
    int viewId,
    String origin,
    String username,
    String password,
  );
}
