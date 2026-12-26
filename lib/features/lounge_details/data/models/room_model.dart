import 'package:equatable/equatable.dart';
import 'room_json_decoder.dart';
import 'room_activity_option.dart';

class RoomModel extends Equatable {
  final String id;
  final String loungeId;
  final String nameAr;
  final String nameEn;
  final List<String> activityNames;
  final List<RoomActivityOption> activityOptions;
  final String? spaceType;
  final String? spaceTypeName;
  final int maxCapacity;
  final double hourlyRateSingle;
  final double hourlyRateMulti;
  final double extraControllerPrice;
  final bool isAvailable;
  final String status;
  final List<String> images;
  final List<String> featuresAr;
  final List<String> featuresEn;
  final int controllersCount;
  final String screenSize;
  final bool requiresScreen;
  final bool requiresControllers;
  final String pricingModel;
  final String descriptionAr;
  final String descriptionEn;
  final String? deviceType;
  final String? roomType;
  final String? resourceType;
  final Map<String, dynamic> resourceAttributes;
  final int minCapacity;
  final bool hasActivePromo;
  final String? promoTagAr;
  final String? promoTagEn;
  final double promoDiscountValue;
  final String? promoDiscountType;
  final bool openTimeEnabled;
  final double? openTimeCustomHourlyRate;
  final String? openTimePricingMode;
  final double? openTimePriceMultiplier;
  final int? openTimeMinimumMinutes;
  final int? openTimeRoundingMinutes;
  final int? openTimeMaxMinutes;
  final int? openTimeBufferBeforeBookingMinutes;

  const RoomModel({
    required this.id,
    required this.loungeId,
    required this.nameAr,
    required this.nameEn,
    required this.activityNames,
    this.activityOptions = const [],
    this.spaceType,
    this.spaceTypeName,
    required this.maxCapacity,
    this.minCapacity = 0,
    required this.hourlyRateSingle,
    required this.hourlyRateMulti,
    this.extraControllerPrice = 0.0,
    required this.isAvailable,
    this.status = 'available',
    required this.images,
    required this.featuresAr,
    required this.featuresEn,
    this.controllersCount = 0,
    this.screenSize = '',
    this.requiresScreen = true,
    this.requiresControllers = true,
    this.pricingModel = 'per_room_hour',
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.deviceType,
    this.roomType,
    this.resourceType,
    this.resourceAttributes = const {},
    this.hasActivePromo = false,
    this.promoTagAr,
    this.promoTagEn,
    this.promoDiscountValue = 0.0,
    this.promoDiscountType,
    this.openTimeEnabled = false,
    this.openTimeCustomHourlyRate,
    this.openTimePricingMode,
    this.openTimePriceMultiplier,
    this.openTimeMinimumMinutes,
    this.openTimeRoundingMinutes,
    this.openTimeMaxMinutes,
    this.openTimeBufferBeforeBookingMinutes,
  });

  @override
  List<Object?> get props => [
    id,
    loungeId,
    nameAr,
    nameEn,
    activityNames,
    activityOptions,
    spaceType,
    spaceTypeName,
    maxCapacity,
    minCapacity,
    hourlyRateSingle,
    hourlyRateMulti,
    extraControllerPrice,
    isAvailable,
    status,
    images,
    featuresAr,
    featuresEn,
    controllersCount,
    screenSize,
    requiresScreen,
    requiresControllers,
    pricingModel,
    descriptionAr,
    descriptionEn,
    deviceType,
    roomType,
    resourceType,
    resourceAttributes,
    hasActivePromo,
    promoTagAr,
    promoTagEn,
    promoDiscountValue,
    promoDiscountType,
    openTimeEnabled,
    openTimeCustomHourlyRate,
    openTimePricingMode,
    openTimePriceMultiplier,
    openTimeMinimumMinutes,
    openTimeRoundingMinutes,
    openTimeMaxMinutes,
    openTimeBufferBeforeBookingMinutes,
  ];

  String getName(bool isArabic) => isArabic
      ? (nameAr.isEmpty ? nameEn : nameAr)
      : (nameEn.isEmpty ? nameAr : nameEn);

  String getDescription(bool isArabic) => isArabic
      ? (descriptionAr.isEmpty ? descriptionEn : descriptionAr)
      : (descriptionEn.isEmpty ? descriptionAr : descriptionEn);

  String? get equipmentSummary {
    final device = deviceType?.trim();
    if (device != null && device.isNotEmpty) return device;
    final type = roomType?.trim();
    if (type != null && type.isNotEmpty) return type;
    final resource = resourceType?.trim();
    if (resource != null && resource.isNotEmpty) return resource;
    return null;
  }

  double? get effectiveOpenTimeHourlyRate =>
      openTimeRateFor(playMode: 'single');

  double? openTimeRateFor({required String playMode, String? activityId}) {
    if (!openTimeEnabled) return null;
    final activity = activityOptions
        .where((a) => a.id == activityId)
        .firstOrNull;
    final single = activity?.singleRate ?? hourlyRateSingle;
    final base = playMode == 'multi'
        ? activity?.multiRate ??
              (activity == null && hourlyRateMulti > 0
                  ? hourlyRateMulti
                  : single)
        : single;
    final rate = switch (openTimePricingMode) {
      'custom_hourly' => openTimeCustomHourlyRate ?? base,
      'hourly_plus_percentage' ||
      'multiplier' => base * (openTimePriceMultiplier ?? 1),
      _ => base,
    };
    if (!rate.isFinite || rate <= 0) return null;
    return (rate * 100).round() / 100;
  }

  List<String> getFeatures(bool isArabic) {
    final primary = isArabic ? featuresAr : featuresEn;
    final fallback = isArabic ? featuresEn : featuresAr;
    return (primary.isEmpty ? fallback : primary)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
  }

  String? getPromoTag(bool isArabic) {
    final tag = isArabic ? promoTagAr : promoTagEn;
    if (!isArabic && tag != null && RegExp(r'[\u0600-\u06FF]').hasMatch(tag)) {
      if (promoDiscountValue > 0) {
        return promoDiscountType == 'percentage'
            ? '${promoDiscountValue.toInt()}% OFF'
            : '${promoDiscountValue.toInt()} EGP OFF';
      }
      return null;
    }
    return tag;
  }

  int get capacity => maxCapacity;
  double get hourlyRate => hourlyRateSingle;

  double get effectivePrice => effectivePriceSingle;

  double get effectivePriceSingle {
    if (!hasActivePromo || promoDiscountValue <= 0) return hourlyRateSingle;

    if (promoDiscountType == 'percentage') {
      return hourlyRateSingle * (1 - (promoDiscountValue / 100));
    } else if (promoDiscountType == 'fixed') {
      return (hourlyRateSingle - promoDiscountValue).clamp(
        0.0,
        double.infinity,
      );
    }
    return hourlyRateSingle;
  }

  double get effectivePriceMulti {
    if (!hasActivePromo || promoDiscountValue <= 0) return hourlyRateMulti;

    if (promoDiscountType == 'percentage') {
      return hourlyRateMulti * (1 - (promoDiscountValue / 100));
    } else if (promoDiscountType == 'fixed') {
      return (hourlyRateMulti - promoDiscountValue).clamp(0.0, double.infinity);
    }
    return hourlyRateMulti;
  }

  bool get hasDistinctPlayModeRates =>
      hourlyRateSingle > 0 &&
      hourlyRateMulti > 0 &&
      (hourlyRateMulti - hourlyRateSingle).abs() >= 0.01;

  double calculateEffectiveRate({
    required String playMode,
    int extraControllers = 0,
    double loungeDiscountPercentage = 0,
  }) {
    final base =
        ((supportsPlayModePricing || hasDistinctPlayModeRates) &&
            playMode == 'multi')
        ? hourlyRateMulti
        : hourlyRateSingle;

    double discounted = base;
    if (hasActivePromo && promoDiscountValue > 0) {
      if (promoDiscountType == 'percentage') {
        discounted = base * (1 - (promoDiscountValue / 100));
      } else if (promoDiscountType == 'fixed') {
        discounted = (base - promoDiscountValue).clamp(0.0, double.infinity);
      }
    } else if (loungeDiscountPercentage > 0) {
      discounted = base * (1 - (loungeDiscountPercentage / 100));
    }

    return discounted + (extraControllers * extraControllerPrice);
  }

  double calculateOriginalRate({
    required String playMode,
    int extraControllers = 0,
  }) {
    final base =
        ((supportsPlayModePricing || hasDistinctPlayModeRates) &&
            playMode == 'multi')
        ? hourlyRateMulti
        : hourlyRateSingle;
    return base + (extraControllers * extraControllerPrice);
  }

  bool get hasExpandableDetails =>
      activityNames.isNotEmpty ||
      images.isNotEmpty ||
      getFeatures(true).isNotEmpty ||
      getFeatures(false).isNotEmpty ||
      isOpenArea ||
      extraControllerPrice > 0;

  bool get isVR => activityNames.any((a) => a.toLowerCase().contains('vr'));
  bool get isSimulator =>
      activityNames.any((a) => a.toLowerCase().contains('simulator'));
  bool get isOpenArea => spaceTypeName == 'open_area';
  bool get isVIP => spaceTypeName == 'vip_room';
  bool get isStandard => spaceTypeName == 'standard_room';
  bool get isOccupied => status.trim().toLowerCase() == 'occupied';
  bool get isEnabledForBooking =>
      (isAvailable || isOccupied) &&
      !['maintenance', 'deleted'].contains(status.trim().toLowerCase());
  bool get supportsPlayModePricing => pricingModel == 'single_multi_hour';

  String getDisplayTitle(bool isArabic) => getName(isArabic);

  String spaceTypeLabel(bool isArabic) {
    if (spaceTypeName == 'open_area') {
      return isArabic ? 'صالة مفتوحة' : 'OPEN AREA';
    }
    if (spaceTypeName == 'vip_room') return isArabic ? 'غرفة VIP' : 'VIP ROOM';
    return isArabic ? 'غرفة عادية' : 'STANDARD ROOM';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lounge_id': loungeId,
      'name_ar': nameAr,
      'name_en': nameEn,
      'activity_names': activityNames,
      'activity_pricing': {
        'activities': activityOptions.map((a) => a.toJson()).toList(),
      },
      'space_type_name': spaceType,
      'space_type_slug': spaceTypeName,
      'max_capacity': maxCapacity,
      'min_capacity': minCapacity,
      'description_ar': descriptionAr,
      'description_en': descriptionEn,
      'device_type': ?deviceType,
      'room_type': ?roomType,
      'resource_type': ?resourceType,
      'resource_attributes': resourceAttributes,
      'hourly_rate_single': hourlyRateSingle,
      'hourly_rate_multi': hourlyRateMulti,
      'extra_controller_price': extraControllerPrice,
      'is_available': isAvailable,
      'status': status,
      'images': images,
      'features_ar': featuresAr,
      'features_en': featuresEn,
      'controllers_count': controllersCount,
      'screen_size': screenSize,
      'requires_screen': requiresScreen,
      'requires_controllers': requiresControllers,
      'pricing_model': pricingModel,
      'has_active_promo': hasActivePromo,
      if (promoTagAr != null) 'promo_tag_ar': promoTagAr,
      if (promoTagEn != null) 'promo_tag_en': promoTagEn,
      'promo_discount_value': promoDiscountValue,
      if (promoDiscountType != null) 'promo_discount_type': promoDiscountType,
      'open_time_enabled': openTimeEnabled,
      'open_time_pricing_mode': ?openTimePricingMode,
      'open_time_price_multiplier': ?openTimePriceMultiplier,
      'open_time_minimum_minutes': ?openTimeMinimumMinutes,
      'open_time_rounding_minutes': ?openTimeRoundingMinutes,
      'open_time_max_minutes': ?openTimeMaxMinutes,
      'open_time_buffer_before_booking_minutes':
          ?openTimeBufferBeforeBookingMinutes,
      if (openTimeCustomHourlyRate != null)
        'open_time_custom_hourly_rate': openTimeCustomHourlyRate,
    };
  }

  factory RoomModel.fromJson(Map<String, dynamic> json) =>
      RoomJsonDecoder(json).decode();
}
