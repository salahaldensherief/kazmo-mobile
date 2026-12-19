import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/services/contact_launcher_service.dart';

/// Warning banner shown when online booking is unavailable or the lounge has a
/// technical issue, preserving direct phone contact and retry actions.
class LoungeTechnicalIssueBanner extends StatelessWidget {
  final String? contactPhone;
  final VoidCallback? onRetry;
  final bool statusUnavailable;

  const LoungeTechnicalIssueBanner({
    super.key,
    this.contactPhone,
    this.onRetry,
    this.statusUnavailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final phone = contactPhone?.trim() ?? '';
    final hasPhone = phone.isNotEmpty;
    final retry = onRetry;

    final message = statusUnavailable
        ? AppStrings.operatingStatusUnavailable.tr()
        : hasPhone
        ? AppStrings.loungeTechnicalIssueCallToBook.tr(
            namedArgs: {'phone': phone},
          )
        : AppStrings.loungeTechnicalIssue.tr();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: tokens.warningSoft,
        borderRadius: AppRadiusTokens.controlBorderRadius,
        border: Border.all(color: tokens.warning.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FirstLineIcon(
                extent: 18,
                variant: AppTextVariant.caption,
                child: Icon(
                  Icons.wifi_off_rounded,
                  color: tokens.warning,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: AppText(
                  text: message,
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w600,
                  color: tokens.warning,
                ),
              ),
            ],
          ),
          if (statusUnavailable && hasPhone) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: phone,
              variant: AppTextVariant.bodyStrong,
              color: tokens.ink,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
            ),
          ],
          if (hasPhone) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            AppButton(
              variant: AppButtonVariant.primary,
              size: AppButtonSize.compact,
              content: ButtonContent(
                label: AppStrings.callLounge.tr(),
                icon: Icon(
                  Icons.phone_outlined,
                  size: 16,
                  color: tokens.onAccent,
                ),
              ),
              behavior: ButtonBehavior.tap(
                onTap: () => ContactLauncherService.launchPhoneCall(phone),
              ),
            ),
          ],
          if (retry != null) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            AppButton(
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.compact,
              content: ButtonContent(label: AppStrings.retry.tr()),
              behavior: ButtonBehavior.tap(onTap: retry),
            ),
          ],
        ],
      ),
    );
  }
}
