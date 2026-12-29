import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/supabase_client.dart';
import '../data/repositories/device_settings_store.dart';
import 'di.dart';
import 'env.dart';

/// Signing in on this Mac by opening the email on any device.
///
/// The email link goes to the `login-relay` Edge Function, which keeps the
/// one-time code until this Mac collects it. Only this Mac has the PKCE
/// verifier, so the code is useless to anyone else.
@immutable
class LoginRelayRequest {
  const LoginRelayRequest({
    required this.id,
    required this.startedAt,
    this.email,
    this.code,
  });

  static LoginRelayRequest? fromJson(Map<String, Object?>? json) {
    final id = json?['id'];
    final at = DateTime.tryParse('${json?['startedAt']}');
    if (id is! String || !_id.hasMatch(id) || at == null) return null;
    return LoginRelayRequest(id: id, startedAt: at);
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');

  final String id;
  final DateTime startedAt;

  /// Kept in memory only, to restore the waiting page.
  final String? email;

  /// Set once the link was opened somewhere.
  final String? code;

  /// Shown here and in the browser that opened the link. The Edge Function
  /// computes the same number.
  String get number =>
      '${1000 + int.parse(id.substring(0, 8), radix: 16) % 9000}';

  /// The email itself is valid for an hour.
  bool expired(DateTime now) =>
      now.difference(startedAt).abs() >= const Duration(hours: 1);

  Map<String, Object?> toJson() => {
    'id': id,
    'startedAt': startedAt.toUtc().toIso8601String(),
  };
}

/// Returns the code for a request id, or null while nobody opened the link.
typedef LoginRelayCollector = Future<String?> Function(String id);

final loginRelayEnabledProvider = Provider<bool>(
  (ref) =>
      AppEnv.standaloneMac &&
      AppEnv.hasSupabase &&
      !ref.watch(useFakeDataProvider),
);

final loginRelayCollectorProvider = Provider<LoginRelayCollector>(
  (ref) => (id) async {
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return null;
    final response = await client.functions.invoke(
      'login-relay',
      body: {'request': id},
    );
    final data = response.data;
    final code = data is Map ? data['code'] : null;
    return code is String && code.isNotEmpty ? code : null;
  },
);

final loginRelayProvider = NotifierProvider<LoginRelay, LoginRelayRequest?>(
  LoginRelay.new,
);

class LoginRelay extends Notifier<LoginRelayRequest?> {
  static const _key = 'login_relay_request';

  Timer? _timer;
  String? _nextId;

  bool get _enabled => ref.read(loginRelayEnabledProvider);
  DateTime get _now => ref.read(clockProvider).now();
  DeviceSettingsStore get _store => ref.read(deviceSettingsStoreProvider);

  @override
  LoginRelayRequest? build() {
    ref.onDispose(() => _timer?.cancel());
    if (_enabled) unawaited(_resume());
    return null;
  }

  /// A request sent before the app was restarted still counts.
  Future<void> _resume() async {
    try {
      final saved = LoginRelayRequest.fromJson(
        await _store.watchJson(_key).first,
      );
      if (!ref.mounted || state != null || saved == null) return;
      if (saved.expired(_now)) return;
      state = saved;
      _schedule();
    } on Object {
      // Nothing to resume.
    }
  }

  /// The address for the next email, or null to use the app's own scheme.
  String? newRedirect() {
    if (!_enabled) return null;
    final random = Random.secure();
    final id = [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    _nextId = id;
    final base = AppEnv.supabaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    return '$base/functions/v1/login-relay/$id';
  }

  /// The email was sent: wait for its link. Replaces an older request, whose
  /// link stopped working with the new email.
  void start(String email) {
    final id = _nextId;
    if (id == null) return;
    _nextId = null;
    state = LoginRelayRequest(id: id, startedAt: _now, email: email);
    unawaited(_save(state!.toJson()));
    _schedule();
  }

  /// Signed in, or the user went back.
  void stop() {
    _timer?.cancel();
    _nextId = null;
    if (state == null) return;
    state = null;
    unawaited(_save(null));
  }

  Future<void> _save(Map<String, Object?>? json) async {
    try {
      await _store.putJson(_key, json);
    } on Object {
      // Only needed to survive a restart.
    }
  }

  void _schedule() {
    _timer?.cancel();
    final request = state;
    if (request == null) return;
    final waited = _now.difference(request.startedAt);
    _timer = Timer(
      waited < const Duration(minutes: 3)
          ? const Duration(seconds: 3)
          : const Duration(seconds: 10),
      () => unawaited(_poll(request)),
    );
  }

  Future<void> _poll(LoginRelayRequest request) async {
    if (request.expired(_now)) return stop();
    String? code;
    try {
      code = await ref
          .read(loginRelayCollectorProvider)(request.id)
          .timeout(const Duration(seconds: 15));
    } on Object {
      // Offline or a server hiccup: keep waiting.
    }
    if (!ref.mounted || state?.id != request.id) return;
    if (code == null) return _schedule();
    state = LoginRelayRequest(
      id: request.id,
      startedAt: request.startedAt,
      email: request.email,
      code: code,
    );
  }
}
