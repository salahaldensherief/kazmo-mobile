import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/utils/app_logger.dart';
import 'package:playspot/art_core/utils/extensions/date_time_extensions.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/images/app_images.dart';
import 'package:playspot/art_core/widgets/layout/app_loader.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/di.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/booking_model.dart';
import '../../domain/usecases/get_booking_timeline_usecase.dart';
import '../booking_timeline_cubit.dart';
import 'booking_activity_summary.dart';
import 'booking_receipt_upload.dart';
import 'booking_timeline_widget.dart';

class BookingReceiptDialog extends StatefulWidget {
  final BookingModel booking;

  const BookingReceiptDialog({super.key, required this.booking});

  static Future<void> show(BuildContext context, BookingModel booking) {
    return showDialog(
      context: context,
      builder: (_) => BlocProvider<BookingTimelineCubit>(
        create: (context) =>
            BookingTimelineCubit(sl<GetBookingTimelineUseCase>()),
        child: BookingReceiptDialog(booking: booking),
      ),
    );
  }

  @override
  State<BookingReceiptDialog> createState() => _BookingReceiptDialogState();
}

class _BookingReceiptDialogState extends State<BookingReceiptDialog> {
  String? _resolvedReceiptUrl;
  bool _isLoadingUrl = true;

  @override
  void initState() {
    super.initState();
    _loadReceiptUrl();
  }

  Future<void> _loadReceiptUrl() async {
    String? raw = widget.booking.proofImageUrl;
    if (raw == null ||
        raw.trim().isEmpty ||
        raw == 'null' ||
        raw == 'undefined') {
      try {
        final res = await Supabase.instance.client
            .from('bookings')
            .select('receipt_url')
            .eq('id', widget.booking.id)
            .maybeSingle();
        if (res != null) {
          raw = res['receipt_url']?.toString().trim();
        }
      } on Object catch (e) {
        AppLogger.debug(
          'BookingReceiptDialog fallback receipt fetch failed: $e',
        );
      }
    }

    if (raw == null ||
        raw.trim().isEmpty ||
        raw == 'null' ||
        raw == 'undefined') {
      if (mounted) setState(() => _isLoadingUrl = false);
      return;
    }

    final trimmed = raw.trim();

    final isSupabaseStorageUrl = trimmed.contains('/storage/v1/object/');
    if ((trimmed.startsWith('http://') || trimmed.startsWith('https://')) &&
        !isSupabaseStorageUrl) {
      if (mounted) {
        setState(() {
          _resolvedReceiptUrl = trimmed;
          _isLoadingUrl = false;
        });
      }
      return;
    }

    String path = trimmed;
    String? detectedBucket;
    if (isSupabaseStorageUrl) {
      final match = RegExp(
        r'/storage/v1/object/(?:public|sign|authenticated)/([^/]+)/(.+)',
      ).firstMatch(trimmed);
      if (match != null) {
        detectedBucket = match.group(1);
        path = match.group(2) ?? trimmed;
        if (path.contains('?')) {
          path = path.substring(0, path.indexOf('?'));
        }
      }
    }

    while (path.startsWith('/')) {
      path = path.substring(1);
    }

    final bucketsToTry = [
      'payment-proofs',
      if (detectedBucket != null && detectedBucket != 'receipts')
        detectedBucket,
      'receipts',
      'booking_receipts',
      'payment_receipts',
      'wallets',
      'attachments',
    ];

    String cleanPath = path;
    for (final b in bucketsToTry) {
      if (cleanPath.startsWith('$b/')) {
        cleanPath = cleanPath.substring(b.length + 1);
        break;
      }
    }

    for (final bucket in bucketsToTry) {
      for (final p in [cleanPath, path]) {
        try {
          final url = await Supabase.instance.client.storage
              .from(bucket)
              .createSignedUrl(p, 3600);
          if (url.isNotEmpty && !url.contains('error')) {
            if (mounted) {
              setState(() {
                _resolvedReceiptUrl = url;
                _isLoadingUrl = false;
              });
            }
            return;
          }
        } on Object catch (e) {
          AppLogger.debug(
            'BookingReceiptDialog fallback receipt fetch failed: $e',
          );
        }
      }
    }

    if (mounted) {
      setState(() {
        _resolvedReceiptUrl = Supabase.instance.client.storage
            .from('payment-proofs')
            .getPublicUrl(cleanPath);
        _isLoadingUrl = false;
      });
    }
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    final colors = AppColorTokens.of(context);
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (context, url) =>
                      const Center(child: AppLoader()),
                  errorWidget: (context, url, error) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.broken_image_rounded,
                        color: colors.danger,
                        size: AppComponentTokens.extent48,
                      ),
                      const SizedBox(height: AppSpacingTokens.s8),
                      AppText(
                        text: AppStrings.receiptImageLoadError.tr(),
                        color: Colors.white70,
                        variant: AppTextVariant.body,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: AppComponentTokens.extent40,
              end: AppComponentTokens.extent16,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  tooltip: AppStrings.close.tr(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final booking = widget.booking;
    final resolvedUrl = _resolvedReceiptUrl;
    final hasReceiptImage =
        !_isLoadingUrl && resolvedUrl != null && resolvedUrl.trim().isNotEmpty;
    final isCash = booking.paymentMethod?.toLowerCase() == 'cash';
    final canUploadReceipt =
        !_isLoadingUrl &&
        !hasReceiptImage &&
        !isCash &&
        booking.isUpcoming &&
        const ['unpaid', 'pending'].contains(booking.paymentStatus);
    final senderAccount = booking.senderAccount?.trim();
    final txRef = booking.transactionReference?.trim();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadiusTokens.heroBottom),
            border: Border.all(color: colors.border),
            boxShadow: AppElevationTokens.shadowDialog(
              Theme.of(context).brightness,
            ),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacingTokens.s20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Bar
                Row(
                  children: [
                    Container(
                      width: AppComponentTokens.extent38,
                      height: AppComponentTokens.extent38,
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(
                          AppRadiusTokens.control,
                        ),
                      ),
                      child: Icon(
                        Icons.receipt_long_rounded,
                        color: colors.accent,
                        size: AppComponentTokens.extent20,
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s8),
                    Expanded(
                      child: AppText(
                        text: AppStrings.bookingDetailsAndReceipt.tr(),
                        variant: AppTextVariant.subheading,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s4),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                      child: Container(
                        width: AppComponentTokens.extent40,
                        height: AppComponentTokens.extent40,
                        decoration: BoxDecoration(
                          color: colors.surfaceSubtle,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.border),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          color: colors.ink2,
                          size: AppComponentTokens.extent18,
                        ),
                      ),
                    ),
                  ],
                ),

                BookingActivitySummary(booking: booking),
                const SizedBox(height: AppSpacingTokens.s16),

                // Receipt Proof Card (Loaded / Image / Clean Dropzone)
                if (_isLoadingUrl) ...[
                  Container(
                    width: double.infinity,
                    height: AppComponentTokens.extent168,
                    decoration: BoxDecoration(
                      color: colors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(
                        AppRadiusTokens.dialog,
                      ),
                      border: Border.all(color: colors.border),
                    ),
                    child: const Center(child: AppLoader()),
                  ),
                ] else if (hasReceiptImage) ...[
                  GestureDetector(
                    onTap: () => _showFullScreenImage(context, resolvedUrl),
                    child: Container(
                      width: double.infinity,
                      height: AppComponentTokens.extent210,
                      decoration: BoxDecoration(
                        color: colors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(
                          AppRadiusTokens.dialog,
                        ),
                        border: Border.all(color: colors.border),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppRadiusTokens.card,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            AppImage(
                              borderRadius: 0,
                              urlImg: resolvedUrl,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              placeholderWidget: const Center(
                                child: AppLoader(),
                              ),
                              errorWidget: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.broken_image_outlined,
                                    color: colors.ink2,
                                    size: AppComponentTokens.extent34,
                                  ),
                                  const SizedBox(height: AppSpacingTokens.s4),
                                  AppText(
                                    text: AppStrings.receiptImageLoadError.tr(),
                                    variant: AppTextVariant.caption,
                                    color: colors.ink2,
                                  ),
                                ],
                              ),
                            ),
                            PositionedDirectional(
                              bottom: AppComponentTokens.extent10,
                              end: AppComponentTokens.extent10,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppSpacingTokens.s12,
                                  vertical: AppSpacingTokens.s8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF0F172A,
                                  ).withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(
                                    AppRadiusTokens.pill,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.zoom_in_rounded,
                                      color: Colors.white,
                                      size: AppComponentTokens.extent14,
                                    ),
                                    const SizedBox(width: AppSpacingTokens.s4),
                                    OpticalRowLabel(
                                      child: AppText(
                                        text: AppStrings.tapToZoomReceipt.tr(),
                                        variant: AppTextVariant.overline,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppSpacingTokens.s16),
                    decoration: BoxDecoration(
                      color: colors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(
                        AppRadiusTokens.dialog,
                      ),
                      border: Border.all(
                        color: canUploadReceipt
                            ? colors.accent.withValues(alpha: 0.25)
                            : colors.border,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: AppComponentTokens.extent48,
                          height: AppComponentTokens.extent48,
                          decoration: BoxDecoration(
                            color: colors.accentSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isCash
                                ? Icons.payments_outlined
                                : Icons.receipt_long_outlined,
                            color: colors.accent,
                            size: AppComponentTokens.extent24,
                          ),
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        AppText(
                          text: isCash
                              ? AppStrings.cashPaymentAtLounge.tr()
                              : AppStrings.noReceiptImageAttached.tr(),
                          variant: AppTextVariant.body,
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
                          textAlign: TextAlign.center,
                        ),
                        if (canUploadReceipt) ...[
                          const SizedBox(height: AppSpacingTokens.s16),
                          BookingReceiptUpload(
                            bookingId: booking.id,
                            onAttached: (_) {
                              setState(() => _isLoadingUrl = true);
                              _loadReceiptUrl();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacingTokens.s16),

                // High-Contrast Booking Summary Card
                Container(
                  padding: EdgeInsets.all(AppSpacingTokens.s16),
                  decoration: BoxDecoration(
                    color: colors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow(
                        colors: colors,
                        icon: Icons.storefront_rounded,
                        label: AppStrings.loungeVenue.tr(),
                        value: booking.loungeName,
                      ),
                      Divider(
                        color: colors.border,
                        height: AppComponentTokens.extent18,
                      ),
                      _buildDetailRow(
                        colors: colors,
                        icon: Icons.confirmation_number_outlined,
                        label: AppStrings.bookingId.tr(),
                        value:
                            '#${booking.id.substring(0, booking.id.length > 8 ? 8 : booking.id.length)}',
                      ),
                      if (senderAccount != null &&
                          senderAccount.isNotEmpty) ...[
                        Divider(
                          color: colors.border,
                          height: AppComponentTokens.extent18,
                        ),
                        _buildDetailRow(
                          colors: colors,
                          icon: Icons.phone_android_rounded,
                          label: AppStrings.senderAccount.tr(),
                          value: senderAccount,
                        ),
                      ],
                      if (txRef != null && txRef.isNotEmpty) ...[
                        Divider(
                          color: colors.border,
                          height: AppComponentTokens.extent18,
                        ),
                        _buildDetailRow(
                          colors: colors,
                          icon: Icons.pin_outlined,
                          label: AppStrings.transferReference.tr(),
                          value: txRef,
                        ),
                      ],
                      Divider(
                        color: colors.border,
                        height: AppComponentTokens.extent18,
                      ),
                      _buildDetailRow(
                        colors: colors,
                        icon: Icons.payments_outlined,
                        label: AppStrings.receiptTotalAmount.tr(),
                        value:
                            '${booking.totalPrice.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
                        valueColor: colors.accent,
                        isBold: true,
                        valueSize: AppComponentTokens.extent14,
                      ),
                      Divider(
                        color: colors.border,
                        height: AppComponentTokens.extent18,
                      ),
                      _buildDetailRow(
                        colors: colors,
                        icon: Icons.calendar_today_outlined,
                        label: AppStrings.date.tr(),
                        value: booking.date.toAppDateString(
                          locale: context.locale.languageCode,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacingTokens.s16),

                // Booking Timeline Section
                BookingTimelineWidget(bookingId: booking.id),

                const SizedBox(height: AppSpacingTokens.s16),

                // Clean Secondary Close Action
                AppButton(
                  content: ButtonContent(label: AppStrings.close.tr()),
                  buttonConfig: ButtonConfig(
                    height: AppComponentTokens.extent46,
                    backgroundColor: colors.surfaceSubtle,
                    borderColor: colors.border,
                    borderRadius: AppComponentTokens.extent14,
                    textStyle: AppTypographyTokens.body().copyWith(
                      color: colors.ink,

                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  behavior: ButtonBehavior.tap(
                    onTap: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required AppColorTokens colors,
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    bool isBold = false,
    double? valueSize,
  }) {
    return Row(
      children: [
        Icon(icon, color: colors.inkMuted, size: AppComponentTokens.extent16),
        const SizedBox(width: AppSpacingTokens.s8),
        AppText(
          text: label,
          variant: AppTextVariant.caption,
          color: colors.ink2,
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        Expanded(
          child: AppText(
            text: value,
            fontSize: valueSize ?? AppTypographyTokens.captionSize,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: valueColor ?? colors.ink,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
