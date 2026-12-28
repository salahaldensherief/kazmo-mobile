import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import '../../lounge_details_cubit.dart';
import 'room_constants.dart';

class RoomSelectButton extends StatelessWidget {
  final String roomId;
  final bool selected;
  final Color color;
  const RoomSelectButton({
    super.key,
    required this.roomId,
    required this.selected,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: (selected ? 'room_selected' : 'room_select').tr(),
      child: InkWell(
        onTap: () {
          final cubit = context.read<LoungeDetailsCubit>();
          if (LoungeDetailsCubit.wouldExceedRoomLimit(
            cubit.state.selectedRoomIds,
            roomId,
          )) {
            GameHudToast.show(
              context,
              AppStrings.maxRoomsLimitReached.tr(),
              type: ToastType.warning,
            );
            return;
          }
          cubit.toggleRoomSelection(roomId);
        },
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            child: AnimatedContainer(
              duration: RoomConstants.toggleDuration,
              padding: EdgeInsets.all(AppSpacingTokens.s8),
              decoration: BoxDecoration(
                color: selected ? color : colors.surfaceSubtle,
                shape: BoxShape.circle,
                border: selected ? null : Border.all(color: colors.border),
              ),
              child: Icon(
                selected ? Icons.check : Icons.add,
                color: selected ? Colors.white : colors.ink,
                size: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
