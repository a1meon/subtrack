import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../accounts/accounts_controller.dart';
import '../../home/home_controller.dart';
import '../subscription_actions.dart';
import '../subscription_form_model.dart';
import 'editor_top_bar.dart';
import 'method_choice.dart';
import 'open_subscription_editor.dart';
import 'platform_picker.dart';
import 'subscription_form.dart';
import 'subscription_saver.dart';

enum _Step { platform, method, form }

/// Add / edit subscription: platform → method → form when adding, straight to
/// the form when editing. Steps transition via horizontal shared-axis motion
/// (`260ms decel`). ⌘↩ saves, Esc cancels; leaving with unsaved changes asks
/// 「放弃修改？」.
class SubscriptionEditor extends ConsumerStatefulWidget {
  const SubscriptionEditor({
    super.key,
    this.subscriptionId,
    this.platformId,
    this.accountId,
    this.newAccount = false,
  });

  final String? subscriptionId;
  final String? platformId;
  final String? accountId;
  final bool newAccount;

  @override
  ConsumerState<SubscriptionEditor> createState() => _SubscriptionEditorState();
}

class _SubscriptionEditorState extends ConsumerState<SubscriptionEditor> {
  late _Step _step = widget.subscriptionId != null || widget.platformId != null
      ? _Step.form
      : _Step.platform;
  int _stepDirection = 1;
  String? _platformId;
  SubscriptionFormModel? _model;
  Map<FormFieldId, String> _errors = const {};
  bool _saving = false;
  bool _dirty = false;
  bool _methodShown = false;
  bool _accountDefaulted = false;

  bool get _isEdit => widget.subscriptionId != null;

  @override
  void initState() {
    super.initState();
    _platformId = widget.platformId;
  }

  void _setStep(_Step next) {
    _stepDirection = next.index >= _step.index ? 1 : -1;
    _step = next;
  }

  SubscriptionView? _editing(List<SubscriptionView>? views) => views
      ?.where((v) => v.subscription.id == widget.subscriptionId)
      .firstOrNull;

  void _ensureModel(List<SubscriptionView>? views) {
    if (_model != null) return;
    final today = ref.read(clockProvider).today();
    if (_isEdit) {
      final v = _editing(views);
      if (v == null) return;
      _platformId = v.platform.id;
      _model = SubscriptionFormModel.fromSubscription(
        v.subscription,
        today: today,
      );
    } else {
      _model =
          SubscriptionFormModel(today: today, currency: _defaultCurrency(views))
            ..accountId = widget.accountId
            ..newAccount = widget.accountId == null;
    }
  }

  /// Most used currency so far, else CNY.
  static String _defaultCurrency(List<SubscriptionView>? views) {
    final counts = <String, int>{};
    for (final v in views ?? const <SubscriptionView>[]) {
      final c = v.subscription.currency;
      if (c != null) counts[c] = (counts[c] ?? 0) + 1;
    }
    if (counts.isEmpty) return 'CNY';
    return (counts.entries.toList()..sort((a, b) => b.value - a.value))
        .first
        .key;
  }

  void _pickPlatform(Platform p, bool hasAccounts) {
    final canAutoRead = p.supportsWebReader || supportsDirectSecret(p);
    setState(() {
      _platformId = p.id;
      _dirty = true;
      _model = null;
      _accountDefaulted = false;
      _setStep(canAutoRead && !_methodShown ? _Step.method : _Step.form);
    });
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    return showConfirmDialog(
      context,
      title: '放弃修改？',
      message: '已填写的内容不会保存。',
      confirmLabel: '放弃',
      cancelLabel: '继续编辑',
      destructive: true,
    );
  }

  /// Pops the panel/page; opened directly by a deep link it goes home.
  void _close([Object? result]) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop(result);
    } else {
      GoRouter.maybeOf(context)?.go(Routes.home);
    }
  }

  Future<void> _cancel() async {
    if (await _confirmDiscard() && mounted) {
      _dirty = false;
      _close();
    }
  }

  Future<void> _save(Platform platform) async {
    final m = _model;
    if (m == null || _saving) return;
    setState(() => _saving = true);
    final result = await saveSubscription(context, ref, m, platform);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _errors = result.errors;
    });
    if (result.saved) {
      _dirty = false;
      _close(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final reduced = AppMotionV2.isReduced(context);
    final views = ref.watch(homeSubscriptionsProvider).value;
    final platforms = ref.watch(platformsProvider).value;
    if (_step == _Step.form) _ensureModel(views);
    final platform = platforms?.where((p) => p.id == _platformId).firstOrNull;
    final accounts = _platformId == null
        ? null
        : ref.watch(platformAccountsProvider(_platformId!)).value;

    final title = _isEdit ? '编辑订阅' : '添加订阅';
    final model = _model;
    final canSave = _step == _Step.form && model != null && model.canSave;

    Widget body;
    if (_step == _Step.platform) {
      body = PlatformPicker(onPicked: (p) => _pickPlatform(p, false));
    } else if (_step == _Step.method && platform != null) {
      body = MethodChoice(
        platform: platform,
        // The editor closes; openSubscriptionEditor starts the read flow.
        onRead: () => _close(ReadFlowRequest(platform.id)),
        onDirectSecret: supportsDirectSecret(platform)
            ? () => _close(DirectSecretRequest(platform))
            : null,
        onManual: () => setState(() {
          _methodShown = true;
          _setStep(_Step.form);
        }),
      );
    } else if (_isEdit && views != null && _editing(views) == null) {
      body = const EmptyState(
        icon: Icons.search_off_rounded,
        title: '找不到这个订阅',
        message: '它可能已被删除。',
      );
    } else if (model == null || platform == null || accounts == null) {
      body = const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      if (!_accountDefaulted) {
        _accountDefaulted = true;
        // Default to the first existing account unless "添加账号" asked
        // for a new one.
        if (!model.isEdit &&
            !widget.newAccount &&
            model.accountId == null &&
            accounts.isNotEmpty) {
          model
            ..accountId = accounts.first.id
            ..newAccount = false;
        }
      }
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SubscriptionForm(
            model: model,
            platform: platform,
            accounts: accounts,
            errors: _errors,
            onChanged: () => setState(() => _dirty = true),
            onChangePlatform: _isEdit
                ? null
                : () => setState(() => _setStep(_Step.platform)),
          ),
          if (_isEdit && t.isDesktop)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () async {
                  final v = _editing(views);
                  if (v == null) return;
                  final deleted = await confirmAndDeleteSubscription(
                    context,
                    ref,
                    v,
                  );
                  if (deleted && context.mounted) {
                    _dirty = false;
                    _close();
                  }
                },
                style: TextButton.styleFrom(foregroundColor: t.colors.dangerFg),
                child: const Text('删除订阅'),
              ),
            ),
        ],
      );
    }

    final showMobileStickyCta =
        !t.isDesktop &&
        _step == _Step.form &&
        model != null &&
        platform != null;
    final currentKey = ValueKey(_step);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () {
          if (canSave && platform != null) _save(platform);
        },
        const SingleActivator(LogicalKeyboardKey.escape): _cancel,
      },
      child: PopScope(
        canPop: !_dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (await _confirmDiscard() && context.mounted) {
            _dirty = false;
            _close();
          }
        },
        child: Focus(
          autofocus: true,
          child: Column(
            children: [
              EditorTopBar(
                title: title,
                onCancel: _cancel,
                onSave: canSave && platform != null
                    ? () => _save(platform)
                    : null,
                saving: _saving,
                showSave: _step == _Step.form,
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    t.space.s4,
                    t.space.s3,
                    t.space.s4,
                    showMobileStickyCta
                        ? t.space.s4
                        : t.space.s6 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: AnimatedSwitcher(
                    duration: reduced ? AppMotionV2.reduced : AppMotionV2.step,
                    switchInCurve: AppMotionV2.decel,
                    switchOutCurve: AppMotionV2.exit,
                    transitionBuilder: (child, animation) {
                      if (reduced) {
                        return FadeTransition(opacity: animation, child: child);
                      }
                      final isIncoming = child.key == currentKey;
                      final dxStart = isIncoming
                          ? 24.0 * _stepDirection
                          : -20.0 * _stepDirection;
                      return FadeTransition(
                        opacity: animation,
                        child: AnimatedBuilder(
                          animation: animation,
                          child: child,
                          builder: (context, cWidget) => Transform.translate(
                            offset: Offset(
                              (1.0 - animation.value) * dxStart,
                              0,
                            ),
                            child: cWidget,
                          ),
                        ),
                      );
                    },
                    child: KeyedSubtree(key: currentKey, child: body),
                  ),
                ),
              ),
              if (showMobileStickyCta)
                Container(
                  padding: EdgeInsets.fromLTRB(
                    t.space.s4,
                    t.space.s3,
                    t.space.s4,
                    t.space.s3 + MediaQuery.paddingOf(context).bottom,
                  ),
                  decoration: BoxDecoration(
                    color: t.colors.bgCanvas,
                    border: Border(
                      top: BorderSide(color: t.colors.borderHairline),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          key: const ValueKey('editor_mobile_save_button'),
                          onPressed: canSave && !_saving
                              ? () => _save(platform)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: t.colors.accent,
                            foregroundColor: t.colors.textOnAccent,
                            disabledBackgroundColor: t.colors.accent.withValues(
                              alpha: 0.35,
                            ),
                            disabledForegroundColor: t.colors.textOnAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: t.text.body.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: _saving
                              ? SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: t.colors.textOnAccent,
                                  ),
                                )
                              : const Text('保存订阅'),
                        ),
                      ),
                      if (_isEdit) ...[
                        const SizedBox(height: 6),
                        Center(
                          child: TextButton(
                            onPressed: () async {
                              final v = _editing(views);
                              if (v == null) return;
                              final deleted =
                                  await confirmAndDeleteSubscription(
                                    context,
                                    ref,
                                    v,
                                  );
                              if (deleted && context.mounted) {
                                _dirty = false;
                                _close();
                              }
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: t.colors.dangerFg,
                              minimumSize: const Size(0, 34),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              '删除订阅',
                              style: t.text.subhead.copyWith(
                                color: t.colors.dangerFg,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
