import 'package:flutter/material.dart';

/// Paleta de la aplicacion: azul de obra, naranja de seguridad y fondos claros.
class AppColors {
  AppColors._();

  static const Color navy = Color(0xFF13232F);
  static const Color navySoft = Color(0xFF1F3647);
  static const Color orange = Color(0xFFF28C28);
  static const Color orangeDark = Color(0xFFC86A0C);
  static const Color surface = Color(0xFFF5F2EC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF17232B);
  static const Color muted = Color(0xFF5E6D77);
  static const Color border = Color(0xFFE4DED4);
  static const Color success = Color(0xFF2E7D5B);
  static const Color successBg = Color(0xFFE4F2EA);
  static const Color danger = Color(0xFFB23A3A);
  static const Color dangerBg = Color(0xFFFBE9E7);
  static const Color infoBg = Color(0xFFE8EEF3);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
    );
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.orange,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.navy,
      onPrimary: Colors.white,
      secondary: AppColors.orange,
      onSecondary: AppColors.navy,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.danger,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.surface,
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.navy,
        contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Estilo comun para los campos de texto.
InputDecoration campoDecoracion({
  required String etiqueta,
  String? pista,
  IconData? icono,
  Widget? sufijo,
  String? textoAyuda,
}) {
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return InputDecoration(
    labelText: etiqueta,
    hintText: pista,
    helperText: textoAyuda,
    helperMaxLines: 2,
    prefixIcon: icono == null
        ? null
        : Icon(icono, color: AppColors.muted, size: 22),
    suffixIcon: sufijo,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: borde,
    enabledBorder: borde,
    focusedBorder: borde.copyWith(
      borderSide: const BorderSide(color: AppColors.orange, width: 2),
    ),
    errorBorder: borde.copyWith(
      borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
    ),
    focusedErrorBorder: borde.copyWith(
      borderSide: const BorderSide(color: AppColors.danger, width: 2),
    ),
    labelStyle: const TextStyle(color: AppColors.muted),
    floatingLabelStyle: const TextStyle(
      color: AppColors.navy,
      fontWeight: FontWeight.w600,
    ),
  );
}
