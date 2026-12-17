import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/design_tokens.dart';
import '../../domain/entities/platform.dart';

/// Monogram platform icon (docs/design/03, 02 §4): brand colour fill,
/// 1–2 letters, corner radius = side × 0.225. Sizes: 20 / 28 / 40 / 64.
///
/// Custom platforms have no brand colour; their fill is picked from the
/// chart palette by a stable hash of the name, so a name always gets the
/// same colour (computed locally, never synced, §3.3).
class PlatformAvatar extends StatelessWidget {
  const PlatformAvatar({
    super.key,
    required this.platform,
    this.size = 40,
    this.count,
  });

  final Platform platform;
  final double size;

  /// Optional account-count corner badge (lists grouped by platform).
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fill = avatarColor(platform, context);
    final emoji = platform.iconEmoji;
    final text = emoji ?? platform.monogram;
    // Dark ink is the light-mode primary text in both modes.
    final fg = _onColor(fill, t.colors.textOnAccent, lightColors.textPrimary);
    final scale = MediaQuery.textScalerOf(context);
    final fontSize = size * (text.characters.length > 1 ? 0.36 : 0.42);
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(t.radius.icon(size)),
        gradient: t.isDark
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  fill,
                  Color.lerp(fill, const Color(0xFF000000), 0.08)!,
                ],
              ),
      ),
      child: Text(
        text,
        maxLines: 1,
        // The icon is a fixed-size graphic; it must not grow with text scale.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w600,
          fontSize: emoji != null ? size * 0.5 : fontSize,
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
                color: t.colors.textPrimary,
                borderRadius: BorderRadius.circular(t.radius.full),
                border: Border.all(color: t.colors.bgSurface, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '$badgeCount',
                textScaler: scale.clamp(maxScaleFactor: 1),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: t.colors.bgSurface,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return ExcludeSemantics(child: result);
  }

  /// Fill colour for [platform] in the current brightness.
  static Color avatarColor(Platform platform, BuildContext context) {
    final t = context.tokens;
    if (platform.isCustom) {
      final palette = t.colors.chart;
      return palette[stableHash(platform.name) % palette.length];
    }
    final hex = t.isDark ? platform.colorDark : platform.colorLight;
    return parseHexColor(hex) ?? t.colors.chartOther;
  }

  /// FNV-1a over UTF-16 code units: same name → same colour on every device.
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

  /// White text unless the fill is too light for 3:1 contrast (03 spec).
  static Color _onColor(Color fill, Color light, Color dark) {
    final l = fill.computeLuminance();
    final contrastWithWhite = 1.05 / (l + 0.05);
    return contrastWithWhite >= 3 ? light : dark;
  }
}
