import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/layout/safe_bottom_spacer.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/features/profile/data/datasources/remote/support_remote_data_source.dart';

class TermsAndConditionsScreen extends StatefulWidget {
  const TermsAndConditionsScreen({super.key});

  @override
  State<TermsAndConditionsScreen> createState() =>
      _TermsAndConditionsScreenState();
}

class _TermsAndConditionsScreenState extends State<TermsAndConditionsScreen> {
  int _selectedTab = 0;

  List<Map<String, String>> _remoteTerms = [];
  List<Map<String, String>> _remotePrivacy = [];
  List<Map<String, String>> _remoteRefund = [];
  bool _policiesLoading = true;
  bool _policiesFailed = false;
  String? _policyLanguage;
  int _policyRequest = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    if (_policyLanguage != language) {
      _policyLanguage = language;
      _loadPolicies();
    }
  }

  Future<void> _loadPolicies() async {
    final request = ++_policyRequest;
    setState(() {
      _policiesLoading = true;
      _policiesFailed = false;
      _remoteTerms = [];
      _remotePrivacy = [];
      _remoteRefund = [];
    });
    try {
      final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
      final policies = await sl<SupportRemoteDataSource>().getPolicies(lang);
      if (!mounted || request != _policyRequest) return;
      if (policies.isNotEmpty) {
        for (final policy in policies) {
          final type =
              (policy['policy_key'] ?? policy['type'] ?? policy['policy_type'])
                  ?.toString();
          final content =
              policy['content_$lang'] ??
              policy['content_ar'] ??
              policy['content_en'] ??
              policy['content'];

          final parsedItems = <Map<String, String>>[];
          if (content is String && content.trim().isNotEmpty) {
            parsedItems.add({
              't': policy['title']?.toString() ?? '',
              'c': content,
            });
          }
          if (content is List) {
            for (final item in content) {
              if (item is Map) {
                final t = item['title'] ?? item['t'] ?? '';
                final c = item['content'] ?? item['c'] ?? '';
                if (t.toString().isNotEmpty) {
                  parsedItems.add({'t': t.toString(), 'c': c.toString()});
                }
              }
            }
          }

          if (parsedItems.isNotEmpty) {
            setState(() {
              if (type == 'terms_of_service' || type == 'terms') {
                _remoteTerms = parsedItems;
              } else if (type == 'privacy_policy' || type == 'privacy') {
                _remotePrivacy = parsedItems;
              } else if (type == 'refund_policy' || type == 'refund') {
                _remoteRefund = parsedItems;
              }
            });
          }
        }
      }
      if (mounted) setState(() => _policiesLoading = false);
    } on Object catch (_) {
      if (mounted && request == _policyRequest) {
        setState(() {
          _policiesLoading = false;
          _policiesFailed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final (items, icon) = switch (_selectedTab) {
      0 => (_remoteTerms, TablerIcons.file_text),
      1 => (_remotePrivacy, TablerIcons.shield_check),
      _ => (_remoteRefund, TablerIcons.rotate_clockwise),
    };

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            KazmoAppBar(title: AppStrings.termsOfService.tr()),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
                AppSpacingTokens.s16,
                AppSpacingTokens.s12,
              ),
              child: KazmoSegmentedControl(
                labels: [
                  AppStrings.termsTab.tr(),
                  AppStrings.privacyTab.tr(),
                  AppStrings.refundTab.tr(),
                ],
                selectedIndex: _selectedTab,
                onChanged: (index) => setState(() => _selectedTab = index),
              ),
            ),
            Expanded(
              child: _policiesLoading
                  ? const SingleChildScrollView(
                      padding: EdgeInsets.all(AppSpacingTokens.s16),
                      child: KazmoSkeleton(
                        variant: KazmoSkeletonVariant.list,
                        rows: 3,
                      ),
                    )
                  : _policiesFailed
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacingTokens.s16),
                      child: AppStateView.error(
                        title: AppStrings.supportDataLoadFailed,
                        onRetry: _loadPolicies,
                      ),
                    )
                  : _PolicyDocumentList(items: items, icon: icon),
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyDocumentList extends StatelessWidget {
  final List<Map<String, String>> items;
  final IconData icon;

  const _PolicyDocumentList({required this.items, required this.icon});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacingTokens.s16),
        child: AppStateView.empty(
          title: AppStrings.policyContentUnavailable,
          icon: icon,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s4,
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
      ),
      itemCount: items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacingTokens.s12),
      itemBuilder: (context, index) {
        if (index == items.length) return const SafeBottomSpacer();
        final item = items[index];
        return PlaySpotSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: AppRadiusTokens.controlBorderRadius,
                    ),
                    child: Icon(icon, color: tokens.accent, size: 18),
                  ),
                  const SizedBox(width: AppSpacingTokens.s12),
                  Expanded(
                    child: OpticalRowLabel(
                      child: AppText(
                        text: item['t'] ?? '',
                        variant: AppTextVariant.subheading,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s12),
              AppText(
                text: item['c'] ?? '',
                variant: AppTextVariant.body,
                color: tokens.ink2,
              ),
            ],
          ),
        );
      },
    );
  }
}
