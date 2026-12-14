import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/images/x_file_image.dart';
import 'package:playspot/art_core/widgets/layout/kazmo_dashed_border.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

typedef KazmoUploadBox = PaymentReceiptPickerCard;

/// Shared gallery/camera receipt selector and upload surface.
class PaymentReceiptPickerCard extends StatelessWidget {
  final XFile? receiptFile;
  final ValueChanged<ImageSource> onPickSource;
  final VoidCallback onClear;
  final String? title;
  final String? subtitle;
  final String? errorText;
  final bool showSourceButtons;

  const PaymentReceiptPickerCard({
    super.key,
    required this.receiptFile,
    required this.onPickSource,
    required this.onClear,
    this.title,
    this.subtitle,
    this.errorText,
    this.showSourceButtons = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final selectedFile = receiptFile;
    final attached = selectedFile != null;
    final error = errorText != null;
    final borderColor = error
        ? colors.danger
        : (attached ? colors.success : colors.borderStrong);
    final background = error
        ? colors.dangerSoft
        : (attached ? colors.successSoft : colors.surfaceSubtle);

    return KazmoDashedBorder(
      key: const ValueKey('kazmo-upload-box-border'),
      color: borderColor,
      strokeWidth: 2,
      radius: AppRadiusTokens.control,
      backgroundColor: background,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacingTokens.s12),
        child: Column(
          children: [
            if (selectedFile != null)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: AppRadiusTokens.controlBorderRadius,
                    child: XFileImage(
                      file: selectedFile,
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  PositionedDirectional(
                    top: 4,
                    end: 4,
                    child: IconButton(
                      onPressed: onClear,
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 18,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              )
            else ...[
              Icon(
                TablerIcons.upload,
                size: 28,
                color: error ? colors.danger : colors.ink2,
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              AppText(
                text: title ?? AppStrings.uploadReceipt.tr(),
                variant: AppTextVariant.bodyStrong,
                color: colors.ink,
                textAlign: TextAlign.center,
              ),
              if (subtitle != null)
                AppText(
                  text: subtitle ?? '',
                  variant: AppTextVariant.caption,
                  color: colors.ink2,
                  textAlign: TextAlign.center,
                ),
              if (error)
                AppText(
                  text: errorText ?? '',
                  variant: AppTextVariant.caption,
                  color: colors.danger,
                  textAlign: TextAlign.center,
                ),
              if (showSourceButtons) ...[
                const SizedBox(height: AppSpacingTokens.s12),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        size: AppButtonSize.compact,
                        variant: AppButtonVariant.secondary,
                        content: ButtonContent(label: AppStrings.camera.tr()),
                        behavior: ButtonBehavior.tap(
                          onTap: () => onPickSource(ImageSource.camera),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s8),
                    Expanded(
                      child: AppButton(
                        size: AppButtonSize.compact,
                        variant: AppButtonVariant.secondary,
                        content: ButtonContent(
                          label: AppStrings.selectReceiptImage.tr(),
                        ),
                        behavior: ButtonBehavior.tap(
                          onTap: () => onPickSource(ImageSource.gallery),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
