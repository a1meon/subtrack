import 'package:flutter/painting.dart';

import 'app_colors.dart';
import 'app_layout.dart';
import 'app_motion.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'app_type_scale.dart';

/// V2 Porcelain Light tokens (clean neutral minimalism).
const AppColors lightColors = AppColors(
  bgCanvas: Color(0xFFFAFAFA),
  bgSurface: Color(0xFFFFFFFF),
  bgElevated: Color(0xD6FFFFFF),
  bgSidebar: Color(0xFFF4F4F5),
  bgSubtle: Color(0xFFF4F4F5),
  bgThumb: Color(0xFFFFFFFF),
  bgHover: Color(0x0909090B),
  bgSelected: Color(0x0F09090B),
  borderHairline: Color(0x0F09090B),
  borderSpecular: Color(0xCCFFFFFF),
  borderDefault: Color(0x1A09090B),
  borderStrong: Color(0x2E09090B),
  textPrimary: Color(0xFF09090B),
  textSecondary: Color(0xFF52525B),
  textTertiary: Color(0xFFA1A1AA),
  textOnAccent: Color(0xFFFFFFFF),
  accent: Color(0xFF18181B),
  accentPressed: Color(0xFF27272A),
  accentSoft: Color(0x0F09090B),
  focusRing: Color(0x3818181B),
  dangerDot: Color(0xFFE5484D),
  dangerFg: Color(0xFFDC2626),
  dangerBg: Color(0xFFFEF2F2),
  dangerSolid: Color(0xFFE5484D),
  warningFg: Color(0xFFB45309),
  warningBg: Color(0xFFFFFBEB),
  warningSolid: Color(0xFFD97706),
  okFg: Color(0xFF16A34A),
  okBg: Color(0xFFF0FDF4),
  okSolid: Color(0xFF16A34A),
  vpnTrack: Color(0x1409090B),
  vpnFill: Color(0xFF27272A),
  scrim: Color(0x3D09090B),
  chartOther: Color(0xFFD4D4D8),
  chart: [
    Color(0xFF18181B),
    Color(0xFF3F3F46),
    Color(0xFF52525B),
    Color(0xFF71717A),
    Color(0xFFA1A1AA),
    Color(0xFFD4D4D8),
  ],
);

/// V2 Obsidian Dark Pro tokens (default professional dark mode).
const AppColors darkColors = AppColors(
  bgCanvas: Color(0xFF09090B),
  bgSurface: Color(0xFF111114),
  bgElevated: Color(0xD118181B),
  bgSidebar: Color(0xFF0D0D0F),
  bgSubtle: Color(0xFF18181B),
  bgThumb: Color(0xFF24242C),
  bgHover: Color(0x0BFFFFFF),
  bgSelected: Color(0x13FFFFFF),
  borderHairline: Color(0x12FFFFFF),
  borderSpecular: Color(0x12FFFFFF),
  borderDefault: Color(0x1CFFFFFF),
  borderStrong: Color(0x33FFFFFF),
  textPrimary: Color(0xFFFAFAFA),
  textSecondary: Color(0xFFA1A1AA),
  textTertiary: Color(0xFF63636E),
  textOnAccent: Color(0xFF09090B),
  accent: Color(0xFFFAFAFA),
  accentPressed: Color(0xFFE4E4E8),
  accentSoft: Color(0x13FFFFFF),
  focusRing: Color(0x42FAFAFA),
  dangerDot: Color(0xFFFF6166),
  dangerFg: Color(0xFFF87171),
  dangerBg: Color(0x20F87171),
  dangerSolid: Color(0xFFFF6166),
  warningFg: Color(0xFFF5A623),
  warningBg: Color(0x20F5A623),
  warningSolid: Color(0xFFF5A623),
  okFg: Color(0xFF4ADE80),
  okBg: Color(0x1F4ADE80),
  okSolid: Color(0xFF4ADE80),
  vpnTrack: Color(0x1AFFFFFF),
  vpnFill: Color(0xFFE4E4E7),
  scrim: Color(0x85000000),
  chartOther: Color(0xFF3F3F46),
  chart: [
    Color(0xFFE4E4E7),
    Color(0xFFA1A1AA),
    Color(0xFF71717A),
    Color(0xFF52525B),
    Color(0xFF3F3F46),
    Color(0xFF27272A),
  ],
);

/// `space` tokens (4pt grid).
const AppSpacing appSpacing = AppSpacing(
  s1: 4,
  s2: 8,
  s3: 12,
  s4: 16,
  s5: 20,
  s6: 24,
  s8: 32,
  s10: 40,
  s12: 48,
);

/// `radius` tokens (V2: 16px list cards, 20px summary card, 0.26 icon ratio).
const AppRadii appRadii = AppRadii(
  xs: 6,
  sm: 10,
  md: 16,
  lg: 20,
  full: 999,
  iconRatio: 0.26,
);

/// `type.mobile` tokens: [fontSize, lineHeight, fontWeight].
const AppTypeScale mobileTypeScale = AppTypeScale(
  display: TypeSpec(38, 42, 600),
  largeTitle: TypeSpec(28, 34, 600),
  title1: TypeSpec(24, 30, 600),
  title2: TypeSpec(18, 24, 500),
  headline: TypeSpec(15, 20, 500),
  body: TypeSpec(17, 22, 400),
  callout: TypeSpec(15, 20, 400),
  subhead: TypeSpec(13, 18, 400),
  footnote: TypeSpec(12, 16, 400),
  caption: TypeSpec(12, 16, 500),
);

/// `type.desktop` tokens: [fontSize, lineHeight, fontWeight].
const AppTypeScale desktopTypeScale = AppTypeScale(
  display: TypeSpec(34, 38, 600),
  largeTitle: TypeSpec(20, 26, 600),
  title1: TypeSpec(18, 24, 600),
  title2: TypeSpec(16, 22, 500),
  headline: TypeSpec(13.5, 18, 500),
  body: TypeSpec(13, 18, 400),
  callout: TypeSpec(13, 18, 400),
  subhead: TypeSpec(12, 16, 400),
  footnote: TypeSpec(11.5, 15, 400),
  caption: TypeSpec(11.5, 15, 500),
);

/// `motion` tokens (milliseconds).
const AppMotion appMotion = AppMotion(
  fast: Duration(milliseconds: 140),
  base: Duration(milliseconds: 280),
  slow: Duration(milliseconds: 360),
);

/// `breakpoint`, `layout` and `status.thresholdDays` tokens.
const AppLayout appLayout = AppLayout(
  breakpointMedium: 600,
  breakpointExpanded: 1024,
  sidebar: 220,
  listMin: 360,
  listMax: 446,
  contentMax: 720,
  sheetDesktop: 560,
  macWindowMin: Size(760, 560),
  macWindowDefault: Size(1180, 760),
  dangerDays: 3,
  warningDays: 7,
);
