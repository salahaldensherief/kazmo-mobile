import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import 'room_archetype.dart';

extension RoomThemeX on RoomModel {
  /// Classifies the room/table into a distinct visual archetype so VIP suites,
  /// Billiards tables, Ping Pong courts, PC stations, and Standard rooms look
  /// unmistakable at a glance.
  RoomArchetype get archetype {
    final haystack = [
      getDisplayTitle(false),
      nameAr,
      spaceType ?? '',
      ...activityNames,
    ].join(' ').toLowerCase();

    if (haystack.contains('billiard') ||
        haystack.contains('pool') ||
        haystack.contains('snooker') ||
        haystack.contains('بلياردو') ||
        haystack.contains('سنوكر')) {
      return RoomArchetype.billiards;
    }
    if (haystack.contains('ping pong') ||
        haystack.contains('ping-pong') ||
        haystack.contains('pingpong') ||
        haystack.contains('table tennis') ||
        haystack.contains('بينج') ||
        haystack.contains('تنس طاولة')) {
      return RoomArchetype.pingPong;
    }
    if (haystack.contains('pc ') ||
        haystack.contains(' pc') ||
        haystack.startsWith('pc') ||
        haystack.contains('esports') ||
        haystack.contains('rtx') ||
        haystack.contains('240hz') ||
        haystack.contains('كمبيوتر')) {
      return RoomArchetype.pc;
    }
    if (isVIP) return RoomArchetype.vip;
    return RoomArchetype.standard;
  }

  /// Theme-aware semantic accent for each room archetype (zero neon cyan).
  Color archetypeAccent(AppColorTokens colors) {
    return switch (archetype) {
      RoomArchetype.vip =>
        colors.isDark ? AppArtworkColors.amber400 : AppArtworkColors.amber700,
      RoomArchetype.billiards =>
        colors.isDark ? AppArtworkColors.mint : AppArtworkColors.emerald700,
      RoomArchetype.pingPong =>
        colors.isDark ? AppArtworkColors.indigo400 : AppArtworkColors.indigo600,
      RoomArchetype.pc =>
        colors.isDark ? AppArtworkColors.indigo300 : AppArtworkColors.indigo900,
      RoomArchetype.standard => colors.accent,
    };
  }

  /// Soft surface tint for each room archetype's icon tile and badges.
  Color archetypeSoftBg(AppColorTokens colors) {
    return switch (archetype) {
      RoomArchetype.vip =>
        colors.isDark ? AppArtworkColors.amber950 : AppArtworkColors.amber100,
      RoomArchetype.billiards =>
        colors.isDark
            ? AppArtworkColors.emerald900
            : AppArtworkColors.mintWhite,
      RoomArchetype.pingPong =>
        colors.isDark ? AppArtworkColors.sky900 : AppArtworkColors.sky100,
      RoomArchetype.pc => colors.surfaceSubtle,
      RoomArchetype.standard => colors.accentSoft,
    };
  }

  Color get themeColor => archetypeAccent(AppColorTokens.light);

  IconData get icon {
    return switch (archetype) {
      RoomArchetype.billiards => Icons.sports_bar_rounded,
      RoomArchetype.pingPong => Icons.sports_tennis_rounded,
      RoomArchetype.pc => Icons.monitor_rounded,
      RoomArchetype.vip => Icons.workspace_premium_rounded,
      RoomArchetype.standard =>
        isSimulator
            ? Icons.speed
            : isVR
            ? Icons.view_in_ar
            : isOpenArea
            ? Icons.monitor_rounded
            : Icons.meeting_room_rounded,
    };
  }
}
