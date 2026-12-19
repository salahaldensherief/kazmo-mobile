import 'app_radius_tokens.dart';

/// Platform component dimension tokens from `ui-handoff/02-tokens.md`.
///
/// Shared primitives carry a single canonical value. Split mobile/dashboard
/// dimensions are named explicitly per platform without silent normalization.
abstract final class AppComponentTokens {
  static const double hairlineWidth = 1.5;
  // Match the visible K in the 288dp Android 12 and 256pt iOS launch assets.
  static const double splashMarkStart = 120;
  static const double splashMarkCompactStart = 106;
  static const double splashMarkEnd = 76;
  static const double splashWordmarkSize = 48;

  static const double stepperDetailsWidth = 152;
  static const double roomArtworkWidth = 112;
  static const double roomArtworkHeight = 88;

  // Shared primitives.
  static const double buttonHeight = 48.0;
  static const double buttonCompactHeight = 40.0;
  static const double chipHeight = 36.0;
  static const double chipHitTarget = 48.0;
  static const double buttonRadius = AppRadiusTokens.control;

  static const double fieldHeight = 56.0;
  static const double fieldMultilineMinHeight = 88.0;
  static const double fieldRadius = AppRadiusTokens.control;

  static const double searchIconButton = 44.0;
  static const double searchFieldHeight = 48.0;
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

  // Fixed logical dimensions for illustrations, icons and constrained layouts.
  static const double extent1 = 1;
  static const double extent1_5 = 1.5;
  static const double extent2 = 2;
  static const double extent3 = 3;
  static const double extent4 = 4;
  static const double extent6 = 6;
  static const double extent7 = 7;
  static const double extent8 = 8;
  static const double extent10 = 10;
  static const double extent11 = 11;
  static const double extent12 = 12;
  static const double extent13 = 13;
  static const double extent14 = 14;
  static const double extent15 = 15;
  static const double extent16 = 16;
  static const double extent18 = 18;
  static const double extent19 = 19;
  static const double extent20 = 20;
  static const double extent22 = 22;
  static const double extent24 = 24;
  static const double extent25 = 25;
  static const double extent26 = 26;
  static const double extent28 = 28;
  static const double extent30 = 30;
  static const double extent32 = 32;
  static const double extent34 = 34;
  static const double extent35 = 35;
  static const double extent36 = 36;
  static const double extent38 = 38;
  static const double extent40 = 40;
  static const double extent42 = 42;
  static const double extent46 = 46;
  static const double extent48 = 48;
  static const double extent50 = 50;
  static const double extent54 = 54;
  static const double extent58 = 58;
  static const double extent62 = 62;
  static const double extent70 = 70;
  static const double extent75 = 75;
  static const double extent80 = 80;
  static const double extent90 = 90;
  static const double extent92 = 92;
  static const double extent96 = 96;
  static const double extent100 = 100;
  static const double extent104 = 104;
  static const double extent108 = 108;
  static const double extent110 = 110;
  static const double extent115 = 115;
  static const double extent118 = 118;
  static const double extent120 = 120;
  static const double extent122 = 122;
  static const double extent130 = 130;
  static const double extent140 = 140;
  static const double extent150 = 150;
  static const double extent156 = 156;
  static const double extent160 = 160;
  static const double extent165 = 165;
  static const double extent168 = 168;
  static const double extent180 = 180;
  static const double extent196 = 196;
  static const double extent200 = 200;
  static const double extent210 = 210;
  static const double extent220 = 220;
  static const double extent280 = 280;
  static const double extent320 = 320;
  static const double extent380 = 380;
}
