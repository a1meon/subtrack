import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import '../../domain/entities/platform.dart';

/// Monochrome minimalist platform avatar (V2 Obsidian / Porcelain).
///
/// Uses `bg.subtle` fill + `1px border.hairline` (+ subtle dark top specular
/// rim) + `text.primary` monogram/emoji, eliminating V1's high-saturation
/// rainbow gradient wall. Corner radius = `size * 0.26` (`t.radius.icon`).
class PlatformAvatar extends StatelessWidget {
  const PlatformAvatar({
    super.key,
    required this.platform,
    this.size = 36,
    this.count,
  });

  final Platform platform;
  final double size;

  /// Optional account-count corner badge (lists grouped by platform).
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final emoji = platform.iconEmoji;
    final text = emoji ?? platform.monogram;
    final scale = MediaQuery.textScalerOf(context);
    final fontSize = size * (text.characters.length > 1 ? 0.36 : 0.41);
    final radius = BorderRadius.circular(t.radius.icon(size));

    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: radius,
        border: Border.all(color: c.borderHairline),
      ),
      foregroundDecoration: t.isDark
          ? BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.borderSpecular, const Color(0x00FFFFFF)],
                stops: const [0.0, 0.14],
              ),
            )
          : null,
      child: Text(
        text,
        maxLines: 1,
        // The icon is a fixed-size graphic; it must not grow with text scale.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: c.textPrimary,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.02 * fontSize,
          fontSize: emoji != null ? size * 0.48 : fontSize,
          height: 1,
        ),
      ),
    );

    final badgeCount = count;
    Widget result = avatar;
    if (badgeCount != null && badgeCount > 1) {
      result = Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
              padding: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: c.textPrimary,
                borderRadius: BorderRadius.circular(t.radius.full),
                border: Border.all(color: c.bgSurface, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '$badgeCount',
                textScaler: scale.clamp(maxScaleFactor: 1),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: c.bgSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return ExcludeSemantics(child: result);
  }

  /// Legacy helper retained for callers that hash custom platform names.
  static Color avatarColor(Platform platform, BuildContext context) =>
      context.tokens.colors.bgSubtle;

  /// FNV-1a over UTF-16 code units.
  static int stableHash(String s) {
    var h = 0x811c9dc5;
    for (final unit in s.trim().toLowerCase().codeUnits) {
      h ^= unit;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  /// `#RRGGBB` → [Color]; null when malformed.
  static Color? parseHexColor(String hex) {
    final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex.trim());
    if (m == null) return null;
    return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
  }
}
