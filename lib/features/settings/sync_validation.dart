import '../../data/remote/auth_callback_link.dart';

/// Input normalization and validation for the email OTP login flow (F6).
String normalizeSyncEmail(String raw) => raw.trim().toLowerCase();

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Validates a login email address. Returns a Chinese error message or `null`.
String? validateSyncEmail(String raw) {
  final email = normalizeSyncEmail(raw);
  if (email.isEmpty) return '请输入邮箱地址';
  if (!_emailPattern.hasMatch(email)) return '请输入有效的邮箱地址';
  return null;
}

/// Strips spaces and dashes from an OTP input so pasted codes like `123 456`
/// work without friction.
String normalizeOtpCode(String raw) =>
    raw.replaceAll(RegExp(r'[\s\-]'), '').trim();

// Supabase projects may use 6 to 10 digits.
final _otpPattern = RegExp(r'^\d{6,10}$');

/// Validates either a numeric OTP code or a pasted confirmation URL
/// (`subtrack://auth-callback`, `http://localhost:3000/#access_token=...`,
/// or Supabase `/auth/v1/verify?token_hash=...`).
String? validateOtpCode(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '请输入邮件中的验证码或链接';
  if (looksLikeAuthCallbackLink(trimmed)) {
    final parsed = parseAuthCallbackLink(trimmed);
    if (parsed != null && parsed.hasAuthPayload && !parsed.hasError) {
      return null;
    }
    return '确认链接无效或已过期';
  }
  final code = normalizeOtpCode(trimmed);
  if (!_otpPattern.hasMatch(code)) return '验证码不完整，请核对，或粘贴邮件中的链接';
  return null;
}
