import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../../art_core/widgets/buttons/res/button_content.dart';
import '../signin_cubit.dart';
import '../signin_state.dart';

class SignInButton extends StatelessWidget {
  const SignInButton({super.key});

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    return BlocSelector<SignInCubit, LoginState, bool>(
      selector: (state) => state.status.isLoading,
      builder: (context, isLoading) {
        final cubit = context.read<SignInCubit>();
        return AppButton(
          variant: AppButtonVariant.primary,
          block: true,
          loading: isLoading,
          content: ButtonContent(
            label: AppStrings.signIn.tr(),
            trailingIcon: const Icon(Icons.arrow_forward_rounded),
          ),
          behavior: TapBehavior(
            isEnabled: !isLoading,
            isLoading: isLoading,
            onTap: () {
              if (cubit.formKey.currentState?.validate() ?? false) {
                cubit.signInWithEmail(
                  email: cubit.emailController.text.trim(),
                  password: cubit.passwordController.text.trim(),
                );
              }
            },
          ),
        );
      },
    );
  }
}
