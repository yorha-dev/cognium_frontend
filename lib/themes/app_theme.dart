import 'package:flutter/material.dart';

import 'package:cognium_frontend/themes/theme_tokens.dart';

enum ThemeVariants { light, dark }

abstract class AppTheme {
  String get id;
  String get name;

  VariantTheme get light;
  VariantTheme get dark;

  Map<ThemeVariants, VariantTheme> get themes => {
    ThemeVariants.light: light,
    ThemeVariants.dark: dark,
  };

  VariantTheme resolve(ThemeVariants variant) {
    return switch (variant) {
      ThemeVariants.light => light,
      ThemeVariants.dark => dark,
    };
  }
}

class VariantTheme {
  final ThemeVariants variant;

  final AppColors appColors;
  final BorderColors borderColors;
  final StateColors stateColors;
  final InteractionColors interactionColors;

  final AppBorder appBorder;
  final AppShadows appShadows;

  late final ThemeData themeData = _createThemeData();

  ThemeData _createThemeData() {
    final brightness = switch (variant) {
      ThemeVariants.light => Brightness.light,
      ThemeVariants.dark => Brightness.dark,
    };

    final scheme = ColorScheme(
      brightness: brightness,
      primary: appColors.primary,
      onPrimary: appColors.onPrimary,
      secondary: appColors.secondary,
      onSecondary: appColors.onSecondary,
      tertiary: appColors.tertiary,
      onTertiary: appColors.onTertiary,
      error: stateColors.error,
      onError: stateColors.onError,
      surface: appColors.background,
      onSurface: appColors.onSurface,
      surfaceContainer: appColors.surface,
      surfaceContainerHighest: appColors.surfaceVariant,
      outline: borderColors.outline,
      outlineVariant: borderColors.border,
      onSurfaceVariant: Color.lerp(
        appColors.onSurface,
        appColors.surface,
        0.38,
      )!,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );

    final muted = Color.lerp(appColors.onSurface, appColors.surface, 0.38)!;
    final textTheme = base.textTheme
        .apply(
          bodyColor: appColors.onSurface,
          displayColor: appColors.onSurface,
        )
        .copyWith(
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            color: appColors.onSurface,
            fontSize: 14,
            height: 1.45,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(
            color: muted,
            fontSize: 12,
            height: 1.35,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            color: appColors.onSurface,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        );

    return base.copyWith(
      scaffoldBackgroundColor: appColors.background,
      canvasColor: appColors.background,
      dividerColor: borderColors.divider,
      primaryColor: appColors.primary,
      disabledColor: appColors.disabled,
      hoverColor: interactionColors.hover,
      highlightColor: interactionColors.pressed,
      focusColor: interactionColors.focus,
      splashColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      visualDensity: VisualDensity.compact,
      textTheme: textTheme,
      iconTheme: IconThemeData(color: appColors.onSurface, size: 18),
    );
  }

  VariantTheme({
    required this.variant,
    required this.appColors,
    required this.borderColors,
    required this.stateColors,
    required this.interactionColors,
    required this.appBorder,
    required this.appShadows,
  });
}
