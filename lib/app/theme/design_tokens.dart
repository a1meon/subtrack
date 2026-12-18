import 'package:flutter/painting.dart';

import 'app_colors.dart';
import 'app_layout.dart';
import 'app_motion.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'app_type_scale.dart';

/// V2.1 Editorial Paper Light tokens (frameless zero-hard-border craft).
const AppColors lightColors = AppColors(
  bgCanvas: Color(0xFFFFFFFF),
  bgSurface: Color(0xFFFFFFFF),
  bgElevated: Color(0xEBFFFFFF),
  bgSidebar: Color(0xFFF6F6F7),
  bgSubtle: Color(0xFFF3F3F5),
  bgThumb: Color(0xFFFFFFFF),
  bgHover: Color(0x09111113),
  bgSelected: Color(0xFFF3F3F5),
  borderHairline: Color(0xFFEFEFF1),
  borderPane: Color(0xFFECECEE),
  borderSpecular: Color(0xCCFFFFFF),
  borderDefault: Color(0xFFE4E4E7),
  borderStrong: Color(0xFFD4D4D8),
  textPrimary: Color(0xFF111113),
  textSecondary: Color(0xFF6B6B74),
  textTertiary: Color(0xFF9E9EA7),
  textOnAccent: Color(0xFFFFFFFF),
  accent: Color(0xFF111113),
  accentPressed: Color(0xFF27272A),
  accentSoft: Color(0x0F111113),
  focusRing: Color(0x38111113),
  dangerDot: Color(0xFFE5484D),
  dangerFg: Color(0xFFDC2626),
  dangerBg: Color(0xFFFEF2F2),
  dangerSolid: Color(0xFFE5484D),
  warningFg: Color(0xFFB45309),
  warningBg: Color(0xFFFFFBEB),
  warningSolid: Color(0xFFD97706),
  okFg: Color(0xFF15803D),
  okBg: Color(0xFFF0FDF4),
  okSolid: Color(0xFF15803D),
  vpnTrack: Color(0xFFEBEBEF),
  vpnFill: Color(0xFF27272A),
  scrim: Color(0x3D09090B),
  chartOther: Color(0xFFD4D4D8),
  chart: [
    Color(0xFF111113),
    Color(0xFF3F3F46),
    Color(0xFF52525B),
    Color(0xFF71717A),
    Color(0xFFA1A1AA),
    Color(0xFFD4D4D8),
  ],
);

/// V2.1 Quiet Obsidian Dark tokens (calm low-glare dark craft).
const AppColors darkColors = AppColors(
  bgCanvas: Color(0xFF0A0A0C),
  bgSurface: Color(0xFF131317),
  bgElevated: Color(0xE616161A),
  bgSidebar: Color(0xFF0F0F12),
  bgSubtle: Color(0xFF16161A),
  bgThumb: Color(0xFF25252C),
  bgHover: Color(0x0AFFFFFF),
  bgSelected: Color(0xFF16161A),
  borderHairline: Color(0x0FFFFFFF),
  borderPane: Color(0x12FFFFFF),
  borderSpecular: Color(0x12FFFFFF),
  borderDefault: Color(0x1AFFFFFF),
  borderStrong: Color(0x2EFFFFFF),
  textPrimary: Color(0xFFF4F4F6),
  textSecondary: Color(0xFF94949E),
  textTertiary: Color(0xFF5C5C66),
  textOnAccent: Color(0xFF0A0A0C),
  accent: Color(0xFFF4F4F6),
  accentPressed: Color(0xFFE4E4E8),
  accentSoft: Color(0x13FFFFFF),
  focusRing: Color(0x42F4F4F6),
  dangerDot: Color(0xFFFF6166),
  dangerFg: Color(0xFFF87171),
  dangerBg: Color(0x1FF87171),
  dangerSolid: Color(0xFFFF6166),
  warningFg: Color(0xFFF5A623),
  warningBg: Color(0x20F5A623),
  warningSolid: Color(0xFFF5A623),
  okFg: Color(0xFF4ADE80),
  okBg: Color(0x1F4ADE80),
  okSolid: Color(0xFF4ADE80),
  vpnTrack: Color(0x17FFFFFF),
  vpnFill: Color(0xFFD4D4D8),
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

/// `type.mobile` tokens: [fontSize, lineHeight, fontWeight] (V2.1 editorial scale).
const AppTypeScale mobileTypeScale = AppTypeScale(
  display: TypeSpec(42, 46, 600),
  largeTitle: TypeSpec(28, 34, 600),
  title1: TypeSpec(22, 28, 600),
  title2: TypeSpec(17, 22, 600),
  headline: TypeSpec(15, 20, 500),
  body: TypeSpec(15.5, 21, 400),
  callout: TypeSpec(14, 20, 400),
  subhead: TypeSpec(13, 18, 400),
  footnote: TypeSpec(12, 16, 400),
  caption: TypeSpec(11.5, 15, 500),
);

/// `type.desktop` tokens: [fontSize, lineHeight, fontWeight] (V2.1 editorial scale).
const AppTypeScale desktopTypeScale = AppTypeScale(
  display: TypeSpec(36, 40, 600),
  largeTitle: TypeSpec(20, 26, 600),
  title1: TypeSpec(19, 25, 600),
  title2: TypeSpec(15, 20, 600),
  headline: TypeSpec(13.5, 18, 500),
  body: TypeSpec(13, 18, 400),
  callout: TypeSpec(13, 18, 400),
  subhead: TypeSpec(12, 16, 400),
  footnote: TypeSpec(11.5, 15, 400),
  caption: TypeSpec(11, 14, 500),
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
