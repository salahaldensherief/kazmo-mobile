import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/logo/logo_widget.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/app_status/domain/entities/app_status_entity.dart';
import 'package:url_launcher/url_launcher.dart';

class ForceUpdateScreen extends StatelessWidget {
  final AppStatusEntity? statusEntity;
  final String currentVersion;

  const ForceUpdateScreen({
    super.key,
    this.statusEntity,
    this.currentVersion = '1.0.0',
  });

  Future<void> _openStore() async {
    String? url;
    if (!kIsWeb && Platform.isAndroid) {
      url =
          statusEntity?.storeUrlAndroid ??
          'https://play.google.com/store/apps/details?id=com.kazmo.app';
    } else if (!kIsWeb && Platform.isIOS) {
      url =
          statusEntity?.storeUrlIos ??
          'https://apps.apple.com/app/playspot/id123456789';
    } else {
      url = statusEntity?.storeUrlAndroid;
    }
    if (url != null && url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final localizedMessage = statusEntity?.updateMessageFor(
      context.locale.languageCode,
    );
    final message = localizedMessage != null && localizedMessage.isNotEmpty
        ? localizedMessage
        : AppStrings.updateRequiredDesc.tr();
    final minVersion = statusEntity?.minSupportedVersion ?? '1.0.0';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacingTokens.s24),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const LogoWidget(size: KazmoLogoSize.large),
                        const SizedBox(height: AppSpacingTokens.s24),
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: tokens.accentSoft,
                            shape: BoxShape.circle,
                            border: Border.all(color: tokens.accent, width: 2),
                          ),
                          child: Icon(
                            Icons.system_update_rounded,
                            color: tokens.accent,
                            size: 38,
                          ),
                        ),
                        const SizedBox(height: AppSpacingTokens.s16),
                        AppText(
                          text: AppStrings.updateRequiredTitle.tr(),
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
                        const SizedBox(height: AppSpacingTokens.s24),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: PlaySpotSurfaceCard(
                            child: Column(
                              children: [
                                Directionality(
                                  textDirection: ui.TextDirection.ltr,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AppText(
                                        text: 'v$currentVersion',
                                        variant: AppTextVariant.caption,
                                        color: tokens.inkMuted,
                                        style: const TextStyle(
                                          decoration:
                                              TextDecoration.lineThrough,
                                        ),
                                      ),
                                      const SizedBox(
                                        width: AppSpacingTokens.s12,
                                      ),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        color: tokens.accent,
                                        size: 18,
                                      ),
                                      const SizedBox(
                                        width: AppSpacingTokens.s12,
                                      ),
                                      AppText(
                                        text: 'v$minVersion+',
                                        variant: AppTextVariant.label,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.accentText,
                                      ),
                                    ],
                                  ),
                                ),
                                if (localizedMessage != null &&
                                    localizedMessage.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacingTokens.s12),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_circle_outline_rounded,
                                        color: tokens.success,
                                        size: 16,
                                      ),
                                      const SizedBox(
                                        width: AppSpacingTokens.s8,
                                      ),
                                      Expanded(
                                        child: AppText(
                                          text: AppStrings.updateRequiredDesc
                                              .tr(),
                                          variant: AppTextVariant.caption,
                                          color: tokens.ink2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s24),
                AppButton(
                  variant: AppButtonVariant.primary,
                  block: true,
                  content: ButtonContent(
                    label: AppStrings.updateNow.tr(),
                    icon: const Icon(Icons.download_rounded),
                  ),
                  behavior: ButtonBehavior.tap(onTap: _openStore),
                ),
                const SizedBox(height: AppSpacingTokens.s16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
