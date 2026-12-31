import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import '../lounge_details/lounge_details_cubit.dart';
import '../lounge_details/widgets/booking_canteen_panel.dart';
import '../../data/models/room_model.dart';
import 'room_extras_scope.dart';
import 'lounge_inline_extras_carousel.dart';

class RoomExtrasTray extends StatelessWidget {
  const RoomExtrasTray({super.key, required this.room});
  final RoomModel room;
  Future<void> _menu(BuildContext context) async {
    final cubit = context.read<LoungeDetailsCubit>();
    final title = AppStrings.roomExtrasTitle.tr(
      args: [room.getName(context.locale.languageCode == 'ar')],
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => FractionallySizedBox(
        heightFactor: .9,
        child: BlocProvider.value(
          value: cubit,
          child: RoomExtrasScope(
            room: room,
            child: BookingCanteenPanel(
              titleOverride: title,
              onClose: (keep) {
                if (!keep && !cubit.isClosed) {
                  cubit.clearSelectedExtras(roomId: room.id);
                }
                Navigator.of(sheet).pop();
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RoomExtrasScope(
    room: room,
    child: LoungeInlineExtrasCarousel(onViewAll: () => _menu(context)),
  );
}
