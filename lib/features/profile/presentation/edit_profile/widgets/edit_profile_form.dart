import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text_field/app_text_field.dart';
import 'package:playspot/core/utils/app_validators.dart';

import '../edit_profile_cubit.dart';
import '../edit_profile_state.dart';

class EditProfileForm extends StatelessWidget {
  final EditProfileCubit cubit;

  const EditProfileForm({super.key, required this.cubit});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Form(
      key: cubit.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: cubit.nameController,
            label: AppStrings.name.tr(),
            hint: AppStrings.name.tr(),
            isRequired: true,
            prefixIcon: Icons.person_outline_rounded,
            validator: AppValidators.validateName,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppTextField(
            controller: cubit.phoneController,
            label: AppStrings.phone.tr(),
            hint: AppStrings.phone.tr(),
            isRequired: true,
            prefixIcon: Icons.phone_outlined,
            textInputType: TextInputType.phone,
            validator: AppValidators.validatePhone,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppTextField(
            controller: cubit.emailController,
            label: AppStrings.email.tr(),
            hint: AppStrings.email.tr(),
            isRequired: true,
            prefixIcon: Icons.mail_outline_rounded,
            textInputType: TextInputType.emailAddress,
            validator: AppValidators.validateEmail,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppText(
            text: AppStrings.cityGpsLabel.tr(),
            variant: AppTextVariant.label,
            fontWeight: FontWeight.w700,
            color: tokens.ink2,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          BlocBuilder<EditProfileCubit, EditProfileState>(
            bloc: cubit,
            buildWhen: (prev, curr) =>
                prev.user != curr.user ||
                prev.isUpdatingLocation != curr.isUpdatingLocation,
            builder: (context, state) {
              final isArabic =
                  Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
              final isUpdatingLocation = state.isUpdatingLocation;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: cubit.locationController,
                      hint: AppStrings.tapUpdateLocation.tr(),
                      readOnly: true,
                      prefixIcon: Icons.location_on_outlined,
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  AppButton(
                    variant: AppButtonVariant.soft,
                    loading: isUpdatingLocation,
                    content: ButtonContent(
                      label: AppStrings.update.tr(),
                      icon: Icon(
                        Icons.my_location_rounded,
                        size: 16,
                        color: tokens.accent,
                      ),
                    ),
                    behavior: ButtonBehavior.tap(
                      isEnabled: !isUpdatingLocation,
                      onTap: () => cubit.updateLocation(isArabic: isArabic),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
