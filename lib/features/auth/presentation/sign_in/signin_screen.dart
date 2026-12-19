import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/language_toggle_widget.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../widgets/auth_social_row.dart';
import 'signin_cubit.dart';
import 'signin_state.dart';
import 'widgets/signin_button.dart';
import 'widgets/signin_form.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final tokens = AppColorTokens.of(context);
    final cubit = context.read<SignInCubit>();
    return BlocListener<SignInCubit, LoginState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _handleStateChange,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacingTokens.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LanguageToggleWidget(isCompact: true),
                    const Spacer(),
                    AppText(
                      text: AppStrings.signInNewHere.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.inkMuted,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                const Center(
                  child: LogoWidget(
                    showWordmark: false,
                    size: KazmoLogoSize.regular,
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                AppText(
                  text: AppStrings.signIn.tr(),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: AppStrings.signInSubtitle.tr(),
                  variant: AppTextVariant.body,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s24),
                PlaySpotSurfaceCard(
                  child: Column(
                    children: [
                      AuthSocialRow(
                        googleOnTap: cubit.signInWithGoogle,
                        facebookOnTap: cubit.signInWithFacebook,
                      ),
                      const SizedBox(height: AppSpacingTokens.s16),
                      Row(
                        children: [
                          Expanded(child: Divider(color: tokens.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacingTokens.s8,
                            ),
                            child: AppText(
                              text: AppStrings.or.tr(),
                              variant: AppTextVariant.overline,
                              color: tokens.inkMuted,
                            ),
                          ),
                          Expanded(child: Divider(color: tokens.border)),
                        ],
                      ),
                      const SizedBox(height: AppSpacingTokens.s12),
                      const SignInForm(),
                      const SizedBox(height: AppSpacingTokens.s16),
                      const SignInButton(),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                Center(
                  child: InkWell(
                    onTap: () => context.goNamed(RouterKeys.signUp),
                    borderRadius: AppRadiusTokens.pillBorderRadius,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacingTokens.s8,
                        vertical: AppSpacingTokens.s8,
                      ),
                      child: AppBaselineRow(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppText(
                            text: AppStrings.dontHaveAccount.tr(),
                            variant: AppTextVariant.caption,
                            color: tokens.ink2,
                          ),
                          const SizedBox(width: AppSpacingTokens.s4),
                          AppText(
                            text: AppStrings.signInCreateOne.tr(),
                            variant: AppTextVariant.caption,
                            fontWeight: FontWeight.w700,
                            color: tokens.accentText,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleStateChange(BuildContext context, LoginState state) {
    if (state.status.isSuccessSocial) {
      context.goNamed(RouterKeys.completeProfile, extra: state.params);
      return;
    }
    if (state.status.isSuccess) {
      context.goNamed(RouterKeys.home);
      return;
    }
    if (state.status.isFailure) {
      GameHudToast.show(
        context,
        state.errorMessage ?? AppStrings.somethingWentWrong.tr(),
        type: ToastType.error,
      );
    }
  }
}
