import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Builds [ThemeData] for [brightness] from [AppTokens].
///
/// TODO(F1): typography scale (mobile/desktop), component themes, tabular
/// figures for amounts (docs/design/01 §3).
ThemeData buildAppTheme(Brightness brightness) {
  final tokens = brightness == Brightness.dark
      ? AppTokens.dark
      : AppTokens.light;
  final c = tokens.colors;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.textOnAccent,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: c.textPrimary,
    secondary: c.accent,
    onSecondary: c.textOnAccent,
    error: c.dangerFg,
    onError: c.textOnAccent,
    errorContainer: c.dangerBg,
    onErrorContainer: c.dangerFg,
    surface: c.bgSurface,
    onSurface: c.textPrimary,
    onSurfaceVariant: c.textSecondary,
    surfaceContainerHighest: c.bgSubtle,
    outline: c.borderStrong,
    outlineVariant: c.borderDefault,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bgCanvas,
    dividerColor: c.borderDefault,
    focusColor: c.focusRing,
    appBarTheme: AppBarTheme(
      backgroundColor: c.bgCanvas,
      foregroundColor: c.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    extensions: [tokens],
  );
}
