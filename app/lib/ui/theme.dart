import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Core Twofold brand anchors shared across Light and Dark themes.
class Brand {
  static const ink = Color(0xFF0A0F1A);
  static const navy = Color(0xFF183153);
  static const navyDeep = Color(0xFF0F213B);
  static const gold = Color(0xFFE9B949);
  static const goldAntique = Color(0xFFB57D14);
  static const paper = Color(0xFFF5F1E8);
  static const teal = Color(0xFF34D399);
}

/// Semantic tonal elevation & accent palette that stays crisp in both Light
/// ("Warm Linen") and Dark ("Midnight Folio") modes.
@immutable
class TwofoldColors extends ThemeExtension<TwofoldColors> {
  const TwofoldColors({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceElevated,
    required this.hairline,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.accent,
    required this.accentFg,
    required this.accentSoft,
    required this.gold,
    required this.goldSoft,
    required this.ok,
    required this.okSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.heroStart,
    required this.heroEnd,
    required this.heroFg,
    required this.heroMuted,
    required this.heroAccent,
    required this.glassTint,
    required this.shadow,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceElevated;
  final Color hairline;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkTertiary;
  final Color accent;
  final Color accentFg;
  final Color accentSoft;
  final Color gold;
  final Color goldSoft;
  final Color ok;
  final Color okSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color heroStart;
  final Color heroEnd;
  final Color heroFg;
  final Color heroMuted;
  final Color heroAccent;
  final Color glassTint;
  final Color shadow;

  static const light = TwofoldColors(
    canvas: Color(0xFFF5F1E8),
    surface: Color(0xFFFFFDF9),
    surfaceSubtle: Color(0xFFEBE4D6),
    surfaceElevated: Color(0xFFFFFFFF),
    hairline: Color(0x17141C2B),
    inkPrimary: Color(0xFF101828),
    inkSecondary: Color(0xFF566074),
    inkTertiary: Color(0xFF838D9F),
    accent: Color(0xFF183153),
    accentFg: Color(0xFFFFFFFF),
    accentSoft: Color(0x1A183153),
    gold: Color(0xFFB57D14),
    goldSoft: Color(0x1FD99B26),
    ok: Color(0xFF177A56),
    okSoft: Color(0x1A177A56),
    warning: Color(0xFFC26A0A),
    warningSoft: Color(0x1FD97706),
    danger: Color(0xFFC53030),
    dangerSoft: Color(0x1AC53030),
    heroStart: Color(0xFF1B355A),
    heroEnd: Color(0xFF0E2039),
    heroFg: Color(0xFFFFFFFF),
    heroMuted: Color(0xC7D8E5F8),
    heroAccent: Color(0xFFF2C55C),
    glassTint: Color(0xD6FAF7F0),
    shadow: Color(0x0D141C2B),
  );

  static const dark = TwofoldColors(
    canvas: Color(0xFF090E18),
    surface: Color(0xFF121A2A),
    surfaceSubtle: Color(0xFF1A253A),
    surfaceElevated: Color(0xFF172236),
    hairline: Color(0x1CE8EFFD),
    inkPrimary: Color(0xFFF4F6FA),
    inkSecondary: Color(0xFF98A5BE),
    inkTertiary: Color(0xFF6B7892),
    accent: Color(0xFFEAB949),
    accentFg: Color(0xFF0A0F1A),
    accentSoft: Color(0x24EAB949),
    gold: Color(0xFFF0C45C),
    goldSoft: Color(0x21EAB949),
    ok: Color(0xFF34D399),
    okSoft: Color(0x2134D399),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0x24FBBF24),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0x24F87171),
    heroStart: Color(0xFF1D3559),
    heroEnd: Color(0xFF11213A),
    heroFg: Color(0xFFF9F7F2),
    heroMuted: Color(0xBFD6E3F6),
    heroAccent: Color(0xFFF3C862),
    glassTint: Color(0xCC121A2A),
    shadow: Color(0x4D000000),
  );

  @override
  TwofoldColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceElevated,
    Color? hairline,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkTertiary,
    Color? accent,
    Color? accentFg,
    Color? accentSoft,
    Color? gold,
    Color? goldSoft,
    Color? ok,
    Color? okSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    Color? heroStart,
    Color? heroEnd,
    Color? heroFg,
    Color? heroMuted,
    Color? heroAccent,
    Color? glassTint,
    Color? shadow,
  }) => TwofoldColors(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
    surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    hairline: hairline ?? this.hairline,
    inkPrimary: inkPrimary ?? this.inkPrimary,
    inkSecondary: inkSecondary ?? this.inkSecondary,
    inkTertiary: inkTertiary ?? this.inkTertiary,
    accent: accent ?? this.accent,
    accentFg: accentFg ?? this.accentFg,
    accentSoft: accentSoft ?? this.accentSoft,
    gold: gold ?? this.gold,
    goldSoft: goldSoft ?? this.goldSoft,
    ok: ok ?? this.ok,
    okSoft: okSoft ?? this.okSoft,
    warning: warning ?? this.warning,
    warningSoft: warningSoft ?? this.warningSoft,
    danger: danger ?? this.danger,
    dangerSoft: dangerSoft ?? this.dangerSoft,
    heroStart: heroStart ?? this.heroStart,
    heroEnd: heroEnd ?? this.heroEnd,
    heroFg: heroFg ?? this.heroFg,
    heroMuted: heroMuted ?? this.heroMuted,
    heroAccent: heroAccent ?? this.heroAccent,
    glassTint: glassTint ?? this.glassTint,
    shadow: shadow ?? this.shadow,
  );

  @override
  TwofoldColors lerp(ThemeExtension<TwofoldColors>? other, double t) {
    if (other is! TwofoldColors) return this;
    return TwofoldColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkTertiary: Color.lerp(inkTertiary, other.inkTertiary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentFg: Color.lerp(accentFg, other.accentFg, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okSoft: Color.lerp(okSoft, other.okSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      heroFg: Color.lerp(heroFg, other.heroFg, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroAccent: Color.lerp(heroAccent, other.heroAccent, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension TwofoldThemeX on BuildContext {
  TwofoldColors get tf =>
      Theme.of(this).extension<TwofoldColors>() ?? TwofoldColors.light;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? TwofoldColors.dark : TwofoldColors.light;

  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.navy,
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.accentFg,
    secondary: c.gold,
    onSecondary: dark ? Brand.ink : Colors.white,
    surface: c.surface,
    onSurface: c.inkPrimary,
    onSurfaceVariant: c.inkSecondary,
    error: c.danger,
    outline: c.hairline,
    outlineVariant: c.hairline,
    surfaceContainerHighest: c.surfaceSubtle,
  );

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: c.canvas,
    extensions: [c],
    splashFactory: InkSparkle.splashFactory,
    highlightColor: c.accent.withValues(alpha: 0.06),
    splashColor: c.accent.withValues(alpha: 0.08),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: c.accent,
      scaffoldBackgroundColor: c.canvas,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.canvas,
      foregroundColor: c.inkPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(
        color: c.inkPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: c.hairline, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: DividerThemeData(
      color: c.hairline,
      thickness: 0.75,
      space: 0.75,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      labelStyle: TextStyle(
        color: c.inkSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: TextStyle(color: c.inkTertiary, fontSize: 15),
      helperStyle: TextStyle(color: c.inkSecondary, fontSize: 12, height: 1.4),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.accent, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.danger, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.danger, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.accentFg,
        disabledBackgroundColor: c.surfaceSubtle,
        disabledForegroundColor: c.inkTertiary,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15.5,
          letterSpacing: -0.2,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.inkPrimary,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: c.hairline, width: 1.2),
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          letterSpacing: -0.15,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
          letterSpacing: -0.1,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: c.hairline),
      ),
      titleTextStyle: TextStyle(
        color: c.inkPrimary,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      contentTextStyle: TextStyle(
        color: c.inkSecondary,
        fontSize: 14.5,
        height: 1.45,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: Colors.black.withValues(alpha: dark ? 0.65 : 0.35),
      dragHandleColor: c.inkTertiary.withValues(alpha: 0.4),
      dragHandleSize: const Size(38, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 8,
      backgroundColor: dark ? const Color(0xFF1F2B42) : const Color(0xFF131D30),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.hairline),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.inkSecondary,
      textColor: c.inkPrimary,
      titleTextStyle: TextStyle(
        color: c.inkPrimary,
        fontSize: 15.5,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.15,
      ),
      subtitleTextStyle: TextStyle(
        color: c.inkSecondary,
        fontSize: 13,
        height: 1.35,
      ),
    ),
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(c.surfaceSubtle),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      constraints: const BoxConstraints(minHeight: 44, maxHeight: 48),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 14),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textStyle: WidgetStatePropertyAll(
        TextStyle(color: c.inkPrimary, fontSize: 15),
      ),
      hintStyle: WidgetStatePropertyAll(
        TextStyle(color: c.inkSecondary, fontSize: 15),
      ),
    ),
  );
}

/// Editorial serif display style with tight optical tracking, pairing Apple's
/// New York / Iowan Old Style on iOS & macOS with Georgia / Noto Serif.
TextStyle displaySerif(
  BuildContext context, {
  double size = 32,
  Color? color,
  FontWeight weight = FontWeight.w600,
  FontStyle style = FontStyle.normal,
}) => TextStyle(
  fontFamily: 'New York',
  fontFamilyFallback: const [
    'Iowan Old Style',
    'Georgia',
    'Noto Serif',
    'serif',
  ],
  fontSize: size,
  height: 1.08,
  letterSpacing: size >= 28 ? -0.6 : -0.3,
  fontWeight: weight,
  fontStyle: style,
  color: color ?? context.tf.inkPrimary,
);

/// Tabular monospace typography for keys, policy numbers, countdowns & codes.
TextStyle monoStyle(
  BuildContext context, {
  double size = 14,
  Color? color,
  FontWeight weight = FontWeight.w500,
  double letterSpacing = 0.2,
}) => TextStyle(
  fontFamily: 'SF Mono',
  fontFamilyFallback: const ['Menlo', 'Consolas', 'monospace'],
  fontSize: size,
  fontWeight: weight,
  letterSpacing: letterSpacing,
  fontFeatures: const [FontFeature.tabularFigures()],
  color: color ?? context.tf.inkPrimary,
);
