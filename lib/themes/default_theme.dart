import 'package:flutter/material.dart';

import 'package:cognium_frontend/themes/app_theme.dart';
import 'package:cognium_frontend/themes/theme_tokens.dart';

class DefaultTheme extends AppTheme {
  @override
  String get id => 'automata';

  @override
  String get name => 'Automata';

  late final VariantTheme _light = VariantTheme(
    variant: ThemeVariants.light,
    appColors: AppColors(
      primary: Color(0xFF4B4A3F),
      onPrimary: Color(0xFFF0E8CE),
      secondary: Color(0xFF6D6958),
      onSecondary: Color(0xFFF3ECD3),
      tertiary: Color(0xFF8A7A55),
      onTertiary: Color(0xFF1F1B12),
      accent: Color(0xFF6A6148),
      background: Color(0xFFD6D1BA),
      surface: Color(0xFFE4DFC9),
      surfaceVariant: Color(0xFFC9C4AC),
      onSurface: Color(0xFF2D2C25),
      disabled: Color(0xFFA39E89),
    ),
    borderColors: BorderColors(
      border: Color(0xFFB9B49D),
      borderSubtle: Color(0xFFC8C3AC),
      divider: Color(0xFFB9B49D),
      outline: Color(0xFF5B584A),
    ),
    stateColors: StateColors(
      success: Color(0xFF4E6041),
      onSuccess: Color(0xFFF2EBD3),
      warning: Color(0xFF8A6A2E),
      onWarning: Color(0xFFF3E9CC),
      error: Color(0xFF9A4E45),
      onError: Color(0xFFF7E8DC),
      info: Color(0xFF476B7A),
      onInfo: Color(0xFFEAF3F5),
    ),
    interactionColors: InteractionColors(
      hover: Color(0xFFCEC9B2),
      pressed: Color(0xFFB8B39C),
      selected: Color(0xFFC4BEA5),
      focus: Color(0xFF4B4A3F),
    ),
    appBorder: AppBorder(radius: 0, width: 1.0),
    appShadows: AppShadows(
      blurRadius: 0.0,
      blurStyle: BlurStyle.normal,
      spread: 0.0,
      offsetX: 0.0,
      offsetY: 0.0,
    ),
  );

  late final VariantTheme _dark = VariantTheme(
    variant: ThemeVariants.dark,
    appColors: AppColors(
      primary: Color(0xFFC6B993),
      onPrimary: Color(0xFF1B1B16),
      secondary: Color(0xFF7F7A67),
      onSecondary: Color(0xFFEAE3C9),
      tertiary: Color(0xFFB29D70),
      onTertiary: Color(0xFF1D1911),
      accent: Color(0xFFC6B993),
      background: Color(0xFF171815),
      surface: Color(0xFF20211D),
      surfaceVariant: Color(0xFF2D2E28),
      onSurface: Color(0xFFD9D4BA),
      disabled: Color(0xFF5C5A4D),
    ),
    borderColors: BorderColors(
      border: Color(0xFF3D3D34),
      borderSubtle: Color(0xFF30312A),
      divider: Color(0xFF3D3D34),
      outline: Color(0xFF6B6756),
    ),
    stateColors: StateColors(
      success: Color(0xFF8B9A78),
      onSuccess: Color(0xFF151910),
      warning: Color(0xFFC2A25D),
      onWarning: Color(0xFF201A0F),
      error: Color(0xFFB8695D),
      onError: Color(0xFF1F1210),
      info: Color(0xFF7E9BA8),
      onInfo: Color(0xFF10181B),
    ),
    interactionColors: InteractionColors(
      hover: Color(0xFF2B2C26),
      pressed: Color(0xFF373830),
      selected: Color(0xFF424236),
      focus: Color(0xFFC6B993),
    ),
    appBorder: AppBorder(radius: 0, width: 1.0),
    appShadows: AppShadows(
      blurRadius: 0.0,
      blurStyle: BlurStyle.normal,
      spread: 0.0,
      offsetX: 0.0,
      offsetY: 0.0,
    ),
  );

  @override
  VariantTheme get light => _light;

  @override
  VariantTheme get dark => _dark;
}
