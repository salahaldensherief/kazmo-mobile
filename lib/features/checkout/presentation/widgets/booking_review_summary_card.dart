import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/kazmo_meta_grid.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_summary_row.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';

import 'booking_review_summary.dart';

/// Booking identity, the Date / Time / Duration meta grid, the supplied price
/// rows and an optional proof timestamp.
class BookingReviewSummaryCard extends StatelessWidget {
  final BookingReviewSummary summary;
  final String statusLabel;
  final PlaySpotStatusTone statusTone;

  const BookingReviewSummaryCard({
    super.key,
    required this.summary,
    required this.statusLabel,
    required this.statusTone,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final proofLabel = summary.proofTimestampLabel;
    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: summary.loungeName,
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: summary.roomLine,
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              PlaySpotStatusPill(label: statusLabel, tone: statusTone),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          KazmoMetaGrid(
            items: [
              (AppStrings.bookingMetaDate.tr(), summary.dateLabel),
              (AppStrings.bookingMetaTime.tr(), summary.timeLabel),
              (AppStrings.bookingMetaDuration.tr(), summary.durationLabel),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Container(height: 1, color: tokens.border),
          for (final row in summary.amountRows)
            KazmoSummaryRow(
              label: row.$1,
              variant: row.$2 < 0
                  ? KazmoSummaryRowVariant.discount
                  : KazmoSummaryRowVariant.normal,
              valueWidget: PriceWidget(
                price: row.$2,
                size: KazmoMoneySize.compact,
                color: row.$2 < 0 ? tokens.success : tokens.ink,
              ),
            ),
          KazmoSummaryRow(
            label: AppStrings.checkoutTotalLabel.tr(),
            variant: KazmoSummaryRowVariant.total,
            valueWidget: PriceWidget(
              price: summary.total,
              size: KazmoMoneySize.price,
              color: tokens.accentText,
            ),
          ),
          if (proofLabel != null) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: proofLabel,
              variant: AppTextVariant.caption,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
