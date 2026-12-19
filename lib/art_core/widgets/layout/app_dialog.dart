import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../buttons/app_button.dart';
import '../buttons/res/button_behavior.dart';
import '../buttons/res/button_content.dart';
import '../feedback/kazmo_alert.dart';
import '../text/app_text.dart';

typedef AppConfirmDialog = AppDialog;
typedef KazmoDialog = AppDialog;

enum AppDialogType { info, success, error, confirm }

class AppDialog extends StatelessWidget {
  final AppDialogType type;
  final String title;
  final String description;
  final List<String>? titleArgs;
  final List<String>? descriptionArgs;
  final String? confirmText;
  final String? cancelText;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final IconData? icon;
  final Widget? extra;
  final String? errorText;
  final bool busy;
  final bool localized;
  final Widget? illustration;

  const AppDialog({
    super.key,
    required this.type,
    required this.title,
    required this.description,
    this.titleArgs,
    this.descriptionArgs,
    this.confirmText,
    this.cancelText,
    this.onConfirm,
    this.onCancel,
    this.icon,
    this.extra,
    this.errorText,
    this.busy = false,
    this.localized = false,
    this.illustration,
  });

  static Future<void> show(
    BuildContext context, {
    required AppDialogType type,
    required String title,
    required String description,
    List<String>? titleArgs,
    List<String>? descriptionArgs,
    String? confirmText,
    String? cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    IconData? icon,
    Widget? extra,
    String? errorText,
    bool busy = false,
    bool barrierDismissible = true,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: AppColorTokens.of(context).scrim,
      builder: (context) => AppDialog(
        type: type,
        title: title,
        description: description,
        titleArgs: titleArgs,
        descriptionArgs: descriptionArgs,
        confirmText: confirmText,
        cancelText: cancelText,
        onConfirm: onConfirm,
        onCancel: onCancel,
        icon: icon,
        extra: extra,
        errorText: errorText,
        busy: busy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final (IconData displayIcon, Color color, Color softColor) = switch (type) {
      AppDialogType.info => (
        icon ?? Icons.info_outline,
        tokens.accentText,
        tokens.accentSoft,
      ),
      AppDialogType.success => (
        icon ?? Icons.check_circle_rounded,
        tokens.success,
        tokens.successSoft,
      ),
      AppDialogType.error => (
        icon ?? Icons.error_outline_rounded,
        tokens.danger,
        tokens.dangerSoft,
      ),
      AppDialogType.confirm => (
        icon ?? Icons.warning_amber_rounded,
        tokens.warning,
        tokens.warningSoft,
      ),
    };

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppComponentTokens.dialogWidth,
        ),
        child: Container(
          key: const ValueKey('kazmo-dialog'),
          padding: const EdgeInsets.all(AppSpacingTokens.s24),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: AppRadiusTokens.dialogBorderRadius,
            boxShadow: AppElevationTokens.shadowDialog(
              Theme.of(context).brightness,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                illustration ??
                    Container(
                      width: AppComponentTokens.dialogIcon,
                      height: AppComponentTokens.dialogIcon,
                      decoration: BoxDecoration(
                        color: softColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(displayIcon, color: color, size: 26),
                    ),
                const SizedBox(height: AppSpacingTokens.s12),
                AppText(
                  text: localized ? title : title.tr(args: titleArgs),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: localized
                      ? description
                      : description.tr(args: descriptionArgs),
                  variant: AppTextVariant.body,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
                if (extra != null) ...[
                  const SizedBox(height: AppSpacingTokens.s12),
                  extra ?? const SizedBox.shrink(),
                ],
                if (errorText != null) ...[
                  const SizedBox(height: AppSpacingTokens.s12),
                  KazmoAlert(
                    tone: KazmoAlertTone.danger,
                    icon: Icons.error_outline_rounded,
                    body: errorText ?? '',
                  ),
                ],
                const SizedBox(height: AppSpacingTokens.s12),
                _buildActions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final isConfirm = type == AppDialogType.confirm || cancelText != null;
    return Column(
      children: [
        if (isConfirm) ...[
          AppButton(
            block: true,
            variant: AppButtonVariant.secondary,
            content: ButtonContent(
              label: (cancelText ?? AppStrings.cancel).tr(),
            ),
            behavior: TapBehavior(
              isEnabled: !busy,
              onTap: () {
                Navigator.pop(context);
                onCancel?.call();
              },
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
        ],
        AppButton(
          block: true,
          variant: isConfirm
              ? AppButtonVariant.danger
              : AppButtonVariant.primary,
          loading: busy,
          content: ButtonContent(
            label: (confirmText ?? AppStrings.continueText).tr(),
          ),
          behavior: TapBehavior(
            isEnabled: !busy,
            onTap: () {
              Navigator.pop(context);
              onConfirm?.call();
            },
          ),
        ),
      ],
    );
  }
}
