import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';

/// Selected room chips plus the add-room affordance that returns to the lounge
/// page where room selection is owned.
class BookingRoomsChips extends StatelessWidget {
  final List<RoomModel> rooms;

  const BookingRoomsChips({super.key, required this.rooms});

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
              icon: Icons.meeting_room_outlined,
            ),
          ],
          const SizedBox(width: AppSpacingTokens.s8),
          PlaySpotFilterPill(
            label: AppStrings.bookingAddRoom.tr(),
            icon: Icons.add_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}
