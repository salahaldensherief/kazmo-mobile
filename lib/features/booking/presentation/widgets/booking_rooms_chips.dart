import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../booking_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

/// Selected room chips plus the add-room affordance that returns to the lounge
/// page where room selection is owned.
class BookingRoomsChips extends StatelessWidget {
  final List<RoomModel> rooms;

  const BookingRoomsChips({super.key, required this.rooms});

  static void editSelection(
    BuildContext context,
    List<RoomModel> rooms,
    String? removeId,
  ) {
    final state = context.read<BookingCubit>().state;
    Navigator.of(context).pop((
      removeId: removeId,
      date: state.selectedDate,
      modes: <String, String>{
        for (final room in rooms)
          room.id: rooms.length == 1
              ? state.playMode.name
              : state.modeFor(room.id).name,
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (rooms.isEmpty) return const SizedBox.shrink();

    final isArabic = context.locale.languageCode == 'ar';
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < rooms.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: rooms[index].getDisplayTitle(isArabic),
              selected: true,
              icon: rooms.length > 1
                  ? Icons.close
                  : Icons.meeting_room_outlined,
              onTap: rooms.length > 1
                  ? () => editSelection(context, rooms, rooms[index].id)
                  : null,
            ),
          ],
          if (rooms.length < LoungeDetailsCubit.maxSelectedRooms) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: AppStrings.bookingAddRoom.tr(),
              icon: Icons.add_rounded,
              onTap: () => editSelection(context, rooms, null),
            ),
          ],
        ],
      ),
    );
  }
}
