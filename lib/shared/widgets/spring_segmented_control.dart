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
    final outer = widget.outerRadius ?? (widget.dense ? 8.0 : 10.0);
    final inner = widget.thumbRadius ?? (widget.dense ? 6.0 : 8.0);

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
                  boxShadow: t.elevation.thumb,
                ),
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

/// Frameless editorial underline category bar (V2.1) with full-width hairline
/// baseline, `1.5px` spring-animated active indicator, and quiet tabular counts.
class SlidingCategoryBar<T> extends StatefulWidget {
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
  State<SlidingCategoryBar<T>> createState() => _SlidingCategoryBarState<T>();
}

class _SlidingCategoryBarState<T> extends State<SlidingCategoryBar<T>>
    with TickerProviderStateMixin {
  final GlobalKey _railKey = GlobalKey();
  final _scroll = ScrollController(keepScrollOffset: false);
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
      (_) => _syncIndicator(animate: false),
    );
  }

  @override
  void didUpdateWidget(covariant SlidingCategoryBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
      _measured = false;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _syncIndicator(animate: false),
      );
      return;
    }
    final selectionChanged = oldWidget.selected != widget.selected;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _syncIndicator(animate: selectionChanged),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    _leftCtrl.dispose();
    _widthCtrl.dispose();
    super.dispose();
  }

  int get _selectedIndex {
    final idx = widget.items.indexWhere((i) => i.value == widget.selected);
    return idx < 0 ? 0 : idx;
  }

  void _syncIndicator({required bool animate}) {
    if (!mounted || widget.items.isEmpty) return;
    final idx = _selectedIndex;
    if (idx >= _itemKeys.length) return;
    final railBox = _railKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[idx].currentContext?.findRenderObject() as RenderBox?;
    if (railBox == null ||
        itemBox == null ||
        !railBox.hasSize ||
        !itemBox.hasSize) {
      return;
    }
    final offset = itemBox.localToGlobal(Offset.zero, ancestor: railBox);
    final targetLeft = offset.dx;
    final targetWidth = itemBox.size.width;
    if (targetWidth <= 0) return;

    final reduced = AppMotionV2.isReduced(context);
    // A selection can come from the overflow menu or the Mac sidebar.
    // Scroll only this horizontal viewport, leaving the parent sheet still.
    if (_scroll.hasClients) {
      final position = _scroll.position;
      final width = position.viewportDimension;
      if (targetLeft < position.pixels ||
          targetLeft + targetWidth > position.pixels + width) {
        final target = (targetLeft - (width - targetWidth) / 2).clamp(
          0.0,
          position.maxScrollExtent,
        );
        if (animate && !reduced) {
          _scroll.animateTo(
            target,
            duration: AppMotionV2.base,
            curve: AppMotionV2.decel,
          );
        } else {
          _scroll.jumpTo(target);
        }
      }
    }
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
    final gap = t.isDesktop ? 16.0 : 20.0;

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
              (_) => _syncIndicator(animate: false),
            );
          } else if (constraints.maxWidth.isFinite) {
            _lastConstraintWidth = constraints.maxWidth;
          }

          Widget buildTab(int index) {
            final item = widget.items[index];
            final active = item.value == widget.selected;
            final showCount = item.count != null && item.count! > 0;
            final labelStyle = (t.isDesktop ? t.text.subhead : t.text.callout)
                .copyWith(
                  fontSize: t.isDesktop ? 12.5 : 13.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? c.textPrimary : c.textSecondary,
                );
            final countStyle = t.text.caption.tabular.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: active ? c.textSecondary : c.textTertiary,
            );
            return Semantics(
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
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: t.isDesktop ? 6 : 8,
                      bottom: t.isDesktop ? 8 : 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: reduced
                              ? AppMotionV2.reduced
                              : const Duration(milliseconds: 160),
                          curve: AppMotionV2.standard,
                          style: labelStyle,
                          child: Text(item.label, maxLines: 1, softWrap: false),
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
            );
          }

          final indicator = AnimatedBuilder(
            animation: Listenable.merge([_leftCtrl, _widthCtrl]),
            builder: (context, child) {
              if (!_measured) return const SizedBox.shrink();
              return Positioned(
                left: _leftCtrl.value,
                bottom: 0,
                width: _widthCtrl.value.clamp(0.0, double.infinity),
                height: 1.5,
                child: IgnorePointer(child: child),
              );
            },
            child: AnimatedOpacity(
              opacity: _measured ? 1.0 : 0.0,
              duration: AppMotionV2.reduced,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.textPrimary,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          );

          final row = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < widget.items.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                buildTab(i),
              ],
            ],
          );

          return DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.borderHairline)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: AnimatedBuilder(
                    animation: _scroll,
                    builder: (_, child) => ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) {
                        final position = _scroll.position;
                        const opaque = Colors.white;
                        const clear = Colors.transparent;
                        return LinearGradient(
                          colors: [
                            position.extentBefore > 0 ? clear : opaque,
                            opaque,
                            opaque,
                            position.extentAfter > 0 ? clear : opaque,
                          ],
                          stops: const [0, 0.06, 0.94, 1],
                        ).createShader(bounds);
                      },
                      child: child,
                    ),
                    child: SingleChildScrollView(
                      controller: _scroll,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Stack(
                        key: _railKey,
                        clipBehavior: Clip.none,
                        children: [row, indicator],
                      ),
                    ),
                  ),
                ),
                if (widget.items.length > 5)
                  PopupMenuButton<T>(
                    tooltip: '更多分类',
                    constraints: const BoxConstraints(
                      minWidth: 168,
                      maxWidth: 280,
                    ),
                    initialValue: widget.selected,
                    onSelected: widget.onChanged,
                    itemBuilder: (_) => [
                      for (final item in widget.items)
                        PopupMenuItem<T>(
                          value: item.value,
                          height: t.isDesktop ? 36 : 44,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(item.label, style: t.text.body),
                              ),
                              if (item.count != null)
                                Text(
                                  '${item.count}',
                                  style: t.text.footnote.tabular.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 10,
                        top: 8,
                        bottom: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '更多',
                            style: t.text.subhead.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: c.textPrimary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
