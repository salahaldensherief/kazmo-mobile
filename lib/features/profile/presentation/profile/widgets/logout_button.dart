import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/layout/app_dialog.dart';

import '../profile_cubit.dart';
import '../profile_state.dart';

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) => previous.status != current.status,
      builder: (context, state) {
        final isLoggingOut = state.status == ProfileStatus.loggingOut;
        return AppButton(
          variant: AppButtonVariant.dangerOutline,
          block: true,
          loading: isLoggingOut,
          content: ButtonContent(
            label: AppStrings.logOut.tr(),
            icon: Icon(TablerIcons.logout, color: tokens.danger, size: 18),
          ),
          behavior: ButtonBehavior.tap(
            isEnabled: !isLoggingOut,
            onTap: () => _showLogoutConfirmation(context),
          ),
        );
      },
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    AppDialog.show(
      context,
      type: AppDialogType.confirm,
      title: AppStrings.logOut,
      description: AppStrings.logoutConfirmation,
      confirmText: AppStrings.logOut,
      cancelText: AppStrings.cancel,
      onConfirm: () => context.read<ProfileCubit>().logout(),
    );
  }
}
