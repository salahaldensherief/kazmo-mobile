import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/theme/app_typography_tokens.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:kazmo/art_core/widgets/layout/full_screen_gallery.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_hero_overlay_button.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/room_rate_presentation.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_amenities.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_section_heading.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_players_card.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_summary_card.dart';

/// Compact KAZMO modal dialog for Room Details, including a photo-gallery icon
/// button so users can inspect room details & photos without leaving Lounge
/// Details.
class RoomDetailsDialog extends StatelessWidget {
  final LoungeModel lounge;
  final RoomModel room;

  const RoomDetailsDialog({
    super.key,
    required this.lounge,
    required this.room,
  });

  static Future<void> show(
    BuildContext context, {
    required LoungeModel lounge,
    required RoomModel room,
    required LoungeDetailsCubit cubit,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: RoomDetailsDialog(lounge: lounge, room: room),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final images = room.images.isNotEmpty ? room.images : lounge.galleryImages;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: screenHeight * 0.86,
        ),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: tokens.canvas,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tokens.border),
          ),
          child: BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
            buildWhen: (previous, current) =>
                previous.roomPlayModes != current.roomPlayModes ||
                previous.roomExtraControllers != current.roomExtraControllers ||
                previous.selectedRoomIds != current.selectedRoomIds ||
                previous.bookedRoomIds != current.bookedRoomIds ||
                previous.lounge != current.lounge,
            builder: (context, state) {
              final isArabic = context.locale.languageCode == 'ar';
              final rate = RoomRatePresentation.fromState(room, state);
              final mode = state.roomPlayModes[room.id] ?? 'single';
              final controllers = state.roomExtraControllers[room.id] ?? 0;
              final booked = state.bookedRoomIds.contains(room.id);
              final isSelected = state.selectedRoomIds.contains(room.id);
              final features = room
                  .getFeatures(isArabic)
                  .take(8)
                  .toList(growable: false);
              final showPlayMode =
                  room.supportsPlayModePricing ||
                  room.hourlyRateMulti != room.hourlyRateSingle;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DialogPhotoHeader(
                    room: room,
                    images: images,
                    booked: booked,
                    onOpenGallery: images.isEmpty
                        ? null
                        : () => _openGallery(context, images),
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacingTokens.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RoomSummaryCard(
                            room: room,
                            isArabic: isArabic,
                            price: rate.effective,
                            originalPrice: rate.hasOffer ? rate.original : null,
                          ),
                          if (showPlayMode) ...[
                            const SizedBox(height: AppSpacingTokens.s24),
                            LoungeSectionHeading(
                              title: AppStrings.playMode.tr(),
                            ),
                            KazmoSegmentedControl(
                              labels: [
                                AppStrings.singlePlay.tr(),
                                AppStrings.multiPlay.tr(),
                              ],
                              selectedIndex: mode == 'multi' ? 1 : 0,
                              onChanged: (index) => context
                                  .read<LoungeDetailsCubit>()
                                  .setRoomPlayMode(
                                    room.id,
                                    index == 1 ? 'multi' : 'single',
                                  ),
                            ),
                          ],
                          const SizedBox(height: AppSpacingTokens.s16),
                          RoomPlayersCard(
                            room: room,
                            extraControllers: controllers,
                            onControllersDelta: (delta) => context
                                .read<LoungeDetailsCubit>()
                                .updateRoomExtraControllers(room.id, delta),
                          ),
                          if (features.isNotEmpty) ...[
                            const SizedBox(height: AppSpacingTokens.s24),
                            LoungeSectionHeading(
                              title: AppStrings.roomIncluded.tr(),
                            ),
                            LoungeAmenities(
                              amenities: features,
                              leadingCheck: true,
                            ),
                          ],
                          const SizedBox(height: AppSpacingTokens.s16),
                          PlaySpotSurfaceCard(
                            tone: PlaySpotCardTone.subtle,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 16,
                                  color: tokens.accent,
                                ),
                                const SizedBox(width: AppSpacingTokens.s8),
                                Expanded(
                                  child: AppText(
                                    text: AppStrings.roomPriceDisclaimer.tr(),
                                    variant: AppTextVariant.caption,
                                    color: tokens.ink2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(AppSpacingTokens.s16),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      border: Border(top: BorderSide(color: tokens.border)),
                    ),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final summary = Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: AppStrings.estimatedRoomSubtotal.tr(),
                              variant: AppTextVariant.overline,
                              color: tokens.ink2,
                            ),
                            PriceWidget(
                              price: rate.effective,
                              originalAmount: rate.hasOffer
                                  ? rate.original
                                  : null,
                              variant: rate.hasOffer
                                  ? KazmoMoneyVariant.discountPair
                                  : KazmoMoneyVariant.amount,
                              size: KazmoMoneySize.price,
                              color: tokens.ink,
                            ),
                          ],
                        );
                        final action = AppButton(
                          variant: booked
                              ? AppButtonVariant.secondary
                              : (isSelected
                                    ? AppButtonVariant.soft
                                    : AppButtonVariant.primary),
                          block: true,
                          content: ButtonContent(
                            maxLines: 2,
                            label: booked
                                ? AppStrings.roomBusy.tr()
                                : (isSelected
                                      ? AppStrings.roomSelected.tr()
                                      : AppStrings.roomSelectRoom.tr()),
                          ),
                          behavior: ButtonBehavior.tap(
                            isEnabled: !booked,
                            onTap: () {
                              if (!isSelected) {
                                final cubit = context
                                    .read<LoungeDetailsCubit>();
                                if (LoungeDetailsCubit.wouldExceedRoomLimit(
                                  cubit.state.selectedRoomIds,
                                  room.id,
                                )) {
                                  GameHudToast.show(
                                    context,
                                    AppStrings.maxRoomsLimitReached.tr(),
                                    type: ToastType.warning,
                                  );
                                  return;
                                }
                                cubit.toggleRoomSelection(room.id);
                              }
                              Navigator.of(context).pop();
                            },
                          ),
                        );
                        final minWidth =
                            MediaQuery.textScalerOf(
                              context,
                            ).scale(AppTypographyTokens.bodySize) *
                            24;
                        if (box.maxWidth < minWidth || rate.hasOffer) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              summary,
                              const SizedBox(height: AppSpacingTokens.s8),
                              action,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: summary),
                            const SizedBox(width: AppSpacingTokens.s12),
                            Expanded(child: action),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openGallery(BuildContext context, List<String> images) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenGallery(
          images: images,
          initialIndex: 0,
          heroTag: 'room_gallery_${room.id}',
        ),
      ),
    );
  }
}

class _DialogPhotoHeader extends StatelessWidget {
  final RoomModel room;
  final List<String> images;
  final bool booked;
  final VoidCallback? onOpenGallery;
  final VoidCallback onClose;

  const _DialogPhotoHeader({
    required this.room,
    required this.images,
    required this.booked,
    required this.onClose,
    this.onOpenGallery,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final url = images.isEmpty ? null : images.first;
    final available = room.isEnabledForBooking && !booked;

    return SizedBox(
      height: AppComponentTokens.roomDetailsGalleryHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url == null)
            ColoredBox(
              color: tokens.live,
              child: Center(
                child: Icon(
                  Icons.chair_alt_rounded,
                  size: 38,
                  color: Colors.white.withValues(alpha: 0.45),
                ),
              ),
            )
          else
            GestureDetector(
              onTap: onOpenGallery,
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: 840,
                fadeInDuration: const Duration(milliseconds: 120),
              ),
            ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.5, 1],
                  colors: [
                    Colors.black.withValues(alpha: 0.24),
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: AppSpacingTokens.s8,
            start: AppSpacingTokens.s8,
            end: AppSpacingTokens.s8,
            child: Row(
              children: [
                KazmoHeroOverlayButton(
                  icon: Icons.close_rounded,
                  semanticLabel: MaterialLocalizations.of(
                    context,
                  ).closeButtonTooltip,
                  onTap: onClose,
                ),
                const Spacer(),
                if (onOpenGallery != null)
                  KazmoHeroOverlayButton(
                    icon: Icons.photo_library_outlined,
                    semanticLabel: AppStrings.viewPhotos.tr(),
                    onTap: onOpenGallery,
                  ),
              ],
            ),
          ),
          PositionedDirectional(
            start: AppSpacingTokens.s12,
            end: AppSpacingTokens.s12,
            bottom: AppSpacingTokens.s12,
            child: Row(
              children: [
                if (images.isNotEmpty)
                  GestureDetector(
                    onTap: onOpenGallery,
                    child: PlaySpotStatusPill(
                      label:
                          '1 / ${images.length} ${AppStrings.roomPhotos.tr()}',
                      tone: PlaySpotStatusTone.darkSoft,
                      icon: Icons.photo_library_outlined,
                    ),
                  ),
                const Spacer(),
                PlaySpotStatusPill(
                  label:
                      (available
                              ? AppStrings.roomAvailable
                              : AppStrings.roomBusy)
                          .tr(),
                  tone: available
                      ? PlaySpotStatusTone.success
                      : PlaySpotStatusTone.darkSoft,
                  icon: available
                      ? Icons.check_rounded
                      : Icons.schedule_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
