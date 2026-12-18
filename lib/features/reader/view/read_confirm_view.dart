import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/subscription_snapshot.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../../domain/value_objects/money.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';

/// ④ 确认结果 (docs/design/04 §4): read fields with a 🔗 source mark;
/// fields that were not found become inputs; with an existing
/// subscription each changed field shows what it was before.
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
      priceMinor: _priceRead ? _read.priceMinor : amount,
      currency: _priceRead
          ? _read.currency
          : (amount == null ? null : _currency),
    );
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

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final today = ref.watch(clockProvider).today();
    final prev = widget.previous?.subscription;
    final per = prev == null ? '' : ' ${formatPerCycle(prev.cycle)}';
    final readPrice = _priceRead
        ? Money(priceMinor: _read.priceMinor!, currency: _read.currency!)
        : null;

    String? before(Object? now, Object? old, String Function() show) =>
        prev == null || now == null || now == old ? null : show();

    final rows = <Widget>[
      _FieldLine(
        label: '套餐',
        value: _read.planName,
        before: before(_read.planName, prev?.planName, () => prev!.planName),
        input: TextField(
          controller: _plan,
          decoration: const InputDecoration(
            hintText: '如 Plus（选填）',
            isDense: true,
          ),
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
              onSelected: (c) => setState(() => _currency = c),
              itemBuilder: (_) => [
                for (final c in supportedCurrencies)
                  PopupMenuItem(
                    value: c,
                    child: Text(
                      '${currencySymbol(c)}  $c · ${currencyName(c)}',
                    ),
                  ),
              ],
              child: Padding(
                padding: EdgeInsets.only(right: t.space.s2),
                child: Text(
                  '${currencySymbol(_currency)} $_currency ▾',
                  style: t.text.body.copyWith(color: t.colors.accent),
                ),
              ),
            ),
            Expanded(
              child: TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: '金额（选填）',
                  isDense: true,
                  errorText: _amountError,
                ),
              ),
            ),
          ],
        ),
      ),
      _FieldLine(
        label: '下次扣费',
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
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: _due == null
                ? (prev == null ? '选择日期（必填）' : '选择日期')
                : formatFullDate(_due!),
            icon: Icons.event_outlined,
            onPressed: () => _pickDue(today),
          ),
        ),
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
    final changes = rows
        .whereType<_FieldLine>()
        .where((r) => r.before != null)
        .length;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        t.space.s5,
        t.space.s6,
        t.space.s5,
        t.space.s6,
      ),
      children: [
        Semantics(
          header: true,
          child: Text('读取到以下信息，请确认', style: t.text.title2),
        ),
        if (prev != null) ...[
          SizedBox(height: t.space.s1),
          Text(
            changes == 0 ? '与之前相比没有变化' : '与之前相比，有 $changes 项变化',
            style: t.text.subhead.copyWith(color: t.colors.textSecondary),
          ),
        ],
        SizedBox(height: t.space.s4),
        AppCard(
          padding: EdgeInsets.symmetric(
            horizontal: t.space.s4,
            vertical: t.space.s2,
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                rows[i],
              ],
            ],
          ),
        ),
        SizedBox(height: t.space.s2),
        Row(
          children: [
            Icon(Icons.link_rounded, size: 14, color: t.colors.textTertiary),
            SizedBox(width: t.space.s1),
            Expanded(
              child: Text(
                '= 从网页读取。读取不到的项可以在这里补填。',
                style: t.text.footnote.copyWith(color: t.colors.textTertiary),
              ),
            ),
          ],
        ),
        SizedBox(height: t.space.s5),
        AppButton.primary(
          label: '保存',
          large: true,
          expand: true,
          loading: widget.busy,
          onPressed: _canSave ? () => widget.onSave(_result()) : null,
        ),
        SizedBox(height: t.space.s2),
        AppButton(
          label: '修改后保存',
          large: true,
          expand: true,
          onPressed: _canSave ? () => widget.onEditAfter(_result()) : null,
        ),
      ],
    );
  }
}

/// One confirmed field: label, read value with 🔗, or「未读取到」+ input.
class _FieldLine extends StatelessWidget {
  const _FieldLine({
    required this.label,
    required this.value,
    this.before,
    this.input,
  });

  final String label;

  /// Read value; null = not found.
  final String? value;

  /// Previous value when it changed ("与之前相比").
  final String? before;
  final Widget? input;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final read = value;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: t.text.body.copyWith(color: c.textSecondary),
            ),
          ),
          Expanded(
            child: read == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '未读取到',
                        style: t.text.footnote.copyWith(color: c.warningFg),
                      ),
                      if (input != null) ...[
                        SizedBox(height: t.space.s1),
                        input!,
                      ],
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              read,
                              style: t.text.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(width: t.space.s1),
                          Semantics(
                            label: '从网页读取',
                            child: Icon(
                              Icons.link_rounded,
                              size: 15,
                              color: c.accent,
                            ),
                          ),
                        ],
                      ),
                      if (before != null)
                        Container(
                          margin: EdgeInsets.only(top: t.space.s1),
                          padding: EdgeInsets.symmetric(
                            horizontal: t.space.s2,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(t.radius.xs),
                          ),
                          child: Text(
                            '之前：$before',
                            style: t.text.footnote.copyWith(color: c.accent),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
