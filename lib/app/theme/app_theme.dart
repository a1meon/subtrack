import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Whether [platform] uses the desktop (Mac) type scale and control sizes.
bool isDesktopPlatform(TargetPlatform platform) => switch (platform) {
  TargetPlatform.macOS ||
  TargetPlatform.windows ||
  TargetPlatform.linux => true,
  _ => false,
};

/// Builds [ThemeData] for [brightness] from [AppTokens] (docs/design/01).
///
/// [platform] picks the mobile or desktop type scale; defaults to the
/// current target platform.
ThemeData buildAppTheme(Brightness brightness, {TargetPlatform? platform}) {
  final target = platform ?? defaultTargetPlatform;
  final tokens = AppTokens.of(brightness, desktop: isDesktopPlatform(target));
  final c = tokens.colors;
  final t = tokens.text;
  final r = tokens.radius;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.textOnAccent,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: c.accent,
    secondary: c.accent,
    onSecondary: c.textOnAccent,
    secondaryContainer: c.accentSoft,
    onSecondaryContainer: c.accent,
    error: c.dangerFg,
    onError: c.textOnAccent,
    errorContainer: c.dangerBg,
    onErrorContainer: c.dangerFg,
    surface: c.bgSurface,
    onSurface: c.textPrimary,
    onSurfaceVariant: c.textSecondary,
    surfaceContainerLowest: c.bgCanvas,
    surfaceContainerLow: c.bgSurface,
    surfaceContainer: c.bgSurface,
    surfaceContainerHigh: c.bgElevated,
    surfaceContainerHighest: c.bgSubtle,
    outline: c.borderStrong,
    outlineVariant: c.borderDefault,
    inverseSurface: c.textPrimary,
    onInverseSurface: c.bgSurface,
    shadow: const Color(0xFF0F1115),
    scrim: const Color(0x59000000),
  );
  final textTheme = TextTheme(
    displayLarge: t.display,
    displayMedium: t.largeTitle,
    displaySmall: t.title1,
    headlineLarge: t.title1,
    headlineMedium: t.title2,
    headlineSmall: t.title2,
    titleLarge: t.title2,
    titleMedium: t.headline,
    titleSmall: t.headline,
    bodyLarge: t.body,
    bodyMedium: t.callout,
    bodySmall: t.footnote,
    labelLarge: t.headline,
    labelMedium: t.subhead,
    labelSmall: t.caption,
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(r.sm),
  );
  final buttonSize = Size(tokens.controlHeight, tokens.controlHeight);
  final buttonPadding = EdgeInsets.symmetric(
    horizontal: tokens.isDesktop ? tokens.space.s3 : tokens.space.s4,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    platform: target,
    colorScheme: scheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: c.bgCanvas,
    canvasColor: c.bgCanvas,
    dividerColor: c.borderDefault,
    focusColor: c.focusRing,
    hoverColor: c.bgSubtle,
    highlightColor: c.bgSubtle,
    splashFactory: tokens.isDesktop
        ? NoSplash.splashFactory
        : InkSparkle.splashFactory,
    visualDensity: tokens.isDesktop
        ? VisualDensity.compact
        : VisualDensity.standard,
    materialTapTargetSize: tokens.isDesktop
        ? MaterialTapTargetSize.shrinkWrap
        : MaterialTapTargetSize.padded,
    appBarTheme: AppBarTheme(
      backgroundColor: c.bgCanvas,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: !tokens.isDesktop,
      titleTextStyle: t.headline,
      iconTheme: IconThemeData(color: c.accent),
      actionsIconTheme: IconThemeData(color: c.accent),
    ),
    iconTheme: IconThemeData(color: c.textSecondary, size: 20),
    dividerTheme: DividerThemeData(
      color: c.borderDefault,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.textOnAccent,
        textStyle: t.headline,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accent,
        textStyle: t.headline,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.textPrimary,
        textStyle: t.headline,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        side: BorderSide(color: c.borderStrong),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.accent,
        minimumSize: Size.square(tokens.minTapTarget),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: c.bgSubtle,
      isDense: tokens.isDesktop,
      hintStyle: t.body.copyWith(color: c.textTertiary),
      labelStyle: t.body.copyWith(color: c.textSecondary),
      errorStyle: t.footnote.copyWith(color: c.dangerFg),
      contentPadding: EdgeInsets.symmetric(
        horizontal: tokens.space.s3,
        vertical: tokens.isDesktop ? tokens.space.s2 : tokens.space.s3,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r.sm),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r.sm),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r.sm),
        borderSide: BorderSide(color: c.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r.sm),
        borderSide: BorderSide(color: c.dangerFg),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r.sm),
        borderSide: BorderSide(color: c.dangerFg, width: 1.5),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.accent,
      selectionColor: c.accentSoft,
      selectionHandleColor: c.accent,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.textOnAccent : c.bgSurface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.accent : c.borderStrong,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.accent : null,
      ),
      checkColor: WidgetStatePropertyAll(c.textOnAccent),
      side: BorderSide(color: c.borderStrong, width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.xs / 1.5),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.accent,
      circularTrackColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      elevation: tokens.isDark ? 0 : 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.lg),
        side: tokens.isDark
            ? BorderSide(color: c.borderDefault)
            : BorderSide.none,
      ),
      titleTextStyle: t.title2,
      contentTextStyle: t.callout.copyWith(color: c.textSecondary),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bgCanvas,
      modalBackgroundColor: c.bgCanvas,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.borderStrong,
      dragHandleSize: const Size(36, 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.lg)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      textStyle: t.body,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.sm),
        side: BorderSide(color: c.borderDefault),
      ),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.bgElevated),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.sm),
            side: BorderSide(color: c.borderDefault),
          ),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.textPrimary,
      contentTextStyle: t.callout.copyWith(color: c.bgSurface),
      actionTextColor: tokens.isDark ? c.accentPressed : c.accentSoft,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r.sm)),
    ),
    tooltipTheme: TooltipThemeData(
      textStyle: t.footnote.copyWith(color: c.bgSurface),
      decoration: BoxDecoration(
        color: c.textPrimary,
        borderRadius: BorderRadius.circular(r.xs),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.bgElevated,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: c.bgElevated,
      headerForegroundColor: c.textPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r.lg)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: c.bgElevated,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r.lg)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        // iOS is left out on purpose: PageTransitionsTheme then falls back
        // to CupertinoPageTransitionsBuilder, which gives the native slide
        // and the edge swipe-back gesture.
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    extensions: [tokens],
  );
}
