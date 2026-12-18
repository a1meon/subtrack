import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/quota_unit.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../../home/home_category_filter.dart';
import '../subscription_form_model.dart';
import 'field_row.dart';
import 'form_date_section.dart';
import 'form_plan_section.dart';
import 'form_reminder_section.dart';

enum _QuotaChoice { none, bytes, balance, credits }

/// Step 3 (V2.1 Editorial & Frameless Craft):
/// Frameless platform header + quick preset pills + 3 clean hairline sections
/// (套餐与账号 / 日期与续费 / 更多选项).
class SubscriptionForm extends StatefulWidget {
  const SubscriptionForm({
    super.key,
    required this.model,
    required this.platform,
    required this.accounts,
    required this.errors,
    required this.onChanged,
    this.onChangePlatform,
  });

  final SubscriptionFormModel model;
  final Platform platform;
  final List<Account> accounts;
  final Map<FormFieldId, String> errors;
  final VoidCallback onChanged;

  /// Adding only: back to the platform picker.
  final VoidCallback? onChangePlatform;

  @override
  State<SubscriptionForm> createState() => _SubscriptionFormState();
}

class _SubscriptionFormState extends State<SubscriptionForm> {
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

  @override
  void dispose() {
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
    final m = widget.model;
    final account = widget.accounts
        .where((a) => a.id == m.accountId)
        .firstOrNull;
    final quotaChoice = _quotaChoiceOf(m.quotaUnit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Frameless platform header with optional "更换".
        Padding(
          padding: EdgeInsets.only(bottom: t.space.s4),
          child: Row(
            children: [
              PlatformAvatar(platform: widget.platform, size: 40),
              SizedBox(width: t.space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.platform.name,
                      style: t.text.title2.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      uiCategoryLabelOf(widget.platform.category),
                      style: t.text.footnote.copyWith(
                        fontSize: 12.5,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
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
        const Divider(),
        SizedBox(height: t.space.s4),

        // Section 1: Presets + 套餐与账号.
        FormPlanSection(
          model: m,
          platform: widget.platform,
          errors: widget.errors,
          onChanged: widget.onChanged,
          onPresetApplied: () => _bundledWith.text = m.bundledWith,
          leadingRows: [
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
              FormRow(label: '账号备注', value: account?.label ?? ''),
            if (m.newAccount)
              FieldRow(
                label: '账号备注',
                controller: _label,
                hint: '如「工作号」或邮箱前缀',
                autofocus: widget.accounts.isNotEmpty,
                error: widget.errors[FormFieldId.accountLabel],
                onChanged: (v) => _update((m) => m.newAccountLabel = v),
              ),
          ],
        ),

        // Section 2: 日期与续费 + single-line quiet DuePreviewCard.
        FormDateSection(model: m, onChanged: widget.onChanged),

        // Section 3: 更多选项 (compact progressive disclosure).
        GroupedSection(
          title: '更多选项',
          bottomSpacing: false,
          children: [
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
                      label: '余量与余额',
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
                          onChanged: (v) => _update((m) => m.quotaUsedText = v),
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
                          onChanged: (v) => _update((m) => m.quotaUsedText = v),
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
              hint: '备注（选填）',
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
        SizedBox(height: t.space.s4),
      ],
    );
  }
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
