import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';

/// Window size classes by logical width (docs/design/01 §8).
enum WindowClass {
  /// < 600: single column, pushed pages, bottom sheets.
  compact,

  /// 600–1023: list + detail, sidebar collapsed to an icon rail.
  medium,

  /// ≥ 1024: sidebar + list + detail.
  expanded;

  bool get isCompact => this == compact;
}

/// Size class of the current window.
WindowClass windowClassOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  final layout = context.tokens.layout;
  if (width >= layout.breakpointExpanded) return WindowClass.expanded;
  if (width >= layout.breakpointMedium) return WindowClass.medium;
  return WindowClass.compact;
}

/// Whether the user asked the system to reduce motion (01 §7): animations
/// then become short cross-fades.
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Centres [child] and caps its width at `layout.contentMax` (720).
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth});

  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth ?? context.tokens.layout.contentMax,
      ),
      child: child,
    ),
  );
}
