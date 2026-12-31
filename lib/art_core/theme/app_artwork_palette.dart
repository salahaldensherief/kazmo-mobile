import 'package:flutter/material.dart';

/// Isolated artwork and illustration pigments that are not semantic UI tokens
/// (loyalty tier metals, billiards felt/balls, ping-pong court, room archetype
/// accents, and dark hero/promo surfaces).
abstract final class AppArtworkPalette {
  // Avatar fallback gradient
  static const List<Color> avatarGradient = [
    Color(0xFF4338CA),
    Color(0xFF8B5CF6),
  ];

  // Loyalty tier medals & VIP card obsidian backdrop
  static const Color tierBronze = Color(0xFFCD7F32);
  static const Color tierSilver = Color(0xFFCBD5E1);
  static const Color tierGold = Color(0xFFF59E0B);
  static const Color tierPlatinum = Color(0xFF38BDF8);
  static const List<Color> tierCardGradient = [
    Color(0xFF14192B),
    Color(0xFF0E1322),
    Color(0xFF0A0D18),
  ];

  // Promo default fallback gradient
  static const List<Color> promoDefaultGradient = [
    Color(0xFF00F2FE),
    Color(0xFF4FACFE),
  ];

  // Lounge hero header backdrop gradients
  static const List<Color> loungeHeroDark = [
    Color(0xFF191B2C),
    Color(0xFF0D0E14),
  ];
  static const List<Color> loungeHeroLight = [
    Color(0xFF312E81),
    Color(0xFF1E1B4B),
    Color(0xFF0D0E14),
  ];

  // VIP accent strip gradients
  static const List<Color> vipStripDark = [
    Color(0xFFF59E0B),
    Color(0xFFFBBF24),
  ];
  static const List<Color> vipStripLight = [
    Color(0xFFB45309),
    Color(0xFFD97706),
  ];

  // Billiards table artwork pigments
  static const Color billiardsFeltDark = Color(0xFF064E3B);
  static const Color billiardsFeltLight = Color(0xFF065F46);
  static const Color billiardsInnerFeltDark = Color(0xFF065F46);
  static const Color billiardsInnerFeltLight = Color(0xFF047857);
  static const Color billiardsRailHighlight = Color(0xFF34D399);
  static const Color billiardsPocket = Color(0xFF022C22);
  static const Color billiardsChalkLine = Color(0xFFA7F3D0);
  static const Color billiardsCue = Color(0xFFFDE68A);
  static const Color billiardsBallGold = Color(0xFFF59E0B);
  static const Color billiardsBallRed = Color(0xFFEF4444);
  static const Color billiardsBallEight = Color(0xFF111827);

  // Ping-pong court artwork pigments
  static const Color pingPongCourtDark = Color(0xFF0C4A6E);
  static const Color pingPongCourtLight = Color(0xFF0369A1);
  static const Color pingPongInnerDark = Color(0xFF0369A1);
  static const Color pingPongInnerLight = Color(0xFF0284C7);
  static const Color pingPongHandle = Color(0xFFFDE68A);
  static const Color pingPongRubber = Color(0xFFDC2626);
  static const Color pingPongBall = Color(0xFFFB923C);

  // Room archetype theme colors
  static const Color roomVipDark = Color(0xFFFBBF24);
  static const Color roomVipLight = Color(0xFFB45309);
  static const Color roomBilliardsDark = Color(0xFF34D399);
  static const Color roomBilliardsLight = Color(0xFF047857);
  static const Color roomConsoleDark = Color(0xFF818CF8);
  static const Color roomConsoleLight = Color(0xFF4F46E5);
  static const Color roomStandardDark = Color(0xFFA5B4FC);
  static const Color roomStandardLight = Color(0xFF312E81);

  static const Color roomVipTintDark = Color(0xFF451A03);
  static const Color roomVipTintLight = Color(0xFFFEF3C7);
  static const Color roomBilliardsTintDark = Color(0xFF064E3B);
  static const Color roomBilliardsTintLight = Color(0xFFECFDF5);
  static const Color roomPingPongTintDark = Color(0xFF0C4A6E);
  static const Color roomPingPongTintLight = Color(0xFFE0F2FE);

  // Dark tournament card backdrop
  static const List<Color> tournamentCardGradient = [
    Color(0xFF111827),
    Color(0xFF1E293B),
    Color(0xFF0F172A),
  ];
  static const Color tournamentCardBorder = Color(0xFF242F45);

  // Full-bleed editorial onboarding obsidian canvas & liquid-glass highlights
  static const Color onboardingObsidian = Color(0xFF080B14);
  static const Color onboardingScrimMid = Color(0xB8080B14);
  static const Color onboardingGlassSurface = Color(0x24FFFFFF);
  static const Color onboardingGlassBorder = Color(0x2EFFFFFF);
  static const Color onboardingLiveEmerald = Color(0xFF34D399);

  // Payment brand mark pigment
  static const Color vodafoneRed = Color(0xFFE60000);
}
