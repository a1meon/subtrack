import 'dart:convert';
import 'dart:typed_data';

import '../app/env.dart';
import '../shared/app_logger.dart';
import '../shared/log_redactor.dart';
import 'ed25519.dart';

/// Machine-readable reason why a rule package or `index.json` failed
/// Ed25519 signature verification.
enum RuleVerificationFailure {
  missingPublicKey,
  invalidPublicKey,
  malformedJson,
  missingSignature,
  invalidSignatureEncoding,
  signatureMismatch,
}

/// Outcome of verifying a signed rule package or `index.json`.
class RuleVerificationResult {
  const RuleVerificationResult.ok()
    : isValid = true,
      failure = null,
      detail = null;

  const RuleVerificationResult.failed(this.failure, this.detail)
    : isValid = false;

  final bool isValid;
  final RuleVerificationFailure? failure;

  /// Redacted diagnostic string safe for local logs.
  final String? detail;

  @override
  String toString() => isValid
      ? 'RuleVerificationResult.ok'
      : 'RuleVerificationResult.failed(${failure?.name}: $detail)';
}

/// Verifies Ed25519 signatures of rule packages and `index.json` using the
/// configured production public key (docs/architecture.md §3.3).
///
/// Private signing keys never enter `lib/`. Any verification failure is
/// logged through [appLogger] after redaction and prevents the rule from
/// loading.
class RuleVerifier {
  RuleVerifier({String? publicKeyBase64, this.onFailure})
    : _publicKeyBase64 = (publicKeyBase64 ?? AppEnv.rulePublicKey).trim();

  final String _publicKeyBase64;

  /// Optional observer hook for structured verification failures.
  final void Function(String label, RuleVerificationResult result)? onFailure;

  /// Whether a syntactically valid 32-byte Ed25519 public key is configured.
  bool get hasValidPublicKey => _decodePublicKey() != null;

  /// Verifies a raw JSON string representing a rule file or `index.json`.
  RuleVerificationResult verifyJsonString(
    String rawJson, {
    String label = 'rule',
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on Object {
      return _fail(
        label,
        RuleVerificationFailure.malformedJson,
        'Rule payload is not valid JSON',
      );
    }
    if (decoded is! Map<String, Object?>) {
      return _fail(
        label,
        RuleVerificationFailure.malformedJson,
        'Rule payload must be a JSON object',
      );
    }
    return verifyJsonObject(decoded, label: label);
  }

  /// Verifies a decoded JSON object whose top-level `signature` is a Base64
  /// Ed25519 signature over [canonicalRulePayload].
  RuleVerificationResult verifyJsonObject(
    Map<String, Object?> document, {
    String label = 'rule',
  }) {
    if (_publicKeyBase64.isEmpty) {
      return _fail(
        label,
        RuleVerificationFailure.missingPublicKey,
        'RULE_PUBLIC_KEY is not configured',
      );
    }
    final publicKey = _decodePublicKey();
    if (publicKey == null) {
      return _fail(
        label,
        RuleVerificationFailure.invalidPublicKey,
        'Configured Ed25519 public key is invalid',
      );
    }
    final rawSig = document['signature'];
    if (rawSig is! String || rawSig.trim().isEmpty) {
      return _fail(
        label,
        RuleVerificationFailure.missingSignature,
        'Rule signature is missing',
      );
    }
    final Uint8List signature;
    try {
      signature = Uint8List.fromList(base64Decode(rawSig.trim()));
    } on FormatException {
      return _fail(
        label,
        RuleVerificationFailure.invalidSignatureEncoding,
        'Rule signature is not valid base64',
      );
    }
    if (signature.length != 64) {
      return _fail(
        label,
        RuleVerificationFailure.invalidSignatureEncoding,
        'Rule signature must be 64 bytes (got ${signature.length})',
      );
    }
    final payload = canonicalRulePayload(document);
    final valid = ed25519Verify(
      message: payload,
      signature: signature,
      publicKey: publicKey,
    );
    if (!valid) {
      return _fail(
        label,
        RuleVerificationFailure.signatureMismatch,
        'Ed25519 signature verification failed',
      );
    }
    return const RuleVerificationResult.ok();
  }

  Uint8List? _decodePublicKey() {
    if (_publicKeyBase64.isEmpty) return null;
    try {
      final bytes = Uint8List.fromList(base64Decode(_publicKeyBase64));
      if (bytes.length != 32) return null;
      return Ed25519Point.decode(bytes) != null ? bytes : null;
    } on FormatException {
      return null;
    }
  }

  RuleVerificationResult _fail(
    String label,
    RuleVerificationFailure reason,
    String message,
  ) {
    final safeLabel = LogRedactor.redact(label);
    final safeDetail = LogRedactor.redact(message);
    final result = RuleVerificationResult.failed(reason, safeDetail);
    appLogger.w(
      'Rule verification rejected [$safeLabel] (${reason.name}): $safeDetail',
    );
    onFailure?.call(safeLabel, result);
    return result;
  }
}
