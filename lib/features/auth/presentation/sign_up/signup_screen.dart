import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/avatar_picker/avatar_picker_widget.dart';
import 'package:kazmo/art_core/widgets/buttons/language_toggle_widget.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/logo/logo_widget.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import '../widgets/auth_social_row.dart';
import 'signup_cubit.dart';
import 'signup_state.dart';
import 'widgets/signup_button.dart';
import 'widgets/signup_form.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final tokens = AppColorTokens.of(context);
    final cubit = context.read<SignupCubit>();
    return BlocListener<SignupCubit, SignupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _handleStateChange,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacingTokens.s16,
              vertical: AppSpacingTokens.s16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: LanguageToggleWidget(isCompact: true),
                ),
                const SizedBox(height: AppSpacingTokens.s24),
                const Center(
                  child: LogoWidget(
                    showWordmark: false,
                    size: KazmoLogoSize.regular,
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                AppText(
                  text: AppStrings.createAnAcc.tr(),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: AppStrings.signUpSubtitle.tr(),
                  variant: AppTextVariant.body,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s24),
                PlaySpotSurfaceCard(
                  child: Column(
                    children: [
                      AuthSocialRow(
                        googleOnTap: cubit.signUpWithGoogle,
                        facebookOnTap: cubit.signUpWithFacebook,
                      ),
                      const SizedBox(height: AppSpacingTokens.s20),
                      Row(
                        children: [
                          Expanded(child: Divider(color: tokens.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacingTokens.s12,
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
                      const SizedBox(height: AppSpacingTokens.s20),
                      BlocSelector<SignupCubit, SignupState, String?>(
                        selector: (state) => state.params.avatarUrl,
                        builder: (context, _) {
                          final activeCubit = context.read<SignupCubit>();
                          return AvatarPickerWidget(
                            avatarFile: activeCubit.avatarFile,
                            onTap: activeCubit.pickAvatar,
                            radius: 44,
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacingTokens.s16),
                      SignUpForm(cubit: cubit),
                      const SizedBox(height: AppSpacingTokens.s20),
                      const SignupButton(),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                Center(
                  child: InkWell(
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.goNamed(RouterKeys.signIn),
                    borderRadius: AppRadiusTokens.pillBorderRadius,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppComponentTokens.minHitTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpacingTokens.s16,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: AppText(
                            text: AppStrings.alreadyHaveAccount.tr(),
                            variant: AppTextVariant.label,
                            fontWeight: FontWeight.w600,
                            color: tokens.accentText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleStateChange(BuildContext context, SignupState state) {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    if (state.status == SignupStatus.requiresOtp) {
      GameHudToast.show(
        context,
        AppStrings.accountCreatedVerifyEmail.tr(),
        type: ToastType.info,
      );
      context.pushNamed(RouterKeys.verifySignupOTP);
      return;
    }
    if (state.status == SignupStatus.successSocial ||
        (state.status == SignupStatus.success && state.params.isNewUser)) {
      context.goNamed(RouterKeys.completeProfile, extra: state.params);
      return;
    }
    if (state.status == SignupStatus.success) {
      context.goNamed(RouterKeys.home);
      return;
    }
    if (state.status == SignupStatus.failure) {
      GameHudToast.show(
        context,
        state.errorMessage ?? AppStrings.somethingWentWrong.tr(),
        type: ToastType.error,
      );
    }
  }
}
