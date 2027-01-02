import 'package:kazmo/art_core/theme/app_elevation_tokens.dart';
import 'package:kazmo/art_core/theme/app_motion_tokens.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/widgets/buttons/directions_button.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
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
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_notice_banners.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_reviews_preview.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_rooms_section.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_section_heading.dart';

/// Lounge details body: hero, notices, facts, amenities, dates, rooms,
/// reviews and the sticky booking action bar.
class LoungeDetailsContent extends StatelessWidget {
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
          previous.rooms != current.rooms ||
          previous.reviews != current.reviews,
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

        final colors = AppColorTokens.of(context);
        final isArabic = context.locale.languageCode == 'ar';
        final amenities = _amenities(state, isArabic);
        final status = state.operatingStatus?.status;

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
          _VenueGuide(
            key: ValueKey(lounge.id),
            lounge: lounge,
            amenities: amenities,
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LoungeDateSection(),
              SizedBox(height: AppSpacingTokens.s16),
              LoungeRoomsSection(),
            ],
          ),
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
                    controller: controller,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverToBoxAdapter(
                        child: LoungeDetailsHero(
                          footer: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacingTokens.s8,
                            runSpacing: AppSpacingTokens.s8,
                            children: [
                              if (status == 'open' || status == 'closed')
                                PlaySpotStatusPill(
                                  label:
                                      (status == 'open'
                                              ? AppStrings.openNow
                                              : AppStrings.closed)
                                          .tr(),
                                  tone: status == 'open'
                                      ? PlaySpotStatusTone.success
                                      : PlaySpotStatusTone.warning,
                                ),
                              IntrinsicWidth(
                                child: DirectionsButton(
                                  lat: lounge.lat,
                                  lng: lounge.lng,
                                  compactInline: true,
                                ),
                              ),
                            ],
                          ),

                          lounge: lounge,
                          heroTag: heroTag,
                          onReviews: state.reviews.isEmpty
                              ? null
                              : () => context.pushNamed(
                                  RouterKeys.allReviews,
                                  extra: {
                                    'reviews': state.reviews,
                                    'loungeName': lounge.name,
                                  },
                                ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          AppSpacingTokens.s16,
                          AppSpacingTokens.s12,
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
                        child: SizedBox(height: AppSpacingTokens.s24),
                      ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    AppElevationTokens.shadowBarLight.first.copyWith(
                      color: colors.scrim.withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? 0.42
                            : 0.10,
                      ),
                    ),
                  ],
                ),
                child: LoungeBookingAction(
                  panelHeight: constraints.maxHeight,
                  initialLounge: initialLounge,
                  showSecondaryExtrasButton: false,
                ),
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
      values.addAll(
        room
            .getFeatures(isArabic)
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty),
      );
      if (values.length >= 10) break;
    }
    if (values.isEmpty) {
      for (final room in state.rooms) {
        values.addAll(
          room.activityNames
              .map((name) => name.trim())
              .where((name) => name.isNotEmpty),
        );
      }
    }
    return values.take(10).toList();
  }
}

/// The date picker stays in the tree as guests explore venue information.
class _VenueGuide extends StatefulWidget {
  final LoungeModel lounge;
  final List<String> amenities;
  const _VenueGuide({
    required super.key,
    required this.lounge,
    required this.amenities,
  });
  @override
  State<_VenueGuide> createState() => _VenueGuideState();
}

class _VenueGuideState extends State<_VenueGuide> {
  int selected = 0;
  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final reviews = context.select((LoungeDetailsCubit c) => c.state.reviews);
    final loading = context.select(
      (LoungeDetailsCubit c) => c.state.status == LoungeDetailsStatus.loading,
    );
    final failed = context.select(
      (LoungeDetailsCubit c) => c.state.reviewsFailed,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.amenities.isNotEmpty) ...[
          LoungeSectionHeading(title: AppStrings.loungeAmenities.tr()),
          LoungeAmenities(amenities: widget.amenities),
          const SizedBox(height: AppSpacingTokens.s16),
        ],
        KazmoSegmentedControl(
          labels: [
            AppStrings.book.tr(),
            AppStrings.loungeAboutSection.tr(),
            AppStrings.reviews.tr(),
          ],
          selectedIndex: selected,
          onChanged: (index) => setState(() => selected = index),
        ),
        AnimatedSize(
          duration: AppMotionTokens.resolveDuration(
            context,
            AppMotionTokens.emphasized,
          ),
          alignment: Alignment.topCenter,
          child: switch (selected) {
            1 => Padding(
              padding: const EdgeInsets.only(top: AppSpacingTokens.s16),
              child: LoungeFactsCard(lounge: widget.lounge),
            ),
            2 => Padding(
              padding: const EdgeInsets.only(top: AppSpacingTokens.s16),
              child: reviews.isNotEmpty
                  ? const LoungeReviewsPreview()
                  : loading
                  ? const LinearProgressIndicator()
                  : Column(
                      children: [
                        Icon(
                          Icons.reviews_outlined,
                          color: colors.accentText,
                          size: AppSpacingTokens.s32,
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        AppText(
                          text:
                              (failed
                                      ? AppStrings.somethingWentWrong
                                      : AppStrings.noReviewsYet)
                                  .tr(),
                          variant: AppTextVariant.body,
                          color: colors.ink2,
                        ),
                        if (failed)
                          AppButton(
                            variant: AppButtonVariant.ghost,
                            content: ButtonContent(
                              label: AppStrings.retry.tr(),
                            ),
                            behavior: ButtonBehavior.tap(
                              onTap: () => context
                                  .read<LoungeDetailsCubit>()
                                  .getLoungeDetails(widget.lounge.id),
                            ),
                          ),
                      ],
                    ),
            ),
            _ => const SizedBox(width: double.infinity),
          },
        ),
      ],
    );
  }
}
