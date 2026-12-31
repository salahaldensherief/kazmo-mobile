import 'dart:async';
import 'dart:ui' as ui;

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
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/language_toggle_widget.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/otp/app_otp_field.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import '../sign_up/signup_cubit.dart';
import '../sign_up/signup_state.dart';

class OTPVerificationScreen extends StatefulWidget {
  const OTPVerificationScreen({super.key});

  @override
  State<OTPVerificationScreen> createState() => _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends State<OTPVerificationScreen> {
  late final TextEditingController _otpController;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _otpController = TextEditingController();
  }

  void _startCooldown() {
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds > 0) {
        setState(() => _cooldownSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final tokens = AppColorTokens.of(context);
    final cubit = context.read<SignupCubit>();
    final busy = context.select((SignupCubit c) => c.state.status.isLoading);
    final email = cubit.emailController.text.trim();
    return BlocListener<SignupCubit, SignupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == SignupStatus.success) {
          GameHudToast.show(
            context,
            AppStrings.verifyOTP.tr(),
            type: ToastType.success,
          );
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
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacingTokens.s24),
            child: Column(
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: LanguageToggleWidget(isCompact: true),
                ),
                const SizedBox(height: AppSpacingTokens.s24),
                AppText(
                  text: AppStrings.verifyOTP.tr(),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: AppStrings.otpVerificationSubtitle.tr(),
                  variant: AppTextVariant.body,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: AppSpacingTokens.s8),
                  Directionality(
                    textDirection: ui.TextDirection.ltr,
                    child: AppText(
                      text: email,
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacingTokens.s32),
                AppOtpField(
                  controller: _otpController,
                  length: 6,
                  onCompleted: cubit.verifySignupOTP,
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                InkWell(
                  onTap: busy || _cooldownSeconds > 0
                      ? null
                      : () async {
                          final sent = await cubit.resendSignupOTP();
                          if (!context.mounted) return;
                          if (sent) {
                            _startCooldown();
                            GameHudToast.show(
                              context,
                              AppStrings.otpSentTo.tr(),
                              type: ToastType.info,
                            );
                          }
                        },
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
                          text: _cooldownSeconds > 0
                              ? '${AppStrings.resendOTP.tr()} (${_cooldownSeconds}s)'
                              : AppStrings.resendOTP.tr(),
                          variant: AppTextVariant.label,
                          fontWeight: FontWeight.w600,
                          color: busy || _cooldownSeconds > 0
                              ? tokens.ink2
                              : tokens.accent,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s24),
                BlocSelector<SignupCubit, SignupState, bool>(
                  selector: (state) => state.status.isLoading,
                  builder: (context, loading) {
                    return AppButton(
                      variant: AppButtonVariant.primary,
                      block: true,
                      loading: loading,
                      content: ButtonContent(
                        label: AppStrings.verifyOTP.tr(),
                        trailingIcon: const Icon(Icons.arrow_forward_rounded),
                      ),
                      behavior: ButtonBehavior.tap(
                        onTap: () {
                          final otp = _otpController.text.trim();
                          if (otp.length < 6) {
                            GameHudToast.show(
                              context,
                              AppStrings.otpIncomplete.tr(),
                              type: ToastType.error,
                            );
                            return;
                          }
                          cubit.verifySignupOTP(otp);
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                InkWell(
                  onTap: () => context.canPop()
                      ? context.pop()
                      : context.goNamed(RouterKeys.signUp),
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
                          text: AppStrings.backButtonLabel.tr(),
                          variant: AppTextVariant.label,
                          color: tokens.accentText,
                        ),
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
}
