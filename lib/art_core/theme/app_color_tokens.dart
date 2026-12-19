import 'package:flutter/material.dart';

/// Target KAZMO / PlaySpot design-system colour tokens from `ui-handoff/02-tokens.md`.
///
/// Added in Block 0 alongside the existing [PlaySpotColors] and [AppColors]
/// without replacing any active value. Light and dark values are exposed for
/// every colour and gradient role.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceRaised,
    required this.border,
    required this.borderStrong,
    required this.borderControl,
    required this.ink,
    required this.ink2,
    required this.inkMuted,
    required this.accent,
    required this.accentPress,
    required this.accentSoft,
    required this.accentBorder,
    required this.onAccent,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.gold,
    required this.goldSoft,
    required this.danger,
    required this.dangerSoft,
    required this.live,
    required this.scrim,
    required this.scrimDashboard,
    required this.skeletonGradient,
    required this.heroIndigoGradient,
    required this.heroGoldGradient,
    required this.heroStatGradient,
    required this.heroShareGradient,
    required this.heroPatternLine,
    required this.heroPatternGradient,
    required this.heroBorder,
  });

  // ─── Core Surfaces & Borders (SHARED, except borderStrong: MOBILE) ───────
  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceRaised;
  final Color border;

  /// Scope: MOBILE
  final Color borderStrong;
  final Color borderControl;

  // ─── Ink (SHARED) ─────────────────────────────────────────────────────────
  final Color ink;
  final Color ink2;
  final Color inkMuted;

  // ─── Brand Accent (SHARED) ───────────────────────────────────────────────
  final Color accent;
  final Color accentPress;
  final Color accentSoft;
  final Color accentBorder;
  final Color onAccent;

  // ─── Semantic Status (SHARED) ────────────────────────────────────────────
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;

  // ─── Reward Gold (MOBILE — points and tournament surfaces) ──────────────
  final Color gold;
  final Color goldSoft;
  final Color danger;
  final Color dangerSoft;

  // ─── Surface & Scrim Variants ────────────────────────────────────────────
  /// Scope: MOBILE
  final Color live;

  /// Scope: MOBILE (`rgba(17,24,39,.44)` light / `rgba(0,0,0,.62)` dark)
  final Color scrim;

  /// Scope: DASHBOARD (`rgba(17,24,39,.46)` light / `rgba(0,0,0,.62)` dark)
  final Color scrimDashboard;

  // ─── Skeleton & Hero Gradients ───────────────────────────────────────────
  /// Scope: SHARED
  final LinearGradient skeletonGradient;

  /// Scope: MOBILE — hero only
  final LinearGradient heroIndigoGradient;

  /// Scope: MOBILE — hero only
  final LinearGradient heroGoldGradient;

  /// Scope: MOBILE — hero only
  final LinearGradient heroStatGradient;

  /// Scope: MOBILE — hero only
  final LinearGradient heroShareGradient;

  /// Scope: MOBILE — hero only (1 px stripe colour for repeating 8 px diagonal)
  final Color heroPatternLine;

  /// Scope: MOBILE — hero only
  final LinearGradient heroPatternGradient;

  /// Scope: MOBILE — hero only
  final Color heroBorder;

  /// Alias for [surfaceSubtle] (`surface-2` in `02-tokens.md`).
  bool get isDark => canvas.computeLuminance() < .2;
  Color get secondaryAccent =>
      isDark ? const Color(0xFF818CF8) : const Color(0xFF4338CA);
  Color get secondaryAccentSoft =>
      isDark ? const Color(0xFF202243) : const Color(0xFFE0E7FF);
  Color get onDarkSurface => dark.ink;
  Color get onDarkMuted => dark.ink2;
  Color get shimmerBase => isDark ? Color(0xFF1A2233) : Color(0xFFF1F3F6);
  Color get shimmerHighlight => isDark ? Color(0xFF223047) : Color(0xFFE9ECF1);

  LinearGradient get primaryGradient => LinearGradient(
    begin: AlignmentDirectional.centerStart,
    end: AlignmentDirectional.centerEnd,
    colors: isDark
        ? const [Color(0xFF6265F1), Color(0xFF4338CA)]
        : const [Color(0xFF4338CA), Color(0xFF4338CA)],
  );

  Color get surface2 => surfaceSubtle;

  /// Alias for [surfaceRaised] (`surface-3` in `02-tokens.md`).
  Color get surface3 => surfaceRaised;

  /// Alias for [ink2] matching the existing semantic naming style.
  Color get inkSecondary => ink2;

  static AppColorTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColorTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  // Text on a tinted surface needs a lighter indigo than a filled dark-mode CTA.
  static const darkAccentInk = Color(0xFFA4AAFF);
  static const lightMutedInk = Color(0xFF626D7D);
  static const darkMutedInk = Color(0xFF8D9BB1);
  static const lightSuccessInk = Color(0xFF04734E);
  static const lightWarningInk = Color(0xFF964A0C);
  static const lightDangerInk = Color(0xFFBF2032);
  Color get accentText =>
      canvas.computeLuminance() < .2 ? darkAccentInk : accent;

  static const AppColorTokens light = AppColorTokens(
    canvas: Color(0xFFF8F9FB),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF1F3F6),
    surfaceRaised: Color(0xFFFBFCFE),
    border: Color(0xFFDCE2EC),
    borderStrong: Color(0xFFC0C9D6),
    borderControl: Color(0xFF868F9D),
    ink: Color(0xFF111827),
    ink2: Color(0xFF5B6472),
    inkMuted: lightMutedInk,
    accent: Color(0xFF4338CA),
    accentPress: Color(0xFF3730A3),
    accentSoft: Color(0xFFEEF0FF),
    accentBorder: Color(0xFFC7CBF7),
    onAccent: Color(0xFFFFFFFF),
    success: lightSuccessInk,
    successSoft: Color(0xFFECFDF5),
    warning: lightWarningInk,
    warningSoft: Color(0xFFFFF7ED),
    gold: Color(0xFFD97706),
    goldSoft: Color(0xFFFEF3C7),
    danger: lightDangerInk,
    dangerSoft: Color(0xFFFEF2F2),
    live: Color(0xFF111827),
    scrim: Color(0x70111827),
    scrimDashboard: Color(0x75111827),
    skeletonGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFFF1F3F6), Color(0xFFE9ECF1), Color(0xFFF1F3F6)],
    ),
    heroIndigoGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0.0, 0.55, 1.0],
      colors: [Color(0xFF312E81), Color(0xFF4338CA), Color(0xFF6366F1)],
    ),
    heroGoldGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      stops: [0.0, 0.55, 1.0],
      colors: [Color(0xFFB45309), Color(0xFFF59E0B), Color(0xFFFBBF24)],
    ),
    heroStatGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFEEF2FF), Color(0xFFE0E7FF)],
    ),
    heroShareGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
    ),
    heroPatternLine: Color(0x1A4338CA),
    heroPatternGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      tileMode: TileMode.repeated,
      stops: [0.0, 0.125, 0.125, 1.0],
      colors: [
        Color(0x1A4338CA),
        Color(0x1A4338CA),
        Color(0x004338CA),
        Color(0x004338CA),
      ],
    ),
    heroBorder: Color(0xFFC7CBF7),
  );

  static const AppColorTokens dark = AppColorTokens(
    canvas: Color(0xFF0B0F17),
    surface: Color(0xFF121826),
    surfaceSubtle: Color(0xFF1A2233),
    surfaceRaised: Color(0xFF202A3D),
    border: Color(0xFF273244),
    borderStrong: Color(0xFF3A4A63),
    borderControl: Color(0xFF626B7B),
    ink: Color(0xFFF8FAFC),
    ink2: Color(0xFF94A3B8),
    inkMuted: darkMutedInk,
    accent: Color(0xFF6265F1),
    accentPress: Color(0xFF514FCB),
    accentSoft: Color(0x296265F1),
    accentBorder: Color(0x7A6265F1),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF34D399),
    successSoft: Color(0x1F34D399),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0x1FFBBF24),
    gold: Color(0xFFF59E0B),
    goldSoft: Color(0xFF35291A),
    danger: Color(0xFFFF8383),
    dangerSoft: Color(0x1FF87171),
    live: Color(0xFF080B12),
    scrim: Color(0x9E000000),
    scrimDashboard: Color(0x9E000000),
    skeletonGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFF1A2233), Color(0xFF223047), Color(0xFF1A2233)],
    ),
    heroIndigoGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0.0, 0.55, 1.0],
      colors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4F46E5)],
    ),
    heroGoldGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      stops: [0.0, 0.55, 1.0],
      colors: [Color(0xFF92400E), Color(0xFFD97706), Color(0xFFFBBF24)],
    ),
    heroStatGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
    ),
    heroShareGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
    ),
    heroPatternLine: Color(0x1AFFFFFF),
    heroPatternGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      tileMode: TileMode.repeated,
      stops: [0.0, 0.125, 0.125, 1.0],
      colors: [
        Color(0x1AFFFFFF),
        Color(0x1AFFFFFF),
        Color(0x00FFFFFF),
        Color(0x00FFFFFF),
      ],
    ),
    heroBorder: Color(0x7A6265F1),
  );

  @override
  AppColorTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceRaised,
    Color? border,
    Color? borderStrong,
    Color? borderControl,
    Color? ink,
    Color? ink2,
    Color? inkMuted,
    Color? accent,
    Color? accentPress,
    Color? accentSoft,
    Color? accentBorder,
    Color? onAccent,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? gold,
    Color? goldSoft,
    Color? danger,
    Color? dangerSoft,
    Color? live,
    Color? scrim,
    Color? scrimDashboard,
    LinearGradient? skeletonGradient,
    LinearGradient? heroIndigoGradient,
    LinearGradient? heroGoldGradient,
    LinearGradient? heroStatGradient,
    LinearGradient? heroShareGradient,
    Color? heroPatternLine,
    LinearGradient? heroPatternGradient,
    Color? heroBorder,
  }) {
    return AppColorTokens(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      borderControl: borderControl ?? this.borderControl,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      inkMuted: inkMuted ?? this.inkMuted,
      accent: accent ?? this.accent,
      accentPress: accentPress ?? this.accentPress,
      accentSoft: accentSoft ?? this.accentSoft,
      accentBorder: accentBorder ?? this.accentBorder,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      live: live ?? this.live,
      scrim: scrim ?? this.scrim,
      scrimDashboard: scrimDashboard ?? this.scrimDashboard,
      skeletonGradient: skeletonGradient ?? this.skeletonGradient,
      heroIndigoGradient: heroIndigoGradient ?? this.heroIndigoGradient,
      heroGoldGradient: heroGoldGradient ?? this.heroGoldGradient,
      heroStatGradient: heroStatGradient ?? this.heroStatGradient,
      heroShareGradient: heroShareGradient ?? this.heroShareGradient,
      heroPatternLine: heroPatternLine ?? this.heroPatternLine,
      heroPatternGradient: heroPatternGradient ?? this.heroPatternGradient,
      heroBorder: heroBorder ?? this.heroBorder,
    );
  }

  @override
  AppColorTokens lerp(AppColorTokens? other, double t) {
    if (other == null) return this;
    return AppColorTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      borderControl: Color.lerp(borderControl, other.borderControl, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      ink2: Color.lerp(ink2, other.ink2, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentPress: Color.lerp(accentPress, other.accentPress, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentBorder: Color.lerp(accentBorder, other.accentBorder, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      live: Color.lerp(live, other.live, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      scrimDashboard: Color.lerp(scrimDashboard, other.scrimDashboard, t)!,
      skeletonGradient:
          LinearGradient.lerp(skeletonGradient, other.skeletonGradient, t) ??
          skeletonGradient,
      heroIndigoGradient:
          LinearGradient.lerp(
            heroIndigoGradient,
            other.heroIndigoGradient,
            t,
          ) ??
          heroIndigoGradient,
      heroGoldGradient:
          LinearGradient.lerp(heroGoldGradient, other.heroGoldGradient, t) ??
          heroGoldGradient,
      heroStatGradient:
          LinearGradient.lerp(heroStatGradient, other.heroStatGradient, t) ??
          heroStatGradient,
      heroShareGradient:
          LinearGradient.lerp(heroShareGradient, other.heroShareGradient, t) ??
          heroShareGradient,
      heroPatternLine: Color.lerp(heroPatternLine, other.heroPatternLine, t)!,
      heroPatternGradient:
          LinearGradient.lerp(
            heroPatternGradient,
            other.heroPatternGradient,
            t,
          ) ??
          heroPatternGradient,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
    );
  }
}

/// Fixed pigments for artwork, media overlays and native branding.
abstract final class AppArtworkColors {
  static const mediaScrim = Color(0xCC0F172A);
  static const electricCyan = Color(0xFF00F2FE);
  static const emerald950 = Color(0xFF022C22);
  static const sky600 = Color(0xFF0284C7);
  static const sky700 = Color(0xFF0369A1);
  static const emerald700 = Color(0xFF047857);
  static const emerald900 = Color(0xFF064E3B);
  static const emerald800 = Color(0xFF065F46);
  static const heroNavy = Color(0xFF090D16);
  static const navDark = Color(0xFF0B0C10);
  static const sky900 = Color(0xFF0C4A6E);
  static const graphite = Color(0xFF0D0E14);
  static const midnight = Color(0xFF0F172A);
  static const slate900 = Color(0xFF11121A);
  static const mediaBlack = Color(0xFF111827);
  static const facebook = Color(0xFF1877F2);
  static const heroIndigo = Color(0xFF191B2C);
  static const indigo950 = Color(0xFF1E1B4B);
  static const slate800 = Color(0xFF1E293B);
  static const gray800 = Color(0xFF1F2937);
  static const navy = Color(0xFF242F45);
  static const indigo900 = Color(0xFF312E81);
  static const mint = Color(0xFF34D399);
  static const sky400 = Color(0xFF38BDF8);
  static const indigo700 = Color(0xFF4338CA);
  static const amber950 = Color(0xFF451A03);
  static const indigo600 = Color(0xFF4F46E5);
  static const electricBlue = Color(0xFF4FACFE);
  static const mintLight = Color(0xFF6EE7B7);
  static const indigo400 = Color(0xFF818CF8);
  static const violet500 = Color(0xFF8B5CF6);
  static const blue300 = Color(0xFF93C5FD);
  static const indigo300 = Color(0xFFA5B4FC);
  static const mintPale = Color(0xFFA7F3D0);
  static const amber700 = Color(0xFFB45309);
  static const slate300 = Color(0xFFCBD5E1);
  static const bronze = Color(0xFFCD7F32);
  static const amber600 = Color(0xFFD97706);
  static const red600 = Color(0xFFDC2626);
  static const sky100 = Color(0xFFE0F2FE);
  static const vodafone = Color(0xFFE60000);
  static const mintWhite = Color(0xFFECFDF5);
  static const red500 = Color(0xFFEF4444);
  static const gray100 = Color(0xFFF1F3F6);
  static const amber500 = Color(0xFFF59E0B);
  static const navLight = Color(0xFFF6F7FB);
  static const slate50 = Color(0xFFF8FAFC);
  static const orange400 = Color(0xFFFB923C);
  static const amber400 = Color(0xFFFBBF24);
  static const red300 = Color(0xFFFCA5A5);
  static const amber300 = Color(0xFFFCD34D);
  static const rose300 = Color(0xFFFDA4AF);
  static const amber200 = Color(0xFFFDE68A);
  static const amber100 = Color(0xFFFEF3C7);
  static const white = Color(0xFFFFFFFF);
}
