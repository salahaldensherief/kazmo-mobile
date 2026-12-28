import 'package:easy_localization/easy_localization.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

/// Older payloads may carry the slug in spaceType instead of spaceTypeName.
String roomTypeLabel(RoomModel room) {
  final fallback = room.spaceType?.trim() ?? '';
  for (final value in [room.spaceTypeName, fallback]) {
    final label = switch (value?.trim().toLowerCase()) {
      'private' => AppStrings.roomPrivate.tr(),
      'open_area' => AppStrings.openArea.tr(),
      'vip_room' => AppStrings.vipRoom.tr(),
      'standard_room' => AppStrings.standardRoom.tr(),
      _ => null,
    };
    if (label != null) return label;
  }
  return fallback.contains('_') ? '' : fallback;
}
