import 'app_radius_tokens.dart';

/// Platform component dimension tokens from `ui-handoff/02-tokens.md`.
///
/// Shared primitives carry a single canonical value. Split mobile/dashboard
/// dimensions are named explicitly per platform without silent normalization.
abstract final class AppComponentTokens {
  static const double favoriteCardHeight = 256;
  static const double compactFavoriteCardHeight = 246;
  // Match the visible K in the 288dp Android 12 and 256pt iOS launch assets.
  static const double splashMarkStart = 120;
  static const double splashMarkCompactStart = 256 * 5 / 12;
  // The painted K occupies 42/64 of its canvas. Match Orbitron's cap height.
  static const double logoMarkToType = 7 / 6;
  static const double splashWordmarkSize = 48;
  static const double splashMarkEnd = 108;

  static const double phoneTopInset = 40;
  static const double stepperDetailsWidth = 152;
  static const double roomArtworkWidth = 112;
  static const double roomArtworkHeight = 88;
  static const double searchCardThumbnailSize = 92;
  static const double orderSummaryCompactRowHeight = 34;
  static const double circleCategoryShimmerHeight = 100;
  static const double promoBannerHeight = 160;
  static const double bookingContinueButtonWidth = 156;
  static const double dateSelectorHeight = 104;
  static const double voucherActionButtonWidth = 96;
  static const double activityCategoriesMinHeight = 118;
  static const double activityCategoriesMaxHeight = 122;
  static const double roomArchetypeBannerHeight = 54;
  static const double roomDetailsGalleryHeight = 240;
  static const double roomCompareThumb = 72;
  static const double roomExtraPhoto = 40;
  static const double roomExtraMinWidth = 168;
  static const double roomStepperWidth = 116;
  static const double roomExtraWidth = 200;
  static const double roomExtraTray = 104;
  static const double roomBannerHeight = 144;
  static const double timelineCtaWidth = 120;
  static const double quickRebookListHeight = 280;
  static const double bracketConnectorWidth = 22;
  static const double bracketColumnWidth = 196;
  static const double liveClockRingSize = 220;
  static const double inlineExtrasCarouselHeight = 184;
  static const double inlineExtrasCardWidth = 136;
  static const double inlineExtrasImageHeight = 104;
  static const double stepperBadgeSize = 22;

  // Shared primitives.
  static const double buttonHeight = 48.0;
  static const double buttonCompactHeight = 40.0;
  static const double chipHeight = 36.0;
  static const double chipHitTarget = 48.0;
  static const double buttonRadius = AppRadiusTokens.control;

  static const double fieldHeight = 56.0;
  static const double fieldMultilineMinHeight = 88.0;
  static const double fieldRadius = AppRadiusTokens.control;

  static const double searchHeight = 44.0;
  static const double navItemHeight = 44.0;

  // Mobile platform tokens.
  static const double mobileStatusChipHeight = 24.0;
  static const double appBarHeight = 56.0;
  static const double appBarSideSlot = 40.0;
  static const double iconButtonLarge = 38.0;
  static const double dialogIcon = 54.0;
  static const double dialogWidth = 320.0;
  static const double sheetGrabberWidth = 36.0;
  static const double sheetGrabberHeight = 4.0;
  static const double minHitTarget = 48.0;
  static const double bottomNavHeight = 64.0;
  static const double bottomNavBottomOffset = 14.0;
  static const double toastBottomOffset = 112.0;
  static const double mobileDialogWidth = 320.0;
  static const double mobileAppBarHeight = 56.0;
  static const double mobileBottomSheetMaxHeightFactor = 0.90;
  static const double mobileBottomSheetTopRadius = AppRadiusTokens.dialog;
  static const double mobileBottomNavHeight = 64.0;
  static const double mobileToastBottomOffset = 112.0;

  static const double mobileAvatarXs = 32.0;
  static const double mobileAvatarSm = 36.0;
  static const double mobileAvatarMd = 44.0;
  static const double mobileAvatarLg = 58.0;
  static const double mobileAvatarXl = 62.0;
  static const List<double> mobileAvatarSizes = [
    mobileAvatarXs,
    mobileAvatarSm,
    mobileAvatarMd,
    mobileAvatarLg,
    mobileAvatarXl,
  ];

  static const double mobileBadgeSize = 24.0;

  // Dashboard platform tokens.
  static const double dashboardStatusChipHeight = 28.0;
  static const double dashboardDialogWidthStandard = 390.0;
  static const double dashboardDialogWidthMoney = 470.0;
  static const double dashboardTopBarHeight = 64.0;
  static const double dashboardDrawerWidthStandard = 480.0;
  static const double dashboardDrawerWidthWide = 640.0;
  static const double dashboardSideNavExpandedWidth = 260.0;
  static const double dashboardSideNavCollapsedWidth = 80.0;
  static const double dashboardToolbarControlHeight = 40.0;

  static const double dashboardTableRowHeight = 56.0;
  static const double dashboardTableDenseRowHeight = 44.0;
  static const double dashboardTableHeaderHeight = 44.0;
  static const double dashboardTableFooterHeight = 52.0;

  static const double dashboardToastMaxWidth = 520.0;
  static const double dashboardToastBottomOffset = 24.0;
  static const int dashboardToastMaxStack = 3;

  static const double dashboardToolbarHeight = 64.0;
  static const double dashboardPagerHeight = 52.0;
  static const double dashboardDrawerHeaderHeight = 64.0;
  static const double dashboardDrawerFooterHeight = 72.0;

  static const double dashboardAvatarXs = 28.0;
  static const double dashboardAvatarSm = 32.0;
  static const double dashboardAvatarMd = 40.0;
  static const double dashboardAvatarLg = 48.0;
  static const List<double> dashboardAvatarSizes = [
    dashboardAvatarXs,
    dashboardAvatarSm,
    dashboardAvatarMd,
    dashboardAvatarLg,
  ];

  static const double dashboardBadgeSize = 20.0;
}
