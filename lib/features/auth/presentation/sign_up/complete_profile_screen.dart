import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/avatar_picker/avatar_picker_widget.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/language_toggle_widget.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/logo/logo_widget.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text_field/app_text_field.dart';
import 'package:kazmo/core/utils/app_validators.dart';
import '../../data/models/user_model.dart';
import 'signup_cubit.dart';
import 'signup_state.dart';

class CompleteProfileScreen extends StatefulWidget {
  final String userId;
  final UserModel? initialUser;

  const CompleteProfileScreen({
    super.key,
    required this.userId,
    this.initialUser,
  });

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SignupCubit>().initWithUser(
      widget.initialUser,
      userId: widget.userId,
    );
  }

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final tokens = AppColorTokens.of(context);
    return BlocConsumer<SignupCubit, SignupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == SignupStatus.success) {
          context.goNamed(RouterKeys.home);
        }
        if (state.status == SignupStatus.failure) {
          GameHudToast.show(
            context,
            state.errorMessage ?? AppStrings.somethingWentWrong.tr(),
            type: ToastType.error,
          );
        }
      },
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.params.avatarUrl != current.params.avatarUrl,
      builder: (context, state) {
        final cubit = context.read<SignupCubit>();
        final isLoading = state.status == SignupStatus.loading;
        return Scaffold(
          backgroundColor: tokens.canvas,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacingTokens.s20,
                vertical: AppSpacingTokens.s16,
              ),
              child: Form(
                key: cubit.formKey,
                child: Column(
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: LanguageToggleWidget(isCompact: true),
                    ),
                    const SizedBox(height: AppSpacingTokens.s24),
                    const LogoWidget(
                      showWordmark: false,
                      size: KazmoLogoSize.regular,
                    ),
                    const SizedBox(height: AppSpacingTokens.s16),
                    AppText(
                      text: AppStrings.completeProfile.tr(),
                      variant: AppTextVariant.heading,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacingTokens.s8),
                    AppText(
                      text: AppStrings.completeProfileSubtitle.tr(),
                      variant: AppTextVariant.body,
                      color: tokens.ink2,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacingTokens.s24),
                    AvatarPickerWidget(
                      avatarFile: cubit.avatarFile,
                      imageUrl: state.params.avatarUrl,
                      onTap: cubit.pickAvatar,
                      radius: 31,
                    ),
                    const SizedBox(height: AppSpacingTokens.s20),
                    PlaySpotSurfaceCard(
                      child: Column(
                        children: [
                          AppTextField(
                            controller: cubit.phoneController,
                            label: AppStrings.phone.tr(),
                            isRequired: true,
                            prefixIcon: Icons.phone_outlined,
                            textInputType: TextInputType.phone,
                            hint: AppStrings.pleaseEnterPhoneNum.tr(),
                            validator: AppValidators.validatePhone,
                          ),
                          const SizedBox(height: AppSpacingTokens.s20),
                          AppButton(
                            variant: AppButtonVariant.primary,
                            block: true,
                            loading: isLoading,
                            content: ButtonContent(
                              label: AppStrings.continueText.tr(),
                              trailingIcon: const Icon(
                                Icons.arrow_forward_rounded,
                              ),
                            ),
                            behavior: ButtonBehavior.tap(
                              isEnabled: !isLoading,
                              onTap: () {
                                if (cubit.formKey.currentState?.validate() ??
                                    false) {
                                  cubit.completeProfile(userId: widget.userId);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacingTokens.s16),
                    AppText(
                      text: AppStrings.completeProfileSubtitle.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.inkMuted,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacingTokens.s24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
