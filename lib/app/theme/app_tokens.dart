import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_elevation.dart';
import 'app_layout.dart';
import 'app_motion.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';
import 'design_tokens.dart';

/// Design tokens as a [ThemeExtension]; read with `context.tokens`.
///
/// All colours, type, spacing and radii come from here — never hard-code
/// them (docs/architecture.md §12, docs/design/README).
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.brightness,
    required this.isDesktop,
    required this.colors,
    required this.text,
    required this.space,
    required this.radius,
    required this.elevation,
    required this.motion,
    required this.layout,
  });

  /// Tokens for [brightness]; [desktop] selects the Mac type scale and
  /// control sizes (docs/design/01 §3.2).
  factory AppTokens.of(Brightness brightness, {required bool desktop}) {
    final dark = brightness == Brightness.dark;
    final colors = dark ? darkColors : lightColors;
    return AppTokens(
      brightness: brightness,
      isDesktop: desktop,
      colors: colors,
      text: AppTextStyles.fromScale(
        desktop ? desktopTypeScale : mobileTypeScale,
        colors.textPrimary,
      ),
      space: appSpacing,
      radius: appRadii,
      elevation: dark ? AppElevation.dark : AppElevation.light,
      motion: appMotion,
      layout: appLayout,
    );
  }

  final Brightness brightness;

  /// Mac/desktop form factor: smaller type, 28pt controls, hover states.
  final bool isDesktop;
  final AppColors colors;
  final AppTextStyles text;
  final AppSpacing space;
  final AppRadii radius;
  final AppElevation elevation;
  final AppMotion motion;
  final AppLayout layout;

  bool get isDark => brightness == Brightness.dark;

  /// Height of a standard button (docs/design/02 §6).
  double get controlHeight => isDesktop ? 28 : 44;

  /// Height of a grouped form row (docs/design/02 §7).
  double get formRowHeight => isDesktop ? 36 : 48;

  /// Minimum hit target (docs/design/01 §4).
  double get minTapTarget => isDesktop ? 28 : 44;

  @override
  AppTokens copyWith({
    Brightness? brightness,
    bool? isDesktop,
    AppColors? colors,
    AppTextStyles? text,
    AppSpacing? space,
    AppRadii? radius,
    AppElevation? elevation,
    AppMotion? motion,
    AppLayout? layout,
  }) => AppTokens(
    brightness: brightness ?? this.brightness,
    isDesktop: isDesktop ?? this.isDesktop,
    colors: colors ?? this.colors,
    text: text ?? this.text,
    space: space ?? this.space,
    radius: radius ?? this.radius,
    elevation: elevation ?? this.elevation,
    motion: motion ?? this.motion,
    layout: layout ?? this.layout,
  );

  @override
  AppTokens lerp(covariant AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      brightness: t < 0.5 ? brightness : other.brightness,
      isDesktop: t < 0.5 ? isDesktop : other.isDesktop,
      colors: AppColors.lerp(colors, other.colors, t),
      text: AppTextStyles.lerp(text, other.text, t),
      space: AppSpacing.lerp(space, other.space, t),
      radius: AppRadii.lerp(radius, other.radius, t),
      elevation: AppElevation.lerp(elevation, other.elevation, t),
      motion: t < 0.5 ? motion : other.motion,
      layout: t < 0.5 ? layout : other.layout,
    );
  }
}

/// `context.tokens` shortcut.
extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
