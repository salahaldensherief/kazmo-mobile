import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../../art_core/widgets/buttons/res/button_content.dart';
import '../signup_cubit.dart';
import '../signup_state.dart';

class SignupButton extends StatelessWidget {
  const SignupButton({super.key});

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    return BlocSelector<SignupCubit, SignupState, bool>(
      selector: (state) => state.status == SignupStatus.loading,
      builder: (context, isLoading) {
        final cubit = context.read<SignupCubit>();
        return AppButton(
          variant: AppButtonVariant.primary,
          block: true,
          loading: isLoading,
          content: ButtonContent(
            label: AppStrings.createAcc.tr(),
            trailingIcon: const Icon(Icons.arrow_forward_rounded),
          ),
          behavior: TapBehavior(
            isEnabled: !isLoading,
            isLoading: isLoading,
            onTap: () {
              if (cubit.formKey.currentState?.validate() ?? false) {
                cubit.signUpWithEmail();
              }
            },
          ),
        );
      },
    );
  }
}
