import 'package:playspot/art_core/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import '../../data/models/room_model.dart';

/// Artwork only. Activity, price and availability stay owned by the booking flow.
enum RoomVisual {
  pc(0),
  playstation(1),
  xbox(2),
  vr(3),
  billiards(4),
  tennis(5),
  foosball(6),
  darts(7),
  simulator(8),
  board(9),
  karaoke(10),
  bowling(11),
  arcade(12),
  screens(13),
  vip(14),
  room(15),
  mixed(15),
  open(15);

  const RoomVisual(this.cell);
  final int cell;

  String? get labelKey => switch (this) {
    pc => AppStrings.equipmentPc,
    playstation => AppStrings.equipmentPlaystation,
    xbox => AppStrings.equipmentXbox,
    vr => AppStrings.equipmentVr,
    billiards => AppStrings.equipmentBilliards,
    tennis => AppStrings.equipmentTennis,
    foosball => AppStrings.equipmentFoosball,
    darts => AppStrings.equipmentDarts,
    simulator => AppStrings.equipmentSimulator,
    board => AppStrings.equipmentBoard,
    karaoke => AppStrings.equipmentKaraoke,
    bowling => AppStrings.equipmentBowling,
    arcade => AppStrings.equipmentArcade,
    screens => AppStrings.equipmentScreens,
    mixed => AppStrings.equipmentMixed,
    room || open || vip => null,
  };

  Color tint(AppColorTokens t) => switch (this) {
    billiards || foosball || xbox || open => t.success,
    board || vip || bowling || simulator => t.warning,
    darts || karaoke || arcade => t.danger,
    room => t.ink2,
    _ => t.accent,
  };

  static RoomVisual resolve(RoomModel room, String? selectedId) {
    final options = room.activityOptions;
    final selected = options.where((a) => a.id == selectedId).firstOrNull;
    if (selected != null) {
      return _kind(selected.name) ?? _kind(selected.category) ?? _space(room);
    }
    final kinds =
        (options.isNotEmpty
                ? options.map((a) => _kind(a.name) ?? _kind(a.category))
                : room.activityNames.map(_kind))
            .whereType<RoomVisual>()
            .toSet();
    if (kinds.length > 1) return mixed;
    return kinds.firstOrNull ?? _space(room);
  }

  static RoomVisual _space(RoomModel model) => model.isVIP
      ? vip
      : model.isOpenArea
      ? open
      : room;

  static RoomVisual? _kind(String name) => switch (name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s_-]+'), '')) {
    'ps5' ||
    'ps4' ||
    'playstation' ||
    'playstation4' ||
    'playstation5' ||
    'بلايستيشن' => playstation,
    'xbox' => xbox,
    'pc' || 'gamingpc' || 'كمبيوتر' => pc,
    'billiard' || 'billiards' || 'snooker' || 'pool' || 'بلياردو' => billiards,
    'tabletennis' || 'pingpong' || 'تنستاولة' || 'تنسطاولة' => tennis,
    'foosball' => foosball,
    'darts' => darts,
    'vr' || 'virtualreality' => vr,
    'simulator' => simulator,
    'boardgame' || 'boardgames' => board,
    'karaoke' => karaoke,
    'bowling' => bowling,
    'arcade' => arcade,
    'multiscreen' => screens,
    _ => null,
  };
}
