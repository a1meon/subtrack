import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/env.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/account_label.dart';
import '../../../domain/entities/plan_preset.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/quota_unit.dart';
import '../../../domain/value_objects/cycle_unit.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../domain/value_objects/money.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/category_field.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/platform_icon_picker.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../subscription_form_model.dart';
import 'billing_paste.dart';
import 'due_preview_card.dart';
import 'field_row.dart';
import 'form_reminder_section.dart';

enum _QuotaChoice { none, bytes, balance, credits }

enum _SimpleCycle { month, year, quarter, noExpiry }

/// Step 3 (V2.2 Minimalist 3-Row Form):
/// - Top: Platform icon (tappable to change icon on custom platforms) + name +
///   optional single-row plan preset pills.
/// - Core 3 rows ONLY:
///   1) 金额 (currency + numeric input)
///   2) 周期 (每月 / 每年 / 每季 / 不限时)
///   3) 下次扣费日 (auto-hidden when 不限时)
/// - Everything else cleanly collapsed into a single `更多选项 ⌄` disclosure.
class SubscriptionForm extends ConsumerStatefulWidget {
  const SubscriptionForm({
    super.key,
    required this.model,
    required this.platform,
    required this.accounts,
    required this.errors,
    required this.onChanged,
    this.onChangePlatform,
    this.onCategoryChanged,
  });

  final SubscriptionFormModel model;
  final Platform platform;
  final List<Account> accounts;
  final Map<FormFieldId, String> errors;
  final VoidCallback onChanged;
  final VoidCallback? onCategoryChanged;

  /// Adding only: back to the platform picker.
  final VoidCallback? onChangePlatform;

  @override
  ConsumerState<SubscriptionForm> createState() => _SubscriptionFormState();
}

class _SubscriptionFormState extends ConsumerState<SubscriptionForm> {
  late final _plan = TextEditingController(text: widget.model.planName);
  late final _price = TextEditingController(text: widget.model.priceText);
  final _priceFocus = FocusNode();
  late final _label = TextEditingController(text: widget.model.newAccountLabel);
  late final _note = TextEditingController(text: widget.model.note);
  late final _bundledWith = TextEditingController(
    text: widget.model.bundledWith,
  );
  late final _quotaUsed = TextEditingController(
    text: widget.model.quotaUsedText,
  );
  late final _quotaTotal = TextEditingController(
    text: widget.model.quotaTotalText,
  );
  late bool _moreExpanded =
      _shouldAutoExpand(widget.model) ||
      (widget.model.newAccount && widget.accounts.isNotEmpty);

  static bool _shouldAutoExpand(SubscriptionFormModel m) {
    if (!m.isEdit) return false;
    return m.preset == CyclePreset.week ||
        m.preset == CyclePreset.custom ||
        (!m.autoRenew && !m.noExpiry) ||
        !m.useGlobalReminders ||
        m.quotaUnit != null ||
        m.isBundled ||
        m.note.trim().isNotEmpty ||
        m.paused;
  }

  static bool _hasFoldedError(Map<FormFieldId, String> errors) =>
      errors.containsKey(FormFieldId.accountLabel) ||
      errors.containsKey(FormFieldId.customCount) ||
      errors.containsKey(FormFieldId.bundledWith) ||
      errors.containsKey(FormFieldId.quotaUsed) ||
      errors.containsKey(FormFieldId.quotaTotal);

  @override
  void initState() {
    super.initState();
    _priceFocus.addListener(() {
      final m = widget.model;
      final minor = m.priceMinor;
      if (!_priceFocus.hasFocus && minor != null) {
        final text = minorToInput(minor, m.currency);
        _price.text = text;
        m.priceText = text;
      }
    });
  }

  @override
  void didUpdateWidget(covariant SubscriptionForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_price.text != widget.model.priceText && !_priceFocus.hasFocus) {
      _price.text = widget.model.priceText;
    }
    if (_label.text != widget.model.newAccountLabel) {
      _label.text = widget.model.newAccountLabel;
    }
    if (!_moreExpanded && _hasFoldedError(widget.errors)) {
      _moreExpanded = true;
    }
  }

  @override
  void dispose() {
    _plan.dispose();
    _price.dispose();
    _priceFocus.dispose();
    _label.dispose();
    _note.dispose();
    _bundledWith.dispose();
    _quotaUsed.dispose();
    _quotaTotal.dispose();
    super.dispose();
  }

  void _update(void Function(SubscriptionFormModel m) change) {
    change(widget.model);
    widget.onChanged();
  }

  void _applyPreset(PlanPreset preset) {
    _update((m) {
      m.applyPlanPreset(preset);
      _plan.text = m.planName;
      _price.text = m.priceText;
      _bundledWith.text = m.bundledWith;
    });
  }

  _SimpleCycle _selectedSimpleCycle(SubscriptionFormModel m) {
    if (m.noExpiry) return _SimpleCycle.noExpiry;
    return switch (m.preset) {
      CyclePreset.year => _SimpleCycle.year,
      CyclePreset.quarter => _SimpleCycle.quarter,
      _ => _SimpleCycle.month,
    };
  }

  void _selectSimpleCycle(_SimpleCycle choice) {
    _update((m) {
      if (choice == _SimpleCycle.noExpiry) {
        m.noExpiry = true;
        m.autoRenew = false;
        return;
      }
      m.noExpiry = false;
      m.autoRenew = true;
      m.preset = switch (choice) {
        _SimpleCycle.month => CyclePreset.month,
        _SimpleCycle.year => CyclePreset.year,
        _SimpleCycle.quarter => CyclePreset.quarter,
        _SimpleCycle.noExpiry => m.preset,
      };
    });
  }

  Future<void> _pickDueDate(LocalDate today) async {
    final m = widget.model;
    final picked = await showDatePicker(
      context: context,
      initialDate: m.dueDate.toLocalDateTime(),
      firstDate: DateTime(today.year - 20),
      lastDate: DateTime(today.year + 20),
      helpText: '下次扣费日',
      cancelText: '取消',
      confirmText: '确定',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked == null || !mounted) return;
    _update((m) {
      m.dateMode = DateMode.due;
      m.dueDate = LocalDate.fromDateTime(picked);
    });
  }

  Future<void> _editCustomPlatformIcon() async {
    if (!widget.platform.isCustom) return;
    final picked = await showPlatformIconPicker(
      context,
      initialEncoded: widget.platform.iconEmoji,
    );
    if (picked == null || !mounted) return;
    await ref
        .read(platformRepositoryProvider)
        .updateCustom(id: widget.platform.id, iconEmoji: picked);
  }

  _QuotaChoice _quotaChoiceOf(QuotaUnit? u) => switch (u) {
    null => _QuotaChoice.none,
    QuotaUnit.bytes => _QuotaChoice.bytes,
    QuotaUnit.balanceMinor => _QuotaChoice.balance,
    QuotaUnit.credits => _QuotaChoice.credits,
  };

  QuotaUnit? _unitOf(_QuotaChoice c) => switch (c) {
    _QuotaChoice.none => null,
    _QuotaChoice.bytes => QuotaUnit.bytes,
    _QuotaChoice.balance => QuotaUnit.balanceMinor,
    _QuotaChoice.credits => QuotaUnit.credits,
  };

  String _quotaLabel(_QuotaChoice c) => switch (c) {
    _QuotaChoice.none => '不追踪',
    _QuotaChoice.bytes => '流量 GB',
    _QuotaChoice.balance => '余额',
    _QuotaChoice.credits => '点数',
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final today = ref.watch(clockProvider).today();
    final m = widget.model;
    final presets = widget.platform.planPresets;
    final optionalPrice = m.isBundled || m.noExpiry;
    final account = widget.accounts
        .where((a) => a.id == m.accountId)
        .firstOrNull;
    final quotaChoice = _quotaChoiceOf(m.quotaUnit);
    final preview = m.preview(today);

    final Widget avatarWidget = widget.platform.isCustom
        ? Semantics(
            button: true,
            label: '更换图标',
            child: TactileScale(
              child: GestureDetector(
                key: const ValueKey('form_custom_icon_button'),
                onTap: _editCustomPlatformIcon,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PlatformAvatar(platform: widget.platform, size: 44),
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        width: 17,
                        height: 17,
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.bgCanvas, width: 1.5),
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          size: 9.5,
                          color: c.textOnAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        : PlatformAvatar(platform: widget.platform, size: 44);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header: Platform icon + name + optional "更换".
        Padding(
          padding: EdgeInsets.only(bottom: t.space.s4),
          child: Row(
            children: [
              avatarWidget,
              SizedBox(width: t.space.s3),
              Expanded(
                child: Text(
                  widget.platform.name,
                  style: t.text.title2.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.onChangePlatform != null)
                TextButton(
                  onPressed: widget.onChangePlatform,
                  style: TextButton.styleFrom(
                    foregroundColor: c.textSecondary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    '更换',
                    style: t.text.subhead.copyWith(color: c.textSecondary),
                  ),
                ),
            ],
          ),
        ),

        if (AppEnv.standalone)
          BillingPaste(
            key: ValueKey(widget.platform.id),
            platform: widget.platform,
            today: today,
            onRecognized: (bill) => _update((m) {
              bill.apply(m);
              _price.text = m.priceText;
              _plan.text = m.planName;
              _bundledWith.text = m.bundledWith;
            }),
          ),

        // Single-row horizontal preset pills (when presets exist).
        if (presets.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < presets.length; i++) ...[
                  if (i > 0) SizedBox(width: t.space.s2),
                  _PresetChip(
                    preset: presets[i],
                    selected:
                        m.planName == presets[i].planName &&
                        (presets[i].currency == null ||
                            m.currency == presets[i].currency) &&
                        (presets[i].priceMinor == null ||
                            m.priceMinor == presets[i].priceMinor),
                    onTap: () => _applyPreset(presets[i]),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: t.space.s4),
        ],
        const Divider(),

        // Core 3 rows ONLY: 金额 · 周期 · 下次扣费日.
        GroupedSection(
          bottomSpacing: false,
          children: [
            // Row 1: 金额 (currency + numeric input).
            FieldRow(
              label: '金额',
              controller: _price,
              focusNode: _priceFocus,
              hint: optionalPrice ? '选填，默认 0' : '必填',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              error: widget.errors[FormFieldId.price],
              onChanged: (v) => _update((m) => m.priceText = v),
              prefix: PopupMenuButton<String>(
                tooltip: '币种',
                initialValue: m.currency,
                onSelected: (cur) => _update((m) => m.currency = cur),
                itemBuilder: (_) => [
                  for (final cur in supportedCurrencies)
                    PopupMenuItem(
                      value: cur,
                      child: Text(
                        '${currencySymbol(cur)}  $cur · ${currencyName(cur)}',
                      ),
                    ),
                ],
                child: Semantics(
                  label: '币种 ${currencyName(m.currency)}',
                  button: true,
                  excludeSemantics: true,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: t.space.s2),
                    child: Text(
                      '${currencySymbol(m.currency)} ${m.currency} ▾',
                      style: t.text.body.copyWith(color: c.accent),
                    ),
                  ),
                ),
              ),
            ),

            // Row 2: 周期 (每月 / 每年 / 每季 / 不限时).
            Padding(
              padding: EdgeInsets.symmetric(vertical: t.space.s2 + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('周期', style: t.text.body),
                  SizedBox(height: t.space.s2),
                  AppSegmented<_SimpleCycle>(
                    semanticLabel: '周期',
                    segments: const [
                      (_SimpleCycle.month, '每月'),
                      (_SimpleCycle.year, '每年'),
                      (_SimpleCycle.quarter, '每季'),
                      (_SimpleCycle.noExpiry, '不限时'),
                    ],
                    selected: _selectedSimpleCycle(m),
                    onChanged: _selectSimpleCycle,
                  ),
                ],
              ),
            ),

            // Row 3: 下次扣费日 (auto-hidden when 不限时).
            if (!m.noExpiry)
              FormRow(
                key: const ValueKey('form_next_due_row'),
                label: '下次扣费日',
                trailing: Text(
                  formatFullDate(m.dueDate),
                  style: t.text.body.copyWith(color: c.accent),
                ),
                semanticLabel: '下次扣费日，${formatFullDate(m.dueDate)}，点按修改',
                onTap: () => _pickDueDate(today),
              ),
          ],
        ),

        // Quiet single-line due preview when not permanent.
        SpringExpander(
          expanded: !m.noExpiry,
          child: Padding(
            padding: EdgeInsets.only(top: t.space.s1),
            child: DuePreviewCard(
              preview: preview,
              today: today,
              onUseSuggested: () => _update((m) => m.useSuggested(today)),
            ),
          ),
        ),

        SizedBox(height: t.space.s3),
        const Divider(),

        // Collapsible `更多选项 ⌄` disclosure row.
        InkWell(
          key: const ValueKey('form_more_options_toggle'),
          borderRadius: BorderRadius.circular(t.radius.xs),
          onTap: () => setState(() => _moreExpanded = !_moreExpanded),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: t.isDesktop ? 40 : 48),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '更多选项',
                    style: t.text.subhead.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                AnimatedRotation(
                  turns: _moreExpanded ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: c.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),

        SpringExpander(
          expanded: _moreExpanded,
          child: GroupedSection(
            topBorder: true,
            bottomSpacing: false,
            children: [
              CategoryField(
                key: const ValueKey('subscription_category_picker'),
                category: m.categoryOverride ?? widget.platform.category,
                onChanged: (value) {
                  m.categoryOverride = value;
                  (widget.onCategoryChanged ?? widget.onChanged)();
                },
              ),
              FieldRow(
                label: '套餐名称',
                controller: _plan,
                hint: presets.isNotEmpty
                    ? '选填，如 ${presets.first.planName}'
                    : '选填',
                onChanged: (v) => _update((m) => m.planName = v),
              ),
              if (!m.isEdit)
                _AccountPicker(
                  accounts: widget.accounts,
                  selected: m.newAccount ? null : account,
                  onSelected: (a) => _update((m) {
                    m.newAccount = a == null;
                    m.accountId = a?.id;
                  }),
                )
              else
                FormRow(
                  label: '账号',
                  value: account == null
                      ? ''
                      : AccountLabel.shown(account.label) ?? '未命名',
                ),
              if (m.newAccount)
                FieldRow(
                  label: '账号备注',
                  controller: _label,
                  hint: '选填，如邮箱或「工作号」',
                  error: widget.errors[FormFieldId.accountLabel],
                  onChanged: (v) => _update((m) => m.newAccountLabel = v),
                ),
              if (!m.noExpiry) ...[
                _AdvancedCycleRow(
                  model: m,
                  error: widget.errors[FormFieldId.customCount],
                  onChanged: widget.onChanged,
                ),
                FormRow(
                  label: '自动续费',
                  trailing: Switch.adaptive(
                    value: m.autoRenew,
                    onChanged: (v) => _update((m) => m.autoRenew = v),
                  ),
                ),
              ],
              FormReminderSection(model: m, onChanged: widget.onChanged),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PopupMenuButton<_QuotaChoice>(
                    tooltip: '余量类型',
                    initialValue: quotaChoice,
                    onSelected: (choice) => _update((m) {
                      m.quotaUnit = _unitOf(choice);
                      if (choice == _QuotaChoice.none) {
                        m.quotaUsedText = '';
                        m.quotaTotalText = '';
                        _quotaUsed.text = '';
                        _quotaTotal.text = '';
                      }
                    }),
                    itemBuilder: (_) => [
                      for (final choice in _QuotaChoice.values)
                        PopupMenuItem(
                          value: choice,
                          child: Text(_quotaLabel(choice)),
                        ),
                    ],
                    child: IgnorePointer(
                      child: FormRow(
                        label: '流量 / 余额追踪',
                        value: _quotaLabel(quotaChoice),
                        showChevron: true,
                        onTap: () {},
                      ),
                    ),
                  ),
                  SpringExpander(
                    expanded: m.quotaUnit != null,
                    child: Column(
                      children: [
                        if (m.quotaUnit == QuotaUnit.bytes) ...[
                          const Divider(),
                          FieldRow(
                            label: '已用流量 (GB)',
                            controller: _quotaUsed,
                            hint: '如 35.5',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            error: widget.errors[FormFieldId.quotaUsed],
                            onChanged: (v) =>
                                _update((m) => m.quotaUsedText = v),
                          ),
                          const Divider(),
                          FieldRow(
                            label: '总流量 (GB)',
                            controller: _quotaTotal,
                            hint: '如 200',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            error: widget.errors[FormFieldId.quotaTotal],
                            onChanged: (v) =>
                                _update((m) => m.quotaTotalText = v),
                          ),
                        ] else if (m.quotaUnit == QuotaUnit.balanceMinor) ...[
                          const Divider(),
                          FieldRow(
                            label: '当前余额',
                            controller: _quotaTotal,
                            hint: '如 42.50',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            error: widget.errors[FormFieldId.quotaTotal],
                            onChanged: (v) =>
                                _update((m) => m.quotaTotalText = v),
                            prefix: PopupMenuButton<String>(
                              tooltip: '余额币种',
                              initialValue: m.quotaCurrency,
                              onSelected: (cur) =>
                                  _update((m) => m.quotaCurrency = cur),
                              itemBuilder: (_) => [
                                for (final cur in supportedCurrencies)
                                  PopupMenuItem(
                                    value: cur,
                                    child: Text(
                                      '${currencySymbol(cur)}  $cur · ${currencyName(cur)}',
                                    ),
                                  ),
                              ],
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: t.space.s2,
                                ),
                                child: Text(
                                  '${currencySymbol(m.quotaCurrency)} ${m.quotaCurrency} ▾',
                                  style: t.text.body.copyWith(color: c.accent),
                                ),
                              ),
                            ),
                          ),
                        ] else if (m.quotaUnit == QuotaUnit.credits) ...[
                          const Divider(),
                          FieldRow(
                            label: '已用点数',
                            controller: _quotaUsed,
                            hint: '选填',
                            keyboardType: TextInputType.number,
                            error: widget.errors[FormFieldId.quotaUsed],
                            onChanged: (v) =>
                                _update((m) => m.quotaUsedText = v),
                          ),
                          const Divider(),
                          FieldRow(
                            label: '总点数',
                            controller: _quotaTotal,
                            hint: '如 1000',
                            keyboardType: TextInputType.number,
                            error: widget.errors[FormFieldId.quotaTotal],
                            onChanged: (v) =>
                                _update((m) => m.quotaTotalText = v),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FormRow(
                    label: '联合会员附赠',
                    trailing: Switch.adaptive(
                      key: const ValueKey('form_is_bundled_switch'),
                      value: m.isBundled,
                      onChanged: (v) => _update((m) {
                        m.isBundled = v;
                        if (v && m.priceText.trim().isEmpty) {
                          m.priceText = '0';
                        }
                      }),
                    ),
                  ),
                  SpringExpander(
                    expanded: m.isBundled,
                    child: Column(
                      children: [
                        const Divider(),
                        FieldRow(
                          label: '归属权益包',
                          controller: _bundledWith,
                          hint: '选填，如 88VIP、京东 PLUS',
                          error: widget.errors[FormFieldId.bundledWith],
                          onChanged: (v) => _update((m) => m.bundledWith = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              FieldRow(
                label: '备注',
                controller: _note,
                hint: '选填',
                textAlign: TextAlign.end,
                onChanged: (v) => _update((m) => m.note = v),
              ),
              if (m.isEdit)
                FormRow(
                  label: '暂停这个订阅',
                  trailing: Switch.adaptive(
                    value: m.paused,
                    onChanged: (v) => _update((m) => m.paused = v),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: t.space.s4),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final PlanPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final minor = preset.priceMinor;
    final cur = preset.currency;
    final moneyPart = (minor != null && cur != null)
        ? ' · ${formatMoney(Money(priceMinor: minor, currency: cur))}${formatPerCycle(preset.cycle).replaceAll(' ', '')}'
        : '';
    final label = '${preset.planName}$moneyPart';
    return Semantics(
      button: true,
      selected: selected,
      label: '套用预设 $label',
      excludeSemantics: true,
      child: TactileScale(
        child: Material(
          color: selected ? c.accent : c.bgSubtle,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('plan_preset_${preset.planName}'),
            onTap: onTap,
            hoverColor: selected ? null : c.bgHover,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Text(
                label,
                style: t.text.footnote.tabular.copyWith(
                  fontSize: 12.5,
                  color: selected ? c.textOnAccent : c.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdvancedCycleRow extends StatelessWidget {
  const _AdvancedCycleRow({
    required this.model,
    required this.onChanged,
    this.error,
  });

  final SubscriptionFormModel model;
  final VoidCallback onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final m = model;
    final label = switch (m.preset) {
      CyclePreset.week => '每周',
      CyclePreset.custom => '每 ${m.customCount} ${_unitName(m.customUnit)}',
      _ => '标准周期',
    };
    final units = {CycleUnit.day, CycleUnit.month, m.customUnit}.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PopupMenuButton<CyclePreset>(
          tooltip: '自定义周期',
          initialValue: m.preset,
          onSelected: (p) {
            m.preset = p;
            onChanged();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: CyclePreset.month, child: Text('每月')),
            PopupMenuItem(value: CyclePreset.year, child: Text('每年')),
            PopupMenuItem(value: CyclePreset.quarter, child: Text('每季')),
            PopupMenuItem(value: CyclePreset.week, child: Text('每周')),
            PopupMenuItem(value: CyclePreset.custom, child: Text('自定义天数/月数')),
          ],
          child: IgnorePointer(
            child: FormRow(
              label: '自定义周期',
              value: label,
              showChevron: true,
              onTap: () {},
            ),
          ),
        ),
        if (m.preset == CyclePreset.custom)
          Padding(
            padding: EdgeInsets.symmetric(vertical: t.space.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('每', style: t.text.body),
                    IconButton(
                      tooltip: '减少',
                      onPressed: m.customCount > 1
                          ? () {
                              m.customCount--;
                              onChanged();
                            }
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Text('${m.customCount}', style: t.text.headline),
                    IconButton(
                      tooltip: '增加',
                      onPressed: m.customCount < 120
                          ? () {
                              m.customCount++;
                              onChanged();
                            }
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                    const Spacer(),
                    AppSegmented<CycleUnit>(
                      dense: true,
                      semanticLabel: '单位',
                      segments: [for (final u in units) (u, _unitName(u))],
                      selected: m.customUnit,
                      onChanged: (u) {
                        m.customUnit = u;
                        onChanged();
                      },
                    ),
                  ],
                ),
                if (error != null) FieldError(error!),
              ],
            ),
          ),
      ],
    );
  }

  static String _unitName(CycleUnit u) => switch (u) {
    CycleUnit.day => '天',
    CycleUnit.week => '周',
    CycleUnit.month => '月',
    CycleUnit.year => '年',
  };
}

class _AccountPicker extends StatelessWidget {
  const _AccountPicker({
    required this.accounts,
    required this.selected,
    required this.onSelected,
  });

  final List<Account> accounts;
  final Account? selected;
  final ValueChanged<Account?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    const newId = '__new__';
    return PopupMenuButton<String>(
      tooltip: '选择账号',
      onSelected: (id) => onSelected(
        id == newId ? null : accounts.firstWhere((a) => a.id == id),
      ),
      itemBuilder: (_) => [
        for (final a in accounts)
          PopupMenuItem(value: a.id, child: Text(a.label)),
        if (accounts.isNotEmpty) const PopupMenuDivider(),
        PopupMenuItem(
          value: newId,
          child: Text('＋ 新账号', style: TextStyle(color: t.colors.accent)),
        ),
      ],
      child: IgnorePointer(
        child: FormRow(
          label: '账号',
          value: selected?.label ?? '新账号',
          showChevron: true,
          onTap: () {},
        ),
      ),
    );
  }
}
