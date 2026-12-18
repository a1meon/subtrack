import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/subscription_snapshot.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../settings/reminder_controller.dart';
import '../read_failure.dart';
import '../read_flow_controller.dart';
import '../read_flow_result.dart';
import 'login_view.dart';
import 'read_confirm_view.dart';
import 'read_intro_view.dart';
import 'read_result_views.dart';
import 'reading_view.dart';

/// [DeviceSettingsStore] key: platforms whose intro the user hid
/// (`{"platforms": ["chatgpt", …]}`).
const readIntroHiddenKey = 'readIntroHidden';

/// Read flow (docs/design/04 §4): intro → login web view → reading →
/// confirm, with the failure states. Pops a [ReadFlowResult].
class ReadFlowPage extends ConsumerStatefulWidget {
  const ReadFlowPage({
    super.key,
    required this.platformId,
    this.accountId,
    this.relogin = false,
  });

  final String platformId;

  /// null = connect a new account (the intro asks for its label).
  final String? accountId;

  /// 「重新登录」: skip the intro.
  final bool relogin;

  @override
  ConsumerState<ReadFlowPage> createState() => _ReadFlowPageState();
}

class _ReadFlowPageState extends ConsumerState<ReadFlowPage> {
  ReadFlowController? _controller;
  Platform? _platform;
  List<Account> _siblings = const [];
  bool _missing = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    // Read before the first await: the page may be closed while loading.
    final accounts = ref.read(accountRepositoryProvider);
    final settings = ref.read(deviceSettingsStoreProvider);
    final platforms = await ref
        .read(platformRepositoryProvider)
        .watchAll()
        .first;
    final platform = platforms
        .where((p) => p.id == widget.platformId)
        .firstOrNull;
    final siblings = await accounts.watchByPlatform(widget.platformId).first;
    final account = siblings.where((a) => a.id == widget.accountId).firstOrNull;
    final hidden = await settings.watchJson(readIntroHiddenKey).first;
    if (!mounted) return;
    if (platform == null || (widget.accountId != null && account == null)) {
      setState(() => _missing = true);
      return;
    }
    final introHidden =
        (hidden?['platforms'] as List?)?.contains(platform.id) ?? false;
    final controller = ReadFlowController(
      reader: ref.read(readerServiceProvider),
      accounts: accounts,
      subscriptions: ref.read(subscriptionRepositoryProvider),
      platform: platform,
      account: account,
      showIntro: account == null || !(widget.relogin || introHidden),
    )..addListener(() => setState(() {}));
    setState(() {
      _platform = platform;
      _siblings = siblings;
      _controller = controller;
    });
    await controller.start();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _exit(ReadFlowExit exit, {String? subscriptionId}) {
    final c = _controller;
    if (c != null && exit != ReadFlowExit.closed) c.keepAccount();
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop(
        ReadFlowResult(
          exit,
          accountId: c?.account?.id,
          subscriptionId: subscriptionId,
        ),
      );
    } else {
      context.go(Routes.home);
    }
  }

  Future<void> _hideIntro() async {
    final store = ref.read(deviceSettingsStoreProvider);
    final json = await store.watchJson(readIntroHiddenKey).first;
    final list = {...?(json?['platforms'] as List?)?.cast<String>()};
    await store.putJson(readIntroHiddenKey, {
      'platforms': {...list, _platform!.id}.toList(),
    });
  }

  Future<void> _guard(Future<void> Function() body) async {
    setState(() => _busy = true);
    try {
      await body();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save(SubscriptionSnapshot s, {required bool edit}) =>
      _guard(() async {
        final c = _controller!;
        final isNewSubscription =
            c.step is ConfirmStep && (c.step as ConfirmStep).previous == null;
        final permission = isNewSubscription
            ? ref.read(notificationPermissionProvider.notifier)
            : null;
        final conflicts = await c.save(s);
        if (permission != null && mounted) {
          await permission.ensureIfNeeded();
        }
        if (!mounted) return;
        if (edit) {
          final id = await c.savedSubscriptionId();
          if (!mounted) return;
          _exit(ReadFlowExit.editAfter, subscriptionId: id);
        } else if (conflicts.isEmpty) {
          _exit(ReadFlowExit.saved);
        }
      });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = _controller;
    final platform = _platform;
    final step = c?.step;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && result == null) unawaited(c?.discardCreatedAccount());
      },
      child: Material(
        color: t.colors.bgCanvas,
        child: SafeArea(
          bottom: false,
          child: switch (step) {
            _ when _missing => _Frame(
              title: '连接账号',
              onClose: _close,
              child: const EmptyState(
                icon: Icons.link_off_rounded,
                title: '找不到这个账号',
                message: '它可能已被删除。',
              ),
            ),
            null => const Center(child: CircularProgressIndicator()),
            LoginStep(:final spec, :final attempt) => LoginView(
              key: ValueKey(attempt),
              platform: platform!,
              spec: spec,
              accountId: c!.account?.id,
              onCancel: () {
                if (!c.cancelLogin()) unawaited(_close());
              },
              onLoggedIn: () => unawaited(c.read()),
              onRelogin: () => unawaited(c.relogin()),
              onManual: () => _exit(ReadFlowExit.manual),
            ),
            _ => _Frame(
              title: '连接 ${platform!.name}',
              onClose: _close,
              child: _body(step, c!, platform),
            ),
          },
        ),
      ),
    );
  }

  Widget _body(ReadFlowStep step, ReadFlowController c, Platform platform) =>
      switch (step) {
        IntroStep() => ReadIntroView(
          platform: platform,
          account: c.account,
          siblings: _siblings,
          busy: _busy,
          onContinue: ({label, required hideIntro}) => _guard(() async {
            if (hideIntro) await _hideIntro();
            await c.continueFromIntro(label: label);
          }),
        ),
        PreparingStep() => const Center(child: CircularProgressIndicator()),
        ReadingStep(:final stage) => ReadingView(
          platform: platform,
          stage: stage,
        ),
        ConfirmStep(:final snapshot, :final previous) => ReadConfirmView(
          snapshot: snapshot,
          previous: previous,
          busy: _busy,
          onSave: (s) => _save(s, edit: false),
          onEditAfter: (s) => _save(s, edit: true),
        ),
        SavedStep(:final conflicts) => ReadSavedView(
          conflicts: conflicts,
          onDone: () => _exit(ReadFlowExit.saved),
        ),
        FailedStep(:final failure) => ReadFailureView(
          failure: failure,
          platformName: platform.name,
          onRetry: () => unawaited(
            failure == ReadFailure.loginUnavailable ? c.relogin() : c.read(),
          ),
          onRelogin: () => unawaited(c.relogin()),
          onManual: () => _exit(ReadFlowExit.manual),
          onClose: () => unawaited(_close()),
          onKeepAccount: () => _exit(ReadFlowExit.keptAccount),
        ),
        LoginStep() => const SizedBox.shrink(),
      };

  /// Leaves without keeping anything; drops an account created here.
  Future<void> _close() async {
    await _controller?.discardCreatedAccount();
    if (mounted) _exit(ReadFlowExit.closed);
  }
}

/// Title bar with a close button over [child] (all steps but the login
/// page, which has its own bar).
class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.onClose,
    required this.child,
  });

  final String title;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(horizontal: t.space.s2),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: t.colors.borderDefault)),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: '关闭',
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: t.text.headline,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
