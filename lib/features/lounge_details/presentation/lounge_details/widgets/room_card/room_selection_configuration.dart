import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import '../../lounge_details_cubit.dart';
import '../../lounge_details_state.dart';
import 'room_controller_selector.dart';

class RoomSelectionConfiguration extends StatelessWidget {
  final RoomModel room;
  final Color themeColor;
  const RoomSelectionConfiguration({
    super.key,
    required this.room,
    required this.themeColor,
  });

  @override
  Widget build(BuildContext context) {
    if (!room.requiresControllers || room.extraControllerPrice <= 0) {
      return const SizedBox.shrink();
    }
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (a, b) =>
          a.roomExtraControllers[room.id] != b.roomExtraControllers[room.id],
      builder: (context, state) => RoomControllerSelector(
        room: room,
        count: state.roomExtraControllers[room.id] ?? 0,
      ),
    );
  }
}
