import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../../domain/entities/booking_timeline_item.dart';
import '../booking_timeline_cubit.dart';
import '../booking_timeline_state.dart';

class BookingTimelineWidget extends StatefulWidget {
  final String bookingId;

  const BookingTimelineWidget({super.key, required this.bookingId});

  @override
  State<BookingTimelineWidget> createState() => _BookingTimelineWidgetState();
}

class _BookingTimelineWidgetState extends State<BookingTimelineWidget> {
  String _getLangCode(BuildContext context) {
    try {
      final easyLoc = EasyLocalization.of(context);
      if (easyLoc != null) return easyLoc.locale.languageCode;
      return Localizations.localeOf(context).languageCode;
    } on Object catch (_) {
      return 'ar';
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final lang = _getLangCode(context);
        final isArabic = lang == 'ar';
        final cubit = context.read<BookingTimelineCubit>();
        if (cubit.state.status == RequestStatus.initial) {
          cubit.fetchTimeline(widget.bookingId, isArabic: isArabic);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final lang = _getLangCode(context);
    final isArabic = lang == 'ar';

    return BlocBuilder<BookingTimelineCubit, BookingTimelineState>(
      buildWhen: (previous, current) =>
          previous.status != current.status || previous.items != current.items,
      builder: (context, state) {
        if (state.status == RequestStatus.loading ||
            state.status == RequestStatus.initial) {
          return _buildLoadingShimmer(colors);
        }

        if (state.status == RequestStatus.failure) {
          return _buildErrorView(
            context,
            colors,
            state.errorMessage ?? AppStrings.bookingTimelineFailed.tr(),
            isArabic,
          );
        }

        if (state.status == RequestStatus.success && state.items.isEmpty) {
          return _buildEmptyView(colors);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s12),
              child: Row(
                children: [
                  Container(
                    width: 28.w,
                    height: 28.w,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(
                      Icons.history_rounded,
                      color: colors.accent,
                      size: 16.sp,
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  Expanded(
                    child: AppText(
                      text: AppStrings.bookingTimelineTitle.tr(),
                      fontSize: AppTypographyTokens.bodySize,
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.items.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacingTokens.s4),
              itemBuilder: (context, index) {
                final item = state.items[index];
                final isLast = index == state.items.length - 1;
                return _TimelineTileNode(
                  item: item,
                  isLast: isLast,
                  lang: lang,
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildLoadingShimmer(PlaySpotColors colors) {
    return Shimmer.fromColors(
      baseColor: colors.surfaceSunken,
      highlightColor: colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(
          2,
          (index) => Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s8),
            child: Row(
              children: [
                Container(
                  width: 30.w,
                  height: 30.w,
                  decoration: BoxDecoration(
                    color: colors.surfaceSunken,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 130.w,
                        height: 12.h,
                        decoration: BoxDecoration(
                          color: colors.surfaceSunken,
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      Container(
                        width: 90.w,
                        height: 10.h,
                        decoration: BoxDecoration(
                          color: colors.surfaceSunken,
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView(
    BuildContext context,
    PlaySpotColors colors,
    String error,
    bool isArabic,
  ) {
    return Container(
      padding: EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: colors.dangerSoft,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: colors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: colors.danger,
                size: 18.sp,
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: AppText(
                  text: error,
                  fontSize: AppTypographyTokens.captionSize,
                  color: colors.ink,
                  maxLines: 3,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SizedBox(
              width: 120.w,
              child: AppButton(
                content: ButtonContent(label: AppStrings.retry.tr()),
                buttonConfig: ButtonConfig(
                  height: 36.h,
                  backgroundColor: colors.danger,
                  borderRadius: 10.r,
                  textStyle: TextStyle(
                    fontSize: AppTypographyTokens.captionSize,
                    fontWeight: FontWeight.w700,
                    color: colors.onAccent,
                  ),
                ),
                behavior: ButtonBehavior.tap(
                  onTap: () {
                    context.read<BookingTimelineCubit>().fetchTimeline(
                      widget.bookingId,
                      isArabic: isArabic,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView(PlaySpotColors colors) {
    return Container(
      padding: EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: colors.inkSecondary,
            size: 18.sp,
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: AppText(
              text: AppStrings.noTimelineUpdates.tr(),
              fontSize: AppTypographyTokens.captionSize,
              color: colors.inkSecondary,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineTileNode extends StatelessWidget {
  final BookingTimelineItem item;
  final bool isLast;
  final String lang;

  const _TimelineTileNode({
    required this.item,
    required this.isLast,
    required this.lang,
  });

  IconData _getIcon() {
    switch (item.eventCode.toLowerCase().trim()) {
      case 'booking_created':
      case 'created':
        return Icons.event_available_rounded;
      case 'booking_confirmed':
      case 'booking_approved':
      case 'approved':
      case 'confirmed':
        return Icons.verified_rounded;
      case 'booking_checked_in':
      case 'check_in':
      case 'checked_in':
      case 'session_started':
        return Icons.login_rounded;
      case 'booking_extension_requested':
        return Icons.more_time_rounded;
      case 'booking_extension_approved':
      case 'session_extended':
      case 'extended':
      case 'extension':
        return Icons.update_rounded;
      case 'booking_extension_rejected':
        return Icons.history_toggle_off_rounded;
      case 'booking_completed':
      case 'completed':
        return Icons.check_circle_rounded;
      case 'booking_cancelled':
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.info_rounded;
    }
  }

  Color _getColor(PlaySpotColors colors) {
    switch (item.eventCode.toLowerCase().trim()) {
      case 'booking_created':
      case 'created':
        return colors.accent;
      case 'booking_confirmed':
      case 'booking_approved':
      case 'approved':
      case 'confirmed':
      case 'booking_checked_in':
      case 'check_in':
      case 'checked_in':
      case 'session_started':
      case 'booking_extension_approved':
      case 'booking_completed':
      case 'completed':
        return colors.success;
      case 'booking_extension_requested':
      case 'extended':
      case 'extension':
        return colors.warning;
      case 'booking_extension_rejected':
      case 'booking_cancelled':
      case 'cancelled':
        return colors.danger;
      default:
        return colors.inkSecondary;
    }
  }

  String _formatTimestamp(DateTime dt) {
    try {
      final formattedTime = DateFormat.jm(lang).format(dt);
      final formattedDate = DateFormat.yMMMd(lang).format(dt);
      return '$formattedDate · $formattedTime';
    } on Object catch (_) {
      return dt.toIso8601String();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final color = _getColor(colors);
    final icon = _getIcon();
    final title = item.getTitle(lang);
    final timestampText = _formatTimestamp(item.occurredAt);
    final payload = item.payload;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30.w,
                height: 30.w,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: colors.isDark ? 0.18 : 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
                child: Icon(icon, color: color, size: 15.sp),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5.w,
                    margin: EdgeInsets.symmetric(vertical: AppSpacingTokens.s4),
                    color: colors.borderStrong,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacingTokens.s12,
                vertical: AppSpacingTokens.s12,
              ),
              margin: EdgeInsets.only(bottom: isLast ? 0 : AppSpacingTokens.s8),
              decoration: BoxDecoration(
                color: colors.surfaceSunken,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: title,
                    fontSize: AppTypographyTokens.bodySize,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text: timestampText,
                    fontSize: AppTypographyTokens.captionSize,
                    color: colors.inkSecondary,
                  ),
                  if (payload != null && payload.isNotEmpty) ...[
                    const SizedBox(height: AppSpacingTokens.s4),
                    _buildPayloadDetails(payload, colors),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayloadDetails(
    Map<String, dynamic> payload,
    PlaySpotColors colors,
  ) {
    final entries = payload.entries.where((e) => e.value != null).toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s8,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: entries.map((e) {
          final keyStr = e.key.replaceAll('_', ' ');
          final valStr = e.value.toString();
          return AppText(
            text: '$keyStr: $valStr',
            fontSize: AppTypographyTokens.overlineSize,
            color: colors.inkSecondary,
          );
        }).toList(),
      ),
    );
  }
}
