import 'package:flutter/painting.dart';

/// Shadows per brightness (V2 Obsidian Dark Pro & Porcelain Light).
///
/// Obsidian dark cards avoid heavy black drop shadows and rely on 1px
/// hairline borders + top specular rim highlight; floating glass overlays
/// carry deep atmospheric depth.
class AppElevation {
  const AppElevation({
    required this.card,
    required this.overlay,
    required this.thumb,
  });

  /// `elevation.1`: cards.
  final List<BoxShadow> card;

  /// `elevation.2`: frosted glass sheets, dialogs, menus, toasts.
  final List<BoxShadow> overlay;

  /// `elevation.thumb`: active segmented control slider thumb.
  final List<BoxShadow> thumb;

  static const AppElevation light = AppElevation(
    card: [
      BoxShadow(color: Color(0x0609090B), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(
        color: Color(0x0809090B),
        offset: Offset(0, 8),
        blurRadius: 24,
        spreadRadius: -6,
      ),
    ],
    overlay: [
      BoxShadow(
        color: Color(0x2409090B),
        offset: Offset(0, 18),
        blurRadius: 48,
        spreadRadius: -12,
      ),
      BoxShadow(color: Color(0x0F09090B), offset: Offset(0, 2), blurRadius: 8),
    ],
    thumb: [
      BoxShadow(color: Color(0x0F09090B), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Color(0x0A09090B), offset: Offset(0, 2), blurRadius: 6),
    ],
  );

  static const AppElevation dark = AppElevation(
    card: [],
    overlay: [
      BoxShadow(
        color: Color(0xB8000000),
        offset: Offset(0, 24),
        blurRadius: 64,
        spreadRadius: -12,
      ),
    ],
    thumb: [
      BoxShadow(color: Color(0x59000000), offset: Offset(0, 2), blurRadius: 6),
    ],
  );

  static AppElevation lerp(AppElevation a, AppElevation b, double t) =>
      AppElevation(
        card: BoxShadow.lerpList(a.card, b.card, t) ?? const [],
        overlay: BoxShadow.lerpList(a.overlay, b.overlay, t) ?? const [],
        thumb: BoxShadow.lerpList(a.thumb, b.thumb, t) ?? const [],
      );
}
