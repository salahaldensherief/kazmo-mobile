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
        return Scaffold(
          backgroundColor: tokens.canvas,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s16,
                    vertical: AppSpacingTokens.s8,
                  ),
                  child: Row(
                    children: [
                      const LogoWidget(),
                      const Spacer(),
                      const LanguageToggleWidget(isCompact: true),
                      if (!isLast) ...[
                        const SizedBox(width: AppSpacingTokens.s8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Center(
                            child: AppText(
                              text: AppStrings.skip.tr(),
                              variant: AppTextVariant.label,
                              color: tokens.ink2,
                              onTap: _completeOnboarding,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: data.length,
                    onPageChanged: (index) =>
                        setState(() => _currentIndex = index),
                    itemBuilder: (context, index) {
                      final item = data[index];
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 318,
                              width: double.infinity,
                              child: ClipRRect(
                                borderRadius:
                                    AppRadiusTokens.dialogBorderRadius,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(item.image, fit: BoxFit.cover),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withValues(
                                              alpha: 0.03,
                                            ),
                                            Colors.transparent,
                                            Colors.black.withValues(
                                              alpha: 0.38,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    PositionedDirectional(
                                      top: AppSpacingTokens.s12,
                                      start: AppSpacingTokens.s12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacingTokens.s8,
                                          vertical: AppSpacingTokens.s4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius:
                                              AppRadiusTokens.pillBorderRadius,
                                        ),
                                        child: AppText(
                                          text:
                                              '${(index + 1).toString().padLeft(2, '0')} / ${data.length.toString().padLeft(2, '0')}',
                                          variant: AppTextVariant.overline,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    PositionedDirectional(
                                      start: AppSpacingTokens.s16,
                                      end: AppSpacingTokens.s16,
                                      bottom: AppSpacingTokens.s16,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          AppText(
                                            text: 'KAZMO',
                                            variant: AppTextVariant.overline,
                                            color: Colors.white,
                                          ),
                                          AppText(
                                            text: item.title,
                                            variant: AppTextVariant.subheading,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacingTokens.s24),
                            AppText(
                              text: item.title,
                              variant: AppTextVariant.heading,
                              color: tokens.ink,
                            ),
                            const SizedBox(height: AppSpacingTokens.s8),
                            AppText(
                              text: item.desc,
                              variant: AppTextVariant.body,
                              color: tokens.ink2,
                            ),
                            const SizedBox(height: AppSpacingTokens.s24),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s16,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var index = 0; index < data.length; index++)
                            AnimatedContainer(
                              duration: AppMotionTokens.resolveDuration(
                                context,
                                AppMotionTokens.fast,
                              ),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: index == _currentIndex ? 18 : 6,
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
                      const SizedBox(height: AppSpacingTokens.s16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
