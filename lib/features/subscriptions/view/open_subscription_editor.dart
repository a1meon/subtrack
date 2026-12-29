import 'dart:ui' show ImageFilter;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import 'subscription_editor.dart';

/// Popped by the editor when the user chose「修改后保存」inside the read flow.
class EditAfterReadRequest {
  const EditAfterReadRequest({
    required this.subscriptionId,
    required this.platformId,
    required this.accountId,
  });

  final String? subscriptionId;
  final String platformId;
  final String? accountId;
}

/// Opens the add/edit subscription panel:
/// - Desktop (`>= breakpointMedium`): centred frosted-glass modal with
///   [AppMotionV2.springSmooth] scale+lift (`0.96 -> 1.0`, `+20px -> 0`).
/// - Mobile (`< breakpointMedium`): spring-animated rounded bottom drawer
///   with follow-finger pull-to-dismiss handle.
Future<void> openSubscriptionEditor(
  BuildContext context, {
  String? subscriptionId,
  String? platformId,
  String? accountId,
  bool newAccount = false,
  String? suggestedLabel,
}) async {
  final t = context.tokens;
  final size = MediaQuery.sizeOf(context);
  final reduced = AppMotionV2.isReduced(context);
  final isMobile = size.width < t.layout.breakpointMedium;

  final editor = SubscriptionEditor(
    subscriptionId: subscriptionId,
    platformId: platformId,
    accountId: accountId,
    newAccount: newAccount,
    suggestedLabel: suggestedLabel,
  );

  final Object? result = isMobile
      ? await _openMobileDrawer(context, editor: editor, reduced: reduced)
      : await _openDesktopModal(
          context,
          editor: editor,
          maxWidth: t.layout.sheetDesktop,
          maxHeight: (size.height * 0.86).clamp(0.0, 640.0),
          reduced: reduced,
        );

  if (result is EditAfterReadRequest && context.mounted) {
    final subscriptionId = result.subscriptionId;
    await openSubscriptionEditor(
      context,
      subscriptionId: subscriptionId,
      platformId: subscriptionId == null ? result.platformId : null,
      accountId: subscriptionId == null ? result.accountId : null,
    );
  }
}

// Only dismiss from the backdrop when the editor allows an immediate pop.
// Never turn an outside click into a back-step that discards form input.
void _tapBackdrop(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route != null &&
      route.isCurrent &&
      route.popDisposition == RoutePopDisposition.pop) {
    Navigator.of(context).maybePop();
  }
}

Future<Object?> _openDesktopModal(
  BuildContext context, {
  required Widget editor,
  required double maxWidth,
  required double maxHeight,
  required bool reduced,
}) {
  final springCurve = SpringCurve(AppMotionV2.springSmooth);
  return showGeneralDialog<Object?>(
    context: context,
    barrierDismissible: false,
    barrierLabel: '关闭订阅面板',
    barrierColor: Colors.transparent,
    transitionDuration: reduced ? AppMotionV2.reduced : AppMotionV2.smooth,
    pageBuilder: (dialogContext, _, _) {
      final t = dialogContext.tokens;
      final c = t.colors;
      final radius = BorderRadius.circular(16);
      return Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        insetPadding: EdgeInsets.all(t.space.s6),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
          child: SizedBox(
            width: maxWidth,
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: t.elevation.overlay,
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.bgElevated,
                        borderRadius: radius,
                        border: Border.all(color: c.borderDefault, width: 1),
                      ),
                      child: Material(color: Colors.transparent, child: editor),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, animation, _, child) {
      final c = ctx.tokens.colors;
      if (reduced) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _tapBackdrop(ctx),
                child: Opacity(
                  opacity: animation.value,
                  child: ColoredBox(color: c.scrim),
                ),
              ),
            ),
            FadeTransition(opacity: animation, child: child),
          ],
        );
      }

      final isReversing = animation.status == AnimationStatus.reverse;
      final opacityT = isReversing
          ? AppMotionV2.exit.transform(animation.value)
          : AppMotionV2.decel.transform(animation.value);
      final motionT = isReversing
          ? AppMotionV2.exit.transform(animation.value)
          : springCurve.transform(animation.value);

      final scale = isReversing ? 0.97 + 0.03 * motionT : 0.96 + 0.04 * motionT;
      final dy = isReversing ? 0.0 : (1.0 - motionT) * 20.0;

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _tapBackdrop(ctx),
              child: RepaintBoundary(
                child: Opacity(
                  opacity: opacityT.clamp(0.0, 1.0),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: ColoredBox(color: c.scrim),
                  ),
                ),
              ),
            ),
          ),
          Opacity(
            opacity: opacityT.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(scale: scale, child: child),
            ),
          ),
        ],
      );
    },
  );
}

Future<Object?> _openMobileDrawer(
  BuildContext context, {
  required Widget editor,
  required bool reduced,
}) {
  final springCurve = SpringCurve(AppMotionV2.springSmooth);
  return showGeneralDialog<Object?>(
    context: context,
    barrierDismissible: false,
    barrierLabel: '关闭订阅面板',
    barrierColor: Colors.transparent,
    transitionDuration: reduced ? AppMotionV2.reduced : AppMotionV2.smooth,
    pageBuilder: (dialogContext, _, _) => _SpringBottomDrawer(child: editor),
    transitionBuilder: (ctx, animation, _, child) {
      final c = ctx.tokens.colors;
      if (reduced) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => _tapBackdrop(ctx),
                child: Opacity(
                  opacity: animation.value,
                  child: ColoredBox(color: c.scrim),
                ),
              ),
            ),
            FadeTransition(opacity: animation, child: child),
          ],
        );
      }

      final isReversing = animation.status == AnimationStatus.reverse;
      final opacityT = isReversing
          ? AppMotionV2.exit.transform(animation.value)
          : AppMotionV2.decel.transform(animation.value);
      final slideT = isReversing
          ? AppMotionV2.exit.transform(animation.value)
          : springCurve.transform(animation.value);

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => _tapBackdrop(ctx),
              child: RepaintBoundary(
                child: Opacity(
                  opacity: opacityT.clamp(0.0, 1.0),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: ColoredBox(color: c.scrim),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FractionalTranslation(
              translation: Offset(0, (1.0 - slideT).clamp(-0.04, 1.0)),
              child: child,
            ),
          ),
        ],
      );
    },
  );
}

/// Interactive drag-to-dismiss spring bottom drawer for mobile.
class _SpringBottomDrawer extends StatefulWidget {
  const _SpringBottomDrawer({required this.child});

  final Widget child;

  @override
  State<_SpringBottomDrawer> createState() => _SpringBottomDrawerState();
}

class _SpringBottomDrawerState extends State<_SpringBottomDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dragCtrl = AnimationController.unbounded(
    vsync: this,
    value: 0.0,
  );

  @override
  void dispose() {
    _dragCtrl.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = (_dragCtrl.value + details.delta.dy).clamp(
      0.0,
      double.infinity,
    );
    _dragCtrl.value = next;
  }

  void _onDragEnd(DragEndDetails details, double maxHeight) {
    final velocity = details.velocity.pixelsPerSecond.dy;
    if (velocity > 700 || _dragCtrl.value > maxHeight * 0.30) {
      Navigator.of(context).maybePop();
      _snapBack();
      return;
    }
    _snapBack();
  }

  void _snapBack() {
    _dragCtrl.animateWith(
      SpringSimulation(
        AppMotionV2.springSnappy,
        _dragCtrl.value,
        0.0,
        0.0,
        tolerance: AppMotionV2.pixelTolerance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final size = MediaQuery.sizeOf(context);
    final maxHeight = size.height * 0.92;
    final radius = BorderRadius.vertical(top: Radius.circular(t.radius.lg));

    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedBuilder(
        animation: _dragCtrl,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, _dragCtrl.value),
          child: child,
        ),
        child: Material(
          color: c.bgCanvas,
          shape: RoundedRectangleBorder(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: double.infinity,
            height: maxHeight,
            child: Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: _onDragUpdate,
                  onVerticalDragEnd: (d) => _onDragEnd(d, maxHeight),
                  onVerticalDragCancel: _snapBack,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 4),
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: c.borderStrong,
                          borderRadius: BorderRadius.circular(t.radius.full),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
