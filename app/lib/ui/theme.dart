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

  // Light: warm paper canvas, white grouped surfaces, one blue accent.
  // Text colours meet WCAG AA (4.5:1) on both canvas and surface.
  static const light = TwofoldColors(
    canvas: Color(0xFFF2F1EE),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFE8E6E1),
    surfaceElevated: Color(0xFFFFFFFF),
    hairline: Color(0x383C3C43),
    inkPrimary: Color(0xFF111318),
    inkSecondary: Color(0xFF575C67),
    inkTertiary: Color(0xFF686D78),
    accent: Color(0xFF2358B0),
    accentFg: Color(0xFFFFFFFF),
    accentSoft: Color(0x1A2358B0),
    gold: Color(0xFF94620A),
    goldSoft: Color(0x24E0A526),
    ok: Color(0xFF1C7449),
    okSoft: Color(0x1C1C7449),
    warning: Color(0xFFAA5A06),
    warningSoft: Color(0x1FD97706),
    danger: Color(0xFFC42F2A),
    dangerSoft: Color(0x17C42F2A),
    heroStart: Color(0xFF213F6B),
    heroEnd: Color(0xFF12243F),
    heroFg: Color(0xFFFFFFFF),
    heroMuted: Color(0xCCDCE6F5),
    heroAccent: Color(0xFFF2C55C),
    glassTint: Color(0xB8FAF9F7),
    shadow: Color(0x12141C2B),
  );

  // Dark: near-black canvas (OLED friendly) with lifted grouped surfaces,
  // the same blue accent hue, brightened for contrast.
  static const dark = TwofoldColors(
    canvas: Color(0xFF0A0B0D),
    surface: Color(0xFF1B1C20),
    surfaceSubtle: Color(0xFF2A2B30),
    surfaceElevated: Color(0xFF232428),
    hairline: Color(0x5C545458),
    inkPrimary: Color(0xFFF5F5F7),
    inkSecondary: Color(0xFFA4A7AF),
    inkTertiary: Color(0xFF8C8F97),
    accent: Color(0xFF5A96F8),
    accentFg: Color(0xFFFFFFFF),
    accentSoft: Color(0x295A96F8),
    gold: Color(0xFFE8B952),
    goldSoft: Color(0x26E8B952),
    ok: Color(0xFF3DD68C),
    okSoft: Color(0x243DD68C),
    warning: Color(0xFFF5B544),
    warningSoft: Color(0x26F5B544),
    danger: Color(0xFFFF6961),
    dangerSoft: Color(0x26FF6961),
    heroStart: Color(0xFF223D66),
    heroEnd: Color(0xFF111E33),
    heroFg: Color(0xFFF9F7F2),
    heroMuted: Color(0xC2D6E3F6),
    heroAccent: Color(0xFFF3C862),
    glassTint: Color(0xB01E1F23),
    shadow: Color(0x66000000),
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

/// Apple's text styles (points at the default "Large" Dynamic Type size).
/// Flutter scales them with the system text size, so never put text in a
/// fixed-height box.
class TfType {
  const TfType._(this._color, this._secondary);

  final Color _color;
  final Color _secondary;

  TextStyle _s(double size, FontWeight w, double tracking, {double? height}) =>
      TextStyle(
        fontSize: size,
        fontWeight: w,
        letterSpacing: tracking,
        height: height,
        color: _color,
      );

  TextStyle get largeTitle => _s(34, FontWeight.w700, 0.4, height: 1.2);
  TextStyle get title1 => _s(28, FontWeight.w700, 0.38, height: 1.2);
  TextStyle get title2 => _s(22, FontWeight.w700, -0.26, height: 1.25);
  TextStyle get title3 => _s(20, FontWeight.w600, -0.45, height: 1.25);
  TextStyle get headline => _s(17, FontWeight.w600, -0.43, height: 1.3);
  TextStyle get body => _s(17, FontWeight.w400, -0.43, height: 1.3);
  TextStyle get callout => _s(16, FontWeight.w400, -0.31, height: 1.3);
  TextStyle get subhead => _s(15, FontWeight.w400, -0.23, height: 1.33);
  TextStyle get footnote => _s(13, FontWeight.w400, -0.08, height: 1.38);
  TextStyle get caption => _s(12, FontWeight.w400, 0, height: 1.33);
  TextStyle get caption2 => _s(11, FontWeight.w400, 0.06, height: 1.2);

  /// Secondary-coloured variants for supporting text.
  TextStyle get subheadSecondary => subhead.copyWith(color: _secondary);
  TextStyle get footnoteSecondary => footnote.copyWith(color: _secondary);
  TextStyle get bodySecondary => body.copyWith(color: _secondary);
}

extension TfTypeX on BuildContext {
  TfType get type => TfType._(tf.inkPrimary, tf.inkSecondary);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? TwofoldColors.dark : TwofoldColors.light;

  final scheme = ColorScheme.fromSeed(
    seedColor: c.accent,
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
    // iOS has no ink ripples; rows highlight instead (see TfRow).
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.inkPrimary.withValues(alpha: dark ? 0.10 : 0.07),
    splashColor: Colors.transparent,
    // Keyboard focus rings only when a keyboard is actually used.
    focusColor: c.accentSoft,
    materialTapTargetSize: MaterialTapTargetSize.padded,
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
      barBackgroundColor: c.canvas.withValues(alpha: 0.86),
      textTheme: CupertinoTextThemeData(
        primaryColor: c.accent,
        navLargeTitleTextStyle: TextStyle(
          inherit: false,
          fontSize: 34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: c.inkPrimary,
          fontFamily: 'CupertinoSystemDisplay',
        ),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.canvas,
      foregroundColor: c.inkPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(
        color: c.inkPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.43,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: DividerThemeData(
      color: c.hairline,
      thickness: 0.5,
      space: 0.5,
    ),
    // Fields sit inside grouped sections (see TfSection), so they carry no
    // box of their own: a floating label over the value, like iOS forms.
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      isDense: false,
      contentPadding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      labelStyle: TextStyle(color: c.inkSecondary, fontSize: 17),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.error)
              ? c.danger
              : states.contains(WidgetState.focused)
              ? c.accent
              : c.inkSecondary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      hintStyle: TextStyle(color: c.inkTertiary, fontSize: 17),
      helperStyle: TextStyle(color: c.inkSecondary, fontSize: 13, height: 1.35),
      errorStyle: TextStyle(color: c.danger, fontSize: 13),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      suffixIconColor: c.inkSecondary,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.accent,
      selectionColor: c.accent.withValues(alpha: 0.25),
      selectionHandleColor: c.accent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.accentFg,
        disabledBackgroundColor: c.inkPrimary.withValues(alpha: 0.08),
        disabledForegroundColor: c.inkTertiary,
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        elevation: 0,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 17,
          letterSpacing: -0.43,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      // Rendered as iOS "tinted" buttons: soft accent fill, no outline.
      style: OutlinedButton.styleFrom(
        foregroundColor: c.accent,
        backgroundColor: c.accentSoft,
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 17,
          letterSpacing: -0.43,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accent,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 17,
          letterSpacing: -0.43,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: TextStyle(
        color: c.inkPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.45,
      ),
      contentTextStyle: TextStyle(
        color: c.inkSecondary,
        fontSize: 15,
        height: 1.4,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: Colors.black.withValues(alpha: dark ? 0.6 : 0.3),
      dragHandleColor: c.inkTertiary.withValues(alpha: 0.5),
      dragHandleSize: const Size(36, 5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: dark ? const Color(0xFF2C2D32) : const Color(0xFF1C1D21),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.23,
      ),
      shape: const StadiumBorder(),
      insetPadding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.ok : null,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.inkSecondary,
      textColor: c.inkPrimary,
      titleTextStyle: TextStyle(
        color: c.inkPrimary,
        fontSize: 17,
        letterSpacing: -0.43,
      ),
      subtitleTextStyle: TextStyle(
        color: c.inkSecondary,
        fontSize: 15,
        height: 1.33,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.inkSecondary),
  );
}

/// Serif reserved for brand moments: the welcome headline, the unlock
/// greeting, the recovery kit and empty states. Iowan Old Style ships with
/// iOS and macOS; other platforms fall back to Georgia or Noto Serif.
TextStyle displaySerif(
  BuildContext context, {
  double size = 32,
  Color? color,
  FontWeight weight = FontWeight.w600,
  FontStyle style = FontStyle.normal,
}) => TextStyle(
  fontFamily: 'Iowan Old Style',
  fontFamilyFallback: const ['Georgia', 'Noto Serif', 'serif'],
  fontSize: size,
  height: 1.12,
  letterSpacing: size >= 28 ? -0.5 : -0.2,
  fontWeight: weight,
  fontStyle: style,
  color: color ?? context.tf.inkPrimary,
);

/// Monospace for the recovery key and pair numbers only. Menlo ships with
/// iOS; Android falls back to its monospace font.
TextStyle monoStyle(
  BuildContext context, {
  double size = 17,
  Color? color,
  FontWeight weight = FontWeight.w600,
  double letterSpacing = 1.2,
}) => TextStyle(
  fontFamily: 'Menlo',
  fontFamilyFallback: const ['Roboto Mono', 'monospace'],
  fontSize: size,
  fontWeight: weight,
  letterSpacing: letterSpacing,
  fontFeatures: const [FontFeature.tabularFigures()],
  color: color ?? context.tf.inkPrimary,
);

/// Tabular figures in the system font, for numbers that line up.
const tabular = [FontFeature.tabularFigures()];
