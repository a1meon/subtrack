import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'design_tokens.dart';

/// Design tokens as a [ThemeExtension]; read with `context.tokens`.
///
/// All colours, spacing and radii come from here — never hard-code them
/// (docs/architecture.md §12, docs/design/README).
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.colors,
    required this.space,
    required this.radius,
  });

  static const AppTokens light = AppTokens(
    colors: lightColors,
    space: appSpacing,
    radius: appRadii,
  );

  static const AppTokens dark = AppTokens(
    colors: darkColors,
    space: appSpacing,
    radius: appRadii,
  );

  final AppColors colors;
  final AppSpacing space;
  final AppRadii radius;

  @override
  AppTokens copyWith({
    AppColors? colors,
    AppSpacing? space,
    AppRadii? radius,
  }) => AppTokens(
    colors: colors ?? this.colors,
    space: space ?? this.space,
    radius: radius ?? this.radius,
  );

  @override
  AppTokens lerp(covariant AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      colors: AppColors.lerp(colors, other.colors, t),
      space: AppSpacing.lerp(space, other.space, t),
      radius: AppRadii.lerp(radius, other.radius, t),
    );
  }
}

/// `context.tokens` shortcut.
extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
