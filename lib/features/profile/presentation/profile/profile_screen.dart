import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';

import 'profile_cubit.dart';
import 'profile_state.dart';
import 'widgets/logout_button.dart';
import 'widgets/loyalty_level_card.dart';
import 'widgets/profile_header.dart';
import 'widgets/profile_logout_listener.dart';
import 'widgets/profile_menu_section.dart';
import 'widgets/referral_card.dart';

class ProfileScreen extends StatelessWidget {
  static const double _navClearance = 100;

  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ProfileLogoutListener(
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<ProfileCubit, ProfileState>(
            buildWhen: (previous, current) =>
                previous.status != current.status ||
                previous.user != current.user ||
                previous.errorMessage != current.errorMessage,
            builder: (context, state) {
              if (state.status == ProfileStatus.loading && state.user == null) {
                return const SingleChildScrollView(
                  padding: EdgeInsets.all(AppSpacingTokens.s16),
                  child: KazmoSkeleton(variant: KazmoSkeletonVariant.profile),
                );
              }
              if (state.status == ProfileStatus.error && state.user == null) {
                return Column(
                  children: [
                    KazmoAppBar(title: AppStrings.profile.tr(), back: false),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s16),
                        child: AppStateView.error(
                          title:
                              state.errorMessage ??
                              AppStrings.somethingWentWrong.tr(),
                          onRetry: () =>
                              context.read<ProfileCubit>().getUserData(),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s16,
                  _navClearance + bottomInset,
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileHeader(),
                    SizedBox(height: AppSpacingTokens.s16),
                    LoyaltyLevelCard(),
                    SizedBox(height: AppSpacingTokens.s16),
                    ReferralCard(),
                    SizedBox(height: AppSpacingTokens.s20),
                    ProfileMenuSection(),
                    SizedBox(height: AppSpacingTokens.s20),
                    LogoutButton(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
