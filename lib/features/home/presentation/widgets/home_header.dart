import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_icons.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/font_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import '../../../notifications/presentation/notifications_cubit.dart';
import '../../../notifications/presentation/notifications_state.dart';

class HomeHeader extends StatelessWidget {
  final String userName;
  final String currentLocation;
  final List<Map<String, dynamic>> cities;
  final String? selectedCity;
  final int pointsBalance;
  final Function(String?) onCitySelected;
  final bool showTurnOnLocation;
  final VoidCallback? onTurnOnLocation;
  final bool isManualCitySelection;
  final VoidCallback? onEnableAutoCity;

  const HomeHeader({
    super.key,
    required this.userName,
    required this.currentLocation,
    required this.cities,
    required this.selectedCity,
    required this.pointsBalance,
    required this.onCitySelected,
    this.showTurnOnLocation = false,
    this.onTurnOnLocation,
    this.isManualCitySelection = false,
    this.onEnableAutoCity,
  });

  String _getDisplayName(String fullName) {
    final clean = fullName.trim();
    if (clean.isEmpty) return '';
    return clean.split(' ').first;
  }

  double _lineHeight(
    BuildContext context,
    String text,
    double size, {
    FontWeight weight = FontWeight.bold,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style:
            (size == AppTypographyTokens.headingSize
                    ? AppTypographyTokens.heading()
                    : size == AppTypographyTokens.captionSize
                    ? AppTypographyTokens.caption()
                    : AppTypographyTokens.overline())
                .copyWith(fontWeight: weight),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }

  double _cityHeight(BuildContext context) {
    final labels = [
      AppStrings.all.tr(),
      ...cities.map((c) => '${c['city'] ?? ''}'),
    ];
    final line = labels
        .map(
          (s) => _lineHeight(
            context,
            s.toUpperCase(),
            AppTypographyTokens.overlineSize,
            weight: FontWeight.w700,
          ),
        )
        .reduce(math.max);
    return math.max(
      AppComponentTokens.extent32,
      line + AppSpacingTokens.s8 + 3,
    );
  }

  /// Match the actual font metrics, text scaling, padding and glass borders.
  /// A fixed AppComponentTokens.extent120 clips the search row on short Arabic phone viewports.
  double expandedHeight(BuildContext context) {
    final greeting = _lineHeight(
      context,
      AppStrings.heyUser.tr(args: [_getDisplayName(userName)]),
      AppTypographyTokens.headingSize,
    );
    final location = math.max(
      AppComponentTokens.extent14,
      _lineHeight(context, currentLocation, AppTypographyTokens.captionSize) +
          AppOpticalTokens.labelPadding(
            context,
            currentLocation,
            AppTypographyTokens.captionSize,
          ).vertical,
    );
    final identity = greeting + AppSpacingTokens.s4 + location;
    final points =
        _lineHeight(
          context,
          '$pointsBalance',
          AppTypographyTokens.captionSize,
        ) +
        AppSpacingTokens.s16 +
        2;
    final firstRow = math.max(
      identity,
      math.max(points, math.max(48.0, AppComponentTokens.extent38 + 2)),
    );
    final searchText =
        TextPainter(
          text: TextSpan(
            text: AppStrings.searchLoungesHint.tr(),
            style: AppTypographyTokens.label(
              isArabic: Localizations.localeOf(context).languageCode == "ar",
            ),
          ),
          textDirection: Directionality.of(context),
          textHeightBehavior: const TextHeightBehavior(
            applyHeightToFirstAscent: false,
            applyHeightToLastDescent: false,
          ),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(
          maxWidth: math.max(
            1.0,
            MediaQuery.sizeOf(context).width -
                2 * AppSpacingTokens.s16 -
                2 * AppSpacingTokens.s12 -
                AppSpacingTokens.s8 -
                AppSpacingTokens.s20 -
                2,
          ),
        );
    final search = math.max(
      48.0,
      math.max(
            22.0,
            searchText.height +
                AppOpticalTokens.labelPadding(
                  context,
                  AppStrings.searchLoungesHint.tr(),
                  AppTypographyTokens.labelSize,
                ).vertical,
          ) +
          AppSpacingTokens.s12 * 2 +
          2,
    );
    searchText.dispose();
    final content =
        AppSpacingTokens.s16 +
        firstRow +
        AppSpacingTokens.s8 +
        search +
        (cities.isEmpty ? 0 : AppSpacingTokens.s8 + _cityHeight(context));
    return math.max(
      cities.isEmpty
          ? AppComponentTokens.extent120
          : AppComponentTokens.extent165,
      content.ceilToDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleCubit>();
    final colors = AppColorTokens.of(context);
    final displayName = _getDisplayName(userName);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText(
                      text: AppStrings.heyUser.tr(args: [displayName]),
                      variant: AppTextVariant.heading,
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    InkWell(
                      key: showTurnOnLocation
                          ? const Key('home_turn_on_location_row')
                          : null,
                      onTap: showTurnOnLocation ? onTurnOnLocation : null,
                      borderRadius: BorderRadius.circular(
                        AppRadiusTokens.control,
                      ),
                      child: Row(
                        children: [
                          PlaySpotSvgIcon(
                            PlaySpotIcons.loungePin,
                            size: AppComponentTokens.extent14,
                          ),
                          const SizedBox(width: AppSpacingTokens.s4),
                          Expanded(
                            child: OpticalRowLabel(
                              child: AppText(
                                text: showTurnOnLocation
                                    ? '${AppStrings.turnOnLocation.tr()} · $currentLocation'
                                    : currentLocation,
                                variant: AppTextVariant.caption,
                                color: showTurnOnLocation
                                    ? colors.accent
                                    : colors.ink2,
                                fontWeight: FontWeight.w600,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppSpacingTokens.s8),

              _buildTournamentsShortcut(context, colors),

              const SizedBox(width: AppSpacingTokens.s4),

              _buildPointsBadge(context, colors),

              const SizedBox(width: AppSpacingTokens.s4),

              _buildNotificationBell(context, colors),
            ],
          ),

          const SizedBox(height: AppSpacingTokens.s8),

          SizedBox(
            width: double.infinity,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.pushNamed(RouterKeys.search),
                borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s12,
                    vertical: AppSpacingTokens.s12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                    border: Border.all(color: colors.border),
                    boxShadow: AppElevationTokens.shadowCard,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: AppSpacingTokens.s20,
                        color: colors.isDark
                            ? colors.secondaryAccent
                            : colors.accent,
                      ),
                      const SizedBox(width: AppSpacingTokens.s8),
                      Expanded(
                        child: OpticalRowLabel(
                          child: AppText(
                            text: AppStrings.searchLoungesHint.tr(),
                            fontFamily: FontsManager.getFontFamily(context),
                            variant: AppTextVariant.label,
                            fontWeight: FontWeight.w600,
                            textAlign: TextAlign.start,
                            color: colors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Row 3: City Chips List
          if (cities.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            SizedBox(
              height: _cityHeight(context),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount:
                    cities.length +
                    1 +
                    (isManualCitySelection && onEnableAutoCity != null ? 1 : 0),
                separatorBuilder: (context, index) =>
                    const SizedBox(width: AppSpacingTokens.s8),
                itemBuilder: (context, index) {
                  final showAutoChip =
                      isManualCitySelection && onEnableAutoCity != null;
                  if (showAutoChip && index == 0) {
                    return InkWell(
                      key: const Key('home_auto_city_chip'),
                      onTap: onEnableAutoCity,
                      borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s12,
                          vertical: AppSpacingTokens.s4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(
                            AppRadiusTokens.pill,
                          ),
                          border: Border.all(color: colors.accent),
                        ),
                        alignment: Alignment.center,
                        child: AppText(
                          text: AppStrings.automaticCity.tr().toUpperCase(),
                          variant: AppTextVariant.overline,
                          fontWeight: FontWeight.w700,
                          color: colors.accentText,
                        ),
                      ),
                    );
                  }
                  final adjustedIndex = showAutoChip ? index - 1 : index;
                  if (adjustedIndex == 0) {
                    return _buildCityChip(context, null, AppStrings.all.tr());
                  }
                  final city = cities[adjustedIndex - 1];
                  return _buildCityChip(context, city['city'], city['city']);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPointsBadge(BuildContext context, AppColorTokens colors) {
    return GestureDetector(
      onTap: () => context.pushNamed(RouterKeys.pointsHistory),
      child: Container(
        height: AppComponentTokens.extent38,
        padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
          border: Border.all(color: colors.border),
          boxShadow: colors.isDark ? const [] : AppElevationTokens.shadowCard,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.stars_rounded,
              color: colors.warning,
              size: AppComponentTokens.extent16,
            ),
            const SizedBox(width: AppSpacingTokens.s4),
            OpticalRowLabel(
              child: AppText(
                text: pointsBalance.toString(),
                variant: AppTextVariant.caption,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentsShortcut(
    BuildContext context,
    AppColorTokens colors,
  ) {
    return Semantics(
      button: true,
      label: AppStrings.tournaments.tr(),
      child: SizedBox(
        width: AppSpacingTokens.s48,
        height: 48,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.pushNamed(RouterKeys.tournaments),
          child: Center(
            child: Container(
              width: AppComponentTokens.extent38,
              height: AppComponentTokens.extent38,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
                boxShadow: colors.isDark
                    ? const []
                    : AppElevationTokens.shadowCard,
              ),
              child: Center(
                child: PlaySpotSvgIcon(
                  PlaySpotIcons.trophy,
                  size: AppComponentTokens.extent19,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationBell(BuildContext context, AppColorTokens colors) {
    return Semantics(
      button: true,
      label: AppStrings.notifications.tr(),
      child: SizedBox(
        width: AppSpacingTokens.s48,
        height: 48,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.pushNamed(RouterKeys.notifications),
          child: Center(
            child: Container(
              width: AppComponentTokens.extent38,
              height: AppComponentTokens.extent38,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
                boxShadow: colors.isDark
                    ? const []
                    : AppElevationTokens.shadowCard,
              ),
              child: BlocBuilder<NotificationsCubit, NotificationsState>(
                buildWhen: (previous, current) =>
                    previous.unreadCount != current.unreadCount,
                builder: (context, state) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        TablerIcons.bell,
                        color: colors.ink,
                        size: AppComponentTokens.extent18,
                      ),
                      if (state.unreadCount > 0)
                        PositionedDirectional(
                          end: AppComponentTokens.extent8,
                          top: AppComponentTokens.extent8,
                          child: Container(
                            width: AppComponentTokens.extent7,
                            height: AppComponentTokens.extent7,
                            decoration: BoxDecoration(
                              color: colors.danger,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.surface,
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCityChip(BuildContext context, String? cityValue, String label) {
    final colors = AppColorTokens.of(context);
    final isSelected = selectedCity == cityValue;
    return GestureDetector(
      onTap: () => onCitySelected(cityValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacingTokens.s12,
          vertical: AppSpacingTokens.s4,
        ),
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : colors.surface,
          borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
          border: Border.all(color: isSelected ? colors.accent : colors.border),
        ),
        child: Center(
          child: AppText(
            text: label,
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w700,
            color: isSelected ? colors.onAccent : colors.ink2,
          ),
        ),
      ),
    );
  }
}
