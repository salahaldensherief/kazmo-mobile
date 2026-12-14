import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/bottom_sheets/payment_receipt_picker_card.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/layout/app_bottom_sheet.dart';
import '../../../../art_core/widgets/notifications/game_hud_toast.dart';
import '../../../../art_core/widgets/text_field/app_text_field.dart';

/// Dispute bottom sheet for [TournamentMatchScreen] with multiline
/// [AppTextField], [KazmoUploadBox], and [AppButtonVariant.danger] submit.
class TournamentMatchDisputeSheet extends StatefulWidget {
  final XFile? initialProofFile;
  final Future<XFile?> Function(ImageSource source) onPickImage;
  final ValueChanged<XFile?> onProofChanged;
  final ValueChanged<String> onSubmitDispute;

  const TournamentMatchDisputeSheet({
    super.key,
    this.initialProofFile,
    required this.onPickImage,
    required this.onProofChanged,
    required this.onSubmitDispute,
  });

  static Future<void> show({
    required BuildContext context,
    XFile? initialProofFile,
    required Future<XFile?> Function(ImageSource source) onPickImage,
    required ValueChanged<XFile?> onProofChanged,
    required ValueChanged<String> onSubmitDispute,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      child: TournamentMatchDisputeSheet(
        initialProofFile: initialProofFile,
        onPickImage: onPickImage,
        onProofChanged: onProofChanged,
        onSubmitDispute: onSubmitDispute,
      ),
    );
  }

  @override
  State<TournamentMatchDisputeSheet> createState() =>
      _TournamentMatchDisputeSheetState();
}

class _TournamentMatchDisputeSheetState
    extends State<TournamentMatchDisputeSheet> {
  final TextEditingController _reasonController = TextEditingController();
  XFile? _proofFile;
  String? _reasonError;

  @override
  void initState() {
    super.initState();
    _proofFile = widget.initialProofFile;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handlePick(ImageSource source) async {
    final picked = await widget.onPickImage(source);
    if (picked == null || !mounted) return;
    setState(() => _proofFile = picked);
    widget.onProofChanged(picked);
  }

  void _handleSubmit() {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _reasonError = AppStrings.enterDisputeReason.tr());
      GameHudToast.show(
        context,
        AppStrings.enterDisputeReason.tr(),
        type: ToastType.error,
      );
      return;
    }
    Navigator.of(context).pop();
    widget.onSubmitDispute(reason);
  }

  @override
  Widget build(BuildContext context) {
    return KazmoSheet(
      title: AppStrings.disputeResult.tr(),
      onClose: () => Navigator.of(context).pop(),
      actions: AppButton(
        variant: AppButtonVariant.danger,
        block: true,
        content: ButtonContent(label: AppStrings.disputeResult.tr()),
        behavior: ButtonBehavior.tap(onTap: _handleSubmit),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppSpacingTokens.s12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _reasonController,
              label: AppStrings.disputeReason.tr(),
              hint: AppStrings.enterDisputeReason.tr(),
              isRequired: true,
              minLines: 3,
              maxLines: 4,
              errorText: _reasonError,
              onChanged: (_) {
                if (_reasonError != null) setState(() => _reasonError = null);
              },
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            KazmoUploadBox(
              receiptFile: _proofFile,
              title: AppStrings.uploadMatchProof.tr(),
              onPickSource: _handlePick,
              onClear: () {
                setState(() => _proofFile = null);
                widget.onProofChanged(null);
              },
            ),
          ],
        ),
      ),
    );
  }
}
