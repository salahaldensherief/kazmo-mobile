import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/avatar/kazmo_avatar.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/art_core/widgets/layout/app_dialog.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import 'edit_profile_cubit.dart';
import 'edit_profile_state.dart';
import 'widgets/edit_profile_form.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  bool _isInitialized = false;
  bool _allowPop = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _isInitialized = true;
      final isArabic =
          Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
      context.read<EditProfileCubit>().init(isArabic: isArabic);
    }
  }

  void _popNow() {
    if (!mounted) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  void _handleBackAttempt() {
    final cubit = context.read<EditProfileCubit>();
    if (cubit.state.status == EditProfileStatus.loading) return;
    if (!cubit.hasUnsavedChanges) {
      _popNow();
      return;
    }
    AppDialog.show(
      context,
      type: AppDialogType.confirm,
      title: AppStrings.discardChangesTitle,
      description: AppStrings.discardChangesMessage,
      confirmText: AppStrings.discardAction,
      cancelText: AppStrings.cancel,
      onConfirm: _popNow,
    );
  }

  void _handleStateChange(BuildContext context, EditProfileState state) {
    if (state.status == EditProfileStatus.locationUpdated) {
      GameHudToast.show(
        context,
        AppStrings.locationUpdatedSuccessfully.tr(),
        type: ToastType.success,
      );
    } else if (state.status == EditProfileStatus.success) {
      GameHudToast.show(
        null,
        AppStrings.profileUpdatedSuccessfully.tr(),
        type: ToastType.success,
      );
      if (context.mounted) Navigator.pop(context, true);
    } else if (state.status == EditProfileStatus.accountDeleted) {
      GameHudToast.show(
        null,
        AppStrings.accountDeletedSuccessfully.tr(),
        type: ToastType.success,
      );
      if (context.mounted) context.goNamed(RouterKeys.signIn);
    } else if (state.status == EditProfileStatus.error) {
      GameHudToast.show(
        context,
        state.errorMessage ?? AppStrings.errorUpdatingProfile.tr(),
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackAttempt();
      },
      child: BlocListener<EditProfileCubit, EditProfileState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: _handleStateChange,
        child: Scaffold(
          backgroundColor: tokens.canvas,
          body: SafeArea(
            child: Column(
              children: [
                KazmoAppBar(
                  title: AppStrings.editProfile.tr(),
                  onBack: _handleBackAttempt,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacingTokens.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _AvatarSection(),
                        const SizedBox(height: AppSpacingTokens.s16),
                        PlaySpotSurfaceCard(
                          padding: const EdgeInsets.all(AppSpacingTokens.s16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              EditProfileForm(
                                cubit: context.read<EditProfileCubit>(),
                              ),
                              const SizedBox(height: AppSpacingTokens.s16),
                              const _SaveButton(),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacingTokens.s16),
                        const _DeleteAccountCard(),
                      ],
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
}

class _AvatarSection extends StatelessWidget {
  const _AvatarSection();

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<EditProfileCubit, EditProfileState>(
      buildWhen: (previous, current) =>
          previous.user?.avatarUrl != current.user?.avatarUrl ||
          previous.avatarFile != current.avatarFile ||
          previous.status != current.status,
      builder: (context, state) {
        final cubit = context.read<EditProfileCubit>();
        final name = state.user?.name ?? '';
        final parts = name
            .trim()
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .take(2)
            .toList();
        final initials = parts.isNotEmpty
            ? parts.map((e) => e[0]).join().toUpperCase()
            : 'K';
        final pickedPath = state.avatarFile?.path;
        final imageProvider = pickedPath != null && pickedPath.isNotEmpty
            ? FileImage(File(pickedPath))
            : null;

        return Column(
          children: [
            GestureDetector(
              onTap: cubit.pickAvatar,
              child: KazmoAvatar(
                size: AppComponentTokens.mobileAvatarXl,
                tone: KazmoAvatarTone.purple,
                initials: initials,
                imageUrl: imageProvider == null ? state.user?.avatarUrl : null,
                imageProvider: imageProvider,
                badge: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.surface, width: 2),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: 13,
                    color: tokens.onAccent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: AppStrings.changePhoto.tr(),
              variant: PlaySpotFilterPillVariant.accentSoft,
              onTap: cubit.pickAvatar,
            ),
          ],
        );
      },
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<EditProfileCubit, EditProfileState, bool>(
      selector: (state) => state.status == EditProfileStatus.loading,
      builder: (context, isLoading) => AppButton(
        variant: AppButtonVariant.primary,
        block: true,
        loading: isLoading,
        content: ButtonContent(label: AppStrings.saveChanges.tr()),
        behavior: ButtonBehavior.tap(
          isEnabled: !isLoading,
          onTap: context.read<EditProfileCubit>().updateProfile,
        ),
      ),
    );
  }
}

class _DeleteAccountCard extends StatelessWidget {
  const _DeleteAccountCard();

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        color: tokens.dangerSoft,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(color: tokens.danger.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            text: AppStrings.deleteAccount.tr(),
            variant: AppTextVariant.bodyStrong,
            fontWeight: FontWeight.w700,
            color: tokens.danger,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: AppStrings.deleteAccountConfirmation.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppButton(
            variant: AppButtonVariant.dangerOutline,
            block: true,
            content: ButtonContent(label: AppStrings.deleteAccount.tr()),
            behavior: ButtonBehavior.tap(
              onTap: () => _showDeleteConfirmation(context),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    AppDialog.show(
      context,
      type: AppDialogType.confirm,
      title: AppStrings.deleteAccount,
      description: AppStrings.deleteAccountConfirmation,
      confirmText: AppStrings.deleteAccount,
      cancelText: AppStrings.cancel,
      onConfirm: () => context.read<EditProfileCubit>().deleteAccount(),
    );
  }
}
