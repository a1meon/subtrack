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
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../accounts/accounts_controller.dart';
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

/// Read flow (V2.1 Editorial & Frameless Craft): intro → login web view →
/// reading → confirm, with failure states. Pops a [ReadFlowResult].
///
/// Back / cancel is strictly synchronous (<16ms): native WebView teardown and
/// orphan account cleanup always run asynchronously after popping so slow
/// platform channels can never freeze navigation.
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
  bool _closing = false;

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
    if (!mounted || _closing) return;
    final platform = platforms
        .where((p) => p.id == widget.platformId)
        .firstOrNull;
    final siblings = await accounts.watchByPlatform(widget.platformId).first;
    if (!mounted || _closing) return;
    final account = siblings.where((a) => a.id == widget.accountId).firstOrNull;
    final hidden = await settings.watchJson(readIntroHiddenKey).first;
    if (!mounted || _closing) return;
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
    )..addListener(_onControllerChanged);
    setState(() {
      _platform = platform;
      _siblings = siblings;
      _controller = controller;
    });
    await controller.start();
  }

  void _onControllerChanged() {
    if (mounted && !_closing) setState(() {});
  }

  @override
  void dispose() {
    _closing = true;
    final c = _controller;
    if (c != null) {
      c.removeListener(_onControllerChanged);
      c.dispose();
    }
    super.dispose();
  }

  void _exit(ReadFlowExit exit, {String? subscriptionId}) {
    final c = _controller;
    final discardedNewAccount =
        exit == ReadFlowExit.closed && (c?.createdAccount ?? false);
    if (c != null && exit != ReadFlowExit.closed) c.keepAccount();
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop(
        ReadFlowResult(
          exit,
          accountId: discardedNewAccount ? null : c?.account?.id,
          subscriptionId: subscriptionId,
        ),
      );
    } else {
      GoRouter.maybeOf(context)?.go(Routes.home);
    }
  }

  /// Synchronously cancels active work and pops immediately (<16ms).
  /// Any created orphan account / native session cleanup starts immediately
  /// after popping without awaiting, so navigation never freezes and the DB
  /// soft-delete commits promptly while `SessionWebViewCleaner` retries any
  /// transient `sessionInUse` while the native WebView finishes unmounting.
  void _closeImmediately() {
    if (_closing) return;
    _closing = true;
    final c = _controller;
    c?.cancel();
    final shouldDiscard = c != null && c.createdAccount;
    _exit(ReadFlowExit.closed);
    if (shouldDiscard) {
      unawaited(c.discardCreatedAccount().catchError((Object _) {}));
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
      if (mounted && !_closing) setState(() => _busy = false);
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
        if (permission != null && mounted && !_closing) {
          await permission.ensureIfNeeded();
        }
        if (!mounted || _closing) return;
        if (edit) {
          final id = await c.savedSubscriptionId();
          if (!mounted || _closing) return;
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
    final canStepBackToIntro = step is LoginStep && (c?.showIntro ?? false);

    return PopScope(
      canPop: !canStepBackToIntro,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && canStepBackToIntro) {
          c?.cancelLogin();
          return;
        }
        if (didPop && result == null && !_closing) {
          _closing = true;
          c?.cancel();
          if (c != null && c.createdAccount) {
            unawaited(c.discardCreatedAccount().catchError((Object _) {}));
          }
        }
      },
      child: Material(
        color: t.colors.bgCanvas,
        child: SafeArea(
          bottom: false,
          child: switch (step) {
            _ when _missing => _Frame(
              title: '连接账号',
              onBack: _closeImmediately,
              child: const EmptyState(
                icon: Icons.link_off_rounded,
                title: '找不到这个账号',
                message: '它可能已被删除。',
              ),
            ),
            null => _Frame(
              title: '连接账号',
              onBack: _closeImmediately,
              child: const Center(child: CircularProgressIndicator()),
            ),
            LoginStep(:final spec, :final attempt) => LoginView(
              key: ValueKey(attempt),
              platform: platform!,
              spec: spec,
              accountId: c!.account?.id,
              onCancel: () {
                if (!c.cancelLogin()) _closeImmediately();
              },
              onLoggedIn: () => unawaited(c.read()),
              onRelogin: () => unawaited(c.relogin()),
              onManual: () => _exit(ReadFlowExit.manual),
            ),
            _ => _Frame(
              title: '连接 ${platform!.name}',
              onBack: _closeImmediately,
              child: _body(step, c!, platform),
            ),
          },
        ),
      ),
    );
  }

  Widget _body(ReadFlowStep step, ReadFlowController c, Platform platform) {
    final liveSiblings =
        ref.watch(platformAccountsProvider(widget.platformId)).value ??
        _siblings;
    return switch (step) {
      IntroStep() => ReadIntroView(
        platform: platform,
        account: c.account,
        siblings: liveSiblings,
        busy: _busy,
        onContinue: ({label, required hideIntro}) => _guard(() async {
          if (hideIntro) await _hideIntro();
          await c.continueFromIntro(label: label);
        }),
      ),
      PreparingStep() => _PreparingView(
        platform: platform,
        onCancel: _closeImmediately,
      ),
      ReadingStep(:final stage) => ReadingView(
        platform: platform,
        stage: stage,
        onCancel: _closeImmediately,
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
        onClose: _closeImmediately,
        onKeepAccount: () => _exit(ReadFlowExit.keptAccount),
      ),
      LoginStep() => const SizedBox.shrink(),
    };
  }
}

class _PreparingView extends StatelessWidget {
  const _PreparingView({required this.platform, required this.onCancel});

  final Platform platform;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(t.space.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlatformAvatar(platform: platform, size: 52),
              SizedBox(height: t.space.s4),
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.textPrimary,
                ),
              ),
              SizedBox(height: t.space.s3),
              Text(
                '正在准备 ${platform.name} 登录页…',
                textAlign: TextAlign.center,
                style: t.text.callout.copyWith(color: c.textSecondary),
              ),
              SizedBox(height: t.space.s5),
              AppButton(
                label: '取消并返回',
                variant: AppButtonVariant.secondary,
                onPressed: onCancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// V2.1 Editorial single-layer title bar with a high-sensitivity `‹ 返回`
/// button (`>= 48×44pt`) over [child] for all non-WebView steps.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.title,
    required this.onBack,
    required this.child,
  });

  final String title;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(horizontal: t.space.s2),
          decoration: BoxDecoration(
            color: c.bgCanvas,
            border: Border(
              bottom: BorderSide(
                color: c.borderHairline,
                width: t.isDesktop ? 1 : 0.5,
              ),
            ),
          ),
          child: Row(
            children: [
              TextButton(
                key: const ValueKey('read_flow_back_button'),
                onPressed: onBack,
                style: TextButton.styleFrom(
                  foregroundColor: c.textPrimary,
                  minimumSize: const Size(64, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 15,
                      color: c.textPrimary,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '返回',
                      style: t.text.body.copyWith(
                        fontSize: t.isDesktop ? 13.5 : 15,
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.text.headline.copyWith(
                      fontSize: t.isDesktop ? 14 : 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 64),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
