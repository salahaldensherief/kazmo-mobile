import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/notifications/game_hud_toast.dart';
import '../../../../art_core/widgets/rating/interactive_rating_input.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text_field/app_text_field.dart';
import '../../../../core/error/failures.dart';

class LoungeReviewBottomSheet extends StatefulWidget {
  final String loungeName;

  /// Right means the backend confirmed persistence; Left leaves the sheet open.
  final Future<Either<Failure, void>> Function(double rating, String? comment)
  onSubmit;

  const LoungeReviewBottomSheet({
    super.key,
    required this.loungeName,
    required this.onSubmit,
  });

  @override
  State<LoungeReviewBottomSheet> createState() =>
      _LoungeReviewBottomSheetState();
}

class _LoungeReviewBottomSheetState extends State<LoungeReviewBottomSheet> {
  double _rating = 5.0;
  bool _submitting = false;
  String? _error;
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || _rating <= 0) return;
    final route = ModalRoute.of(context);
    final comment = _commentController.text.trim();
    setState(() {
      _submitting = true;
      _error = null;
    });
    Either<Failure, void> result;
    try {
      result = await widget.onSubmit(_rating, comment.isEmpty ? null : comment);
    } on Object catch (_) {
      result = const Left(ServerFailure(AppStrings.reviewSubmissionFailed));
    }
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() {
          _submitting = false;
          _error = failure.message.isEmpty
              ? AppStrings.reviewSubmissionFailed.tr()
              : failure.message.tr();
        });
      },
      (_) {
        setState(() {
          _submitting = false;
        });
        if (route?.isCurrent != true) return;
        GameHudToast.show(
          context,
          AppStrings.reviewSubmittedSuccess.tr(),
          type: ToastType.success,
        );
        Navigator.pop(context, true);
      },
    );
  }

  String _ratingLabel(double rating) {
    if (rating >= 4.5) return AppStrings.ratingExcellent.tr();
    if (rating >= 3.5) return AppStrings.ratingVeryGood.tr();
    if (rating >= 2.5) return AppStrings.ratingGood.tr();
    if (rating >= 1.5) return AppStrings.ratingFair.tr();
    return AppStrings.ratingPoor.tr();
  }

  Color _ratingColor(AppColorTokens tokens, double rating) {
    if (rating >= 3.0) return tokens.warning;
    return tokens.danger;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final ratingColor = _ratingColor(tokens, _rating);
    return PopScope(
      canPop: !_submitting,
      child: Container(
        padding: EdgeInsetsDirectional.only(
          start: AppSpacingTokens.s16,
          end: AppSpacingTokens.s16,
          top: AppSpacingTokens.s8,
          bottom:
              AppSpacingTokens.s24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderStrong,
                    borderRadius: AppRadiusTokens.pillBorderRadius,
                  ),
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  key: const ValueKey('review-close'),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: _submitting ? null : () => Navigator.pop(context),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(Icons.close_rounded, color: tokens.ink2),
                ),
              ),
              AppText(
                text: AppStrings.rateExperience.tr(),
                variant: AppTextVariant.heading,
                fontWeight: FontWeight.w700,
                color: tokens.ink,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              AppText(
                text: AppStrings.howWasYourSession.tr(
                  args: [widget.loungeName],
                ),
                variant: AppTextVariant.body,
                color: tokens.ink2,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacingTokens.s24),
              _buildRatingBar(),
              const SizedBox(height: AppSpacingTokens.s12),
              AppBaselineRow(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppText(
                    text: _rating.toStringAsFixed(1),
                    variant: AppTextVariant.display,
                    fontWeight: FontWeight.w700,
                    color: ratingColor,
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacingTokens.s12,
                      vertical: AppSpacingTokens.s4,
                    ),
                    decoration: BoxDecoration(
                      color: ratingColor.withValues(alpha: 0.14),
                      borderRadius: AppRadiusTokens.pillBorderRadius,
                      border: Border.all(
                        color: ratingColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: AppText(
                      text: _ratingLabel(_rating),
                      variant: AppTextVariant.label,
                      color: ratingColor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s24),
              AppTextField(
                controller: _commentController,
                hint: AppStrings.feedbackHint.tr(),
                maxLines: 3,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AppSpacingTokens.s12,
                  ),
                  child: AppText(
                    text: _error ?? '',
                    key: const ValueKey('review-error'),
                    variant: AppTextVariant.caption,
                    color: tokens.danger,
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: AppSpacingTokens.s32),
              AppButton(
                block: true,
                variant: AppButtonVariant.primary,
                loading: _submitting,
                content: ButtonContent(label: AppStrings.submitReview.tr()),
                behavior: ButtonBehavior.tap(
                  isEnabled: _rating > 0 && !_submitting,
                  isLoading: _submitting,
                  onTap: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatingBar() {
    return IgnorePointer(
      ignoring: _submitting,
      child: Center(
        child: InteractiveRatingInput(
          initialRating: _rating,
          starSize: 44,
          spacing: AppSpacingTokens.s8,
          onRatingChanged: (newRating) {
            setState(() {
              _rating = newRating;
            });
          },
        ),
      ),
    );
  }
}
