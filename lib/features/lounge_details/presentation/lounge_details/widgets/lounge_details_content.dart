import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/lounge_booking_action.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_amenities.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_date_section.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_details_error_view.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_details_hero.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_details_skeleton.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_facts_card.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_inline_extras_carousel.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_notice_banners.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_reviews_preview.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_rooms_section.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_section_heading.dart';

/// Lounge details body: hero, notices, facts, amenities, dates, rooms,
/// inline extras carousel and the reviews preview, with the sticky booking
/// action on top.
class LoungeDetailsContent extends StatefulWidget {
  final LoungeModel? initialLounge;
  final String? loungeId;
  final String? heroTag;
  final ScrollController controller;

  const LoungeDetailsContent({
    super.key,
    this.initialLounge,
    this.loungeId,
    this.heroTag,
    required this.controller,
  });

  @override
  State<LoungeDetailsContent> createState() => _LoungeDetailsContentState();
}

class _LoungeDetailsContentState extends State<LoungeDetailsContent> {
  final ValueNotifier<int> _openCanteenSignal = ValueNotifier<int>(0);

  @override
  void dispose() {
    _openCanteenSignal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.lounge != current.lounge ||
          previous.operatingStatus != current.operatingStatus ||
          previous.rooms != current.rooms ||
          previous.reviews.isEmpty != current.reviews.isEmpty ||
          previous.extras.any((item) => item.isAvailable) !=
              current.extras.any((item) => item.isAvailable),
      builder: (context, state) {
        final lounge = state.lounge ?? widget.initialLounge;
        if (lounge == null) {
          if (state.status == LoungeDetailsStatus.error) {
            final id = widget.loungeId;
            return LoungeDetailsErrorView(
              onRetry: id == null || id.isEmpty
                  ? null
                  : () => context.read<LoungeDetailsCubit>().initById(id),
            );
          }
          return const LoungeDetailsSkeleton();
        }

        final isArabic = context.locale.languageCode == 'ar';
        final amenities = _amenities(state, isArabic);
        final status = state.operatingStatus?.status;
        final hasOffer =
            lounge.isDiscountActive && lounge.discountPercentage > 0;
        final hasNotices =
            status == 'closed' ||
            status == 'technical_issue' ||
            status == 'unavailable';
        final sections = <Widget>[
          if (hasNotices)
            LoungeNoticeBanners(
              lounge: lounge,
              operatingStatus: state.operatingStatus,
              onRetry: () => context
                  .read<LoungeDetailsCubit>()
                  .getLoungeDetails(lounge.id),
            ),
          const LoungeDateSection(),
          const LoungeRoomsSection(),
          if (state.extras.any((item) => item.isAvailable))
            LoungeInlineExtrasCarousel(
              onViewAll: () => _openCanteenSignal.value++,
            ),
          LoungeFactsCard(lounge: lounge),
          if (amenities.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LoungeSectionHeading(title: AppStrings.loungeAmenities.tr()),
                LoungeAmenities(amenities: amenities),
              ],
            ),
          if (state.reviews.isNotEmpty) const LoungeReviewsPreview(),
        ];

        return LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AppRefreshIndicator(
                  onRefresh: () => context
                      .read<LoungeDetailsCubit>()
                      .getLoungeDetails(lounge.id),
                  child: CustomScrollView(
                    controller: widget.controller,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: LoungeDetailsHero(
                          lounge: lounge,
                          heroTag: widget.heroTag,
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          AppSpacingTokens.s16,
                          hasOffer ? 0 : AppSpacingTokens.s16,
                          AppSpacingTokens.s16,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                var index = 0;
                                index < sections.length;
                                index++
                              ) ...[
                                if (index > 0)
                                  const SizedBox(height: AppSpacingTokens.s24),
                                sections[index],
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppSpacingTokens.s24),
                      ),
                    ],
                  ),
                ),
              ),
              LoungeBookingAction(
                panelHeight: constraints.maxHeight,
                initialLounge: widget.initialLounge,
                openMenuSignal: _openCanteenSignal,
                showSecondaryExtrasButton: false,
              ),
            ],
          ),
        );
      },
    );
  }

  List<String> _amenities(LoungeDetailsState state, bool isArabic) {
    final values = <String>{};
    for (final room in state.rooms) {
      values.addAll(room.getFeatures(isArabic));
      if (values.length >= 10) break;
    }
    return values.take(10).toList();
  }
}
