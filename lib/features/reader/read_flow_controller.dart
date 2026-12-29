import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/account_repository.dart';
import '../../data/repositories/reader_service.dart';
import '../../data/repositories/subscription_repository.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/account_label.dart';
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

/// Waiting for an actual reader result.
final class ReadingStep extends ReadFlowStep {
  const ReadingStep();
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

/// Progress of the automatic read behind the visible login page.
enum AutoRead {
  idle,
  running,

  /// The reader found no valid session yet; the user keeps signing in.
  notLoggedIn,

  /// A session answered, but without a paid subscription.
  noSubscription,

  /// The read failed for another reason (rule, network).
  failed,
}

/// State machine behind `ReadFlowPage`. Talks only to the §13 interfaces.
class ReadFlowController extends ChangeNotifier {
  ReadFlowController({
    required this._reader,
    required this._accounts,
    required this._subscriptions,
    required this.platform,
    this._account,
    this.unfinished = const [],
    required this._showIntro,
    this.readTimeout = const Duration(seconds: 30),
  }) : _step = _showIntro ? const IntroStep() : const PreparingStep();

  final ReaderService _reader;
  final AccountRepository _accounts;
  final SubscriptionRepository _subscriptions;
  final Platform platform;
  final bool _showIntro;

  /// Accounts of an interrupted login, picked up again by label instead of
  /// creating a second one. Never deleted on cancel.
  final List<Account> unfinished;

  /// Reads slower than this fail with [ReadFailure.timeout] (design: 30 s).
  final Duration readTimeout;

  Account? _account;
  ReadFlowStep _step;
  bool _disposed = false;
  bool _cancelled = false;
  bool _createdHere = false;
  int _run = 0;
  Timer? _timeoutTimer;
  AutoRead _autoRead = AutoRead.idle;
  Future<ReadResult>? _inFlight;

  /// Whether this flow started with an intro step (determines whether
  /// cancelling from [LoginStep] steps back to [IntroStep]).
  bool get showIntro => _showIntro;

  /// The account being connected; null until created from the intro.
  Account? get account => _account;

  /// Whether the account was created by this flow (discarded on cancel).
  bool get createdAccount => _createdHere;

  ReadFlowStep get step => _step;

  /// See [tryAutoRead].
  AutoRead get autoRead => _autoRead;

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
    _timeoutTimer?.cancel();
  }

  /// Starts the flow: shows the intro, or goes straight to the login page.
  Future<void> start() async {
    if (!_showIntro) await _prepare();
  }

  /// 「继续登录」 on the intro. Creates the account first when the flow
  /// was opened for a new one (a blank [label] gets an automatic one).
  Future<void> continueFromIntro({String? label}) async {
    if (_disposed || _cancelled) return;
    final named = label?.trim() ?? '';
    List<Account> live = const [];
    if (_account == null) {
      live = await _accounts.watchByPlatform(platform.id).first;
      if (_disposed || _cancelled) return;
      _account = live
          .where(
            (a) =>
                (named.isEmpty
                    ? AccountLabel.isAutomatic(a.label)
                    : a.label == named) &&
                unfinished.any((u) => u.id == a.id) &&
                !isDiscarding(a.id),
          )
          .firstOrNull;
    }
    if (_account == null) {
      final created = await _accounts.create(
        platformId: platform.id,
        label: named.isEmpty
            ? AccountLabel.next(live.map((a) => a.label))
            : named,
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
      _autoRead = AutoRead.idle;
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
      _run++;
      _autoRead = AutoRead.idle;
      _set = LoginStep(s.spec, attempt: s.attempt + 1);
    } else {
      await _prepare();
    }
  }

  /// 「返回」on the login page: back to the intro, or false when the page
  /// should close immediately.
  bool cancelLogin() {
    _run++;
    if (!_showIntro) return false;
    _set = const IntroStep();
    return true;
  }

  /// Reads in the background while the login page stays on screen. A URL
  /// is only the trigger: the page moves on solely when the reader returned
  /// real subscription data; every other result leaves the user in place.
  Future<void> tryAutoRead() async {
    if (_disposed || _cancelled || _step is! LoginStep) return;
    if (_autoRead == AutoRead.running) return;
    final run = _run;
    bool stale() =>
        _disposed || _cancelled || run != _run || _step is! LoginStep;
    _autoRead = AutoRead.running;
    notifyListeners();
    try {
      final result = await _refresh(_account!.id);
      if (stale()) return;
      if (result case ReadOk(:final snapshot)) {
        final previous = await _previous();
        if (stale()) return;
        _autoRead = AutoRead.idle;
        _set = ConfirmStep(snapshot, previous: previous);
        return;
      }
      _autoRead = switch (result) {
        ReadNeedsLogin() => AutoRead.notLoggedIn,
        ReadNoSubscription() => AutoRead.noSubscription,
        _ => AutoRead.failed,
      };
    } on Object catch (_) {
      if (stale()) return;
      _autoRead = AutoRead.failed;
    }
    notifyListeners();
  }

  /// Reads on request and shows the outcome, whatever it is.
  Future<void> read() async {
    if (_disposed || _cancelled || _step is ReadingStep) return;
    final run = ++_run;
    _autoRead = AutoRead.idle;
    _set = const ReadingStep();
    ReadFlowStep next;
    try {
      final joined = _inFlight != null;
      var result = await _refresh(_account!.id);
      if (_disposed || _cancelled || run != _run) return;
      // An automatic read may have started before the login finished.
      if (joined && result is ReadNeedsLogin) {
        result = await _refresh(_account!.id);
        if (_disposed || _cancelled || run != _run) return;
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
    if (!_disposed && !_cancelled && run == _run) _set = next;
  }

  /// Joins a running read: one web session is never read twice at once.
  Future<ReadResult> _refresh(String accountId) {
    final running = _inFlight;
    if (running != null) return running;
    late final Future<ReadResult> started;
    started = _refreshWithCancellableTimeout(accountId).whenComplete(() {
      if (identical(_inFlight, started)) _inFlight = null;
    });
    return _inFlight = started;
  }

  Future<ReadResult> _refreshWithCancellableTimeout(String accountId) {
    final completer = Completer<ReadResult>();
    _timeoutTimer?.cancel();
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

  /// Accounts whose deletion by a closed flow has not finished yet.
  static final _discarding = <String>{};
  static bool isDiscarding(String accountId) => _discarding.contains(accountId);

  /// Keeps the account although nothing was read (「仍保存账号」).
  void keepAccount() => _createdHere = false;

  /// Deletes the account when this flow created it and the user left
  /// without keeping it (also clears its local web session, §13).
  /// Safe to invoke fire-and-forget after [dispose].
  Future<void> discardCreatedAccount() async {
    if (!_createdHere) return;
    _createdHere = false;
    final id = _account?.id;
    if (id == null) return;
    _discarding.add(id);
    try {
      await _accounts.delete(id);
    } finally {
      _discarding.remove(id);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelled = true;
    _timeoutTimer?.cancel();
    super.dispose();
  }
}
