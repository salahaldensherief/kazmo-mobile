import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/back_button_widget.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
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
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_notice_banners.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_reviews_preview.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_rooms_section.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_section_heading.dart';

/// Lounge details body: hero, notices, facts, amenities, dates, rooms and the
/// reviews preview, with the sticky booking action on top.
class LoungeDetailsContent extends StatelessWidget {
  static const double bottomClearance = 108;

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
  Widget build(BuildContext context) {
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.lounge != current.lounge ||
          previous.operatingStatus != current.operatingStatus ||
          previous.rooms != current.rooms,
      builder: (context, state) {
        final lounge = state.lounge ?? initialLounge;
        if (lounge == null) {
          if (state.status == LoungeDetailsStatus.error) {
            final id = loungeId;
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
          LoungeFactsCard(lounge: lounge),
          if (amenities.isNotEmpty) ...[
            LoungeSectionHeading(title: AppStrings.loungeAmenities.tr()),
            LoungeAmenities(amenities: amenities),
          ],
          const LoungeDateSection(),
          const LoungeRoomsSection(),
          const LoungeReviewsPreview(),
        ];

        return Stack(
          children: [
            AppRefreshIndicator(
              onRefresh: () => context
                  .read<LoungeDetailsCubit>()
                  .getLoungeDetails(lounge.id),
              child: CustomScrollView(
                controller: controller,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: LoungeDetailsHero(lounge: lounge, heroTag: heroTag),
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
                              const SizedBox(height: AppSpacingTokens.s16),
                            sections[index],
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: bottomClearance),
                  ),
                ],
              ),
            ),
            _LoungeScrolledAppBar(controller: controller, title: lounge.name),
            LoungeBookingAction(initialLounge: initialLounge),
          ],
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

/// Fades in a pinned status-bar + title bar once the user scrolls past the hero
/// so content never collides with the OS status bar.
class _LoungeScrolledAppBar extends StatelessWidget {
  final ScrollController controller;
  final String title;

  const _LoungeScrolledAppBar({required this.controller, required this.title});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final offset = controller.hasClients ? controller.offset : 0.0;
          final opacity = ((offset - 140.0) / 80.0).clamp(0.0, 1.0);
          if (opacity <= 0.01) return const SizedBox.shrink();
          return IgnorePointer(
            ignoring: opacity < 0.5,
            child: Opacity(opacity: opacity, child: child),
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: AppComponentTokens.mobileAppBarHeight,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacingTokens.s12,
                ),
                child: Row(
                  children: [
                    const BackButtonWidget(),
                    const SizedBox(width: AppSpacingTokens.s8),
                    Expanded(
                      child: AppText(
                        text: title,
                        variant: AppTextVariant.subheading,
                        color: tokens.ink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
