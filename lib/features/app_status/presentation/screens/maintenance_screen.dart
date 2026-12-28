import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/utils/app_logger.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/logo/logo_widget.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/app_status/domain/entities/app_status_entity.dart';
import 'package:url_launcher/url_launcher.dart';

class MaintenanceScreen extends StatelessWidget {
  final AppStatusEntity? statusEntity;

  const MaintenanceScreen({super.key, this.statusEntity});

  Future<void> _contactSupport(BuildContext context) async {
    final supportNumber = statusEntity?.contactSupportNumber ?? '';
    if (supportNumber.trim().isEmpty) return;
    final cleanNumber = supportNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final message = AppStrings.maintenanceModeDesc.tr();
    final whatsappUri = Uri.parse(
      'https://wa.me/$cleanNumber?text=${Uri.encodeComponent(message)}',
    );
    try {
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
      } else {
        final telUri = Uri.parse('tel:$cleanNumber');
        if (await canLaunchUrl(telUri)) await launchUrl(telUri);
      }
    } on Object catch (error) {
      AppLogger.debug('MaintenanceScreen support launch failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final entity = statusEntity;
    final rawTitle = entity?.maintenanceTitle;
    final title = rawTitle != null && rawTitle.isNotEmpty
        ? rawTitle
        : AppStrings.maintenanceModeTitle.tr();
    final localizedMessage = entity?.maintenanceMessageFor(
      context.locale.languageCode,
    );
    final message = localizedMessage != null && localizedMessage.isNotEmpty
        ? localizedMessage
        : AppStrings.maintenanceModeDesc.tr();
    final expectedTime = entity?.expectedEndTime;
    final tokens = AppColorTokens.of(context);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(
                    AppSpacingTokens.s24,
                  ),
                  child: Column(
                    children: [
                      const Spacer(),
                      const LogoWidget(size: KazmoLogoSize.large),
                      const SizedBox(height: AppSpacingTokens.s32),
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: tokens.accentSoft,
                          shape: BoxShape.circle,
                          border: Border.all(color: tokens.accent),
                        ),
                        child: Center(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: tokens.accent,
                                width: 2.5,
                              ),
                            ),
                            child: Icon(
                              Icons.settings_rounded,
                              color: tokens.accent,
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacingTokens.s24),
                      AppText(
                        text: title,
                        variant: AppTextVariant.heading,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacingTokens.s8),
                      AppText(
                        text: message,
                        variant: AppTextVariant.body,
                        color: tokens.ink2,
                        textAlign: TextAlign.center,
                      ),
                      if (expectedTime != null) ...[
                        const SizedBox(height: AppSpacingTokens.s24),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 310),
                          child: PlaySpotSurfaceCard(
                            tone: PlaySpotCardTone.subtle,
                            child: Column(
                              children: [
                                PlaySpotStatusPill(
                                  label: AppStrings.maintenanceModeTitle.tr(),
                                  tone: PlaySpotStatusTone.warning,
                                ),
                                const SizedBox(height: AppSpacingTokens.s8),
                                AppText(
                                  text: AppStrings.expectedReturnTime.tr(
                                    args: [
                                      DateFormat(
                                        'yyyy-MM-dd hh:mm a',
                                        context.locale.languageCode,
                                      ).format(expectedTime.toLocal()),
                                    ],
                                  ),
                                  variant: AppTextVariant.caption,
                                  color: tokens.ink2,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(height: AppSpacingTokens.s24),
                      Builder(
                        builder: (context) {
                          final hasSupport =
                              (entity?.contactSupportNumber ?? '')
                                  .trim()
                                  .isNotEmpty;
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppButton(
                                variant: AppButtonVariant.primary,
                                block: true,
                                content: ButtonContent(
                                  label: AppStrings.contactSupport.tr(),
                                  icon: const Icon(Icons.support_agent_rounded),
                                ),
                                behavior: ButtonBehavior.tap(
                                  isEnabled: hasSupport,
                                  onTap: hasSupport
                                      ? () => _contactSupport(context)
                                      : null,
                                ),
                              ),
                              if (!hasSupport) ...[
                                const SizedBox(height: AppSpacingTokens.s8),
                                AppText(
                                  text: AppStrings.supportContactUnavailable
                                      .tr(),
                                  variant: AppTextVariant.caption,
                                  color: tokens.ink2,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacingTokens.s16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
