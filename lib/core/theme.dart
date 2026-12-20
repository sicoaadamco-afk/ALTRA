import 'package:material_ui/material_ui.dart';

/// STRONGER palette: muted sage, warm beige, charcoal, soft terracotta, off-white.
class Palette {
  Palette._();

  static const sage = Color(0xFF7F9174);
  static const sageDeep = Color(0xFF5E7154);
  static const sageSoft = Color(0xFFDCE3D3);
  static const beige = Color(0xFFEDE3D3);
  static const sand = Color(0xFFDCCDB6);
  static const charcoal = Color(0xFF2E2D2B);
  static const charcoalSoft = Color(0xFF5F5B55);
  static const terracotta = Color(0xFFC0714F);
  static const terracottaSoft = Color(0xFFF1D9CC);
  static const offWhite = Color(0xFFFAF7F2);
  static const white = Color(0xFFFFFFFF);

  // Readiness colours (muted, never alarming).
  static const green = Color(0xFF6E8B5E);
  static const yellow = Color(0xFFCB9C45);
  static const red = Color(0xFFB45F4D);

  // Dark mode surfaces.
  static const night = Color(0xFF1C1B1A);
  static const nightSurface = Color(0xFF262523);
  static const nightHigh = Color(0xFF32302D);
  static const paper = Color(0xFFEDE7DD);
  static const paperSoft = Color(0xFFB7AFA4);

  /// Chart series colours (validated for both themes).
  static const series = [sage, terracotta, Color(0xFF8A7C6B), Color(0xFF6F8796), yellow];
}

class AppTheme {
  AppTheme._();

  static const radius = 22.0;
  static const heading = 'Lora';
  static const body = 'NunitoSans';

  static ThemeData light() => _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: Palette.sageDeep,
      onPrimary: Palette.white,
      primaryContainer: Palette.sageSoft,
      onPrimaryContainer: Palette.charcoal,
      secondary: Palette.terracotta,
      onSecondary: Palette.white,
      secondaryContainer: Palette.terracottaSoft,
      onSecondaryContainer: Palette.charcoal,
      tertiary: Palette.charcoal,
      onTertiary: Palette.white,
      error: Palette.red,
      onError: Palette.white,
      surface: Palette.offWhite,
      onSurface: Palette.charcoal,
      onSurfaceVariant: Palette.charcoalSoft,
      surfaceContainerLowest: Palette.white,
      surfaceContainerLow: Color(0xFFF6F1E9),
      surfaceContainer: Color(0xFFF3EDE3),
      surfaceContainerHigh: Palette.beige,
      surfaceContainerHighest: Palette.sand,
      outline: Color(0xFFB9AE9F),
      outlineVariant: Color(0xFFE4DACB),
    ),
    scaffold: Palette.offWhite,
  );

  static ThemeData dark() => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFA7B89A),
      onPrimary: Palette.charcoal,
      primaryContainer: Color(0xFF3D4A37),
      onPrimaryContainer: Palette.paper,
      secondary: Color(0xFFDB9576),
      onSecondary: Palette.charcoal,
      secondaryContainer: Color(0xFF5A3628),
      onSecondaryContainer: Palette.paper,
      tertiary: Palette.paper,
      onTertiary: Palette.charcoal,
      error: Color(0xFFDB8A78),
      onError: Palette.charcoal,
      surface: Palette.nightSurface,
      onSurface: Palette.paper,
      onSurfaceVariant: Palette.paperSoft,
      surfaceContainerLowest: Palette.night,
      surfaceContainerLow: Palette.nightSurface,
      surfaceContainer: Palette.nightSurface,
      surfaceContainerHigh: Palette.nightHigh,
      surfaceContainerHighest: Color(0xFF3B3835),
      outline: Color(0xFF6E6860),
      outlineVariant: Color(0xFF3B3835),
    ),
    scaffold: Palette.night,
  );

  static ThemeData _build(ColorScheme scheme, {required Color scaffold}) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: body);
    final t = base.textTheme;
    final text = t
        .copyWith(
          displaySmall: t.displaySmall?.copyWith(fontFamily: heading, fontWeight: FontWeight.w600),
          headlineMedium: t.headlineMedium?.copyWith(fontFamily: heading, fontWeight: FontWeight.w600),
          headlineSmall: t.headlineSmall?.copyWith(fontFamily: heading, fontWeight: FontWeight.w600),
          titleLarge: t.titleLarge?.copyWith(fontFamily: heading, fontWeight: FontWeight.w600),
          titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2),
          bodyMedium: t.bodyMedium?.copyWith(height: 1.45),
          bodyLarge: t.bodyLarge?.copyWith(height: 1.5),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    return base.copyWith(
      scaffoldBackgroundColor: scaffold,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape.copyWith(side: BorderSide(color: scheme.outlineVariant)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: text.labelLarge)),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primaryContainer,
        labelStyle: text.bodyMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        height: 66,
        labelTextStyle: WidgetStatePropertyAll(text.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
      ),
      sliderTheme: base.sliderTheme.copyWith(showValueIndicator: ShowValueIndicator.onDrag),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
