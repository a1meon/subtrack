import 'dart:async';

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
import '../../accounts/view/direct_secret_sheet.dart';
import '../../home/home_controller.dart';
import '../../reader/open_read_flow.dart';
import '../../reader/read_flow_result.dart';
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
/// (`260ms decel`). Every sub-step offers a top-left `‹ 返回` button (and
/// system back / Esc steps back cleanly without trapping the user).
class SubscriptionEditor extends ConsumerStatefulWidget {
  const SubscriptionEditor({
    super.key,
    this.subscriptionId,
    this.platformId,
    this.accountId,
    this.newAccount = false,
    this.suggestedLabel,
  });

  final String? subscriptionId;
  final String? platformId;
  final String? accountId;
  final bool newAccount;
  final String? suggestedLabel;

  @override
  ConsumerState<SubscriptionEditor> createState() => _SubscriptionEditorState();
}

class _SubscriptionEditorState extends ConsumerState<SubscriptionEditor> {
  late _Step _step = widget.subscriptionId != null || widget.platformId != null
      ? _Step.form
      : _Step.platform;
  int _stepDirection = 1;
  String? _platformId;
  String? _prefillAccountId;
  late String? _suggestedLabel = widget.suggestedLabel;
  bool get _forceNew => widget.newAccount || _suggestedLabel != null;
  SubscriptionFormModel? _model;
  Map<FormFieldId, String> _errors = const {};
  bool _saving = false;
  bool _dirty = false;
  bool _categoryOnly = false;
  bool _creatingCustom = false;
  bool _cameFromMethod = false;
  bool _accountDefaulted = false;

  bool get _isEdit => widget.subscriptionId != null;

  /// True when the editor started at the platform picker (i.e. normal add flow).
  bool get _canReturnToPlatform =>
      widget.subscriptionId == null && widget.platformId == null;

  /// True whenever the current view has a previous in-editor step to return to.
  bool get _hasPreviousStep => switch (_step) {
    _Step.platform => _creatingCustom,
    _Step.method => _canReturnToPlatform,
    _Step.form => _cameFromMethod || _canReturnToPlatform,
  };

  @override
  void initState() {
    super.initState();
    _platformId = widget.platformId;
    _prefillAccountId = widget.accountId;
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
            ..newAccountLabel = _suggestedLabel ?? ''
            ..accountId = _prefillAccountId
            ..newAccount = _prefillAccountId == null;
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

  void _pickPlatform(Platform p) {
    final canAutoRead = p.supportsWebReader || supportsDirectSecret(p);
    setState(() {
      _platformId = p.id;
      _prefillAccountId = widget.accountId;
      _suggestedLabel = null;
      _creatingCustom = false;
      _dirty = false;
      _errors = const {};
      _model = null;
      _accountDefaulted = false;
      _cameFromMethod = false;
      _setStep(canAutoRead ? _Step.method : _Step.form);
    });
  }

  void _goBackStep() {
    if (!_hasPreviousStep) {
      unawaited(_cancel());
      return;
    }
    setState(() {
      switch (_step) {
        case _Step.platform:
          _creatingCustom = false;
        case _Step.method:
          _dirty = false;
          _setStep(_Step.platform);
        case _Step.form:
          _dirty = false;
          _errors = const {};
          if (_cameFromMethod) {
            _cameFromMethod = false;
            _setStep(_Step.method);
          } else {
            _setStep(_Step.platform);
          }
      }
    });
  }

  Future<void> _openReadFlowFromMethod(Platform platform) async {
    final result = await openReadFlow(
      context,
      platformId: platform.id,
      handleManualExit: false,
    );
    if (!mounted || result == null) return;
    switch (result.exit) {
      case ReadFlowExit.closed:
        // User tapped `‹ 返回` — stay right on MethodChoice so they can pick
        // another method or step back to PlatformPicker.
        break;
      case ReadFlowExit.saved:
      case ReadFlowExit.keptAccount:
        _dirty = false;
        _close(true);
      case ReadFlowExit.manual:
        setState(() {
          _cameFromMethod = true;
          _prefillAccountId = result.accountId;
          _suggestedLabel = result.suggestedLabel;
          _model = null;
          _accountDefaulted = false;
          _setStep(_Step.form);
        });
      case ReadFlowExit.editAfter:
        _dirty = false;
        _close(
          EditAfterReadRequest(
            subscriptionId: result.subscriptionId,
            platformId: platform.id,
            accountId: result.accountId,
          ),
        );
    }
  }

  Future<void> _openDirectSecretFromMethod(Platform platform) async {
    final saved = await openDirectSecretDialog(
      context,
      platform: platform,
      showBack: true,
    );
    if (!mounted) return;
    if (saved) {
      _dirty = false;
      _close(true);
    }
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
    final result = await saveSubscription(
      context,
      ref,
      m,
      platform,
      categoryOnly: _categoryOnly,
    );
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
    final canSave =
        _step == _Step.form &&
        model != null &&
        (model.canSave || _categoryOnly);

    Widget body;
    if (_step == _Step.platform) {
      body = PlatformPicker(
        creatingCustom: _creatingCustom,
        onCreatingCustomChanged: (v) => setState(() => _creatingCustom = v),
        onPicked: _pickPlatform,
      );
    } else if (_step == _Step.method && platform != null) {
      body = MethodChoice(
        platform: platform,
        onRead: () => unawaited(_openReadFlowFromMethod(platform)),
        // A browser visit cannot identify which existing account to edit.
        // Leave an unsaved form intact if the user had already started one.
        onBrowserRequested: () {
          if (_model == null && _prefillAccountId == null) {
            _suggestedLabel ??= '';
          }
        },
        onDirectSecret: supportsDirectSecret(platform)
            ? () => unawaited(_openDirectSecretFromMethod(platform))
            : null,
        onManual: () => setState(() {
          _cameFromMethod = true;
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
        // for a new one. When there are no accounts yet, prefill「默认账号」
        // so the minimalist 3-row form saves in one tap.
        if (!model.isEdit &&
            !_forceNew &&
            model.accountId == null &&
            accounts.isNotEmpty) {
          model
            ..accountId = accounts.first.id
            ..newAccount = false;
        } else if (!model.isEdit &&
            model.newAccount &&
            model.newAccountLabel.trim().isEmpty &&
            accounts.isEmpty) {
          model.newAccountLabel = '默认账号';
        }
      } else if (!model.isEdit &&
          !model.newAccount &&
          model.accountId != null &&
          !accounts.any((a) => a.id == model.accountId)) {
        // Heal if a previously selected account was deleted asynchronously
        // (e.g. orphan read-flow account cleaned up after backing out).
        if (!_forceNew && _prefillAccountId == null && accounts.isNotEmpty) {
          model.accountId = accounts.first.id;
        } else {
          model
            ..accountId = null
            ..newAccount = true;
          if (model.newAccountLabel.trim().isEmpty && accounts.isEmpty) {
            model.newAccountLabel = '默认账号';
          }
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
            onChanged: () => setState(() {
              _categoryOnly = false;
              _dirty = true;
            }),
            onCategoryChanged: () => setState(() {
              if (!_dirty) _categoryOnly = _isEdit;
              _dirty = true;
            }),
            onChangePlatform: _isEdit
                ? null
                : () => setState(() {
                    _dirty = false;
                    _cameFromMethod = false;
                    _setStep(_Step.platform);
                  }),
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
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_hasPreviousStep) {
            _goBackStep();
          } else {
            unawaited(_cancel());
          }
        },
      },
      child: PopScope(
        canPop: !_hasPreviousStep && !_dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (_hasPreviousStep) {
            _goBackStep();
            return;
          }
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
                showBack: _hasPreviousStep,
                onCancel: _hasPreviousStep ? _goBackStep : _cancel,
                onClose: _hasPreviousStep ? _cancel : null,
                onSave: canSave && platform != null
                    ? () => _save(platform)
                    : null,
                saving: _saving,
                showSave: _step == _Step.form,
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    t.isDesktop ? 28.0 : 20.0,
                    t.space.s3,
                    t.isDesktop ? 28.0 : 20.0,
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
                    20.0,
                    t.space.s3,
                    20.0,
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
