import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_tokens.dart';

/// One option inside [SpringSegmentedControl] / [SlidingCategoryBar].
class SpringSegmentItem<T> {
  const SpringSegmentItem({
    required this.value,
    required this.label,
    this.count,
    this.semanticLabel,
  });

  final T value;
  final String label;

  /// Optional silent tabular count shown to the right of [label]; hidden when
  /// null or `<= 0`.
  final int? count;
  final String? semanticLabel;
}

/// Physics-driven segmented control whose thumb smoothly glides and resizes
/// via [SpringSimulation] (`AppMotionV2.springSnappy`), preserving velocity
/// across rapid taps.
///
/// Degrades to a `120ms` opacity cross-fade under Reduced Motion.
class SpringSegmentedControl<T> extends StatefulWidget {
  const SpringSegmentedControl({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.dense = false,
    this.scrollable = false,
    this.outerRadius,
    this.thumbRadius,
    this.trackPadding,
    this.semanticLabel,
  });

  final List<SpringSegmentItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool dense;
  final bool scrollable;
  final double? outerRadius;
  final double? thumbRadius;
  final double? trackPadding;
  final String? semanticLabel;

  @override
  State<SpringSegmentedControl<T>> createState() =>
      _SpringSegmentedControlState<T>();
}

class _SpringSegmentedControlState<T> extends State<SpringSegmentedControl<T>>
    with TickerProviderStateMixin {
  final GlobalKey _trackKey = GlobalKey();
  late List<GlobalKey> _itemKeys;
  late final AnimationController _leftCtrl = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _widthCtrl = AnimationController.unbounded(
    vsync: this,
  );
  bool _measured = false;
  double _lastConstraintWidth = -1;

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _syncThumb(animate: false),
    );
  }

  @override
  void didUpdateWidget(covariant SpringSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
      _measured = false;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _syncThumb(animate: false),
      );
      return;
    }
    final selectionChanged = oldWidget.selected != widget.selected;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _syncThumb(animate: selectionChanged),
    );
  }

  @override
  void dispose() {
    _leftCtrl.dispose();
    _widthCtrl.dispose();
    super.dispose();
  }

  int get _selectedIndex {
    final idx = widget.items.indexWhere((i) => i.value == widget.selected);
    return idx < 0 ? 0 : idx;
  }

  void _syncThumb({required bool animate}) {
    if (!mounted || widget.items.isEmpty) return;
    final idx = _selectedIndex;
    if (idx >= _itemKeys.length) return;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[idx].currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null ||
        itemBox == null ||
        !trackBox.hasSize ||
        !itemBox.hasSize) {
      return;
    }
    final offset = itemBox.localToGlobal(Offset.zero, ancestor: trackBox);
    final targetLeft = offset.dx;
    final targetWidth = itemBox.size.width;
    if (targetWidth <= 0) return;

    final reduced = AppMotionV2.isReduced(context);
    if (!_measured || !animate || reduced) {
      _leftCtrl.stop();
      _widthCtrl.stop();
      _leftCtrl.value = targetLeft;
      _widthCtrl.value = targetWidth;
      if (!_measured) {
        setState(() => _measured = true);
      }
      return;
    }

    _leftCtrl.animateWith(
      SpringSimulation(
        AppMotionV2.springSnappy,
        _leftCtrl.value,
        targetLeft,
        _leftCtrl.velocity,
        tolerance: AppMotionV2.pixelTolerance,
      ),
    );
    _widthCtrl.animateWith(
      SpringSimulation(
        AppMotionV2.springSnappy,
        _widthCtrl.value,
        targetWidth,
        _widthCtrl.velocity,
        tolerance: AppMotionV2.pixelTolerance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final reduced = AppMotionV2.isReduced(context);
    final pad = widget.trackPadding ?? (widget.dense ? 2.0 : 3.0);
    final outer = widget.outerRadius ?? (widget.dense ? 8.0 : 12.0);
    final inner = widget.thumbRadius ?? (widget.dense ? 6.0 : 9.0);

    return Semantics(
      label: widget.semanticLabel,
      container: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (_measured &&
              constraints.maxWidth != _lastConstraintWidth &&
              constraints.maxWidth.isFinite) {
            _lastConstraintWidth = constraints.maxWidth;
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _syncThumb(animate: false),
            );
          } else if (constraints.maxWidth.isFinite) {
            _lastConstraintWidth = constraints.maxWidth;
          }

          final expandItems =
              !widget.dense &&
              !widget.scrollable &&
              constraints.hasBoundedWidth;

          Widget buildSegment(int index) {
            final item = widget.items[index];
            final active = item.value == widget.selected;
            final showCount = item.count != null && item.count! > 0;
            final baseStyle =
                (widget.dense || t.isDesktop ? t.text.footnote : t.text.subhead)
                    .copyWith(
                      fontSize: widget.dense
                          ? 11.5
                          : (t.isDesktop ? 12.0 : 13.0),
                      fontWeight: FontWeight.w500,
                      color: active ? c.textPrimary : c.textSecondary,
                    );
            final countStyle = t.text.caption.tabular.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: active ? c.textSecondary : c.textTertiary,
            );
            final seg = Semantics(
              button: true,
              selected: active,
              inMutuallyExclusiveGroup: true,
              label:
                  item.semanticLabel ??
                  (showCount ? '${item.label}，${item.count} 项' : item.label),
              excludeSemantics: true,
              child: GestureDetector(
                key: _itemKeys[index],
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onChanged(item.value),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: widget.dense ? 22 : (t.isDesktop ? 28 : 32),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.dense
                          ? 9
                          : (widget.scrollable ? 11 : 6),
                      vertical: widget.dense ? 2 : 4,
                    ),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: reduced
                                ? AppMotionV2.reduced
                                : const Duration(milliseconds: 160),
                            curve: AppMotionV2.standard,
                            style: baseStyle,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                          if (showCount) ...[
                            const SizedBox(width: 4),
                            AnimatedDefaultTextStyle(
                              duration: reduced
                                  ? AppMotionV2.reduced
                                  : const Duration(milliseconds: 160),
                              curve: AppMotionV2.standard,
                              style: countStyle,
                              child: Text(
                                '${item.count}',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            return expandItems ? Expanded(child: seg) : seg;
          }

          final thumb = AnimatedBuilder(
            animation: Listenable.merge([_leftCtrl, _widthCtrl]),
            builder: (context, child) {
              if (!_measured) return const SizedBox.shrink();
              return Positioned(
                left: _leftCtrl.value,
                top: 0,
                bottom: 0,
                width: _widthCtrl.value.clamp(0.0, double.infinity),
                child: IgnorePointer(child: child),
              );
            },
            child: AnimatedOpacity(
              opacity: _measured ? 1.0 : 0.0,
              duration: AppMotionV2.reduced,
              child: Container(
                decoration: BoxDecoration(
                  color: c.bgThumb,
                  borderRadius: BorderRadius.circular(inner),
                  border: Border.all(
                    color: t.isDark ? c.borderDefault : c.borderHairline,
                  ),
                  boxShadow: t.elevation.thumb,
                ),
                foregroundDecoration: t.isDark
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(inner),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [c.borderSpecular, const Color(0x00FFFFFF)],
                          stops: const [0.0, 0.18],
                        ),
                      )
                    : null,
              ),
            ),
          );

          final row = Row(
            mainAxisSize: expandItems ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: widget.scrollable
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.start,
            children: [
              for (var i = 0; i < widget.items.length; i++) buildSegment(i),
            ],
          );

          final track = Container(
            padding: EdgeInsets.all(pad),
            decoration: BoxDecoration(
              color: c.bgSubtle,
              borderRadius: BorderRadius.circular(outer),
              border: Border.all(color: c.borderHairline),
            ),
            child: Stack(
              key: _trackKey,
              clipBehavior: Clip.none,
              children: [thumb, row],
            ),
          );

          if (!widget.scrollable) return track;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 0,
              ),
              child: track,
            ),
          );
        },
      ),
    );
  }
}

/// Horizontal category rail built on [SpringSegmentedControl] with scrollable
/// narrow-screen overflow protection and silent tabular counters.
class SlidingCategoryBar<T> extends StatelessWidget {
  const SlidingCategoryBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.semanticLabel = '分类筛选',
  });

  final List<SpringSegmentItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SpringSegmentedControl<T>(
      items: items,
      selected: selected,
      onChanged: onChanged,
      scrollable: true,
      outerRadius: 12,
      thumbRadius: 9,
      trackPadding: 3,
      semanticLabel: semanticLabel,
    );
  }
}
