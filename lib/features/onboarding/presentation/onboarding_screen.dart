import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/assets_manager.dart';
import 'package:kazmo/art_core/presentation/locale_cubit.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_motion_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/utils/app_logger.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/language_toggle_widget.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/logo/logo_widget.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/core/cache/preference_manager.dart';
import 'package:kazmo/core/di.dart';
import 'onboarding_slide_data.dart';
import 'widgets/onboarding_scene.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';

class OnBoardingPage extends StatefulWidget {
  const OnBoardingPage({super.key});
  @override
  State<OnBoardingPage> createState() => _OnBoardingPageState();
}

class _OnBoardingPageState extends State<OnBoardingPage> {
  late final _overlayTheme = AppTheme.buildDark();
  final _pages = PageController();
  bool _completing = false;
  int _index = 0;
  static const _slides = [
    OnboardingSlideData(
      image: AssetsManager.onboarding1,
      title: AppStrings.onboardingTitle1,
      description: AppStrings.onboardingDesc1,
      teaserKind: OnboardingTeaserKind.arenaLive,
    ),
    OnboardingSlideData(
      image: AssetsManager.onboarding2,
      title: AppStrings.onboardingTitle2,
      description: AppStrings.onboardingDesc2,
      teaserKind: OnboardingTeaserKind.instantSlot,
    ),
    OnboardingSlideData(
      image: AssetsManager.onboarding3,
      title: AppStrings.tournamentsAndEvents,
      description: AppStrings.tournamentsAndEventsDesc,
      teaserKind: OnboardingTeaserKind.vipRewards,
    ),
  ];
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_completing) return;
    _completing = true;
    try {
      await sl<PreferenceManager>().saveIsFirstTime(false);
    } on Object {
      AppLogger.debug('Onboarding preference could not be saved');
    }
    if (mounted) {
      context.goNamed(RouterKeys.signIn);
    }
  }

  Future<void> _go(int index) async {
    if (!_pages.hasClients ||
        _completing ||
        _pages.position.isScrollingNotifier.value) {
      return;
    }
    final duration = AppMotionTokens.resolveDuration(
      context,
      AppMotionTokens.emphasized,
    );
    if (duration == Duration.zero) {
      _pages.jumpToPage(index);
      return;
    }
    await _pages.animateToPage(
      index,
      duration: duration,
      curve: AppMotionTokens.standardCurve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Scaffold(
      backgroundColor: colors.canvas,
      body: BlocBuilder<LocaleCubit, Locale>(
        buildWhen: (a, b) => a != b,
        builder: (context, locale) {
          final last = _index == _slides.length - 1;
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          return LayoutBuilder(
            builder: (context, bounds) {
              final wide = bounds.maxWidth >= 800 && bounds.maxHeight >= 460;
              final pad = wide
                  ? AppSpacingTokens.s48
                  : bounds.maxWidth < 360
                  ? AppSpacingTokens.s16
                  : AppSpacingTokens.s24;
              final compact = bounds.maxWidth < 360 || scale > 1.25;
              final header = SizedBox(
                height: AppSpacingTokens.s48 + AppSpacingTokens.s16,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: pad,
                    vertical: AppSpacingTokens.s8,
                  ),
                  child: Row(
                    children: [
                      const Flexible(
                        child: Align(
                          heightFactor: 1,
                          alignment: AlignmentDirectional.centerStart,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: LogoWidget(
                              size: KazmoLogoSize.small,
                              showWordmark: false,
                              width: AppSpacingTokens.s48,
                            ),
                          ),
                        ),
                      ),
                      const LanguageToggleWidget(isCompact: true),
                      const SizedBox(width: AppSpacingTokens.s8),
                      AppButton(
                        key: const ValueKey('onboarding-skip'),
                        variant: AppButtonVariant.ghost,
                        content: ButtonContent(label: AppStrings.skip.tr()),
                        behavior: ButtonBehavior.tap(onTap: _finish),
                      ),
                    ],
                  ),
                ),
              );
              final controls = Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  pad,
                  AppSpacingTokens.s8,
                  pad,
                  AppSpacingTokens.s16,
                ),
                child: Row(
                  children: [
                    if (_index > 0) ...[
                      AppButton(
                        key: const ValueKey('onboarding-back'),
                        variant: AppButtonVariant.iconOnly,
                        semanticLabel: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        content: const ButtonContent(
                          icon: Icon(Icons.arrow_back_rounded),
                        ),
                        behavior: ButtonBehavior.tap(
                          onTap: () => _go(_index - 1),
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s12),
                    ],
                    Expanded(
                      child: AppButton(
                        key: const ValueKey('onboarding-next'),
                        variant: AppButtonVariant.primary,
                        block: true,
                        content: ButtonContent(
                          label:
                              (last ? AppStrings.getStarted : AppStrings.next)
                                  .tr(),
                          trailingIcon: const Icon(Icons.arrow_forward_rounded),
                        ),
                        behavior: ButtonBehavior.tap(
                          onTap: last ? _finish : () => _go(_index + 1),
                        ),
                      ),
                    ),
                  ],
                ),
              );
              final pages = PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final item = _slides[i];
                  final copy = Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: pad,
                      vertical: compact
                          ? AppSpacingTokens.s8
                          : AppSpacingTokens.s20,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            for (int step = 0; step < _slides.length; step++)
                              Container(
                                width: step == i
                                    ? AppSpacingTokens.s32
                                    : AppSpacingTokens.s8,
                                height: AppSpacingTokens.s4,
                                margin: const EdgeInsetsDirectional.only(
                                  end: AppSpacingTokens.s4,
                                ),
                                decoration: BoxDecoration(
                                  color: step == i
                                      ? colors.accent
                                      : colors.borderControl,
                                  borderRadius:
                                      AppRadiusTokens.pillBorderRadius,
                                ),
                              ),
                          ],
                        ),
                        SizedBox(
                          height: compact
                              ? AppSpacingTokens.s8
                              : AppSpacingTokens.s16,
                        ),
                        _CopyBlock(key: ValueKey((locale, i)), slide: item),
                      ],
                    ),
                  );
                  final scene = OnboardingScene(slide: item, wide: wide);
                  if (wide) {
                    return Row(
                      children: [
                        Expanded(child: scene),
                        Expanded(child: SingleChildScrollView(child: copy)),
                      ],
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, area) {
                      return SingleChildScrollView(
                        child: Stack(
                          children: [
                            SizedBox(
                              height: area.maxHeight * (compact ? .54 : .89),
                              width: area.maxWidth,
                              child: scene,
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: area.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    height:
                                        area.maxHeight * (compact ? .38 : .58),
                                  ),
                                  copy,
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
              return SafeArea(
                top: true,
                child: Column(
                  children: [
                    if (wide) header,
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          pages,
                          if (!wide)
                            Align(
                              alignment: Alignment.topCenter,
                              child: Theme(data: _overlayTheme, child: header),
                            ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: wide
                          ? AlignmentDirectional.centerEnd
                          : Alignment.center,
                      child: FractionallySizedBox(
                        widthFactor: wide ? .5 : 1,
                        child: controls,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CopyBlock extends StatelessWidget {
  final OnboardingSlideData slide;
  const _CopyBlock({super.key, required this.slide});
  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: AppText(
            text: slide.title.tr(),
            variant:
                MediaQuery.textScalerOf(
                      context,
                    ).scale(AppTextVariant.display.fontSize) >
                    AppSpacingTokens.s32
                ? AppTextVariant.heading
                : AppTextVariant.display,
            fontWeight: FontWeight.w700,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: AppSpacingTokens.s12),
        AppText(
          text: slide.description.tr(),
          variant: AppTextVariant.subheading,
          color: colors.ink2,
        ),
        if (slide.teaserKind == OnboardingTeaserKind.vipRewards) ...[
          const SizedBox(height: AppSpacingTokens.s16),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: AppRadiusTokens.controlBorderRadius,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacingTokens.s12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.stars_rounded, color: colors.accentText),
                  const SizedBox(width: AppSpacingTokens.s8),
                  Flexible(
                    child: AppText(
                      text: AppStrings.loyaltyMissions.tr(),
                      variant: AppTextVariant.label,
                      color: colors.accentText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
