import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/otp/app_otp_field.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text_field/app_text_field.dart';
import 'package:kazmo/core/di.dart';
import 'package:kazmo/core/utils/app_validators.dart';

import 'forgot_password_cubit.dart';
import 'forgot_password_state.dart';

void showForgotPasswordBottomSheet(BuildContext context) {
  AppBottomSheet.show(
    context: context,
    child: BlocProvider(
      create: (context) => sl<ForgotPasswordCubit>(),
      child: const ForgotPasswordBottomSheetContent(),
    ),
  );
}

class ForgotPasswordBottomSheetContent extends StatelessWidget {
  const ForgotPasswordBottomSheetContent({super.key});

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final cubit = context.read<ForgotPasswordCubit>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
      child: BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          if (state.status.isSuccess) {
            GameHudToast.show(
              context,
              AppStrings.passwordResetSuccess.tr(),
              type: ToastType.success,
            );
            Navigator.pop(context);
          } else if (state.status.isFailure) {
            GameHudToast.show(
              context,
              state.errorMessage ?? AppStrings.somethingWentWrong.tr(),
              type: ToastType.error,
            );
          }
        },
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.step != current.step ||
            previous.errorMessage != current.errorMessage,
        builder: (context, state) {
          final tokens = AppColorTokens.of(context);
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: _getTitle(state.step),
                  variant: AppTextVariant.heading,
                  color: tokens.ink,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: _getSubTitle(state.step),
                  variant: AppTextVariant.body,
                  color: tokens.ink2,
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                _buildBody(context, cubit, state),
              ],
            ),
          );
        },
      ),
    );
  }

  String _getTitle(ForgotPasswordStep step) {
    switch (step) {
      case ForgotPasswordStep.otp:
        return AppStrings.verifyOTP.tr();
      case ForgotPasswordStep.reset:
        return AppStrings.resetPassword.tr();
      case ForgotPasswordStep.email:
        return AppStrings.forgotPassword.tr();
    }
  }

  String _getSubTitle(ForgotPasswordStep step) {
    switch (step) {
      case ForgotPasswordStep.otp:
        return AppStrings.otpVerificationSubtitle.tr();
      case ForgotPasswordStep.reset:
        return AppStrings.resetPasswordSubtitle.tr();
      case ForgotPasswordStep.email:
        return AppStrings.forgotPasswordSubtitle.tr();
    }
  }

  Widget _buildBody(
    BuildContext context,
    ForgotPasswordCubit cubit,
    ForgotPasswordState state,
  ) {
    final isLoading = state.status.isLoading;

    if (state.step == ForgotPasswordStep.otp) {
      return Column(
        children: [
          AppOtpField(
            controller: cubit.otpController,
            length: 6,
            onCompleted: (otp) {
              cubit.verifyOTP();
            },
          ),
          const SizedBox(height: AppSpacingTokens.s24),
          AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            loading: isLoading,
            content: ButtonContent(label: AppStrings.verifyOTP.tr()),
            behavior: TapBehavior(
              isEnabled: !isLoading,
              isLoading: isLoading,
              onTap: () {
                if (cubit.otpController.text.trim().length == 6) {
                  cubit.verifyOTP();
                } else {
                  GameHudToast.show(
                    context,
                    AppStrings.otpVerificationSubtitle.tr(),
                    type: ToastType.error,
                  );
                }
              },
            ),
          ),
        ],
      );
    }

    if (state.step == ForgotPasswordStep.reset) {
      return Form(
        key: cubit.resetFormKey,
        child: Column(
          children: [
            AppTextField(
              controller: cubit.passwordController,
              hint: AppStrings.newPassword.tr(),
              prefixIcon: Icons.lock_outline_rounded,
              isPassword: true,
              validator: AppValidators.validatePassword,
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            AppTextField(
              controller: cubit.confirmPasswordController,
              hint: AppStrings.confirmPassword.tr(),
              prefixIcon: Icons.lock_outline_rounded,
              isPassword: true,
              validator: (val) => AppValidators.validateConfirmPassword(
                val,
                cubit.passwordController.text,
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s24),
            AppButton(
              variant: AppButtonVariant.primary,
              block: true,
              loading: isLoading,
              content: ButtonContent(label: AppStrings.resetPassword.tr()),
              behavior: TapBehavior(
                isEnabled: !isLoading,
                isLoading: isLoading,
                onTap: () {
                  if (cubit.resetFormKey.currentState?.validate() ?? false) {
                    cubit.resetPassword();
                  }
                },
              ),
            ),
          ],
        ),
      );
    }

    return Form(
      key: cubit.forgotFormKey,
      child: Column(
        children: [
          AppTextField(
            controller: cubit.emailController,
            hint: AppStrings.email.tr(),
            prefixIcon: Icons.mail_outline_rounded,
            textInputType: TextInputType.emailAddress,
            validator: AppValidators.validateEmail,
          ),
          const SizedBox(height: AppSpacingTokens.s24),
          AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            loading: isLoading,
            content: ButtonContent(label: AppStrings.sendResetLink.tr()),
            behavior: TapBehavior(
              isEnabled: !isLoading,
              isLoading: isLoading,
              onTap: () {
                if (cubit.forgotFormKey.currentState?.validate() ?? false) {
                  cubit.sendResetEmail();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
