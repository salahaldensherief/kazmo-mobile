import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_toggle.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../profile/widgets/theme_mode_selector.dart';
import 'notification_settings_cubit.dart';
import 'notification_settings_state.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final langCode = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            KazmoAppBar(title: AppStrings.settings.tr()),
            Expanded(
              child:
                  BlocBuilder<
                    NotificationSettingsCubit,
                    NotificationSettingsState
                  >(
                    buildWhen: (previous, current) =>
                        previous.pushNotificationsEnabled !=
                            current.pushNotificationsEnabled ||
                        previous.bookingUpdates != current.bookingUpdates ||
                        previous.offersPromotions != current.offersPromotions ||
                        previous.systemStatus != current.systemStatus ||
                        previous.tournamentsAndEvents !=
                            current.tournamentsAndEvents ||
                        previous.isOsPermissionDenied !=
                            current.isOsPermissionDenied ||
                        previous.status != current.status,
                    builder: (context, state) {
                      return ListView(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSpacingTokens.s16,
                          AppSpacingTokens.s8,
                          AppSpacingTokens.s16,
                          AppSpacingTokens.s24,
                        ),
                        children: [
                          if (state.status ==
                                  NotificationSettingsStatus.failure &&
                              (state.errorMessage?.isNotEmpty ?? false)) ...[
                            KazmoAlert(
                              tone: KazmoAlertTone.danger,
                              icon: TablerIcons.alert_circle,
                              body: state.errorMessage ?? '',
                            ),
                            const SizedBox(height: AppSpacingTokens.s12),
                          ],
                          const ThemeModeSelector(),
                          const SizedBox(height: AppSpacingTokens.s16),
                          _SettingsSection(
                            title: AppStrings.general.tr(),
                            children: [
                              KazmoListRow(
                                icon: TablerIcons.world,
                                tone: KazmoListRowTone.accent,
                                label: AppStrings.language.tr(),
                                chevron: false,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PlaySpotFilterPill(
                                      label: 'AR',
                                      selected: langCode == 'ar',
                                      onTap: () =>
                                          context.read<LocaleCubit>().setLocale(
                                            context,
                                            'ar',
                                            restartFromSplash: true,
                                          ),
                                    ),
                                    const SizedBox(width: AppSpacingTokens.s4),
                                    PlaySpotFilterPill(
                                      label: 'EN',
                                      selected: langCode == 'en',
                                      onTap: () =>
                                          context.read<LocaleCubit>().setLocale(
                                            context,
                                            'en',
                                            restartFromSplash: true,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              KazmoListRow(
                                icon: TablerIcons.credit_card,
                                tone: KazmoListRowTone.warning,
                                label: AppStrings.paymentMethods.tr(),
                                subtitle: AppStrings.comingSoon.tr(),
                                chevron: false,
                                isLast: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacingTokens.s16),
                          if (state.isOsPermissionDenied)
                            _SettingsSection(
                              title: AppStrings.notifications.tr(),
                              padded: false,
                              children: const [_OsPermissionBlockedCard()],
                            )
                          else
                            _SettingsSection(
                              title: AppStrings.notifications.tr(),
                              children: [
                                _NotificationToggleRow(
                                  icon: TablerIcons.bell,
                                  title: AppStrings.pushNotifications.tr(),
                                  subtitle: AppStrings.pushNotificationsDesc
                                      .tr(),
                                  value: state.pushNotificationsEnabled,
                                  isLast: !state.pushNotificationsEnabled,
                                  onChanged: (val) => context
                                      .read<NotificationSettingsCubit>()
                                      .togglePreference('push', val),
                                ),
                                if (state.pushNotificationsEnabled) ...[
                                  _NotificationToggleRow(
                                    icon: TablerIcons.calendar_check,
                                    title: AppStrings.bookingUpdates.tr(),
                                    subtitle: AppStrings.bookingUpdatesDesc
                                        .tr(),
                                    value: state.bookingUpdates,
                                    onChanged: (val) => context
                                        .read<NotificationSettingsCubit>()
                                        .togglePreference('booking', val),
                                  ),
                                  _NotificationToggleRow(
                                    icon: TablerIcons.discount_2,
                                    title: AppStrings.offersPromotions.tr(),
                                    subtitle: AppStrings.offersPromotionsDesc
                                        .tr(),
                                    value: state.offersPromotions,
                                    onChanged: (val) => context
                                        .read<NotificationSettingsCubit>()
                                        .togglePreference('offers', val),
                                  ),
                                  _NotificationToggleRow(
                                    icon: TablerIcons.trophy,
                                    title: AppStrings.tournamentsAndEvents.tr(),
                                    subtitle: AppStrings
                                        .tournamentsAndEventsDesc
                                        .tr(),
                                    value: state.tournamentsAndEvents,
                                    onChanged: (val) => context
                                        .read<NotificationSettingsCubit>()
                                        .togglePreference('tournaments', val),
                                  ),
                                  _NotificationToggleRow(
                                    icon: TablerIcons.info_circle,
                                    title: AppStrings.systemNotifications.tr(),
                                    subtitle: AppStrings.systemNotificationsDesc
                                        .tr(),
                                    value: state.systemStatus,
                                    isLast: true,
                                    onChanged: (val) => context
                                        .read<NotificationSettingsCubit>()
                                        .togglePreference('system', val),
                                  ),
                                ],
                              ],
                            ),
                          const SizedBox(height: AppSpacingTokens.s16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                TablerIcons.lock,
                                size: 13,
                                color: tokens.inkMuted,
                              ),
                              const SizedBox(width: AppSpacingTokens.s4),
                              AppText(
                                text: AppStrings.settingsSavedToAccount.tr(),
                                variant: AppTextVariant.caption,
                                color: tokens.inkMuted,
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool padded;

  const _SettingsSection({
    required this.title,
    required this.children,
    this.padded = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacingTokens.s4,
            bottom: AppSpacingTokens.s8,
          ),
          child: AppText(
            text: title.toUpperCase(),
            variant: AppTextVariant.overline,
            color: tokens.inkMuted,
          ),
        ),
        PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.flush,
          child: Padding(
            padding: padded
                ? const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacingTokens.s16,
                  )
                : EdgeInsets.zero,
            child: Column(children: children),
          ),
        ),
      ],
    );
  }
}

class _NotificationToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool isLast;
  final ValueChanged<bool> onChanged;

  const _NotificationToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    this.isLast = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return KazmoListRow(
      icon: icon,
      tone: KazmoListRowTone.accent,
      label: title,
      subtitle: subtitle,
      isLast: isLast,
      chevron: false,
      trailing: KazmoToggle(
        kind: KazmoToggleKind.switchToggle,
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _OsPermissionBlockedCard extends StatelessWidget {
  const _OsPermissionBlockedCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KazmoAlert(
            tone: KazmoAlertTone.danger,
            icon: TablerIcons.bell_off,
            title: AppStrings.notificationsBlockedTitle.tr(),
            body: AppStrings.notificationsBlockedDesc.tr(),
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppButton(
            key: const Key('open_notification_settings_button'),
            block: true,
            variant: AppButtonVariant.primary,
            content: ButtonContent(label: AppStrings.openSystemSettings.tr()),
            behavior: ButtonBehavior.tap(
              isEnabled: true,
              onTap: () => context
                  .read<NotificationSettingsCubit>()
                  .openSystemNotificationSettings(),
            ),
          ),
        ],
      ),
    );
  }
}
