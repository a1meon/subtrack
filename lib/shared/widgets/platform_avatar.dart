import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import '../../domain/entities/platform.dart';
import 'platform_icons.dart';

/// Platform avatar rendering brand-authentic vector emblems for all 36 built-in
/// platforms and selectable vector icons / swatches for custom subscriptions.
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
      final emoji = platform.iconEmoji;
      final text = emoji ?? platform.monogram;
      final fontSize = size * (text.characters.length > 1 ? 0.36 : 0.41);
      final bg = avatarColor(platform, context);
      final fg = emoji != null
          ? c.textPrimary
          : (bg.computeLuminance() > 0.55 ? c.textPrimary : Colors.white);
      avatar = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: radius),
        child: Text(
          text,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.02 * fontSize,
            fontSize: emoji != null ? size * 0.48 : fontSize,
            height: 1,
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

  /// Resolves the brand or hashed background color for [platform].
  static Color avatarColor(Platform platform, BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final spec = PlatformIconRegistry.resolveForPlatform(platform);
    if (spec != null) return spec.backgroundFor(brightness);
    final hex = brightness == Brightness.dark
        ? platform.colorDark
        : platform.colorLight;
    return parseHexColor(hex) ?? context.tokens.colors.bgSubtle;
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

/// Renders a resolved [PlatformIconSpec] inside a squircle badge.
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
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: radius),
      child: spec.brandGlyph != null
          ? CustomPaint(
              size: Size.square(size),
              painter: BrandGlyphPainter(
                glyph: spec.brandGlyph!,
                color: fg,
                secondary: spec.accentSecondary,
              ),
            )
          : Icon(
              spec.iconData ?? Icons.apps_rounded,
              size: size * 0.54,
              color: fg,
            ),
    );
  }
}
