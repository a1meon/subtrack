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

final _otpPattern = RegExp(r'^\d{6}$');

/// Validates a 6-digit numeric OTP code. Returns a Chinese error message or
/// `null`.
String? validateOtpCode(String raw) {
  final code = normalizeOtpCode(raw);
  if (code.isEmpty) return '请输入 6 位验证码';
  if (!_otpPattern.hasMatch(code)) return '请输入 6 位数字验证码';
  return null;
}
