import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';

void main() {
  BookingDetailsParams selection({
    bool? lounge = true,
    bool? room = true,
    int count = 1,
    bool occupied = false,
    bool activity = false,
    bool extra = false,
  }) {
    final l = LoungeModel.fromJson({
      'id': 'l',
      'name': 'Venue',
      'open_time_hourly_rate': 105.5,
      'allow_open_time_sessions': ?lounge,
    });
    final r = RoomModel.fromJson({
      'id': 'r',
      'lounge_id': 'l',
      'is_available': true,
      'status': occupied ? 'occupied' : 'available',
      'open_time_custom_hourly_rate': 120,
      'open_time_enabled': ?room,
    });
    return BookingDetailsParams(
      lounge: l.withDistanceEstimate(3),
      rooms: List.filled(count, RoomModel.fromJson(r.toJson())),
      roomActivityIds: activity ? {'r': 'a'} : {},
      selectedDate: DateTime(2026),
      extras: extra
          ? [
              {'id': 'item'},
            ]
          : [],
    );
  }

  test('open-time flags and prices survive cache and distance changes', () {
    final p = selection();
    expect(p.supportsOpenTime, isTrue);
    expect(p.lounge.openTimeHourlyRate, 105.5);
    expect(p.room.openTimeCustomHourlyRate, 120);
  });
  test('price alone never grants open-time eligibility', () {
    for (final p in [
      selection(room: false),
      selection(room: null),
      selection(lounge: false),
      selection(lounge: null),
      selection(occupied: true),
    ]) {
      expect(p.supportsOpenTime, isFalse);
    }
  });
  test('single room start cannot discard additional selections', () {
    for (final p in [
      selection(count: 0),
      selection(count: 2),
      selection(activity: true),
      selection(extra: true),
    ]) {
      expect(p.supportsOpenTime, isFalse);
    }
  });
}
