import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/utils/app_logger.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/core/services/contact_launcher_service.dart';
import 'package:playspot/features/auth/domain/repositories/auth_repository.dart';
import 'package:playspot/features/profile/data/datasources/remote/support_remote_data_source.dart';

class BannedAccountScreen extends StatefulWidget {
  final String? reason;

  const BannedAccountScreen({super.key, this.reason});

  @override
  State<BannedAccountScreen> createState() => _BannedAccountScreenState();
}

class _BannedAccountScreenState extends State<BannedAccountScreen> {
  bool _isLoadingSupport = false;

  Future<void> _contactSupport() async {
    setState(() => _isLoadingSupport = true);
    String targetPhone = '';
    try {
      final settings = await sl<SupportRemoteDataSource>().getSupportSettings();
      targetPhone =
          settings['whatsapp_phone']?.toString().trim() ??
          settings['support_phone']?.toString().trim() ??
          '';
    } on Object catch (error) {
      AppLogger.debug(
        'BannedAccountScreen support settings lookup failed: $error',
      );
    }
    if (mounted) setState(() => _isLoadingSupport = false);
    if (targetPhone.isNotEmpty) {
      await ContactLauncherService.launchWhatsApp(
        phone: targetPhone,
        message: AppStrings.bannedSupportWhatsAppMessage.tr(),
      );
    } else if (mounted) {
      GameHudToast.show(
        context,
        AppStrings.somethingWentWrong.tr(),
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final tokens = AppColorTokens.of(context);
    final reasonText = widget.reason?.trim() ?? '';
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s16,
              vertical: AppSpacingTokens.s24,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: tokens.dangerSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.danger, width: 3),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.close_rounded,
                      color: tokens.danger,
                      size: 64,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s16),
                AppText(
                  text: AppStrings.accountBannedTitle.tr(),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: AppText(
                    text: AppStrings.accountBannedMsg.tr(),
                    variant: AppTextVariant.body,
                    color: tokens.ink2,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (reasonText.isNotEmpty) ...[
                  const SizedBox(height: AppSpacingTokens.s24),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: PlaySpotSurfaceCard(
                      borderColor: tokens.danger.withValues(alpha: 0.4),
                      backgroundColor: tokens.dangerSoft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: AppStrings.bannedReasonLabel.tr(),
                            variant: AppTextVariant.overline,
                            fontWeight: FontWeight.w700,
                            color: tokens.danger,
                          ),
                          const SizedBox(height: AppSpacingTokens.s8),
                          AppText(
                            text: reasonText,
                            variant: AppTextVariant.caption,
                            color: tokens.ink,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacingTokens.s32),
                AppButton(
                  variant: AppButtonVariant.primary,
                  block: true,
                  loading: _isLoadingSupport,
                  content: ButtonContent(
                    label: AppStrings.supportContactUs.tr(),
                    icon: const Icon(Icons.support_agent_rounded),
                  ),
                  behavior: ButtonBehavior.tap(
                    isEnabled: !_isLoadingSupport,
                    onTap: _contactSupport,
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppButton(
                  block: true,
                  variant: AppButtonVariant.secondary,
                  content: ButtonContent(label: AppStrings.logOut.tr()),
                  behavior: ButtonBehavior.tap(
                    onTap: () async {
                      await sl<AuthRepository>().signOut();
                      if (context.mounted) {
                        context.goNamed(RouterKeys.signIn);
                      }
                    },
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
