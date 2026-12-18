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
import '../../../shared/widgets/spring_expander.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../subscription_form_model.dart';
import 'field_row.dart';

/// Plan name fallback suggestions when a platform has no structured [PlanPreset]s.
const _planSuggestions = {
  'chatgpt': ['Plus', 'Pro', 'Team'],
  'claude': ['Pro', 'Max', 'Team'],
  'runninghub': ['基础版', '专业版', '年度会员'],
};

/// 套餐 group: L3 quick plan presets, plan name, price + currency, cycle,
/// and V2 bundled/0-cost benefit switch.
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
  late final _bundledWith = TextEditingController(
    text: widget.model.bundledWith,
  );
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
    _bundledWith.dispose();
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
      _bundledWith.text = m.bundledWith;
    });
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
    return GroupedSection(
      title: '套餐',
      children: [
        if (presets.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(
              t.space.s4,
              t.space.s3,
              t.space.s4,
              t.space.s2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '快捷套餐预设',
                  style: t.text.caption.copyWith(color: c.textTertiary),
                ),
                SizedBox(height: t.space.s2),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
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
              ],
            ),
          ),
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
            padding: EdgeInsets.fromLTRB(t.space.s4, 0, t.space.s4, t.space.s3),
            child: Wrap(
              spacing: t.space.s2,
              children: [
                for (final s in suggestions)
                  ActionChip(
                    label: Text(s),
                    labelStyle: t.text.footnote.copyWith(color: c.accent),
                    backgroundColor: c.accentSoft,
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
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
        FormRow(
          label: '联合会员 / 附赠权益',
          trailing: Switch.adaptive(
            key: const ValueKey('form_is_bundled_switch'),
            value: m.isBundled,
            onChanged: (v) => _set((m) {
              m.isBundled = v;
              if (v && m.priceText.trim().isEmpty) {
                m.priceText = '0';
                _price.text = '0';
              }
            }),
          ),
        ),
        SpringExpander(
          expanded: m.isBundled,
          child: FieldRow(
            label: '归属权益包',
            controller: _bundledWith,
            hint: '选填，如 88VIP、京东 PLUS',
            error: widget.errors[FormFieldId.bundledWith],
            onChanged: (v) => _set((m) => m.bundledWith = v),
          ),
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
        ? ' · ${formatMoney(Money(priceMinor: minor, currency: cur))}${formatCycle(preset.cycle)}'
        : '';
    final label = '${preset.planName}$moneyPart';
    return Semantics(
      button: true,
      selected: selected,
      label: '套用预设 $label',
      excludeSemantics: true,
      child: TactileScale(
        child: Material(
          color: selected ? c.bgSelected : c.bgSubtle,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: selected ? c.borderStrong : c.borderHairline,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('plan_preset_${preset.planName}'),
            onTap: onTap,
            hoverColor: c.bgHover,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                label,
                style: t.text.footnote.tabular.copyWith(
                  color: selected ? c.textPrimary : c.textSecondary,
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
