import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/account_repository.dart';
import '../../data/repositories/reader_service.dart';
import '../../data/repositories/subscription_repository.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/field_conflict.dart';
import '../../domain/entities/login_spec.dart';
import '../../domain/entities/platform.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/subscription_snapshot.dart';
import '../../domain/entities/subscription_view.dart';
import 'read_failure.dart';

/// One screen of the read flow (docs/design/04 §4).
sealed class ReadFlowStep {
  const ReadFlowStep();
}

/// ① 说明页.
final class IntroStep extends ReadFlowStep {
  const IntroStep();
}

/// Waiting for `prepareLogin`.
final class PreparingStep extends ReadFlowStep {
  const PreparingStep();
}

/// ② 内嵌网页登录. [attempt] changes on「重新登录」to rebuild the web view.
final class LoginStep extends ReadFlowStep {
  const LoginStep(this.spec, {this.attempt = 0});
  final LoginSpec spec;
  final int attempt;
}

/// ③ 读取中: [stage] 0 验证登录, 1 打开账单页, 2 解析订阅.
final class ReadingStep extends ReadFlowStep {
  const ReadingStep(this.stage);
  final int stage;
}

/// ④ 确认结果. [previous] is the account's current subscription, if any
/// ("与之前相比").
final class ConfirmStep extends ReadFlowStep {
  const ConfirmStep(this.snapshot, {this.previous});
  final SubscriptionSnapshot snapshot;
  final SubscriptionView? previous;
}

/// Saved; [conflicts] are manual values that differ from the read ones.
final class SavedStep extends ReadFlowStep {
  const SavedStep(this.conflicts);
  final List<FieldConflict> conflicts;
}

/// ⑤ 失败与降级.
final class FailedStep extends ReadFlowStep {
  const FailedStep(this.failure);
  final ReadFailure failure;
}

/// State machine behind `ReadFlowPage`. Talks only to the §13 interfaces.
class ReadFlowController extends ChangeNotifier {
  ReadFlowController({
    required this._reader,
    required this._accounts,
    required this._subscriptions,
    required this.platform,
    this._account,
    required this._showIntro,
    this.readTimeout = const Duration(seconds: 30),
    this.stageDelay = const Duration(milliseconds: 800),
  }) : _step = _showIntro ? const IntroStep() : const PreparingStep();

  final ReaderService _reader;
  final AccountRepository _accounts;
  final SubscriptionRepository _subscriptions;
  final Platform platform;
  final bool _showIntro;

  /// Reads slower than this fail with [ReadFailure.timeout] (design: 30 s).
  final Duration readTimeout;

  /// Time between the reading-progress stages.
  final Duration stageDelay;

  Account? _account;
  ReadFlowStep _step;
  bool _disposed = false;
  bool _cancelled = false;
  bool _createdHere = false;
  int _run = 0;
  Timer? _stageTimer;
  Timer? _timeoutTimer;

  /// Whether this flow started with an intro step (determines whether
  /// cancelling from [LoginStep] steps back to [IntroStep]).
  bool get showIntro => _showIntro;

  /// The account being connected; null until created from the intro.
  Account? get account => _account;

  /// Whether the account was created by this flow (discarded on cancel).
  bool get createdAccount => _createdHere;

  ReadFlowStep get step => _step;

  set _set(ReadFlowStep s) {
    if (_disposed || _cancelled) return;
    _step = s;
    notifyListeners();
  }

  /// Synchronously cancels any in-flight prepare/read work so late
  /// completions are ignored and navigation exits immediately.
  void cancel() {
    _cancelled = true;
    _run++;
    _stageTimer?.cancel();
    _timeoutTimer?.cancel();
  }

  /// Starts the flow: shows the intro, or goes straight to the login page.
  Future<void> start() async {
    if (!_showIntro) await _prepare();
  }

  /// 「继续登录」 on the intro. Creates the account first when the flow
  /// was opened for a new one ([label] required then).
  Future<void> continueFromIntro({String? label}) async {
    if (_disposed || _cancelled) return;
    if (_account == null) {
      final created = await _accounts.create(
        platformId: platform.id,
        label: label!.trim(),
      );
      _account = created;
      _createdHere = true;
      if (_disposed || _cancelled) {
        unawaited(discardCreatedAccount().catchError((Object _) {}));
        return;
      }
    }
    await _prepare();
  }

  Future<void> _prepare() async {
    if (_disposed || _cancelled) return;
    final run = ++_run;
    _set = const PreparingStep();
    try {
      final spec = await _reader.prepareLogin(_account!.id);
      if (_disposed || _cancelled || run != _run) return;
      _set = LoginStep(spec);
    } on Object catch (_) {
      if (_disposed || _cancelled || run != _run) return;
      _set = const FailedStep(ReadFailure.loginUnavailable);
    }
  }

  /// 「重新登录」: reload the login page (new web view).
  Future<void> relogin() async {
    if (_disposed || _cancelled) return;
    final s = _step;
    if (s is LoginStep) {
      _set = LoginStep(s.spec, attempt: s.attempt + 1);
    } else {
      await _prepare();
    }
  }

  /// 「返回」on the login page: back to the intro, or false when the page
  /// should close immediately.
  bool cancelLogin() {
    _run++;
    _stageTimer?.cancel();
    if (!_showIntro) return false;
    _set = const IntroStep();
    return true;
  }

  /// Login detected (rule) or confirmed with「完成」: read now.
  Future<void> read() async {
    if (_disposed || _cancelled) return;
    final run = ++_run;
    _stageTimer?.cancel();
    _timeoutTimer?.cancel();
    _set = const ReadingStep(1);
    _stageTimer = Timer(stageDelay, () {
      if (!_disposed && !_cancelled && run == _run && _step is ReadingStep) {
        _set = const ReadingStep(2);
      }
    });
    ReadFlowStep next;
    try {
      final result = await _refreshWithCancellableTimeout(_account!.id);
      if (_disposed || _cancelled || run != _run) {
        _stageTimer?.cancel();
        _timeoutTimer?.cancel();
        return;
      }
      next = switch (result) {
        ReadOk(:final snapshot) => ConfirmStep(
          snapshot,
          previous: await _previous(),
        ),
        ReadNoSubscription() => const FailedStep(ReadFailure.noSubscription),
        ReadNeedsLogin() => const FailedStep(ReadFailure.needsLogin),
        ReadRuleError() => const FailedStep(ReadFailure.ruleError),
        ReadUnsupported() => const FailedStep(ReadFailure.unsupported),
      };
    } on Object catch (_) {
      next = const FailedStep(ReadFailure.timeout);
    }
    _stageTimer?.cancel();
    _timeoutTimer?.cancel();
    if (!_disposed && !_cancelled && run == _run) _set = next;
  }

  Future<ReadResult> _refreshWithCancellableTimeout(String accountId) {
    final completer = Completer<ReadResult>();
    _timeoutTimer = Timer(readTimeout, () {
      if (!completer.isCompleted) {
        completer.completeError(TimeoutException('read timeout', readTimeout));
      }
    });
    _reader
        .refresh(accountId)
        .then(
          (value) {
            _timeoutTimer?.cancel();
            if (!completer.isCompleted) completer.complete(value);
          },
          onError: (Object error, StackTrace stack) {
            _timeoutTimer?.cancel();
            if (!completer.isCompleted) completer.completeError(error, stack);
          },
        );
    return completer.future;
  }

  Future<SubscriptionView?> _previous() async {
    final views = await _subscriptions.watchHome().first;
    return views.where((v) => v.account.id == _account!.id).firstOrNull;
  }

  /// 「保存」: applies [snapshot] (read values plus what the user filled
  /// in for missing fields). Returns the conflicts, also shown as
  /// [SavedStep].
  Future<List<FieldConflict>> save(SubscriptionSnapshot snapshot) async {
    final conflicts = await _reader.applySnapshot(_account!.id, snapshot);
    _createdHere = false;
    _set = SavedStep(conflicts);
    return conflicts;
  }

  /// The account's first subscription after saving (for「修改后保存」).
  Future<String?> savedSubscriptionId() async =>
      (await _previous())?.subscription.id;

  /// Keeps the account although nothing was read (「仍保存账号」,
  /// 「手动填写」).
  void keepAccount() => _createdHere = false;

  /// Deletes the account when this flow created it and the user left
  /// without keeping it (also clears its local web session, §13).
  /// Safe to invoke fire-and-forget after [dispose].
  Future<void> discardCreatedAccount() async {
    if (!_createdHere) return;
    _createdHere = false;
    final id = _account?.id;
    if (id == null) return;
    await _accounts.delete(id);
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelled = true;
    _stageTimer?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }
}
