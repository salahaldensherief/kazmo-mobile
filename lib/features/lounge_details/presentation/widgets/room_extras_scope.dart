import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import '../lounge_details/lounge_details_cubit.dart';
import '../lounge_details/room_card_presentation.dart';
import '../../data/models/room_model.dart';

class RoomExtrasScope extends InheritedWidget {
  const RoomExtrasScope({super.key, required this.room, required super.child});
  final RoomModel room;
  static RoomModel? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RoomExtrasScope>()?.room;
  @override
  bool updateShouldNotify(RoomExtrasScope oldWidget) => room != oldWidget.room;
  static void adjust(BuildContext context, String id, int delta) {
    final cubit = context.read<LoungeDetailsCubit>();
    final room = of(context);
    if (room != null && !cubit.state.selectedRoomIds.contains(room.id)) {
      if (delta <= 0 ||
          !RoomCardPresentation.fromState(room, cubit.state).isAvailable) {
        return;
      }
      if (LoungeDetailsCubit.wouldExceedRoomLimit(
        cubit.state.selectedRoomIds,
        room.id,
      )) {
        GameHudToast.show(
          context,
          AppStrings.maxRoomsLimitReached.tr(),
          type: ToastType.warning,
        );
        return;
      }
      cubit.toggleRoomSelection(room.id);
      GameHudToast.show(context, AppStrings.roomMenuAdded.tr());
    }
    cubit.updateExtraQuantity(id, delta, roomId: room?.id);
  }
}
