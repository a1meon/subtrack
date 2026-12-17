import 'package:flutter/painting.dart';

/// Shadows per brightness (docs/design/01 §6). Dark mode uses no shadows;
/// layers are separated by surface colour and a 1px border instead.
class AppElevation {
  const AppElevation({required this.card, required this.overlay});

  /// `elevation.1`: cards.
  final List<BoxShadow> card;

  /// `elevation.2`: sheets, menus, popovers.
  final List<BoxShadow> overlay;

  static const AppElevation light = AppElevation(
    card: [
      BoxShadow(color: Color(0x0A0F1115), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Color(0x0A0F1115), offset: Offset(0, 2), blurRadius: 8),
    ],
    overlay: [
      BoxShadow(color: Color(0x1A0F1115), offset: Offset(0, 8), blurRadius: 24),
      BoxShadow(color: Color(0x0F0F1115), offset: Offset(0, 2), blurRadius: 6),
    ],
  );

  static const AppElevation dark = AppElevation(card: [], overlay: []);

  static AppElevation lerp(AppElevation a, AppElevation b, double t) =>
      AppElevation(
        card: BoxShadow.lerpList(a.card, b.card, t) ?? const [],
        overlay: BoxShadow.lerpList(a.overlay, b.overlay, t) ?? const [],
      );
}
