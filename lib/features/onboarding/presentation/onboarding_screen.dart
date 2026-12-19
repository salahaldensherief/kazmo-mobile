import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/assets_manager.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_motion_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/utils/app_logger.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/language_toggle_widget.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/cache/preference_manager.dart';
import 'package:playspot/core/di.dart';

class _OnboardingItem {
  final String image;
  final String title;
  final String desc;

  const _OnboardingItem({
    required this.image,
    required this.title,
    required this.desc,
  });
}

class OnBoardingPage extends StatefulWidget {
  const OnBoardingPage({super.key});

  @override
  State<OnBoardingPage> createState() => _OnBoardingPageState();
}

class _OnBoardingPageState extends State<OnBoardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  Locale? _lastLocale;
  List<_OnboardingItem> _boardingData = const [];

  void _updateBoardingDataIfNeeded(Locale locale) {
    if (_lastLocale == locale && _boardingData.isNotEmpty) return;
    _lastLocale = locale;
    _boardingData = [
      _OnboardingItem(
        image: AssetsManager.onboarding1,
        title: AppStrings.onboardingTitle1.tr(),
        desc: AppStrings.onboardingDesc1.tr(),
      ),
      _OnboardingItem(
        image: AssetsManager.onboarding2,
        title: AppStrings.onboardingTitle2.tr(),
        desc: AppStrings.onboardingDesc2.tr(),
      ),
      _OnboardingItem(
        image: AssetsManager.onboarding3,
        title: AppStrings.onboardingTitle3.tr(),
        desc: AppStrings.onboardingDesc3.tr(),
      ),
    ];
  }

  Future<void> _completeOnboarding() async {
    try {
      await sl<PreferenceManager>().saveIsFirstTime(false);
    } on Object catch (error) {
      AppLogger.debug(
        'ONBOARDING_STORAGE_ERROR: Failed to save isFirstTime(false): $error',
      );
    }
    if (mounted) {
      context.goNamed(RouterKeys.signIn);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<LocaleCubit, Locale>(
      buildWhen: (previous, current) => previous != current,
      builder: (context, locale) {
        _updateBoardingDataIfNeeded(locale);
        final data = _boardingData;
        final isLast = _currentIndex == data.length - 1;
        final slideNumber = '${_currentIndex + 1}'.padLeft(2, '0');
        final totalSlides = '${data.length}'.padLeft(2, '0');

        return Scaffold(
          backgroundColor: tokens.canvas,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacingTokens.s16,
                vertical: AppSpacingTokens.s12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const LogoWidget(size: KazmoLogoSize.small),
                      const Spacer(),
                      const LanguageToggleWidget(isCompact: true),
                      if (!isLast) ...[
                        const SizedBox(width: AppSpacingTokens.s8),
                        InkWell(
                          onTap: _completeOnboarding,
                          borderRadius: AppRadiusTokens.pillBorderRadius,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacingTokens.s8,
                                ),
                                child: AppText(
                                  text: AppStrings.skip.tr(),
                                  variant: AppTextVariant.caption,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacingTokens.s12),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 318),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppRadiusTokens.heroBottom,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            PageView.builder(
                              controller: _pageController,
                              itemCount: data.length,
                              onPageChanged: (index) =>
                                  setState(() => _currentIndex = index),
                              itemBuilder: (context, index) {
                                final item = data[index];
                                return Image.asset(
                                  item.image,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                );
                              },
                            ),
                            IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: const [0.0, 0.45, 1.0],
                                    colors: [
                                      Colors.black.withValues(alpha: 0.16),
                                      Colors.black.withValues(alpha: 0.08),
                                      Colors.black.withValues(alpha: 0.82),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              top: AppSpacingTokens.s12,
                              start: AppSpacingTokens.s12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacingTokens.s12,
                                  vertical: AppSpacingTokens.s4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.42),
                                  borderRadius:
                                      AppRadiusTokens.pillBorderRadius,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Directionality(
                                  textDirection: ui.TextDirection.ltr,
                                  child: AppText(
                                    text: '$slideNumber / $totalSlides',
                                    variant: AppTextVariant.overline,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              start: AppSpacingTokens.s16,
                              end: AppSpacingTokens.s16,
                              bottom: AppSpacingTokens.s16,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppText(
                                    text: AppStrings.playSpot.tr(),
                                    variant: AppTextVariant.overline,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white.withValues(alpha: 0.82),
                                  ),
                                  const SizedBox(height: AppSpacingTokens.s4),
                                  AppText(
                                    text: AppStrings.onboardingCardCaption.tr(),
                                    variant: AppTextVariant.caption,
                                    color: Colors.white.withValues(alpha: 0.92),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacingTokens.s16),
                  AnimatedSwitcher(
                    duration: AppMotionTokens.resolveDuration(
                      context,
                      AppMotionTokens.standard,
                    ),
                    child: Column(
                      key: ValueKey(_currentIndex),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppText(
                          text: data[_currentIndex].title,
                          variant: AppTextVariant.display,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        AppText(
                          text: data[_currentIndex].desc,
                          variant: AppTextVariant.body,
                          color: tokens.ink2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacingTokens.s16),
                  Wrap(
                    spacing: AppSpacingTokens.s8,
                    runSpacing: AppSpacingTokens.s8,
                    children: [
                      _OnboardingFeatureChip(
                        icon: Icons.check_rounded,
                        label: AppStrings.onboardingChipInstant.tr(),
                        highlighted: true,
                      ),
                      _OnboardingFeatureChip(
                        icon: Icons.shield_outlined,
                        label: AppStrings.onboardingChipSecure.tr(),
                      ),
                      _OnboardingFeatureChip(
                        icon: Icons.star_outline_rounded,
                        label: AppStrings.onboardingChipPoints.tr(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacingTokens.s16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var index = 0; index < data.length; index++)
                        AnimatedContainer(
                          duration: AppMotionTokens.resolveDuration(
                            context,
                            AppMotionTokens.fast,
                          ),
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacingTokens.s4,
                          ),
                          width: index == _currentIndex ? 24 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: index == _currentIndex
                                ? tokens.accent
                                : tokens.borderStrong,
                            borderRadius: AppRadiusTokens.pillBorderRadius,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacingTokens.s16),
                  AppButton(
                    variant: AppButtonVariant.primary,
                    block: true,
                    content: ButtonContent(
                      label: isLast
                          ? AppStrings.getStarted.tr()
                          : AppStrings.next.tr(),
                      trailingIcon: const Icon(Icons.arrow_forward_rounded),
                    ),
                    behavior: ButtonBehavior.tap(
                      onTap: () {
                        if (isLast) {
                          _completeOnboarding();
                        } else {
                          _pageController.nextPage(
                            duration: AppMotionTokens.resolveDuration(
                              context,
                              AppMotionTokens.emphasized,
                            ),
                            curve: AppMotionTokens.resolveCurve(
                              context,
                              AppMotionTokens.standardCurve,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacingTokens.s8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OnboardingFeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;

  const _OnboardingFeatureChip({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: highlighted ? tokens.accentSoft : tokens.surface,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(
          color: highlighted ? tokens.accentBorder : tokens.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: highlighted ? tokens.accent : tokens.ink2,
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          OpticalRowLabel(
            child: AppText(
              text: label,
              variant: AppTextVariant.caption,
              fontWeight: FontWeight.w600,
              color: highlighted ? tokens.accent : tokens.ink2,
            ),
          ),
        ],
      ),
    );
  }
}
