import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/plan_preset.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/value_objects/cycle_unit.dart';
import '../../../domain/value_objects/money.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/app_segmented.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../subscription_form_model.dart';
import 'field_row.dart';

/// Plan name fallback suggestions when a platform has no structured [PlanPreset]s.
const _planSuggestions = {
  'chatgpt': ['Plus', 'Pro', 'Team'],
  'claude': ['Pro', 'Max', 'Team'],
  'runninghub': ['基础版', '专业版', '年度会员'],
};

/// 套餐与账号 group (V2.1): horizontal borderless quick preset pills (selected =
/// high-contrast `accent`), optional leading account rows, plan name, price +
/// currency, and zero-border single-layer cycle selector.
class FormPlanSection extends StatefulWidget {
  const FormPlanSection({
    super.key,
    required this.model,
    required this.platform,
    required this.errors,
    required this.onChanged,
    this.leadingRows = const [],
    this.onPresetApplied,
  });

  final SubscriptionFormModel model;
  final Platform platform;
  final Map<FormFieldId, String> errors;
  final VoidCallback onChanged;
  final List<Widget> leadingRows;
  final VoidCallback? onPresetApplied;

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
  void didUpdateWidget(covariant FormPlanSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_price.text != widget.model.priceText && !_priceFocus.hasFocus) {
      _price.text = widget.model.priceText;
    }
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

  void _applyPreset(PlanPreset preset) {
    _set((m) {
      m.applyPlanPreset(preset);
      _plan.text = m.planName;
      _price.text = m.priceText;
    });
    widget.onPresetApplied?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final m = widget.model;
    final presets = widget.platform.planPresets;
    final suggestions = presets.isNotEmpty
        ? const <String>[]
        : (_planSuggestions[widget.platform.id] ?? const []);
    final optionalPrice = m.isBundled || m.noExpiry;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
          SizedBox(height: t.space.s5),
        ],
        GroupedSection(
          title: '套餐与账号',
          children: [
            ...widget.leadingRows,
            FieldRow(
              label: '套餐名称',
              controller: _plan,
              hint: presets.isNotEmpty
                  ? '选填，如 ${presets.first.planName}'
                  : (suggestions.isEmpty ? '选填' : '选填，如 ${suggestions.first}'),
              onChanged: (v) => _set((m) => m.planName = v),
            ),
            if (suggestions.isNotEmpty && m.planName.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: t.space.s2),
                child: Wrap(
                  spacing: t.space.s2,
                  children: [
                    for (final s in suggestions)
                      ActionChip(
                        label: Text(s),
                        labelStyle: t.text.footnote.copyWith(
                          color: c.textPrimary,
                        ),
                        backgroundColor: c.bgSubtle,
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
              hint: optionalPrice ? '选填，默认 0' : '必填',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              error: widget.errors[FormFieldId.price],
              onChanged: (v) => _set((m) => m.priceText = v),
              prefix: PopupMenuButton<String>(
                tooltip: '币种',
                initialValue: m.currency,
                onSelected: (cur) => _set((m) => m.currency = cur),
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
            Padding(
              padding: EdgeInsets.symmetric(vertical: t.space.s2 + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('周期', style: t.text.body),
                  SizedBox(height: t.space.s2),
                  AppSegmented<CyclePreset>(
                    semanticLabel: '周期',
                    segments: const [
                      (CyclePreset.week, '周'),
                      (CyclePreset.month, '月'),
                      (CyclePreset.quarter, '季'),
                      (CyclePreset.year, '年'),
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
        ),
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
