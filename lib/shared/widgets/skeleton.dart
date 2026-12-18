import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import 'adaptive.dart';

/// First-load placeholder (docs/design/02 §12): grey `bg.subtle` blocks
/// with a 1.2s shimmer; static when reduce-motion is on.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.rows = 4, this.showSummary = true});

  final int rows;
  final bool showSummary;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: '正在加载',
      liveRegion: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final v = _controller.value;
            final shimmer = LinearGradient(
              begin: Alignment(-1.5 + 3 * v, 0),
              end: Alignment(-0.5 + 3 * v, 0),
              colors: [
                t.colors.bgSubtle,
                t.colors.bgSurface,
                t.colors.bgSubtle,
              ],
            );
            Widget box(double w, double h, {double? r}) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                gradient: shimmer,
                borderRadius: BorderRadius.circular(r ?? t.radius.xs),
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.showSummary) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: t.space.s3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        box(96, 12),
                        SizedBox(height: t.space.s3),
                        box(180, 38),
                        SizedBox(height: t.space.s3),
                        box(130, 12),
                        SizedBox(height: t.space.s4),
                        const Divider(),
                      ],
                    ),
                  ),
                  SizedBox(height: t.space.s3),
                ],
                Column(
                  children: [
                    for (var i = 0; i < widget.rows; i++) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(start: 48),
                          child: Divider(),
                        ),
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: t.space.s3),
                        child: Row(
                          children: [
                            box(36, 36, r: t.radius.icon(36)),
                            SizedBox(width: t.space.s3),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  box(140, 12),
                                  SizedBox(height: t.space.s2),
                                  box(100, 10),
                                ],
                              ),
                            ),
                            box(48, 14),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
