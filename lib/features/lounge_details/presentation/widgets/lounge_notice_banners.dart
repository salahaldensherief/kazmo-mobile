import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/lounge_details/domain/entities/lounge_operating_status.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/widgets/lounge_technical_issue_banner.dart';

/// Closed, technical-issue/unavailable, and active-offer notices for lounge details.
class LoungeNoticeBanners extends StatelessWidget {
  final LoungeModel lounge;
  final LoungeOperatingStatus? operatingStatus;
  final VoidCallback? onRetry;

  const LoungeNoticeBanners({
    super.key,
    required this.lounge,
    this.operatingStatus,
    this.onRetry,
  });

  bool get _isClosed => operatingStatus?.status == 'closed';

  bool get _isTechnicalIssue => operatingStatus?.status == 'technical_issue';

  bool get _isUnavailable => operatingStatus?.status == 'unavailable';

  bool get _hasOffer =>
      lounge.isDiscountActive && lounge.discountPercentage > 0;

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final discountTitle = lounge.getDiscountTitle(isArabic)?.trim();
    final effectivePhone =
        operatingStatus?.contactPhone?.trim().isNotEmpty == true
        ? operatingStatus?.contactPhone
        : lounge.contactPhone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isTechnicalIssue || _isUnavailable) ...[
          LoungeTechnicalIssueBanner(
            contactPhone: effectivePhone,
            statusUnavailable: _isUnavailable,
            onRetry: _isUnavailable ? onRetry : null,
          ),
          if (_isClosed || _hasOffer)
            const SizedBox(height: AppSpacingTokens.s12),
        ],
        if (_isClosed) ...[
          KazmoAlert(
            tone: KazmoAlertTone.warning,
            icon: Icons.schedule_rounded,
            title: AppStrings.closed.tr(),
            body: AppStrings.loungeClosedBannerMessage.tr(),
          ),
          if (_hasOffer) const SizedBox(height: AppSpacingTokens.s12),
        ],
        if (_hasOffer)
          PlaySpotSurfaceCard(
            tone: PlaySpotCardTone.tight,
            child: KazmoAlert(
              tone: KazmoAlertTone.warning,
              icon: Icons.local_offer_rounded,
              title: (discountTitle != null && discountTitle.isNotEmpty)
                  ? discountTitle
                  : AppStrings.activeOffer.tr(),
              body: AppStrings.getDiscountNow.tr(
                args: ['${lounge.discountPercentage}'],
              ),
            ),
          ),
      ],
    );
  }
}
