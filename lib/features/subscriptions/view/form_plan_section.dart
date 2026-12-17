import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/value_objects/cycle_unit.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../subscription_form_model.dart';
import 'field_row.dart';

/// Plan suggestions per platform (docs/design/04 §3).
const _planSuggestions = {
  'chatgpt': ['Plus', 'Pro', 'Team'],
  'claude': ['Pro', 'Max', 'Team'],
  'runninghub': ['基础版', '专业版', '年度会员'],
};

/// 套餐 group: plan name (with suggestions), price + currency, cycle.
class FormPlanSection extends StatefulWidget {
  const FormPlanSection({
    super.key,
    required this.model,
    required this.platform,
    required this.errors,
    required this.onChanged,
  });

  final SubscriptionFormModel model;
  final Platform platform;
  final Map<FormFieldId, String> errors;
  final VoidCallback onChanged;

  @override
  State<FormPlanSection> createState() => _FormPlanSectionState();
}

class _FormPlanSectionState extends State<FormPlanSection> {
  late final _plan = TextEditingController(text: widget.model.planName);
  late final _price = TextEditingController(text: widget.model.priceText);
  final _priceFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Format with thousands separators when the field loses focus (02 §7).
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
  void dispose() {
    _plan.dispose();
    _price.dispose();
    _priceFocus.dispose();
    super.dispose();
  }

  void _set(void Function(SubscriptionFormModel m) f) {
    f(widget.model);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final m = widget.model;
    final suggestions = _planSuggestions[widget.platform.id] ?? const [];
    return GroupedSection(
      title: '套餐',
      children: [
        FieldRow(
          label: '套餐名称',
          controller: _plan,
          hint: suggestions.isEmpty ? '选填' : '选填，如 ${suggestions.first}',
          onChanged: (v) => _set((m) => m.planName = v),
        ),
        if (suggestions.isNotEmpty && m.planName.isEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(t.space.s4, 0, t.space.s4, t.space.s3),
            child: Wrap(
              spacing: t.space.s2,
              children: [
                for (final s in suggestions)
                  ActionChip(
                    label: Text(s),
                    labelStyle: t.text.footnote.copyWith(
                      color: t.colors.accent,
                    ),
                    backgroundColor: t.colors.accentSoft,
                    side: BorderSide.none,
                    onPressed: () {
                      _plan.text = s;
                      _set((m) => m.planName = s);
                    },
                  ),
              ],
            ),
          ),
        FieldRow(
          label: '价格',
          controller: _price,
          focusNode: _priceFocus,
          hint: '必填',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: widget.errors[FormFieldId.price],
          onChanged: (v) => _set((m) => m.priceText = v),
          prefix: PopupMenuButton<String>(
            tooltip: '币种',
            initialValue: m.currency,
            onSelected: (c) => _set((m) => m.currency = c),
            itemBuilder: (_) => [
              for (final c in supportedCurrencies)
                PopupMenuItem(
                  value: c,
                  child: Text('${currencySymbol(c)}  $c · ${currencyName(c)}'),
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
                  style: t.text.body.copyWith(color: t.colors.accent),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: t.space.s4,
            vertical: t.space.s2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('周期', style: t.text.body),
              SizedBox(height: t.space.s2),
              AppSegmented<CyclePreset>(
                semanticLabel: '周期',
                segments: const [
                  (CyclePreset.week, '每周'),
                  (CyclePreset.month, '每月'),
                  (CyclePreset.quarter, '每季'),
                  (CyclePreset.year, '每年'),
                  (CyclePreset.custom, '自定义'),
                ],
                selected: m.preset,
                onChanged: (p) => _set((m) => m.preset = p),
              ),
            ],
          ),
        ),
        if (m.preset == CyclePreset.custom)
          _CustomCycle(
            model: m,
            onChanged: widget.onChanged,
            error: widget.errors[FormFieldId.customCount],
          ),
      ],
    );
  }
}

/// "每 [N] [天/月]" stepper for custom cycles.
class _CustomCycle extends StatelessWidget {
  const _CustomCycle({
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
    final units = {CycleUnit.day, CycleUnit.month, m.customUnit}.toList();
    String unitName(CycleUnit u) => switch (u) {
      CycleUnit.day => '天',
      CycleUnit.week => '周',
      CycleUnit.month => '月',
      CycleUnit.year => '年',
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(t.space.s4, 0, t.space.s4, t.space.s2),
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
              Semantics(
                label: '每 ${m.customCount} ${unitName(m.customUnit)}',
                liveRegion: true,
                excludeSemantics: true,
                child: Text('${m.customCount}', style: t.text.headline),
              ),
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
                segments: [for (final u in units) (u, unitName(u))],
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
    );
  }
}
