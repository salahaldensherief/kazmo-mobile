import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import '../../lounge_details_cubit.dart';

class RoomControllerSelector extends StatelessWidget {
  final RoomModel room;
  final int count;
  const RoomControllerSelector({
    super.key,
    required this.room,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: AppStrings.extraControllers.tr(),
                variant: AppTextVariant.caption,
                color: colors.ink,
                fontWeight: FontWeight.bold,
              ),
              AppText(
                text:
                    "+${room.extraControllerPrice.toInt()} ${AppStrings.egp.tr()}/${AppStrings.hourUnit.tr()}",
                variant: AppTextVariant.overline,
                color: colors.warning,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        Row(
          children: [
            _buildStepButton(
              colors,
              Icons.remove,
              count > 0
                  ? () => context
                        .read<LoungeDetailsCubit>()
                        .updateRoomExtraControllers(room.id, -1)
                  : null,
            ),
            SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: count.toString(),
              variant: AppTextVariant.body,
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
            SizedBox(width: AppSpacingTokens.s8),
            _buildStepButton(
              colors,
              Icons.add,
              count < 4
                  ? () => context
                        .read<LoungeDetailsCubit>()
                        .updateRoomExtraControllers(room.id, 1)
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepButton(
    AppColorTokens colors,
    IconData icon,
    VoidCallback? onTap,
  ) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Center(
          child: Container(
            padding: EdgeInsets.all(AppSpacingTokens.s4),
            decoration: BoxDecoration(
              border: Border.all(color: colors.border),
              shape: BoxShape.circle,
              color: enabled ? colors.surfaceSubtle : Colors.transparent,
            ),
            child: Icon(
              icon,
              size: AppComponentTokens.extent15,
              color: enabled ? colors.ink : colors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}
