import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/quota_unit.dart';
import '../../../domain/entities/subscription_snapshot.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/billing_cycle.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../domain/value_objects/money.dart';
import '../../../shared/format.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/spring_segmented_control.dart';

/// ④ 确认结果 (V2.1 Editorial & Frameless Craft):
/// Frameless inset-hairline key-value list directly on `bgCanvas` (zero
/// `AppCard` borders), inline inputs for missing fields, quiet diff hints, and
/// sticky high-contrast confirm button.
class ReadConfirmView extends ConsumerStatefulWidget {
  const ReadConfirmView({
    super.key,
    required this.snapshot,
    required this.previous,
    required this.onSave,
    required this.onEditAfter,
    this.busy = false,
  });

  final SubscriptionSnapshot snapshot;
  final SubscriptionView? previous;

  /// 「保存」 with the read values plus what the user filled in.
  final ValueChanged<SubscriptionSnapshot> onSave;

  /// 「修改后保存」: save, then open the form.
  final ValueChanged<SubscriptionSnapshot> onEditAfter;
  final bool busy;

  @override
  ConsumerState<ReadConfirmView> createState() => _ReadConfirmViewState();
}

class _ReadConfirmViewState extends ConsumerState<ReadConfirmView> {
  final _plan = TextEditingController();
  final _amount = TextEditingController();
  late String _currency = widget.previous?.subscription.currency ?? 'USD';
  LocalDate? _due;

  /// Picked by the user; null follows the due date ([_guessCycle]).
  BillingCycle? _cycle;

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _plan.dispose();
    _amount.dispose();
    super.dispose();
  }

  SubscriptionSnapshot get _read => widget.snapshot;
  bool get _priceRead => _read.priceMinor != null && _read.currency != null;

  String? get _amountError {
    if (_priceRead || _amount.text.trim().isEmpty) return null;
    return parseAmountToMinor(_amount.text, _currency) == null
        ? '请输入有效金额'
        : null;
  }

  /// A charge more than a month away cannot be a monthly plan.
  BillingCycle _guessCycle(LocalDate today) {
    final due = _read.nextDueDate ?? _due;
    final days = due == null ? 0 : today.daysUntil(due);
    if (days > 92) return BillingCycle.yearly;
    if (days > 31) return BillingCycle.quarterly;
    return BillingCycle.monthly;
  }

  bool get _noExpiry => _read.noExpiry ?? false;

  /// A new subscription needs a due date unless it never expires; an existing
  /// one keeps its own.
  bool get _canSave =>
      !widget.busy &&
      _amountError == null &&
      (_noExpiry ||
          _read.nextDueDate != null ||
          _due != null ||
          widget.previous != null);

  SubscriptionSnapshot _result() {
    final plan = _plan.text.trim();
    final amount = parseAmountToMinor(_amount.text, _currency);
    return _read.copyWith(
      planName: _read.planName ?? (plan.isEmpty ? null : plan),
      nextDueDate: _read.nextDueDate ?? _due,
      cycle: widget.previous != null || _noExpiry
          ? null
          : _cycle ?? _guessCycle(ref.read(clockProvider).today()),
      priceMinor: _priceRead ? _read.priceMinor : amount,
      currency: _priceRead
          ? _read.currency
          : (amount == null ? null : _currency),
    );
  }

  String? _formatSnapshotQuota() {
    final unit = _read.quotaUnit;
    if (unit == null) return null;
    switch (unit) {
      case QuotaUnit.bytes:
        final total = _read.quotaTotal;
        if (total != null && total > 0) {
          final remaining = remainingQuotaBytes(_read.quotaUsed, total);
          return '余 ${formatBytes(remaining)} / ${formatBytes(total)}';
        }
        final used = _read.quotaUsed;
        if (used != null) return '已用 ${formatBytes(used)}';
        return null;
      case QuotaUnit.balanceMinor:
        final currency = _read.quotaCurrency;
        final balance = _read.quotaTotal ?? _read.quotaUsed;
        if (currency == null || balance == null) return null;
        return formatMoney(Money(priceMinor: balance, currency: currency));
      case QuotaUnit.credits:
        final total = _read.quotaTotal;
        final used = _read.quotaUsed;
        if (total != null && total > 0) {
          if (used != null) {
            final remaining = (total - used).clamp(0, total);
            return '余 $remaining / $total 点';
          }
          return '$total 点';
        }
        if (used != null) return '已用 $used 点';
        return null;
    }
  }

  Future<void> _pickDue(LocalDate today) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (_due ?? today).toLocalDateTime(),
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 10),
      helpText: '下次扣费日期',
      cancelText: '取消',
      confirmText: '确定',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked == null || !mounted) return;
    setState(() => _due = LocalDate.fromDateTime(picked));
  }

  InputDecoration _subtleInputDecoration(
    BuildContext context, {
    required String hintText,
    String? errorText,
  }) {
    final c = context.tokens.colors;
    return InputDecoration(
      hintText: hintText,
      isDense: true,
      errorText: errorText,
      filled: true,
      fillColor: c.bgSubtle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.borderStrong),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final today = ref.watch(clockProvider).today();
    final prev = widget.previous?.subscription;
    final per = prev == null ? '' : ' ${formatPerCycle(prev.cycle)}';
    final readPrice = _priceRead
        ? Money(priceMinor: _read.priceMinor!, currency: _read.currency!)
        : null;
    final quotaText = _formatSnapshotQuota();

    String? before(Object? now, Object? old, String Function() show) =>
        prev == null || now == null || now == old ? null : show();

    final rows = <_FieldLine>[
      if (_read.accountName case final name?)
        _FieldLine(label: '账号', value: name),
      _FieldLine(
        label: '套餐',
        value: _read.planName,
        before: before(_read.planName, prev?.planName, () => prev!.planName),
        input: TextField(
          controller: _plan,
          decoration: _subtleInputDecoration(context, hintText: '如 Plus（选填）'),
        ),
      ),
      _FieldLine(
        label: '价格',
        value: readPrice == null ? null : '${formatMoney(readPrice)}$per',
        before: prev == null || readPrice == null
            ? null
            : before(
                readPrice,
                prev.price,
                () => prev.price == null ? '未知' : formatMoney(prev.price!),
              ),
        input: Row(
          children: [
            PopupMenuButton<String>(
              tooltip: '币种',
              initialValue: _currency,
              onSelected: (cur) => setState(() => _currency = cur),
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
                padding: EdgeInsets.only(right: t.space.s2),
                child: Text(
                  '${currencySymbol(_currency)} $_currency ▾',
                  style: t.text.body.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            Expanded(
              child: TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _subtleInputDecoration(
                  context,
                  hintText: '金额（选填）',
                  errorText: _amountError,
                ),
              ),
            ),
          ],
        ),
      ),
      _FieldLine(
        label: '到期日',
        value: _noExpiry
            ? '不限时'
            : _read.nextDueDate == null
            ? null
            : '${formatMonthDay(_read.nextDueDate!, today: today)}'
                  '（${formatDaysLeftShort(today.daysUntil(_read.nextDueDate!))}）',
        before: before(
          _read.nextDueDate,
          prev?.nextDueDate,
          () => formatMonthDay(prev!.nextDueDate, today: today),
        ),
        input: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppButton(
            label: _due == null
                ? (prev == null ? '选择日期（必填）' : '选择日期')
                : formatFullDate(_due!),
            icon: Icons.event_outlined,
            onPressed: () => _pickDue(today),
          ),
        ),
      ),
      if (prev == null && !_noExpiry)
        _FieldLine(
          label: '计费周期',
          value: null,
          status: '请核对',
          input: SpringSegmentedControl<BillingCycle>(
            semanticLabel: '计费周期',
            items: const [
              SpringSegmentItem(value: BillingCycle.monthly, label: '每月'),
              SpringSegmentItem(value: BillingCycle.quarterly, label: '每季'),
              SpringSegmentItem(value: BillingCycle.yearly, label: '每年'),
            ],
            selected: _cycle ?? _guessCycle(today),
            onChanged: (v) => setState(() => _cycle = v),
          ),
        ),
      if (quotaText != null)
        _FieldLine(
          label: _read.quotaUnit == QuotaUnit.bytes
              ? '剩余流量'
              : _read.quotaUnit == QuotaUnit.balanceMinor
              ? '当前余额'
              : '剩余点数',
          value: quotaText,
        ),
      if (_read.autoRenew != null)
        _FieldLine(
          label: '自动续费',
          value: _read.autoRenew! ? '开' : '关',
          before: before(
            _read.autoRenew,
            prev?.autoRenew,
            () => prev!.autoRenew ? '开' : '关',
          ),
        ),
    ];

    final changes = rows.where((r) => r.before != null).length;
    final hPad = t.isDesktop ? 28.0 : 20.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(hPad, t.space.s5, hPad, t.space.s4),
            children: [
              Semantics(
                header: true,
                child: Text('确认读取结果', style: t.text.title1),
              ),
              if (prev != null) ...[
                SizedBox(height: t.space.s1),
                Text(
                  changes == 0 ? '无变化' : '$changes 项变化',
                  style: t.text.subhead.copyWith(color: c.textSecondary),
                ),
              ],
              SizedBox(height: t.space.s4),
              const Divider(),
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(),
                rows[i],
              ],
              const Divider(),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            hPad,
            t.space.s3,
            hPad,
            t.space.s4 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: c.bgCanvas,
            border: Border(
              top: BorderSide(
                color: c.borderHairline,
                width: t.isDesktop ? 1 : 0.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: t.isDesktop ? 40 : 48,
                child: FilledButton(
                  onPressed: _canSave ? () => widget.onSave(_result()) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.textOnAccent,
                    disabledBackgroundColor: c.accent.withValues(alpha: 0.35),
                    disabledForegroundColor: c.textOnAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: t.text.body.copyWith(
                      fontSize: t.isDesktop ? 14 : 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: widget.busy
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.textOnAccent,
                          ),
                        )
                      : const Text('保存'),
                ),
              ),
              SizedBox(height: t.space.s2),
              AppButton(
                label: '修改后保存',
                large: !t.isDesktop,
                expand: true,
                onPressed: _canSave
                    ? () => widget.onEditAfter(_result())
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One frameless hairline key-value row: label left, read value right (or
/// missing-field input cleanly below).
class _FieldLine extends StatelessWidget {
  const _FieldLine({
    required this.label,
    required this.value,
    this.before,
    this.input,
    this.status = '未读取到',
  });

  final String label;

  /// Read value; null = not found.
  final String? value;

  /// Previous value when it changed ("与之前相比").
  final String? before;
  final Widget? input;

  /// Shown next to the label while [value] is null.
  final String status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final read = value;
    if (read == null) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: t.text.body.copyWith(color: c.textSecondary),
                ),
                const Spacer(),
                Text(
                  status,
                  style: t.text.footnote.copyWith(color: c.warningFg),
                ),
              ],
            ),
            if (input != null) ...[SizedBox(height: t.space.s2), input!],
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space.s3 + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: t.text.body.copyWith(color: c.textSecondary),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        read,
                        textAlign: TextAlign.end,
                        style: t.text.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Semantics(
                      label: '从网页读取',
                      child: Icon(
                        Icons.link_rounded,
                        size: 13.5,
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
                if (before != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    '之前：$before',
                    textAlign: TextAlign.end,
                    style: t.text.footnote.copyWith(color: c.textTertiary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
