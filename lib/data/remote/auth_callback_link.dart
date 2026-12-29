import 'package:flutter/foundation.dart';

import '../../app/env.dart';

/// Custom URL scheme redirect passed to Supabase `signInWithOtp` so clicking
/// an email confirmation link returns directly to SubTrack on iOS & macOS.
///
/// The separately installed Mac build has its own scheme, so a link never
/// opens a different SubTrack on the same computer. Each address must be on
/// the project's Redirect URLs list, or Supabase falls back to its site URL.
const String subtrackAuthRedirectUrl = AppEnv.standaloneMac
    ? 'subtrack-maclocal://auth-callback'
    : 'subtrack://auth-callback';

/// Parsed credentials / verification tokens from an email confirmation URL
/// (`subtrack://auth-callback#access_token=...`, `http://localhost:3000/#...`,
/// `https://<ref>.supabase.co/auth/v1/verify?token_hash=...&type=...`, or
/// `?code=...`).
@immutable
class ParsedAuthCallback {
  const ParsedAuthCallback({
    required this.uri,
    this.accessToken,
    this.refreshToken,
    this.expiresIn,
    this.tokenType,
    this.code,
    this.tokenHash,
    this.token,
    this.type,
    this.email,
    this.errorCode,
    this.errorDescription,
  });

  final Uri uri;
  final String? accessToken;
  final String? refreshToken;
  final int? expiresIn;
  final String? tokenType;
  final String? code;
  final String? tokenHash;
  final String? token;
  final String? type;
  final String? email;
  final String? errorCode;
  final String? errorDescription;

  bool get hasError =>
      (errorCode != null && errorCode!.isNotEmpty) ||
      (errorDescription != null && errorDescription!.isNotEmpty);

  bool get hasSessionTokens => refreshToken != null && refreshToken!.isNotEmpty;

  bool get hasFullImplicitSession =>
      accessToken != null &&
      accessToken!.isNotEmpty &&
      refreshToken != null &&
      refreshToken!.isNotEmpty &&
      expiresIn != null &&
      tokenType != null &&
      tokenType!.isNotEmpty;

  bool get hasAuthPayload =>
      hasSessionTokens ||
      (code != null && code!.isNotEmpty) ||
      (tokenHash != null && tokenHash!.isNotEmpty) ||
      (token != null && token!.isNotEmpty);
}

/// Returns true when [raw] looks like an email confirmation / callback URL
/// (or a pasted fragment/query containing auth parameters) rather than a
/// plain 6-digit OTP code.
bool looksLikeAuthCallbackLink(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return false;
  final lower = trimmed.toLowerCase();
  return lower.contains('://') ||
      lower.contains('access_token=') ||
      lower.contains('refresh_token=') ||
      lower.contains('token_hash=') ||
      lower.contains('code=') ||
      lower.contains('token=');
}

/// Extracts auth tokens / codes / errors from a deep link or pasted callback
/// URL (including `http://localhost:3000/#access_token=...` and
/// `subtrack://auth-callback?...`).
///
/// Returns `null` when [raw] cannot be parsed or contains neither an auth
/// payload nor an auth error.
ParsedAuthCallback? parseAuthCallbackLink(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  // Support pasting a bare fragment/query (`#access_token=...` or `access_token=...`).
  final String candidate;
  if (trimmed.contains('://')) {
    candidate = trimmed;
  } else if (trimmed.startsWith('#') || trimmed.startsWith('?')) {
    candidate = '$subtrackAuthRedirectUrl$trimmed';
  } else if (looksLikeAuthCallbackLink(trimmed)) {
    candidate = '$subtrackAuthRedirectUrl?$trimmed';
  } else {
    return null;
  }

  final uri = Uri.tryParse(candidate);
  if (uri == null) return null;

  final params = <String, String>{...uri.queryParameters};
  if (uri.fragment.isNotEmpty) {
    final frag = uri.fragment.startsWith('?')
        ? uri.fragment.substring(1)
        : uri.fragment;
    try {
      params.addAll(Uri.splitQueryString(frag));
    } on FormatException {
      // Ignore malformed fragments.
    }
  }

  String? nonEmpty(String key) {
    final v = params[key]?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  final parsed = ParsedAuthCallback(
    uri: uri,
    accessToken: nonEmpty('access_token'),
    refreshToken: nonEmpty('refresh_token'),
    expiresIn: int.tryParse(nonEmpty('expires_in') ?? ''),
    tokenType: nonEmpty('token_type'),
    code: nonEmpty('code'),
    tokenHash: nonEmpty('token_hash'),
    token: nonEmpty('token'),
    type: nonEmpty('type'),
    email: nonEmpty('email'),
    errorCode: nonEmpty('error_code') ?? nonEmpty('error'),
    errorDescription: nonEmpty('error_description'),
  );

  if (!parsed.hasAuthPayload && !parsed.hasError) {
    return null;
  }
  return parsed;
}
