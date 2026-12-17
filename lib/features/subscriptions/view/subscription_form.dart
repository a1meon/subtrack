import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../subscription_form_model.dart';
import 'field_row.dart';
import 'form_date_section.dart';
import 'form_plan_section.dart';
import 'form_reminder_section.dart';

/// Step 3 (docs/design/04 §3): 账号 / 套餐 / 日期 / 提醒 / 其他 groups.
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

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  void _update(void Function(SubscriptionFormModel m) change) {
    change(widget.model);
    widget.onChanged();
  }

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
