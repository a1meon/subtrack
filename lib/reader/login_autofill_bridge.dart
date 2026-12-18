import 'dart:async';

import 'package:session_webview/session_webview.dart';

import '../data/repositories/credential_vault.dart';
import '../shared/app_logger.dart';

/// Events emitted by [LoginAutofillBridge] for UI feedback (e.g. frosted-glass
/// `"已自动填入 <username>"` banner, multi-account credential picker, or blocked
/// third-party OAuth guidance). Never carries plaintext passwords.
sealed class LoginAutofillEvent {
  const LoginAutofillEvent();
}

/// Native WebView blocked a restricted third-party OAuth navigation/pop-up.
final class BlockedThirdPartyAuthEvent extends LoginAutofillEvent {
  const BlockedThirdPartyAuthEvent(this.providerHost);

  final String providerHost;

  @override
  String toString() => 'BlockedThirdPartyAuthEvent($providerHost)';
}

/// Visible login form detected on [origin] with available saved candidates
/// (ordered with the current account first).
final class LoginFormCredentialsEvent extends LoginAutofillEvent {
  const LoginFormCredentialsEvent({
    required this.origin,
    required this.credentials,
  });

  final String origin;
  final List<SavedCredentialMeta> credentials;

  @override
  String toString() =>
      'LoginFormCredentialsEvent(origin: $origin, count: ${credentials.length})';
}

/// A saved credential was successfully filled into the live WebView.
final class CredentialAutoFilledEvent extends LoginAutofillEvent {
  const CredentialAutoFilledEvent({
    required this.credential,
    required this.origin,
    this.manualSwitch = false,
  });

  final SavedCredentialMeta credential;
  final String origin;
  final bool manualSwitch;

  @override
  String toString() =>
      'CredentialAutoFilledEvent(id: ${credential.id}, origin: $origin, '
      'manualSwitch: $manualSwitch)';
}

/// A submitted credential was saved or updated in the on-device Keychain.
final class CredentialSavedEvent extends LoginAutofillEvent {
  const CredentialSavedEvent(this.credential);

  final SavedCredentialMeta credential;

  @override
  String toString() => 'CredentialSavedEvent(id: ${credential.id})';
}

/// A main-frame credential draft was captured in memory (when
/// `autoSaveOnSubmit == false`), awaiting `commitPendingDraft()` or
/// `clearPendingDraft()`. Never carries the plaintext password.
final class CredentialDraftCapturedEvent extends LoginAutofillEvent {
  const CredentialDraftCapturedEvent({
    required this.origin,
    required this.username,
  });

  final String origin;
  final String username;

  @override
  String toString() =>
      'CredentialDraftCapturedEvent(origin: $origin, username: $username)';
}

final class _PendingCredentialDraft {
  _PendingCredentialDraft({
    required this.origin,
    required this.username,
    required this.password,
  });

  final String origin;
  final String username;
  String password;

  void wipe() {
    password = '';
  }

  @override
  String toString() =>
      '_PendingCredentialDraft(origin: $origin, password: ***)';
}

/// Coordinates [SessionWebView] native callbacks, [SessionWebViewClient], and
/// [CredentialVault] for password capture and controlled autofill.
///
/// - On `onLoginFormDetected(origin, hasPasswordField: true)`:
///   lists same-origin candidates for the UI switcher and, once per
///   `(viewId, origin)`, auto-fills via [CredentialVault.readForAutoFill] +
///   [SessionWebViewClient.fillCredential].
/// - On `fillSavedCredential(credentialId)`: re-verifies origin through
///   [CredentialVault.readById] and native `fillCredential` before injecting.
/// - On `onCredentialSubmitted(origin, username, password)`: saves directly
///   when [autoSaveOnSubmit] is `true`, or holds an ephemeral in-memory draft
///   until [commitPendingDraft] / [dispose].
class LoginAutofillBridge {
  LoginAutofillBridge({
    required this._vault,
    this._client = const SessionWebViewClient(),
    this.accountId,
    this.autoSaveOnSubmit = true,
  });

  final CredentialVault _vault;
  final SessionWebViewClient _client;

  /// Current account being logged in, if known.
  final String? accountId;

  /// When `true` (default), persists submitted main-frame credentials to the
  /// device Keychain automatically without prompting. When `false`, keeps an
  /// ephemeral draft in memory until [commitPendingDraft] or [dispose].
  final bool autoSaveOnSubmit;

  final StreamController<LoginAutofillEvent> _events =
      StreamController<LoginAutofillEvent>.broadcast();
  final Set<String> _autoFilledOrigins = {};

  int? _viewId;
  String? _currentOrigin;
  _PendingCredentialDraft? _pendingDraft;
  bool _disposed = false;

  /// UI event stream (never carries plaintext passwords).
  Stream<LoginAutofillEvent> get events => _events.stream;

  /// Active native platform view id, or `null` before [attachView].
  int? get viewId => _viewId;

  /// Current canonical HTTPS origin observed on the main frame, if any.
  String? get currentOrigin => _currentOrigin;

  /// Whether an uncommitted in-memory draft is waiting for [commitPendingDraft].
  bool get hasPendingDraft => _pendingDraft != null;

  /// Binds this bridge to the newly created platform view id.
  void attachView(int viewId) {
    if (_disposed) return;
    _viewId = viewId;
    _autoFilledOrigins.clear();
  }

  /// Detaches the platform view and wipes any uncommitted in-memory draft.
  void detachView() {
    _viewId = null;
    _currentOrigin = null;
    _autoFilledOrigins.clear();
    clearPendingDraft();
  }

  /// Handles `SessionWebView.onUrlChanged`.
  void handleUrlChanged(Uri url) {
    if (_disposed) return;
    final nextOrigin = normalizeCanonicalOrigin(url.toString());
    if (nextOrigin != _currentOrigin) {
      _currentOrigin = nextOrigin;
    }
  }

  /// Handles `SessionWebView.onBlockedThirdPartyAuth`.
  void handleBlockedThirdPartyAuth(String providerHost) {
    if (_disposed) return;
    _emit(BlockedThirdPartyAuthEvent(providerHost));
  }

  /// Handles `SessionWebView.onLoginFormDetected`.
  ///
  /// Returns `true` if a credential was automatically filled into the form.
  Future<bool> handleLoginFormDetected(
    String origin,
    bool hasPasswordField,
  ) async {
    if (_disposed) return false;
    final canonical = normalizeCanonicalOrigin(origin);
    if (canonical == null) return false;
    _currentOrigin = canonical;

    if (!hasPasswordField) {
      return false;
    }

    final candidates = await _vault.listForOrigin(
      canonical,
      preferredAccountId: accountId,
    );
    if (_disposed) return false;
    _emit(
      LoginFormCredentialsEvent(origin: canonical, credentials: candidates),
    );

    final viewId = _viewId;
    if (viewId == null) return false;

    final guardKey = '$viewId|$canonical';
    if (_autoFilledOrigins.contains(guardKey)) {
      return false;
    }

    final secret = await _vault.readForAutoFill(
      origin: canonical,
      accountId: accountId,
    );
    if (_disposed || secret == null || _viewId != viewId) return false;

    _autoFilledOrigins.add(guardKey);
    try {
      final filled = await _client.fillCredential(
        viewId: viewId,
        expectedOrigin: canonical,
        username: secret.meta.username,
        password: secret.password,
      );
      if (filled && !_disposed) {
        _emit(
          CredentialAutoFilledEvent(credential: secret.meta, origin: canonical),
        );
      } else {
        _autoFilledOrigins.remove(guardKey);
      }
      return filled;
    } on Object catch (e) {
      _autoFilledOrigins.remove(guardKey);
      appLogger.w('Autofill invocation failed: ${e.runtimeType}');
      return false;
    }
  }

  /// Explicitly fills one saved credential chosen from the multi-account
  /// switcher UI. Re-verifies [expectedOrigin] (or [currentOrigin]) in both
  /// [CredentialVault.readById] and native `fillCredential`.
  Future<bool> fillSavedCredential(
    String credentialId, {
    String? expectedOrigin,
  }) async {
    if (_disposed) return false;
    final viewId = _viewId;
    final rawOrigin = expectedOrigin ?? _currentOrigin;
    if (viewId == null || rawOrigin == null) return false;
    final canonical = normalizeCanonicalOrigin(rawOrigin);
    if (canonical == null) return false;

    final secret = await _vault.readById(
      credentialId,
      expectedOrigin: canonical,
    );
    if (_disposed || secret == null || _viewId != viewId) return false;

    try {
      final filled = await _client.fillCredential(
        viewId: viewId,
        expectedOrigin: canonical,
        username: secret.meta.username,
        password: secret.password,
      );
      if (filled && !_disposed) {
        _autoFilledOrigins.add('$viewId|$canonical');
        _emit(
          CredentialAutoFilledEvent(
            credential: secret.meta,
            origin: canonical,
            manualSwitch: true,
          ),
        );
      }
      return filled;
    } on Object catch (e) {
      appLogger.w('Manual credential fill failed: ${e.runtimeType}');
      return false;
    }
  }

  /// Handles `SessionWebView.onCredentialSubmitted`.
  ///
  /// When [autoSaveOnSubmit] is `true`, saves immediately to [CredentialVault]
  /// if the device Keychain is available. Otherwise stages an ephemeral
  /// in-memory draft until [commitPendingDraft] or [dispose].
  Future<SavedCredentialMeta?> handleCredentialSubmitted(
    String origin,
    String username,
    String password,
  ) async {
    if (_disposed) return null;
    final canonical = normalizeCanonicalOrigin(origin);
    final cleanUsername = username.trim();
    if (canonical == null || cleanUsername.isEmpty || password.isEmpty) {
      return null;
    }

    if (!autoSaveOnSubmit) {
      clearPendingDraft();
      _pendingDraft = _PendingCredentialDraft(
        origin: canonical,
        username: cleanUsername,
        password: password,
      );
      _emit(
        CredentialDraftCapturedEvent(
          origin: canonical,
          username: cleanUsername,
        ),
      );
      return null;
    }

    return _persistCredential(
      origin: canonical,
      username: cleanUsername,
      password: password,
    );
  }

  /// Persists any staged in-memory draft (e.g. when login succeeds) and wipes
  /// the draft from memory.
  Future<SavedCredentialMeta?> commitPendingDraft() async {
    final draft = _pendingDraft;
    _pendingDraft = null;
    if (draft == null) return null;
    try {
      return await _persistCredential(
        origin: draft.origin,
        username: draft.username,
        password: draft.password,
      );
    } finally {
      draft.wipe();
    }
  }

  /// Immediately wipes any uncommitted in-memory credential draft.
  void clearPendingDraft() {
    _pendingDraft?.wipe();
    _pendingDraft = null;
  }

  Future<SavedCredentialMeta?> _persistCredential({
    required String origin,
    required String username,
    required String password,
  }) async {
    try {
      if (!await _vault.isAvailable()) return null;
      final saved = await _vault.saveOrUpdate(
        origin: origin,
        username: username,
        password: password,
        accountId: accountId,
      );
      if (!_disposed) {
        _emit(CredentialSavedEvent(saved));
      }
      return saved;
    } on CredentialVaultUnavailableException {
      return null;
    } on Object catch (e) {
      appLogger.w('Credential save skipped: ${e.runtimeType}');
      return null;
    }
  }

  void _emit(LoginAutofillEvent event) {
    if (!_disposed && !_events.isClosed) {
      _events.add(event);
    }
  }

  /// Releases resources and destroys any in-memory credential draft.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    clearPendingDraft();
    _autoFilledOrigins.clear();
    _viewId = null;
    _currentOrigin = null;
    await _events.close();
  }
}
