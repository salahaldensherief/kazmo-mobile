import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/core/utils/image_picker_utils.dart';
import '../booking_receipt_upload_cubit.dart';

class BookingReceiptUpload extends StatelessWidget {
  final String bookingId;
  final ValueChanged<String> onAttached;
  const BookingReceiptUpload({
    super.key,
    required this.bookingId,
    required this.onAttached,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return BlocProvider(
      create: (_) => sl<BookingReceiptUploadCubit>(param1: bookingId),
      child: BlocConsumer<BookingReceiptUploadCubit, ReceiptUploadState>(
        listenWhen: (previous, current) =>
            previous.status != current.status || previous.path != current.path,
        listener: (_, state) {
          final attachedPath = state.path;
          if (state.status == ReceiptUploadStatus.attached &&
              attachedPath != null) {
            onAttached(attachedPath);
          }
        },
        buildWhen: (previous, current) => previous.status != current.status,
        builder: (context, state) {
          final isBusy =
              state.status == ReceiptUploadStatus.uploading ||
              state.status == ReceiptUploadStatus.attached;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.status == ReceiptUploadStatus.failed) ...[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s12,
                    vertical: AppSpacingTokens.s8,
                  ),
                  margin: EdgeInsets.only(bottom: AppSpacingTokens.s8),
                  decoration: BoxDecoration(
                    color: colors.dangerSoft,
                    borderRadius: BorderRadius.circular(
                      AppRadiusTokens.control,
                    ),
                    border: Border.all(
                      color: colors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FirstLineIcon(
                        extent: AppComponentTokens.extent16,
                        variant: AppTextVariant.caption,
                        child: Icon(
                          Icons.error_outline_rounded,
                          size: AppComponentTokens.extent16,
                          color: colors.danger,
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s8),
                      Expanded(
                        child: AppText(
                          text: AppStrings.receiptAttachmentRetryFailed.tr(),
                          variant: AppTextVariant.caption,
                          color: colors.danger,
                          maxLines: 3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              AppButton(
                content: ButtonContent(
                  label: AppStrings.uploadReceipt.tr(),
                  icon: Icon(
                    Icons.cloud_upload_outlined,
                    size: AppComponentTokens.extent18,
                    color: colors.onAccent,
                  ),
                ),
                buttonConfig: ButtonConfig(
                  height: AppComponentTokens.extent48,
                  borderRadius: AppComponentTokens.extent14,
                  gradient: colors.primaryGradient,
                  textStyle: AppTypographyTokens.body().copyWith(
                    color: colors.onAccent,

                    fontWeight: FontWeight.w700,
                  ),
                ),
                behavior: ButtonBehavior.tap(
                  isEnabled: !isBusy,
                  isLoading: state.status == ReceiptUploadStatus.uploading,
                  onTap: () async {
                    final cubit = context.read<BookingReceiptUploadCubit>();
                    final file = await ImagePickerUtils.pickAndCompressXFile(
                      ImageSource.gallery,
                    );
                    if (file != null && context.mounted) {
                      await cubit.upload(file);
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              AppText(
                text: AppStrings.receiptAttachmentPendingNotice.tr(),
                variant: AppTextVariant.caption,
                color: colors.inkMuted,
                textAlign: TextAlign.center,
                maxLines: 4,
              ),
            ],
          );
        },
      ),
    );
  }
}
