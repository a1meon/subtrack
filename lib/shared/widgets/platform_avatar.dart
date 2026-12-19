import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import '../../domain/entities/platform.dart';
import 'platform_icons.dart';

/// Platform avatar rendering pure monochrome official vector marks for all 36
/// built-in platforms and unmatched defaults (black on light theme, white on
/// dark theme, transparent background with zero decoration), while preserving
/// explicit user-selected custom icons, swatches, and emojis.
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
    final brightness = Theme.of(context).brightness;
    final scale = MediaQuery.textScalerOf(context);
    final radius = BorderRadius.circular(t.radius.icon(size));
    final spec = PlatformIconRegistry.resolveForPlatform(platform);

    final Widget avatar;
    if (spec != null) {
      avatar = PlatformIconBadge(
        spec: spec,
        size: size,
        radius: radius,
        brightness: brightness,
      );
    } else {
      // Explicit plain emoji chosen/saved on a custom platform: render cleanly
      // without adding a synthetic colored background box.
      final emoji = platform.iconEmoji?.trim();
      final text = (emoji != null && emoji.isNotEmpty)
          ? emoji
          : platform.monogram;
      avatar = SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            text,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: brightness == Brightness.dark
                  ? const Color(0xFFFFFFFF)
                  : const Color(0xFF000000),
              fontWeight: FontWeight.w600,
              fontSize: emoji != null && emoji.isNotEmpty
                  ? size * 0.62
                  : size * 0.44,
              height: 1,
            ),
          ),
        ),
      );
    }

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
                border: Border.all(color: c.bgCanvas, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '$badgeCount',
                textScaler: scale.clamp(maxScaleFactor: 1),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: c.bgCanvas,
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

  /// Resolves the background color for [platform] (`Colors.transparent` for
  /// monochrome default marks; user-selected swatch color for custom icons).
  static Color avatarColor(Platform platform, BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final spec = PlatformIconRegistry.resolveForPlatform(platform);
    if (spec != null) return spec.backgroundFor(brightness);
    return Colors.transparent;
  }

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

/// Renders a resolved [PlatformIconSpec]:
/// - Bare transparent monochrome vector when [PlatformIconSpec.isMonochromeDefault]
///   is true (black on light theme, white on dark theme, zero container fill).
/// - Colored squircle badge when the user explicitly chose a custom icon & swatch.
class PlatformIconBadge extends StatelessWidget {
  const PlatformIconBadge({
    super.key,
    required this.spec,
    required this.size,
    required this.radius,
    required this.brightness,
  });

  final PlatformIconSpec spec;
  final double size;
  final BorderRadius radius;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final bg = spec.backgroundFor(brightness);
    final fg = spec.foregroundFor(brightness);
    final isBareMonochrome =
        spec.isMonochromeDefault && bg == Colors.transparent;

    final Widget glyph = spec.brandGlyph != null
        ? CustomPaint(
            size: Size.square(size),
            painter: BrandGlyphPainter(
              glyph: spec.brandGlyph!,
              color: fg,
              contained: !isBareMonochrome,
            ),
          )
        : Icon(
            spec.iconData ?? Icons.apps_rounded,
            size: size * (isBareMonochrome ? 0.68 : 0.54),
            color: fg,
          );

    if (isBareMonochrome) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: glyph),
      );
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: radius),
      child: glyph,
    );
  }
}
