import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import 'platform_avatar.dart';
import 'platform_icons.dart';
import 'tactile_scale.dart';

/// Opens the categorized 64-icon + 10-color Icon Picker for custom platforms.
///
/// Returns an encoded `ico:<iconId>@<swatchId>` string (always `<= 32` chars)
/// when the user confirms a choice, an empty string `''` when the user resets
/// back to the system monochrome default, or `null` when dismissed.
Future<String?> showPlatformIconPicker(
  BuildContext context, {
  String? initialEncoded,
}) {
  final t = context.tokens;
  final c = t.colors;
  final isMobile = MediaQuery.sizeOf(context).width < t.layout.breakpointMedium;

  final content = _PlatformIconPickerSheet(
    initialEncoded: initialEncoded,
    isMobile: isMobile,
  );

  if (!isMobile) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: c.bgSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.all(t.space.s6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radius.md),
          side: BorderSide(color: c.borderDefault),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
          child: content,
        ),
      ),
    );
  }

  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: c.bgCanvas,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) =>
        SizedBox(height: MediaQuery.sizeOf(ctx).height * 0.78, child: content),
  );
}

class _PlatformIconPickerSheet extends StatefulWidget {
  const _PlatformIconPickerSheet({
    required this.initialEncoded,
    required this.isMobile,
  });

  final String? initialEncoded;
  final bool isMobile;

  @override
  State<_PlatformIconPickerSheet> createState() =>
      _PlatformIconPickerSheetState();
}

class _PlatformIconPickerSheetState extends State<_PlatformIconPickerSheet> {
  late String _iconId;
  late String _swatchId;

  @override
  void initState() {
    super.initState();
    final decoded = decodePlatformIcon(widget.initialEncoded);
    final initialIcon = decoded != null
        ? PlatformIconRegistry.selectableById(decoded.iconId)
        : null;
    _iconId = initialIcon?.id ?? kSelectablePlatformIcons.first.id;
    _swatchId =
        decoded?.swatchId ??
        initialIcon?.defaultSwatchId ??
        kPlatformIconSwatches.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final brightness = Theme.of(context).brightness;
    final hPad = widget.isMobile ? 20.0 : 28.0;
    final previewEncoded = encodePlatformIcon(_iconId, swatchId: _swatchId);
    final previewSpec = PlatformIconRegistry.resolveEncoded(previewEncoded)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            widget.isMobile ? 4 : 18,
            hPad,
            12,
          ),
          child: Row(
            children: [
              PlatformIconBadge(
                spec: previewSpec,
                size: 40,
                radius: BorderRadius.circular(t.radius.icon(40)),
                brightness: brightness,
              ),
              SizedBox(width: t.space.s3),
              Expanded(
                child: Text(
                  '选择图标',
                  style: t.text.title2.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (widget.initialEncoded != null &&
                  widget.initialEncoded!.trim().isNotEmpty)
                TextButton(
                  key: const ValueKey('icon_picker_reset_default'),
                  onPressed: () => Navigator.of(context).pop(''),
                  child: Text(
                    '默认',
                    style: t.text.body.copyWith(color: c.textSecondary),
                  ),
                ),
              TextButton(
                key: const ValueKey('icon_picker_confirm'),
                onPressed: () => Navigator.of(context).pop(previewEncoded),
                child: Text(
                  '完成',
                  style: t.text.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        // Color swatch strip.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < kPlatformIconSwatches.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  _SwatchCircle(
                    swatch: kPlatformIconSwatches[i],
                    selected: _swatchId == kPlatformIconSwatches[i].id,
                    brightness: brightness,
                    onTap: () =>
                        setState(() => _swatchId = kPlatformIconSwatches[i].id),
                  ),
                ],
              ],
            ),
          ),
        ),
        const Divider(),
        // Categorized 64-icon grid.
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              hPad,
              12,
              hPad,
              20 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              for (final category in SelectableIconCategory.values) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 10),
                  child: Text(
                    category.label,
                    style: t.text.footnote.copyWith(
                      color: c.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final item in kSelectablePlatformIcons.where(
                      (x) => x.category == category,
                    ))
                      _IconCell(
                        item: item,
                        swatch: PlatformIconRegistry.swatchById(_swatchId),
                        selected: item.id == _iconId,
                        brightness: brightness,
                        onTap: () => setState(() => _iconId = item.id),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SwatchCircle extends StatelessWidget {
  const _SwatchCircle({
    required this.swatch,
    required this.selected,
    required this.brightness,
    required this.onTap,
  });

  final PlatformColorSwatch swatch;
  final bool selected;
  final Brightness brightness;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: swatch.label,
      child: TactileScale(
        child: GestureDetector(
          key: ValueKey('icon_swatch_${swatch.id}'),
          onTap: onTap,
          child: Container(
            width: 28,
            height: 28,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? c.textPrimary : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: swatch.bgFor(brightness),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconCell extends StatelessWidget {
  const _IconCell({
    required this.item,
    required this.swatch,
    required this.selected,
    required this.brightness,
    required this.onTap,
  });

  final SelectablePlatformIcon item;
  final PlatformColorSwatch swatch;
  final bool selected;
  final Brightness brightness;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final spec = PlatformIconSpec(
      id: item.id,
      backgroundLight: selected ? swatch.bgLight : c.bgSubtle,
      backgroundDark: selected ? swatch.bgDark : c.bgSubtle,
      foregroundLight: selected ? swatch.fgLight : c.textPrimary,
      foregroundDark: selected ? swatch.fgDark : c.textPrimary,
      brandGlyph: item.brandGlyph,
      iconData: item.iconData,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: TactileScale(
          child: GestureDetector(
            key: ValueKey('icon_option_${item.id}'),
            onTap: onTap,
            child: PlatformIconBadge(
              spec: spec,
              size: 44,
              radius: BorderRadius.circular(t.radius.icon(44)),
              brightness: brightness,
            ),
          ),
        ),
      ),
    );
  }
}
