import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/buttons/res/button_style_config.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../active_session_cubit.dart';

class ActionCard extends StatelessWidget {
  final String label;
  final int mins;
  final double cost;
  final bool isLoading;

  const ActionCard({
    super.key,
    required this.label,
    required this.mins,
    required this.cost,
    required this.isLoading,
  });

  void _showConfirmationDialog(BuildContext context) {
    final colors = AppColorTokens.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
          side: BorderSide(color: colors.border),
        ),
        child: Padding(
          padding: EdgeInsets.all(AppSpacingTokens.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(AppSpacingTokens.s12),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.add_alarm_rounded,
                  color: colors.accent,
                  size: AppComponentTokens.extent32,
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s16),
              AppText(
                text: AppStrings.confirmExtensionTitle.tr(),
                variant: AppTextVariant.subheading,
                fontWeight: FontWeight.w700,
                color: colors.ink,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              AppText(
                text: AppStrings.confirmExtensionSubtitle.tr(
                  args: [label, cost.toInt().toString()],
                ),
                variant: AppTextVariant.body,
                color: colors.ink2,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacingTokens.s24),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      content: ButtonContent(label: AppStrings.cancel.tr()),
                      behavior: ButtonBehavior.tap(
                        onTap: () => Navigator.pop(dialogContext),
                      ),
                      buttonConfig: ButtonConfig(
                        height: AppComponentTokens.extent46,
                        backgroundColor: colors.surfaceSubtle,
                        borderRadius: 999,
                        textStyle: AppTypographyTokens.label().copyWith(
                          color: colors.ink,

                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s12),
                  Expanded(
                    child: AppButton(
                      content: ButtonContent(label: AppStrings.next.tr()),
                      behavior: ButtonBehavior.tap(
                        onTap: () {
                          Navigator.pop(dialogContext);
                          context.read<ActiveSessionCubit>().requestExtension(
                            mins,
                          );
                        },
                      ),
                      buttonConfig: ButtonConfig.gradient(
                        gradient: colors.primaryGradient,
                        glowColor: colors.accent,
                        height: AppComponentTokens.extent46,
                        borderRadius: 999,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  _showConfirmationDialog(context);
                },
          borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
          child: Container(
            padding: EdgeInsets.symmetric(
              vertical: AppSpacingTokens.s12,
              horizontal: AppSpacingTokens.s8,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
              border: Border.all(color: colors.border, width: 1),
              boxShadow: AppElevationTokens.shadowCard,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: label,
                  fontWeight: FontWeight.bold,
                  variant: AppTextVariant.body,
                  color: colors.ink,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s8,
                    vertical: AppSpacingTokens.s4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                  ),
                  child: AppText(
                    text: "${cost.toInt()} ${AppStrings.egpSymbol.tr()}",
                    variant: AppTextVariant.caption,
                    fontWeight: FontWeight.bold,
                    color: colors.accentText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
