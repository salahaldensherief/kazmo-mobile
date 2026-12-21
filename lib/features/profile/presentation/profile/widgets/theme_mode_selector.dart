import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/theme_mode_controller.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// Explicit, persisted appearance control. The selected theme is applied by the
/// app root; this widget never holds a second copy of the setting.
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key});

  static const _modes = [ThemeMode.light, ThemeMode.dark, ThemeMode.system];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeModeController.instance,
      builder: (context, _) {
        final tokens = AppColorTokens.of(context);
        final mode = ThemeModeController.instance.mode;
        final selectedIndex = _modes.indexOf(mode);
        final activeLabel = switch (mode) {
          ThemeMode.light => AppStrings.themeLight.tr(),
          ThemeMode.dark => AppStrings.themeDark.tr(),
          ThemeMode.system => AppStrings.themeSystem.tr(),
        };

        return PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.flush,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacingTokens.s16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text: AppStrings.appearance.tr(),
                            variant: AppTextVariant.subheading,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacingTokens.s4),
                          AppText(
                            text: AppStrings.settingsAppearanceSubtitle.tr(),
                            variant: AppTextVariant.caption,
                            color: tokens.inkMuted,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s8),
                    PlaySpotStatusPill(
                      label: activeLabel,
                      tone: PlaySpotStatusTone.accent,
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: tokens.border),
              Padding(
                padding: const EdgeInsets.all(AppSpacingTokens.s12),
                child: KazmoSegmentedControl(
                  labels: [
                    AppStrings.themeLight.tr(),
                    AppStrings.themeDark.tr(),
                    AppStrings.themeSystem.tr(),
                  ],
                  selectedIndex: selectedIndex >= 0 ? selectedIndex : 2,
                  onChanged: (index) {
                    final nextMode = _modes[index];
                    if (nextMode == mode) return;
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.goNamed(RouterKeys.splash, extra: 'relaunch');
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        ThemeModeController.instance.setMode(nextMode);
                      });
                    } else {
                      ThemeModeController.instance.setMode(nextMode);
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
