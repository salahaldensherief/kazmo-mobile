import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../../lounge_details_cubit.dart';

class RoomPlayModeSelector extends StatelessWidget {
  final String roomId;
  final String mode;
  final Color color;
  const RoomPlayModeSelector({
    super.key,
    required this.roomId,
    required this.mode,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [
        AppText(
          text: AppStrings.playMode.tr(),
          variant: AppTextVariant.caption,
          color: colors.ink2,
          fontWeight: FontWeight.w700,
        ),
        Container(
          padding: EdgeInsets.all(AppSpacingTokens.s4),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadiusTokens.control),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildOption(
                context: context,
                colors: colors,
                value: 'single',
                icon: Icons.person_rounded,
                label: AppStrings.singlePlay.tr(),
              ),
              const SizedBox(width: AppSpacingTokens.s4),
              _buildOption(
                context: context,
                colors: colors,
                value: 'multi',
                icon: Icons.groups_rounded,
                label: AppStrings.multiPlay.tr(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOption({
    required BuildContext context,
    required AppColorTokens colors,
    required String value,
    required IconData icon,
    required String label,
  }) {
    final isSelected = mode == value;
    final fgColor = isSelected ? colors.onAccent : colors.ink2;

    return GestureDetector(
      onTap: () =>
          context.read<LoungeDetailsCubit>().setRoomPlayMode(roomId, value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacingTokens.s12,
          vertical: AppSpacingTokens.s8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadiusTokens.control),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppComponentTokens.extent14, color: fgColor),
            const SizedBox(width: AppSpacingTokens.s4),
            Flexible(
              child: OpticalRowLabel(
                child: AppText(
                  text: label,
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
