import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/favorites/presentation/favorites_cubit.dart';
import 'package:playspot/features/favorites/presentation/favorites_state.dart';
import '../profile_cubit.dart';
import '../profile_state.dart';

class ProfileStatsRow extends StatelessWidget {
  const ProfileStatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) =>
          previous.pointsBalance != current.pointsBalance,
      builder: (context, state) {
        return Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => context.pushNamed(RouterKeys.loyaltyDashboard),
                child: _buildStatCard(
                  colors,
                  TablerIcons.stars,
                  state.pointsBalance.toString(),
                  AppStrings.points.tr(),
                  colors.warning,
                ),
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            Expanded(
              child: BlocBuilder<FavoritesCubit, FavoritesState>(
                buildWhen: (previous, current) =>
                    previous.favoriteIds.length != current.favoriteIds.length,
                builder: (context, favoritesState) {
                  return GestureDetector(
                    onTap: () => context.pushNamed(RouterKeys.favorites),
                    child: _buildStatCard(
                      colors,
                      TablerIcons.heart,
                      favoritesState.favoriteIds.length.toString(),
                      AppStrings.favorite.tr(),
                      colors.danger,
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
    PlaySpotColors colors,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return PlaySpotSurfaceCard(
      borderRadius: 18,
      padding: EdgeInsets.symmetric(
        vertical: AppSpacingTokens.s16,
        horizontal: AppSpacingTokens.s8,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24.sp),
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(
            text: value,
            fontSize: AppTypographyTokens.headingSize,
            fontWeight: FontWeight.w800,
            color: colors.ink,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: label,
            fontSize: AppTypographyTokens.overlineSize,
            color: colors.inkSecondary,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
