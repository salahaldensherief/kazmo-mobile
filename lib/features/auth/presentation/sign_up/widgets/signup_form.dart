import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/core/utils/app_validators.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../../art_core/widgets/text_field/app_text_field.dart';
import '../signup_cubit.dart';

class SignUpForm extends StatelessWidget {
  final SignupCubit? cubit;
  const SignUpForm({super.key, this.cubit});

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final activeCubit = cubit ?? context.read<SignupCubit>();
    return Form(
      key: activeCubit.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            text: AppStrings.signupContactGroup.tr(),
            variant: AppTextVariant.bodyStrong,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppTextField(
            controller: activeCubit.nameController,
            label: AppStrings.name.tr(),
            isRequired: true,
            prefixIcon: Icons.person_outline_rounded,
            textInputType: TextInputType.name,
            hint: AppStrings.pleaseEnterUsername.tr(),
            validator: AppValidators.validateName,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppTextField(
            controller: activeCubit.phoneController,
            label: AppStrings.phone.tr(),
            isRequired: true,
            prefixIcon: Icons.phone_outlined,
            textInputType: TextInputType.phone,
            hint: AppStrings.pleaseEnterPhoneNum.tr(),
            validator: AppValidators.validatePhone,
          ),
          const SizedBox(height: AppSpacingTokens.s24),
          AppText(
            text: AppStrings.signupAccessGroup.tr(),
            variant: AppTextVariant.bodyStrong,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppTextField(
            controller: activeCubit.emailController,
            textInputType: TextInputType.emailAddress,
            label: AppStrings.email.tr(),
            isRequired: true,
            prefixIcon: Icons.mail_outline_rounded,
            hint: AppStrings.pleaseEnterEmail.tr(),
            validator: AppValidators.validateEmail,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppTextField(
            controller: activeCubit.passwordController,
            label: AppStrings.password.tr(),
            hint: AppStrings.pleaseEnterPassword.tr(),
            prefixIcon: Icons.lock_outline_rounded,
            isPassword: true,
            isRequired: true,
            textInputType: TextInputType.visiblePassword,
            validator: AppValidators.validatePassword,
          ),
          const SizedBox(height: AppSpacingTokens.s24),
          AppTextField(
            controller: activeCubit.referralCodeController,
            label: AppStrings.referralCodeOptional.tr(),
            hint: AppStrings.referralCodeHint.tr(),
            prefixIcon: Icons.card_giftcard_outlined,
            textInputType: TextInputType.text,
          ),
        ],
      ),
    );
  }
}
