import 'package:material_ui/material_ui.dart';

abstract final class AppPalette {
  static const canvas = Color(0xFF070C1B);
  static const midnight = Color(0xFF0A142A);
  static const navy = Color(0xFF0F1D38);
  static const surface = Color(0xFF132441);
  static const surfaceRaised = Color(0xFF192C4D);
  static const border = Color(0xFF2B4164);
  static const blue = Color(0xFF1680F8);
  static const cyan = Color(0xFF69C9E8);
  static const teal = Color(0xFF43B8C6);
  static const magenta = Color(0xFFBC5AA8);
  static const food = Color(0xFFF2BE79);
  static const text = Color(0xFFF2F6FC);
  static const textSoft = Color(0xFFC5D1E2);
  static const muted = Color(0xFF94A7C2);
  static const danger = Color(0xFFFFAAA7);
  static const success = Color(0xFF77D8AF);

  static const pageGradient = [canvas, Color(0xFF0A1530), Color(0xFF10254A)];

  static const cardGradient = [Color(0xFF142746), Color(0xFF10203C)];

  static const radius = 12.0;
  static const radiusLarge = 18.0;
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppPalette.blue,
    brightness: Brightness.dark,
    primary: AppPalette.blue,
    secondary: AppPalette.cyan,
    tertiary: AppPalette.magenta,
    surface: AppPalette.surface,
    error: AppPalette.danger,
  );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppPalette.radius),
    borderSide: const BorderSide(color: AppPalette.border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppPalette.canvas,
    canvasColor: AppPalette.navy,
    cardColor: AppPalette.surface,
    dividerColor: AppPalette.border,
    textTheme: Typography.material2021().white.apply(
      bodyColor: AppPalette.text,
      displayColor: AppPalette.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppPalette.navy,
      labelStyle: const TextStyle(color: AppPalette.muted),
      hintStyle: const TextStyle(color: AppPalette.muted),
      helperStyle: const TextStyle(color: AppPalette.muted),
      counterStyle: const TextStyle(color: AppPalette.muted),
      prefixIconColor: AppPalette.cyan,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppPalette.cyan, width: 1.5),
      ),
      errorBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppPalette.danger),
      ),
      focusedErrorBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppPalette.danger, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppPalette.blue,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppPalette.radius),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppPalette.cyan,
        side: const BorderSide(color: AppPalette.border, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppPalette.radius),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppPalette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppPalette.radius),
        side: const BorderSide(color: AppPalette.border),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppPalette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        side: const BorderSide(color: AppPalette.border),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppPalette.surface,
      headerBackgroundColor: AppPalette.navy,
      headerForegroundColor: AppPalette.text,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        side: const BorderSide(color: AppPalette.border),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppPalette.surface,
      dialBackgroundColor: AppPalette.navy,
      dialHandColor: AppPalette.cyan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        side: const BorderSide(color: AppPalette.border),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppPalette.surfaceRaised,
      textStyle: TextStyle(color: AppPalette.text),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppPalette.cyan,
      linearTrackColor: AppPalette.border,
    ),
  );
}
