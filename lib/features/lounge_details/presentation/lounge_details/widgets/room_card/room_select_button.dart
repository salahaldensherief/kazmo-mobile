import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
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
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: (selected ? 'room_selected' : 'room_select').tr(),
      child: InkWell(
        onTap: () =>
            context.read<LoungeDetailsCubit>().toggleRoomSelection(roomId),
        borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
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
                boxShadow: selected ? AppElevationTokens.shadowCard : null,
              ),
              child: Icon(
                selected ? Icons.check : Icons.add,
                color: selected ? Colors.white : colors.ink,
                size: AppComponentTokens.extent16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
