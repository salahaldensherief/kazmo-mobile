import 'package:flutter/material.dart';

import 'app_color_tokens.dart';

/// Legacy-compatible semantic colours used by existing screens.
///
/// The surface, ink and semantic values are now sourced from
/// [AppColorTokens] so the theme cutover reaches every existing screen without
/// removing the legacy property names those screens already consume.
@immutable
class PlaySpotColors extends ThemeExtension<PlaySpotColors> {
  const PlaySpotColors({
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.border,
    required this.borderStrong,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.accent,
    required this.accentPress,
    required this.accentSoft,
    required this.secondaryAccent,
    required this.secondaryAccentSoft,
    required this.coral,
    required this.coralSoft,
    required this.success,
    required this.warning,
    required this.danger,
    required this.onAccent,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSunken;
  final Color border;
  final Color borderStrong;
  final Color ink;
  final Color inkSecondary;
  final Color inkMuted;
  final Color accent;
  final Color accentPress;
  final Color accentSoft;
  final Color secondaryAccent;
  final Color secondaryAccentSoft;
  final Color coral;
  final Color coralSoft;
  final Color success;
  final Color warning;
  final Color danger;
  final Color onAccent;

  static PlaySpotColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<PlaySpotColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  static const PlaySpotColors dark = PlaySpotColors(
    canvas: Color(0xFF0B0F17),
    surface: Color(0xFF121826),
    surfaceRaised: Color(0xFF202A3D),
    surfaceSunken: Color(0xFF1A2233),
    border: Color(0xFF273244),
    borderStrong: Color(0xFF3A4A63),
    ink: Color(0xFFF8FAFC),
    inkSecondary: Color(0xFF94A3B8),
    inkMuted: AppColorTokens.darkMutedInk,
    accent: Color(0xFF6265F1),
    accentPress: Color(0xFF514FCB),
    accentSoft: Color(0x296265F1),
    secondaryAccent: Color(0xFF818CF8),
    secondaryAccentSoft: Color(0xFF202243),
    coral: Color(0xFFF43F5E),
    coralSoft: Color(0xFF281724),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFF8383),
    onAccent: Color(0xFFFFFFFF),
  );

  static const PlaySpotColors light = PlaySpotColors(
    canvas: Color(0xFFF8F9FB),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFBFCFE),
    surfaceSunken: Color(0xFFF1F3F6),
    border: Color(0xFFDCE2EC),
    borderStrong: Color(0xFFC0C9D6),
    ink: Color(0xFF111827),
    inkSecondary: Color(0xFF5B6472),
    inkMuted: AppColorTokens.lightMutedInk,
    accent: Color(0xFF4338CA),
    accentPress: Color(0xFF3730A3),
    accentSoft: Color(0xFFEEF0FF),
    secondaryAccent: Color(0xFF4338CA),
    secondaryAccentSoft: Color(0xFFE0E7FF),
    coral: Color(0xFFBE123C),
    coralSoft: Color(0xFFFFF1F2),
    success: AppColorTokens.lightSuccessInk,
    warning: AppColorTokens.lightWarningInk,
    danger: AppColorTokens.lightDangerInk,
    onAccent: Color(0xFFFFFFFF),
  );

  bool get isDark => canvas.computeLuminance() < 0.2;

  Color get accentText => isDark ? AppColorTokens.darkAccentInk : accent;

  Color get coralFill => Color(0xFFF43F5E);

  Color get surfaceSubtle => surfaceSunken;

  Color get info => accent;
  Color get purple => secondaryAccent;
  Color get cyan => isDark ? Color(0xFF06B6D4) : Color(0xFF0891B2);
  Color get gold => isDark ? Color(0xFFF59E0B) : Color(0xFFD97706);
  Color get goldSoft => isDark ? Color(0xFF35291A) : Color(0xFFFEF3C7);
  Color get onDarkSurface => Color(0xFFF8FAFC);
  Color get onDarkMuted => Color(0xFF94A3B8);

  Color get successSoft => isDark
      ? AppColorTokens.dark.successSoft
      : AppColorTokens.light.successSoft;
  Color get warningSoft => isDark
      ? AppColorTokens.dark.warningSoft
      : AppColorTokens.light.warningSoft;
  Color get dangerSoft =>
      isDark ? AppColorTokens.dark.dangerSoft : AppColorTokens.light.dangerSoft;
  Color get infoSoft => accentSoft;
  Color get purpleSoft => secondaryAccentSoft;

  LinearGradient get metallicHeaderGradient => LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: isDark
        ? const [Color(0xFF191C2B), Color(0xFF11131C)]
        : const [Color(0xFF181A29), Color(0xFF0D0E14)],
  );

  Color get shimmerBase => isDark ? Color(0xFF1A2233) : Color(0xFFF1F3F6);
  Color get shimmerHighlight => isDark ? Color(0xFF223047) : Color(0xFFE9ECF1);

  LinearGradient get primaryGradient => LinearGradient(
    begin: AlignmentDirectional.centerStart,
    end: AlignmentDirectional.centerEnd,
    colors: isDark
        ? const [Color(0xFF6265F1), Color(0xFF4338CA)]
        : const [Color(0xFF4338CA), Color(0xFF4338CA)],
  );

  LinearGradient get coralGradient => const LinearGradient(
    begin: AlignmentDirectional.centerStart,
    end: AlignmentDirectional.centerEnd,
    colors: [Color(0xFFF43F5E), Color(0xFFFB7185)],
  );

  LinearGradient get heroBannerGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: isDark
        ? const [Color(0xFF151722), Color(0xFF1E2134), Color(0xFF0D0E14)]
        : const [Color(0xFF312E81), Color(0xFF4338CA), Color(0xFF4338CA)],
  );

  /// Zero-shadow policy: cards do not cast shadows in either theme.
  List<BoxShadow> get cardShadow => const [];

  /// Zero-shadow policy: filled buttons do not cast shadows.
  List<BoxShadow> get accentButtonShadow => const [];

  @override
  PlaySpotColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceSunken,
    Color? border,
    Color? borderStrong,
    Color? ink,
    Color? inkSecondary,
    Color? inkMuted,
    Color? accent,
    Color? accentPress,
    Color? accentSoft,
    Color? secondaryAccent,
    Color? secondaryAccentSoft,
    Color? coral,
    Color? coralSoft,
    Color? success,
    Color? warning,
    Color? danger,
    Color? onAccent,
  }) {
    return PlaySpotColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      accent: accent ?? this.accent,
      accentPress: accentPress ?? this.accentPress,
      accentSoft: accentSoft ?? this.accentSoft,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      secondaryAccentSoft: secondaryAccentSoft ?? this.secondaryAccentSoft,
      coral: coral ?? this.coral,
      coralSoft: coralSoft ?? this.coralSoft,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  PlaySpotColors lerp(PlaySpotColors? other, double t) {
    if (other == null) return this;
    return PlaySpotColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceRaised:
          Color.lerp(surfaceRaised, other.surfaceRaised, t) ?? surfaceRaised,
      surfaceSunken:
          Color.lerp(surfaceSunken, other.surfaceSunken, t) ?? surfaceSunken,
      border: Color.lerp(border, other.border, t) ?? border,
      borderStrong:
          Color.lerp(borderStrong, other.borderStrong, t) ?? borderStrong,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      inkSecondary:
          Color.lerp(inkSecondary, other.inkSecondary, t) ?? inkSecondary,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t) ?? inkMuted,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentPress: Color.lerp(accentPress, other.accentPress, t) ?? accentPress,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t) ?? accentSoft,
      secondaryAccent:
          Color.lerp(secondaryAccent, other.secondaryAccent, t) ??
          secondaryAccent,
      secondaryAccentSoft:
          Color.lerp(secondaryAccentSoft, other.secondaryAccentSoft, t) ??
          secondaryAccentSoft,
      coral: Color.lerp(coral, other.coral, t) ?? coral,
      coralSoft: Color.lerp(coralSoft, other.coralSoft, t) ?? coralSoft,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
    );
  }
}
