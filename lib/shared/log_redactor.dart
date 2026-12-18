/// Strips credentials and personal data from log text (§0, §12): bearer
/// tokens, JWTs, cookie / authorization headers, password-like key=value
/// pairs and e-mail addresses.
abstract final class LogRedactor {
  static const mask = '***';

  static final List<(RegExp, String Function(Match))> _rules = [
    // Authorization: Bearer xxx / Basic xxx
    (
      RegExp(r'\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]+', caseSensitive: false),
      (m) => '${m[1]} $mask',
    ),
    // Cookie / Set-Cookie / Authorization header values up to end of line.
    (
      RegExp(
        r'\b(cookie|set-cookie|authorization)(\s*[:=]\s*)[^\r\n]+',
        caseSensitive: false,
      ),
      (m) => '${m[1]}${m[2]}$mask',
    ),
    // JSON or query style secrets: "password": "x", token=x, ...
    (
      RegExp(
        r'''(["']?\b(?:password|passwd|pwd|secret|token|access_?token|refresh_?token|id_?token|api_?key|publishable_?key|session(?:_?key)?|otp|code)\b["']?\s*[:=]\s*)("[^"]*"|'[^']*'|[^\s,;&}]+)''',
        caseSensitive: false,
      ),
      (m) => '${m[1]}$mask',
    ),
    // Supabase API keys (publishable / secret prefix).
    (RegExp(r'\bsb_(?:publishable|secret)_[A-Za-z0-9_-]+'), (_) => mask),
    // OpenAI / DeepSeek style sk- API keys.
    (RegExp(r'\bsk-[A-Za-z0-9_-]{8,}'), (_) => mask),
    // Private subscription URLs (strip path & query tokens while keeping host).
    (
      RegExp(
        r'(https?://[^/\s?#]+)/(?:api/v1/client/)?(?:subscribe|sub|link)/[^\s?#]+(?:\?[^\s#]*)?',
        caseSensitive: false,
      ),
      (m) => '${m[1]}/$mask',
    ),
    // JWT-shaped strings.
    (
      RegExp(r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
      (_) => mask,
    ),
    // E-mail addresses.
    (
      RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
      (_) => '<email>',
    ),
  ];

  static String redact(String input) {
    var out = input;
    for (final (pattern, replace) in _rules) {
      out = out.replaceAllMapped(pattern, replace);
    }
    return out;
  }
}
