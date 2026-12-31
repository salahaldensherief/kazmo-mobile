import 'room_extras_tray.dart';
import 'room_visual.dart';
import 'room_media.dart';
import '../lounge_details/room_card_presentation.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'room_type_label.dart';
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
    return showModalBottomSheet<void>(
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColorTokens.of(context).canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadiusTokens.dialog),
        ),
      ),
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

    final images = room.images;

    return FractionallySizedBox(
      heightFactor: .9,
      child: SafeArea(
        top: false,
        child: Material(
          color: tokens.canvas,
          child: BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
            buildWhen: (previous, current) =>
                previous.roomPlayModes != current.roomPlayModes ||
                previous.roomExtraControllers != current.roomExtraControllers ||
                previous.selectedRoomIds != current.selectedRoomIds ||
                previous.roomExtras != current.roomExtras ||
                previous.extras != current.extras ||
                previous.bookedRoomIds != current.bookedRoomIds ||
                previous.isDateLoading != current.isDateLoading ||
                previous.availabilityLoadFailed !=
                    current.availabilityLoadFailed ||
                previous.operatingStatus != current.operatingStatus ||
                previous.status != current.status ||
                previous.selectedDate != current.selectedDate ||
                previous.lounge != current.lounge,
            builder: (context, state) {
              final isArabic = context.locale.languageCode == 'ar';
              final rate = RoomRatePresentation.fromState(room, state);
              final mode = state.roomPlayModes[room.id] ?? 'single';
              final controllers = state.roomExtraControllers[room.id] ?? 0;
              final availability = RoomCardPresentation.fromState(room, state);
              final booked = !availability.isAvailable;
              final isSelected = state.selectedRoomIds.contains(room.id);
              final features = room
                  .getFeatures(isArabic)
                  .take(8)
                  .toList(growable: false);
              final showPlayMode = room.hasDistinctPlayModeRates;
              final roomBasket = state.extrasFor(room.id);
              final roomExtrasCount = roomBasket.values.fold<int>(
                0,
                (sum, qty) => sum + qty,
              );
              final roomExtrasTotal = state.extras
                  .where((e) => e.isAvailable)
                  .fold<double>(
                    0,
                    (sum, e) => sum + e.price * (roomBasket[e.id] ?? 0),
                  );
              String formatAmount(double value) =>
                  value == value.roundToDouble()
                  ? value.toInt().toString()
                  : value.toStringAsFixed(2);
              String playModeLabel(String title, double? value) =>
                  value == null || value <= 0
                  ? title
                  : [
                      title,
                      formatAmount(value),
                      AppStrings.egpSymbol.tr(),
                    ].join(' ');
              final roomExtrasNote = roomExtrasCount > 0 && roomExtrasTotal > 0
                  ? AppStrings.inlineExtrasFooterSummary.tr(
                      namedArgs: {
                        'amount': formatAmount(roomExtrasTotal),
                        'currency': AppStrings.egpSymbol.tr(),
                        'count': '$roomExtrasCount',
                      },
                    )
                  : null;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _DialogPhotoHeader(
                            room: room,
                            images: images,
                            booked: booked,
                            statusLabel: availability.availabilityKey.tr(),
                            onOpenGallery: images.isEmpty
                                ? null
                                : (index) =>
                                      _openGallery(context, images, index),
                            onClose: () => Navigator.of(context).pop(),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacingTokens.s16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                RoomSummaryCard(
                                  room: room,
                                  isArabic: isArabic,
                                  openRate: room.openTimeRateFor(
                                    playMode: mode,
                                    activityId: state.selectedActivityForRoom(
                                      room,
                                    ),
                                  ),
                                ),
                                if (rate.hasOffer) ...[
                                  const SizedBox(height: AppSpacingTokens.s12),
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: PlaySpotStatusPill(
                                      label: AppStrings.activeOffer.tr(),
                                      tone: PlaySpotStatusTone.success,
                                    ),
                                  ),
                                ],
                                if (showPlayMode) ...[
                                  const SizedBox(height: AppSpacingTokens.s24),
                                  LoungeSectionHeading(
                                    title: AppStrings.playMode.tr(),
                                  ),
                                  KazmoSegmentedControl(
                                    labels: [
                                      playModeLabel(
                                        AppStrings.singlePlay.tr(),
                                        room.hourlyRateSingle,
                                      ),
                                      playModeLabel(
                                        AppStrings.multiPlay.tr(),
                                        room.hourlyRateMulti,
                                      ),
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
                                      .updateRoomExtraControllers(
                                        room.id,
                                        delta,
                                      ),
                                ),
                                if (!booked) ...[
                                  const SizedBox(height: AppSpacingTokens.s24),
                                  RoomExtrasTray(room: room),
                                ],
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        size: 16,
                                        color: tokens.accent,
                                      ),
                                      const SizedBox(
                                        width: AppSpacingTokens.s8,
                                      ),
                                      Expanded(
                                        child: AppText(
                                          text: AppStrings.roomPriceDisclaimer
                                              .tr(),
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
                            if (roomExtrasNote != null)
                              AppText(
                                text: roomExtrasNote,
                                variant: AppTextVariant.overline,
                                fontWeight: FontWeight.w700,
                                color: tokens.accentText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        );
                        final primaryAction = AppButton(
                          variant: booked
                              ? AppButtonVariant.secondary
                              : AppButtonVariant.primary,
                          block: true,
                          content: ButtonContent(
                            maxLines: 2,
                            label: booked
                                ? availability.availabilityKey.tr()
                                : (isSelected
                                      ? AppStrings.done.tr()
                                      : AppStrings.roomSelectRoom.tr()),
                          ),
                          behavior: ButtonBehavior.tap(
                            isEnabled: !booked,
                            onTap: () {
                              final cubit = context.read<LoungeDetailsCubit>();
                              if (!isSelected) {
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
                        final removeAction = !booked && isSelected
                            ? AppButton(
                                variant: AppButtonVariant.soft,
                                block: true,
                                content: ButtonContent(
                                  maxLines: 2,
                                  label: AppStrings.removeBookingRoom.tr(),
                                ),
                                behavior: ButtonBehavior.tap(
                                  onTap: () {
                                    context
                                        .read<LoungeDetailsCubit>()
                                        .toggleRoomSelection(room.id);
                                    Navigator.of(context).pop();
                                  },
                                ),
                              )
                            : null;
                        final actions = removeAction == null
                            ? primaryAction
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  primaryAction,
                                  const SizedBox(height: AppSpacingTokens.s8),
                                  removeAction,
                                ],
                              );
                        final minWidth =
                            MediaQuery.textScalerOf(
                              context,
                            ).scale(AppTypographyTokens.bodySize) *
                            24;
                        if (box.maxWidth < minWidth ||
                            rate.hasOffer ||
                            removeAction != null) {
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              summary,
                              const SizedBox(height: AppSpacingTokens.s8),
                              actions,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: summary),
                            const SizedBox(width: AppSpacingTokens.s12),
                            Expanded(child: actions),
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

  void _openGallery(BuildContext context, List<String> images, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenGallery(
          images: images,
          initialIndex: index,
          heroTag: 'room_gallery_${room.id}',
        ),
      ),
    );
  }
}

class _DialogPhotoHeader extends StatefulWidget {
  final RoomModel room;
  final List<String> images;
  final bool booked;
  final String statusLabel;
  final ValueChanged<int>? onOpenGallery;
  final VoidCallback onClose;

  const _DialogPhotoHeader({
    required this.room,
    required this.images,
    required this.booked,
    required this.statusLabel,
    required this.onClose,
    this.onOpenGallery,
  });

  @override
  State<_DialogPhotoHeader> createState() => _DialogPhotoHeaderState();
}

class _DialogPhotoHeaderState extends State<_DialogPhotoHeader> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final images = widget.images;
    final room = widget.room;
    final booked = widget.booked;
    final onClose = widget.onClose;
    final onOpenGallery = widget.onOpenGallery == null
        ? null
        : () => widget.onOpenGallery?.call(index);

    final available = room.isEnabledForBooking && !booked;

    return SizedBox(
      height: AppComponentTokens.roomDetailsGalleryHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (images.isEmpty)
            ColoredBox(
              color: tokens.accentSoft,
              child: RoomMedia(visual: RoomVisual.resolve(room, null)),
            )
          else
            PageView.builder(
              itemCount: images.length,
              onPageChanged: (i) => setState(() => index = i),
              itemBuilder: (_, i) => GestureDetector(
                onTap: onOpenGallery,
                child: RoomMedia(
                  imageUrl: images[i],
                  visual: RoomVisual.resolve(room, null),
                ),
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
          if (images.length > 1)
            PositionedDirectional(
              bottom: AppSpacingTokens.s4,
              start: 0,
              end: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < images.length && i < 8; i++)
                    Icon(
                      Icons.circle,
                      size: AppSpacingTokens.s8,
                      color: i == index ? tokens.onAccent : tokens.inkMuted,
                    ),
                ],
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
                      label: '${index + 1} / ${images.length}',
                      tone: PlaySpotStatusTone.darkSoft,
                      icon: Icons.photo_library_outlined,
                    ),
                  ),
                if (roomTypeLabel(room).isNotEmpty)
                  Flexible(
                    child: PlaySpotStatusPill(
                      label: roomTypeLabel(room),
                      tone: PlaySpotStatusTone.darkSoft,
                    ),
                  ),
                const Spacer(),
                Flexible(
                  child: PlaySpotStatusPill(
                    label: widget.statusLabel,
                    tone: available
                        ? PlaySpotStatusTone.success
                        : PlaySpotStatusTone.darkSoft,
                    icon: available
                        ? Icons.check_rounded
                        : Icons.schedule_rounded,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
