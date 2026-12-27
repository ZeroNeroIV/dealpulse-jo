import 'package:flutter/material.dart';

/// Design tokens for the Linear / Revolut Fintech Glass visual system.
@immutable
class FintechColors extends ThemeExtension<FintechColors> {
  final Color canvas;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color surfaceInput;
  final Color glassFill;
  final Color glassStrongFill;
  final Color hairline;
  final Color specularRim;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color emerald;
  final Color emeraldSoft;
  final Color cyan;
  final Color cyanSoft;
  final Color amber;
  final Color amberSoft;
  final Color rose;
  final Color roseSoft;
  final Color glowPrimary;
  final Color glowSecondary;
  final Color dockShadow;

  const FintechColors({
    required this.canvas,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.surfaceInput,
    required this.glassFill,
    required this.glassStrongFill,
    required this.hairline,
    required this.specularRim,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.emerald,
    required this.emeraldSoft,
    required this.cyan,
    required this.cyanSoft,
    required this.amber,
    required this.amberSoft,
    required this.rose,
    required this.roseSoft,
    required this.glowPrimary,
    required this.glowSecondary,
    required this.dockShadow,
  });

  static const dark = FintechColors(
    canvas: Color(0xFF07090E),
    surfaceCard: Color(0xFF10131C),
    surfaceElevated: Color(0xFF161B26),
    surfaceInput: Color(0xFF121621),
    glassFill: Color(0xB8121622),
    glassStrongFill: Color(0xD9141926),
    hairline: Color(0x17FFFFFF),
    specularRim: Color(0x28FFFFFF),
    textPrimary: Color(0xFFF3F6FC),
    textSecondary: Color(0xFF94A0B8),
    textTertiary: Color(0xFF5D677D),
    emerald: Color(0xFF10B981),
    emeraldSoft: Color(0x1F10B981),
    cyan: Color(0xFF38BDF8),
    cyanSoft: Color(0x1F38BDF8),
    amber: Color(0xFFF59E0B),
    amberSoft: Color(0x1FF59E0B),
    rose: Color(0xFFFB7185),
    roseSoft: Color(0x1FFB7185),
    glowPrimary: Color(0x2410B981),
    glowSecondary: Color(0x1A38BDF8),
    dockShadow: Color(0x99000000),
  );

  static const light = FintechColors(
    canvas: Color(0xFFF3F5F9),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF8FAFD),
    surfaceInput: Color(0xFFECEFF6),
    glassFill: Color(0xCCFFFFFF),
    glassStrongFill: Color(0xE8FFFFFF),
    hairline: Color(0x140F172A),
    specularRim: Color(0xD9FFFFFF),
    textPrimary: Color(0xFF0B1220),
    textSecondary: Color(0xFF556075),
    textTertiary: Color(0xFF8893A7),
    emerald: Color(0xFF059669),
    emeraldSoft: Color(0x18059669),
    cyan: Color(0xFF0284C7),
    cyanSoft: Color(0x160284C7),
    amber: Color(0xFFD97706),
    amberSoft: Color(0x18D97706),
    rose: Color(0xFFE11D48),
    roseSoft: Color(0x16E11D48),
    glowPrimary: Color(0x1A10B981),
    glowSecondary: Color(0x140EA5E9),
    dockShadow: Color(0x1F0F172A),
  );

  @override
  FintechColors copyWith({
    Color? canvas,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? surfaceInput,
    Color? glassFill,
    Color? glassStrongFill,
    Color? hairline,
    Color? specularRim,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? emerald,
    Color? emeraldSoft,
    Color? cyan,
    Color? cyanSoft,
    Color? amber,
    Color? amberSoft,
    Color? rose,
    Color? roseSoft,
    Color? glowPrimary,
    Color? glowSecondary,
    Color? dockShadow,
  }) {
    return FintechColors(
      canvas: canvas ?? this.canvas,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceInput: surfaceInput ?? this.surfaceInput,
      glassFill: glassFill ?? this.glassFill,
      glassStrongFill: glassStrongFill ?? this.glassStrongFill,
      hairline: hairline ?? this.hairline,
      specularRim: specularRim ?? this.specularRim,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      emerald: emerald ?? this.emerald,
      emeraldSoft: emeraldSoft ?? this.emeraldSoft,
      cyan: cyan ?? this.cyan,
      cyanSoft: cyanSoft ?? this.cyanSoft,
      amber: amber ?? this.amber,
      amberSoft: amberSoft ?? this.amberSoft,
      rose: rose ?? this.rose,
      roseSoft: roseSoft ?? this.roseSoft,
      glowPrimary: glowPrimary ?? this.glowPrimary,
      glowSecondary: glowSecondary ?? this.glowSecondary,
      dockShadow: dockShadow ?? this.dockShadow,
    );
  }

  @override
  FintechColors lerp(ThemeExtension<FintechColors>? other, double t) {
    if (other is! FintechColors) return this;
    return FintechColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceInput: Color.lerp(surfaceInput, other.surfaceInput, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassStrongFill: Color.lerp(glassStrongFill, other.glassStrongFill, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      specularRim: Color.lerp(specularRim, other.specularRim, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      emeraldSoft: Color.lerp(emeraldSoft, other.emeraldSoft, t)!,
      cyan: Color.lerp(cyan, other.cyan, t)!,
      cyanSoft: Color.lerp(cyanSoft, other.cyanSoft, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      rose: Color.lerp(rose, other.rose, t)!,
      roseSoft: Color.lerp(roseSoft, other.roseSoft, t)!,
      glowPrimary: Color.lerp(glowPrimary, other.glowPrimary, t)!,
      glowSecondary: Color.lerp(glowSecondary, other.glowSecondary, t)!,
      dockShadow: Color.lerp(dockShadow, other.dockShadow, t)!,
    );
  }
}

extension FintechThemeContext on BuildContext {
  FintechColors get ft =>
      Theme.of(this).extension<FintechColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? FintechColors.dark
          : FintechColors.light);

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

class FintechType {
  static TextStyle price(
    BuildContext context, {
    double size = 20,
    FontWeight weight = FontWeight.w700,
    Color? color,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color ?? context.ft.textPrimary,
      letterSpacing: size >= 24 ? -0.9 : -0.4,
      height: 1.05,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle microLabel(
    BuildContext context, {
    Color? color,
  }) {
    return TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.75,
      color: color ?? context.ft.textSecondary,
    );
  }
}

class AppTheme {
  static const Color seedColor = Color(0xFF10B981);

  static ThemeData light() {
    final ft = FintechColors.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
      primary: ft.emerald,
      secondary: ft.cyan,
      tertiary: ft.amber,
      error: ft.rose,
      surface: ft.canvas,
    ).copyWith(
      surface: ft.canvas,
      surfaceContainerLow: ft.surfaceCard,
      surfaceContainer: ft.surfaceElevated,
      surfaceContainerHigh: ft.surfaceInput,
      outlineVariant: ft.hairline,
      onSurface: ft.textPrimary,
      onSurfaceVariant: ft.textSecondary,
    );
    return _buildTheme(scheme, ft);
  }

  static ThemeData dark() {
    final ft = FintechColors.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
      primary: ft.emerald,
      secondary: ft.cyan,
      tertiary: ft.amber,
      error: ft.rose,
      surface: ft.canvas,
    ).copyWith(
      surface: ft.canvas,
      surfaceContainerLow: ft.surfaceCard,
      surfaceContainer: ft.surfaceElevated,
      surfaceContainerHigh: ft.surfaceInput,
      outlineVariant: ft.hairline,
      onSurface: ft.textPrimary,
      onSurfaceVariant: ft.textSecondary,
    );
    return _buildTheme(scheme, ft);
  }

  static ThemeData _buildTheme(ColorScheme scheme, FintechColors ft) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      extensions: [ft],
      scaffoldBackgroundColor: ft.canvas,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: ft.textPrimary,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: ft.textPrimary,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: ft.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: ft.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ft.surfaceInput,
        hintStyle: TextStyle(
          color: ft.textTertiary,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ft.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ft.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ft.emerald, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ft.emerald,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 46),
          elevation: 0,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ft.textPrimary,
          minimumSize: const Size(48, 46),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: -0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: BorderSide(color: ft.hairline),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ft.emerald,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : ft.textTertiary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? ft.emerald
              : ft.surfaceInput,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : ft.hairline,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: ft.hairline,
        thickness: 1,
        space: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF161B27) : Colors.white,
        elevation: 8,
        shadowColor: ft.dockShadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ft.hairline),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF1B2130) : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: ft.hairline),
        ),
      ),
    );
  }
}
