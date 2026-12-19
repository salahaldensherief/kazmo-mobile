import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/core/utils/app_validators.dart';
import 'package:playspot/features/auth/presentation/forgot_password/forgot_password_bottom_sheet.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/theme/app_component_tokens.dart';
import '../../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../../art_core/widgets/controls/kazmo_toggle.dart';
import '../../../../../art_core/widgets/layout/app_icon_label.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../../../../art_core/widgets/text_field/app_text_field.dart';
import '../signin_cubit.dart';

class SignInForm extends StatefulWidget {
  const SignInForm({super.key});

  @override
  State<SignInForm> createState() => _SignInFormState();
}

/// Checkbox + "Remember me" caption row anchored on the caption cap line.
class RememberMeRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const RememberMeRow({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return AppIconLabel(
      leading: KazmoToggle(
        kind: KazmoToggleKind.checkbox,
        controlAlignment: MainAxisAlignment.end,
        value: value,
        onChanged: onChanged,
      ),
      leadingExtent: 18,
      leadingBoxExtent: AppComponentTokens.minHitTarget,
      gap: AppSpacingTokens.s8,
      label: AppStrings.rememberMe.tr(),
      variant: AppTextVariant.caption,
      color: tokens.ink2,
    );
  }
}

class _SignInFormState extends State<SignInForm> {
  bool _rememberMe = true;

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final cubit = context.read<SignInCubit>();
    final tokens = AppColorTokens.of(context);
    return Form(
      key: cubit.formKey,
      child: Column(
        children: [
          AppTextField(
            controller: cubit.emailController,
            textInputType: TextInputType.emailAddress,
            label: AppStrings.email.tr(),
            isRequired: true,
            prefixIcon: Icons.mail_outline_rounded,
            hint: AppStrings.pleaseEnterEmail.tr(),
            validator: AppValidators.validateEmail,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppTextField(
            controller: cubit.passwordController,
            label: AppStrings.password.tr(),
            hint: AppStrings.pleaseEnterPassword.tr(),
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            isRequired: true,
            textInputType: TextInputType.visiblePassword,
            validator: AppValidators.validatePassword,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          Row(
            children: [
              InkWell(
                borderRadius: AppRadiusTokens.badgeBorderRadius,
                onTap: () => setState(() => _rememberMe = !_rememberMe),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppComponentTokens.minHitTarget,
                  ),
                  child: RememberMeRow(
                    value: _rememberMe,
                    onChanged: (value) => setState(() => _rememberMe = value),
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                borderRadius: AppRadiusTokens.pillBorderRadius,
                onTap: () => showForgotPasswordBottomSheet(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppComponentTokens.minHitTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacingTokens.s4,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      widthFactor: 1,
                      child: AppText(
                        text: AppStrings.forgotPassword.tr(),
                        variant: AppTextVariant.caption,
                        color: tokens.accentText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
