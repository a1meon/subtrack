import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthResponse;

import '../app/env.dart';

// Kept separate from SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY. Those
// activate the data client, auth persistence, realtime and cloud sync.
const _authOrigin = String.fromEnvironment('SUBTRACK_MAC_AUTH_ORIGIN');
const _publicKey = String.fromEnvironment('SUBTRACK_MAC_AUTH_PUBLIC_KEY');

const accountCallback = AppEnv.standalonePhone
    ? 'subtrack-ioslocal://auth-callback'
    : 'subtrack-maclocal://auth-callback';

Uri _sendEndpoint(String origin) =>
    Uri.parse('$origin/auth/v1/otp')
        .replace(queryParameters: {'redirect_to': accountCallback});
Uri _exchangeEndpoint(String origin) =>
    Uri.parse('$origin/auth/v1/token?grant_type=pkce');

/// Active requests are never resumed from disk or from a browser session.
class PendingSignIn {
  PendingSignIn(this.email) : _started = DateTime.now(), _verifier = _random();
  final String email;
  final DateTime _started;
  final String _verifier;
  bool _used = false;
  static String _random() {
    final random = Random.secure();
    return base64Url.encode(List.generate(48, (_) => random.nextInt(256)));
  }

  String get challenge => base64Url
      .encode(sha256.convert(ascii.encode(_verifier)).bytes)
      .replaceAll('=', '');
  String? codeFrom(String raw) {
    if (_used ||
        raw.length > 512 ||
        !raw.startsWith('$accountCallback?code=')) {
      return null;
    }
    final code = raw.substring(accountCallback.length + 6);
    return RegExp(r'^[a-zA-Z0-9_-]{20,256}$').hasMatch(code) ? code : null;
  }
}

// app_links is registered by the independent Mac runner. The minimal
// iPhone runner forwards only its dedicated sign-in scheme on its own channel.
final emailLinksProvider = Provider<Stream<String>>((ref) {
  const events = EventChannel(
    AppEnv.standalonePhone
        ? 'app.subtrack.local/email'
        : 'com.llfbandit.app_links/events',
  );
  return events
      .receiveBroadcastStream()
      .where((e) => e is String)
      .cast<String>();
});

enum EmailProblem implements Exception {
  unavailable,
  invalid,
  expired,
  offline,
  limited,
  unknown,
  account,
}

typedef AuthReply = Map<String, dynamic>;
typedef AuthPost = Future<AuthReply> Function(
  Uri endpoint,
  Map<String, Object> body,
);

final macLoginEnabled =
    AppEnv.standalone &&
    RegExp(r'^https://[a-z0-9]+\.supabase\.co$').hasMatch(_authOrigin) &&
    _publicKey.startsWith('sb_publishable_');

/// Block general HTTP throughout this build. The only exception uses its
/// own short-lived client for an explicit email sign-in step. It cannot
/// follow redirects, refresh sessions or access a data endpoint.
final class MacLoginNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException('Network disabled in standalone build');

  Future<AuthReply> _post(Uri endpoint, Map<String, Object> body) async {
    if (!macLoginEnabled ||
        !{
          _sendEndpoint(_authOrigin).toString(),
          '$_authOrigin/auth/v1/verify',
          _exchangeEndpoint(_authOrigin).toString(),
        }.contains(endpoint.toString())) {
      throw EmailProblem.unavailable;
    }
    final client = super.createHttpClient(null)
      ..connectionTimeout = const Duration(seconds: 10)
      ..autoUncompress = true;
    try {
      Future<AuthReply> request() async {
        final req = await client.postUrl(endpoint);
        req.followRedirects = false;
        req.headers
          ..contentType = ContentType.json
          ..set('apikey', _publicKey);
        req.add(utf8.encode(jsonEncode(body)));
        final res = await req.close();
        if (res.statusCode == 429) throw EmailProblem.limited;
        if (res.statusCode >= 500) throw EmailProblem.offline;
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw endpoint.path.endsWith('/otp')
              ? EmailProblem.account
              : EmailProblem.expired;
        }
        if (endpoint.path.endsWith('/otp')) return {};
        final raw = await utf8.decoder.bind(res).join();
        return jsonDecode(raw) as AuthReply;
      }

      return await request().timeout(const Duration(seconds: 20));
    } on EmailProblem {
      rethrow;
    } on IOException {
      throw EmailProblem.offline;
    } on TimeoutException {
      throw EmailProblem.offline;
    } on Object {
      throw EmailProblem.unknown;
    } finally {
      client.close(force: true);
    }
  }
}

final macEmailApiProvider = Provider<MacEmailApi>(
  (ref) => MacEmailApi(origin: _authOrigin, post: MacLoginNetwork()._post),
);

/// Only the verified address and its expiry survive the request. Never give
/// access/refresh tokens to a widget, SQLite, logs, a browser or SyncEngine.
class MacEmailApi {
  const MacEmailApi({required this.origin, required this.post});
  final String origin;
  final AuthPost post;

  Future<PendingSignIn> requestCode(String email) async {
    final pending = PendingSignIn(email);
    await post(_sendEndpoint(origin), {
      'email': email,
      'create_user': false,
      'code_challenge': pending.challenge,
      'code_challenge_method': 's256',
    });
    return pending;
  }

  Future<Duration> finish(PendingSignIn pending, String raw) async {
    final code = pending.codeFrom(raw);
    if (code == null) throw EmailProblem.invalid;
    if (DateTime.now().difference(pending._started) >
        const Duration(minutes: 15)) {
      throw EmailProblem.expired;
    }
    pending._used = true;
    final reply = await post(_exchangeEndpoint(origin), {
      'auth_code': code,
      'code_verifier': pending._verifier,
    });
    return _lifetime(pending.email, reply);
  }

  Map<String, Object> _challenge(String email, String input) {
    final raw = input.trim();
    final code = raw.replaceAll(RegExp(r'[\s-]'), '');
    if (RegExp(r'^\d{6,10}$').hasMatch(code)) {
      return {'type': 'email', 'email': email, 'token': code};
    }
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.origin != origin ||
        uri.hasFragment ||
        uri.path != '/auth/v1/verify') {
      throw EmailProblem.invalid;
    }
    final params = uri.queryParametersAll;
    final types = params['type'] ?? const [];
    final tokens = [...?params['token_hash'], ...?params['token']];
    if (types.length != 1 ||
        !const {'email', 'magiclink'}.contains(types.single) ||
        tokens.length != 1 ||
        !RegExp(r'^[A-Za-z0-9_-]{20,256}$').hasMatch(tokens.single)) {
      throw EmailProblem.invalid;
    }
    // Only the original project can verify the one-time proof. Never follow
    // the pasted link, redirect_to, or accept an imported browser session.
    return {'type': 'email', 'token_hash': tokens.single};
  }

  Future<Duration> verify(String email, String input) async {
    final reply = await post(
      Uri.parse('$origin/auth/v1/verify'),
      _challenge(email, input),
    );
    return _lifetime(email, reply);
  }

  Duration _lifetime(String email, AuthReply reply) {
    try {
      final session = AuthResponse.fromJson(reply).session;
      final lifetime = session?.expiresIn ?? 0;
      if (session == null ||
          session.user.id.isEmpty ||
          session.user.email?.trim().toLowerCase() != email ||
          session.accessToken.isEmpty ||
          lifetime <= 0) {
        throw EmailProblem.expired;
      }
      return Duration(seconds: lifetime.clamp(1, 3600));
    } on Object {
      throw EmailProblem.expired;
    }
  }
}

final macAccountProvider = NotifierProvider<MacAccount, String?>(
  MacAccount.new,
);

class MacAccount extends Notifier<String?> {
  Timer? _expiry;
  @override
  String? build() {
    ref.onDispose(() => _expiry?.cancel());
    return null;
  }

  void authenticated(String email, Duration duration) {
    _expiry?.cancel();
    state = email;
    _expiry = Timer(duration, signOut);
  }

  void signOut() {
    _expiry?.cancel();
    state = null;
  }
}
