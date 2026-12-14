import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_color_tokens.dart';
import '../theme/app_spacing_tokens.dart';
import '../theme/app_theme.dart';
import '../widgets/badges/play_spot_status_pill.dart';
import '../widgets/buttons/app_button.dart';
import '../widgets/buttons/res/button_behavior.dart';
import '../widgets/buttons/res/button_content.dart';
import '../widgets/cards/kazmo_stat_tile.dart';
import '../widgets/cards/kazmo_tier_card.dart';
import '../widgets/cards/lounge_card.dart';
import '../widgets/cards/search_lounge_card.dart';
import '../widgets/controls/kazmo_segmented_control.dart';
import '../widgets/controls/kazmo_stepper.dart';
import '../widgets/controls/kazmo_tabs.dart';
import '../widgets/controls/kazmo_toggle.dart';
import '../widgets/feedback/kazmo_alert.dart';
import '../widgets/feedback/kazmo_countdown_banner.dart';
import '../widgets/feedback/kazmo_progress_bar.dart';
import '../widgets/layout/app_state_view.dart';
import '../widgets/lists/kazmo_list_row.dart';
import '../widgets/lists/kazmo_summary_row.dart';
import '../widgets/navigation/kazmo_app_bar.dart';
import '../widgets/shimmer/kazmo_skeleton.dart';
import '../widgets/text/app_text.dart';

/// Debug-only visual gallery. Never registered in production routes.
class KazmoComponentGallery extends StatefulWidget {
  const KazmoComponentGallery({super.key});

  @override
  State<KazmoComponentGallery> createState() => _KazmoComponentGalleryState();
}

class _KazmoComponentGalleryState extends State<KazmoComponentGallery> {
  bool _dark = false;
  bool _rtl = false;

  @override
  Widget build(BuildContext context) {
    assert(kDebugMode);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _dark ? AppTheme.buildDark() : AppTheme.buildLight(),
      home: Directionality(
        textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppSpacingTokens.s32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KazmoAppBar(title: 'KAZMO gallery', back: false),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacingTokens.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KazmoSegmentedControl(
                          labels: const ['Light', 'Dark'],
                          selectedIndex: _dark ? 1 : 0,
                          onChanged: (value) =>
                              setState(() => _dark = value == 1),
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        AppButton(
                          variant: AppButtonVariant.soft,
                          content: ButtonContent(
                            label: _rtl ? 'Switch to LTR' : 'Switch to RTL',
                          ),
                          behavior: ButtonBehavior.tap(
                            onTap: () => setState(() => _rtl = !_rtl),
                          ),
                        ),
                        _section('Loyalty'),
                        KazmoTierCard(
                          tier: 'Gold',
                          multiplier: 'Ã—1.25',
                          points: '450',
                          pointsLabel: 'points available',
                          nextTierText: '550 points to Platinum',
                          progress: 0.45,
                          progressLabel: '450 / 1000 Â· 45%',
                          onRedeem: () {},
                        ),
                        const SizedBox(height: AppSpacingTokens.s12),
                        Row(
                          children: const [
                            Expanded(
                              child: KazmoStatTile(
                                value: '12',
                                label: 'Sessions',
                                accent: true,
                              ),
                            ),
                            SizedBox(width: AppSpacingTokens.s8),
                            Expanded(
                              child: KazmoStatTile(
                                value: '4.8',
                                label: 'Rating',
                              ),
                            ),
                          ],
                        ),
                        _section('Cards'),
                        const KazmoLoungeCard(
                          name: 'Neon Arena',
                          isOpen: true,
                          rating: 4.8,
                          location: 'Nasr City',
                          distance: '2.4 km',
                          price: 96,
                          hasDiscount: true,
                          discountNote: 'Save 20% Â· was 120 EGP',
                        ),
                        const SizedBox(height: AppSpacingTokens.s12),
                        const KazmoSearchLoungeCard(
                          name: 'Neon Arena',
                          isOpen: true,
                          rating: 4.8,
                          area: 'Nasr City',
                          distance: '2.4 km',
                          priceText: '96',
                          originalPriceText: '120',
                          discountNote: 'Save 20% Â· was 120 EGP',
                        ),
                        _section('Controls'),
                        KazmoTabs(
                          labels: const ['Upcoming', 'Past'],
                          selectedIndex: 0,
                          onChanged: (_) {},
                        ),
                        const SizedBox(height: AppSpacingTokens.s12),
                        KazmoToggle(
                          kind: KazmoToggleKind.switchToggle,
                          value: true,
                          label: 'Notifications',
                          onChanged: (_) {},
                        ),
                        KazmoStepper(value: 2, max: 4, onChanged: (_) {}),
                        KazmoListRow(
                          icon: Icons.star_rounded,
                          label: 'Rewards',
                          subtitle: 'View points history',
                          onTap: () {},
                        ),
                        const KazmoSummaryRow(
                          label: 'Total',
                          value: '120.00',
                          variant: KazmoSummaryRowVariant.total,
                        ),
                        _section('Feedback'),
                        const KazmoAlert(
                          tone: KazmoAlertTone.warning,
                          icon: Icons.warning_amber_rounded,
                          title: 'Heads up',
                          body: 'Review the slot before paying.',
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        const KazmoCountdownBanner(
                          label: 'HOLD EXPIRES',
                          timerText: '09:59',
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        const KazmoProgressBar(value: 0.7),
                        const SizedBox(height: AppSpacingTokens.s8),
                        const KazmoEmptyState(title: 'No lounges yet'),
                        _section('Skeleton'),
                        const KazmoSkeleton(
                          variant: KazmoSkeletonVariant.list,
                          rows: 2,
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        const PlaySpotStatusPill(
                          label: 'Open',
                          tone: PlaySpotStatusTone.success,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacingTokens.s24,
        bottom: AppSpacingTokens.s12,
      ),
      child: AppText(
        text: title,
        variant: AppTextVariant.heading,
        color: AppColorTokens.of(context).ink,
      ),
    );
  }
}
