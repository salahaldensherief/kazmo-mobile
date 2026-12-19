import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_component_tokens.dart';
import '../../../../art_core/theme/app_elevation_tokens.dart';
import '../../../../art_core/theme/app_motion_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/bottom_sheets/payment_receipt_picker_card.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/text/app_text.dart';

/// Submit-result card for [TournamentMatchScreen] with I won / I lost options,
/// [KazmoUploadBox], primary submit button, and dangerOutline dispute button.
class TournamentMatchResultCard extends StatelessWidget {
  final bool isPlayer1Winning;
  final bool isPlayer2Winning;
  final bool canSubmit;
  final String? disabledReason;
  final XFile? proofFile;
  final bool isSubmittingResult;
  final bool isSubmittingDispute;
  final VoidCallback onSelectWon;
  final VoidCallback onSelectLost;
  final ValueChanged<ImageSource> onPickProofSource;
  final VoidCallback onClearProof;
  final VoidCallback onSubmitResult;
  final VoidCallback onOpenDispute;

  const TournamentMatchResultCard({
    super.key,
    required this.isPlayer1Winning,
    required this.isPlayer2Winning,
    this.canSubmit = true,
    this.disabledReason,
    required this.proofFile,
    required this.isSubmittingResult,
    required this.isSubmittingDispute,
    required this.onSelectWon,
    required this.onSelectLost,
    required this.onPickProofSource,
    required this.onClearProof,
    required this.onSubmitResult,
    required this.onOpenDispute,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.padded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            text: AppStrings.reportMatchResult.tr(),
            variant: AppTextVariant.subheading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: AppStrings.tournamentMatchResultHelper.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
          if (!canSubmit && disabledReason != null) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            KazmoAlert(
              tone: KazmoAlertTone.info,
              icon: Icons.info_outline_rounded,
              body: disabledReason ?? '',
            ),
          ],
          const SizedBox(height: AppSpacingTokens.s12),
          IgnorePointer(
            ignoring: !canSubmit,
            child: Opacity(
              opacity: canSubmit ? 1.0 : 0.55,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _ResultOptionButton(
                          label: AppStrings.matchIWon.tr(),
                          icon: Icons.emoji_events_rounded,
                          selected: isPlayer1Winning,
                          onTap: onSelectWon,
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s8),
                      Expanded(
                        child: _ResultOptionButton(
                          label: AppStrings.matchILost.tr(),
                          selected: isPlayer2Winning,
                          onTap: onSelectLost,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacingTokens.s12),
                  KazmoUploadBox(
                    receiptFile: proofFile,
                    title: AppStrings.uploadMatchProof.tr(),
                    onPickSource: onPickProofSource,
                    onClear: onClearProof,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s16),
          AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            loading: isSubmittingResult,
            content: ButtonContent(label: AppStrings.submitResult.tr()),
            behavior: ButtonBehavior.tap(
              isEnabled: canSubmit && !isSubmittingResult,
              onTap: canSubmit ? onSubmitResult : null,
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppButton(
            variant: AppButtonVariant.dangerOutline,
            block: true,
            loading: isSubmittingDispute,
            content: ButtonContent(
              label: AppStrings.disputeResult.tr(),
              icon: const Icon(Icons.warning_amber_rounded, size: 18),
            ),
            behavior: ButtonBehavior.tap(
              isEnabled: canSubmit && !isSubmittingDispute,
              onTap: canSubmit ? onOpenDispute : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultOptionButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _ResultOptionButton({
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_ResultOptionButton> createState() => _ResultOptionButtonState();
}

class _ResultOptionButtonState extends State<_ResultOptionButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final duration = AppMotionTokens.resolveDuration(
      context,
      AppMotionTokens.standard,
    );
    final foreground = widget.selected ? tokens.accent : tokens.ink2;

    return FocusableActionDetector(
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppComponentTokens.minHitTarget,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: AppRadiusTokens.controlBorderRadius,
            child: Center(
              child: AnimatedContainer(
                duration: duration,
                height: 44,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacingTokens.s12,
                ),
                decoration: BoxDecoration(
                  color: widget.selected
                      ? tokens.accentSoft
                      : tokens.surfaceSubtle,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                  border: Border.all(
                    color: widget.selected ? tokens.accent : tokens.border,
                    width: widget.selected ? 2 : 1,
                  ),
                  boxShadow: _focused
                      ? AppElevationTokens.focusRing(tokens)
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 16, color: foreground),
                      const SizedBox(width: AppSpacingTokens.s8),
                    ],
                    Flexible(
                      child: OpticalRowLabel(
                        child: AppText(
                          text: widget.label,
                          variant: AppTextVariant.label,
                          fontWeight: widget.selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: foreground,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
