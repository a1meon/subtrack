import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/quota_unit.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/spring_expander.dart';
import '../subscription_form_model.dart';
import 'field_row.dart';
import 'form_date_section.dart';
import 'form_plan_section.dart';
import 'form_reminder_section.dart';

enum _QuotaChoice { none, bytes, balance, credits }

/// Step 3 (docs/design/04 §3 + V2): 账号 / 套餐 / 日期 / 余量 / 提醒 / 其他.
/// Edits [model] in place and calls [onChanged] after each change.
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

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final m = widget.model;
    final account = widget.accounts
        .where((a) => a.id == m.accountId)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupedSection(
          title: '账号',
          footer: m.newAccount ? '用来区分同一平台的多个账号，同平台内不可重复。' : null,
          children: [
            FormRow(
              label: '平台',
              leading: null,
              value: widget.platform.name,
              trailing: PlatformAvatar(platform: widget.platform, size: 20),
              showChevron: widget.onChangePlatform != null,
              onTap: widget.onChangePlatform,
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
        FormPlanSection(
          model: m,
          platform: widget.platform,
          errors: widget.errors,
          onChanged: widget.onChanged,
        ),
        FormDateSection(model: m, onChanged: widget.onChanged),
        GroupedSection(
          title: '余量与余额（选填）',
          footer: m.quotaUnit == null
              ? '适合 VPN 流量包、DeepSeek API 余额或算力点数追踪。'
              : null,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: t.space.s4,
                vertical: t.space.s2,
              ),
              child: AppSegmented<_QuotaChoice>(
                semanticLabel: '余量类型',
                dense: true,
                segments: const [
                  (_QuotaChoice.none, '不追踪'),
                  (_QuotaChoice.bytes, '流量 GB'),
                  (_QuotaChoice.balance, '余额'),
                  (_QuotaChoice.credits, '点数'),
                ],
                selected: _quotaChoiceOf(m.quotaUnit),
                onChanged: (choice) => _update((m) {
                  m.quotaUnit = _unitOf(choice);
                  if (choice == _QuotaChoice.none) {
                    m.quotaUsedText = '';
                    m.quotaTotalText = '';
                    _quotaUsed.text = '';
                    _quotaTotal.text = '';
                  }
                }),
              ),
            ),
            SpringExpander(
              expanded: m.quotaUnit != null,
              child: Column(
                children: [
                  if (m.quotaUnit == QuotaUnit.bytes) ...[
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
                    FieldRow(
                      label: '总流量 (GB)',
                      controller: _quotaTotal,
                      hint: '如 200',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      error: widget.errors[FormFieldId.quotaTotal],
                      onChanged: (v) => _update((m) => m.quotaTotalText = v),
                    ),
                  ] else if (m.quotaUnit == QuotaUnit.balanceMinor)
                    FieldRow(
                      label: '当前余额',
                      controller: _quotaTotal,
                      hint: '如 42.50',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      error: widget.errors[FormFieldId.quotaTotal],
                      onChanged: (v) => _update((m) => m.quotaTotalText = v),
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
                          padding: EdgeInsets.symmetric(vertical: t.space.s2),
                          child: Text(
                            '${currencySymbol(m.quotaCurrency)} ${m.quotaCurrency} ▾',
                            style: t.text.body.copyWith(color: t.colors.accent),
                          ),
                        ),
                      ),
                    )
                  else if (m.quotaUnit == QuotaUnit.credits) ...[
                    FieldRow(
                      label: '已用点数',
                      controller: _quotaUsed,
                      hint: '选填',
                      keyboardType: TextInputType.number,
                      error: widget.errors[FormFieldId.quotaUsed],
                      onChanged: (v) => _update((m) => m.quotaUsedText = v),
                    ),
                    FieldRow(
                      label: '总点数',
                      controller: _quotaTotal,
                      hint: '如 1000',
                      keyboardType: TextInputType.number,
                      error: widget.errors[FormFieldId.quotaTotal],
                      onChanged: (v) => _update((m) => m.quotaTotalText = v),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        FormReminderSection(model: m, onChanged: widget.onChanged),
        GroupedSection(
          title: '其他',
          footer: m.isEdit ? '暂停后不计入月费汇总，默认也不再提醒。' : null,
          bottomSpacing: false,
          children: [
            FieldRow(
              label: '备注',
              controller: _note,
              hint: '备注（选填）',
              textAlign: TextAlign.start,
              maxLines: 4,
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
    // PopupMenuButton treats a null value as "cancelled", so "new
    // account" uses a sentinel id.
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
