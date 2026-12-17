import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/room_visual.dart';

void main() {
  test(
    'selected catalogue activity wins over room tier and mixed defaults',
    () {
      final room = RoomModel.fromJson({
        'id': '1',
        'space_type_slug': 'vip_room',
        'activity_pricing': {
          'activities': [
            for (final name in ['pc', 'ps5', 'vr'])
              {
                'activity_id': name,
                'name': name,
                'base_hourly_rate_single': 25,
              },
            {
              'activity_id': 'old',
              'name': 'billiard',
              'enabled': false,
              'base_hourly_rate_single': 25,
            },
          ],
        },
      });
      expect(RoomVisual.resolve(room, null), RoomVisual.mixed);
      expect(RoomVisual.resolve(room, 'pc'), RoomVisual.pc);
      expect(RoomVisual.resolve(room, 'ps5'), RoomVisual.playstation);
      expect(RoomVisual.resolve(room, 'vr'), RoomVisual.vr);
      expect(RoomVisual.resolve(room, 'old'), RoomVisual.mixed);
    },
  );
  test(
    'legacy room names and unknown activities do not imply console hardware',
    () {
      for (final entry in {
        'table_tennis': RoomVisual.tennis,
        'PS 4': RoomVisual.playstation,
        'board_games': RoomVisual.board,
        'billiard': RoomVisual.billiards,
        'xbox': RoomVisual.xbox,
        'unknown': RoomVisual.open,
      }.entries) {
        final room = RoomModel.fromJson({
          'id': '1',
          'name_en': 'PS Lounge',
          'space_type_slug': 'open_area',
          'activity_names': [entry.key],
        });
        expect(RoomVisual.resolve(room, null), entry.value, reason: entry.key);
      }
    },
  );
}
