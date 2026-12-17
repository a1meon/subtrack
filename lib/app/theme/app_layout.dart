import 'dart:ui' show Size;

/// Breakpoints, layout sizes and alert thresholds (docs/design/01 §8,
/// tokens.json `breakpoint`, `layout`, `status.thresholdDays`).
class AppLayout {
  const AppLayout({
    required this.breakpointMedium,
    required this.breakpointExpanded,
    required this.sidebar,
    required this.listMin,
    required this.listMax,
    required this.contentMax,
    required this.sheetDesktop,
    required this.macWindowMin,
    required this.macWindowDefault,
    required this.dangerDays,
    required this.warningDays,
  });

  /// Window width where the two-pane layout starts.
  final double breakpointMedium;

  /// Window width where the three-pane layout starts.
  final double breakpointExpanded;
  final double sidebar;
  final double listMin;
  final double listMax;

  /// Max reading width of content; wider content is centred.
  final double contentMax;

  /// Width of centred form panels on wide screens.
  final double sheetDesktop;
  final Size macWindowMin;
  final Size macWindowDefault;

  /// Default alert thresholds (days); user-adjustable later.
  final int dangerDays;
  final int warningDays;
}
