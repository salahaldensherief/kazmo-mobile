import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/utils/app_logger.dart';
import '../../../../art_core/widgets/bottom_sheets/kazmo_transfer_sheet_body.dart';
import '../../../../art_core/widgets/bottom_sheets/payment_method_selector_row.dart';
import '../../../../art_core/widgets/bottom_sheets/payment_receipt_picker_card.dart';
import '../../../../art_core/widgets/feedback/kazmo_countdown_banner.dart';
import '../../../../art_core/widgets/layout/app_bottom_sheet.dart';
import '../../../../art_core/widgets/notifications/game_hud_toast.dart';
import '../../../../art_core/widgets/text_field/app_text_field.dart';
import '../../../../core/di.dart';
import '../../../../core/services/contact_launcher_service.dart';
import '../../../../core/utils/image_picker_utils.dart';
import '../../../../core/utils/payment_form_validators.dart';
import '../../../profile/data/datasources/remote/support_remote_data_source.dart';

/// Tournament payment bottom sheet composed with [AppBottomSheet],
/// [KazmoCountdownBanner], transfer card, and [KazmoUploadBox].
class TournamentDetailsPaymentSheet extends StatefulWidget {
  final double amount;
  final String loungeName;
  final DateTime? paymentDeadline;
  final int? paymentDeadlineMinutes;
  final void Function(String paymentMethod, XFile receiptFile) onConfirm;

  const TournamentDetailsPaymentSheet({
    super.key,
    required this.amount,
    required this.loungeName,
    this.paymentDeadline,
    this.paymentDeadlineMinutes,
    required this.onConfirm,
  });

  static Future<void> show({
    required BuildContext context,
    required double amount,
    required String loungeName,
    DateTime? paymentDeadline,
    int? paymentDeadlineMinutes,
    required void Function(String paymentMethod, XFile receiptFile) onConfirm,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      child: TournamentDetailsPaymentSheet(
        amount: amount,
        loungeName: loungeName,
        paymentDeadline: paymentDeadline,
        paymentDeadlineMinutes: paymentDeadlineMinutes,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<TournamentDetailsPaymentSheet> createState() =>
      _TournamentDetailsPaymentSheetState();
}

class _TournamentDetailsPaymentSheetState
    extends State<TournamentDetailsPaymentSheet> {
  final _senderAccountController = TextEditingController();
  final _transactionRefController = TextEditingController();

  String _selectedMethod = PaymentMethodSelectorRow.vodafoneCashMethod;
  String _vodafoneCashNumber = '';
  String _instaPayAccount = '';
  bool _hasVodafoneCash = false;
  bool _hasInstaPay = false;
  XFile? _receiptFile;
  bool _isUploading = false;
  String? _accountError;
  String? _referenceError;

  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;
  bool _hasCountdown = false;

  @override
  void initState() {
    super.initState();
    _initCountdown();
    _fetchTransferSettings();
  }

  void _initCountdown() {
    final deadline =
        widget.paymentDeadline ??
        (widget.paymentDeadlineMinutes != null &&
                (widget.paymentDeadlineMinutes ?? 0) > 0
            ? DateTime.now().add(
                Duration(minutes: widget.paymentDeadlineMinutes ?? 0),
              )
            : null);
    if (deadline == null) return;
    _hasCountdown = true;
    _updateRemaining(deadline);
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateRemaining(deadline),
    );
  }

  void _updateRemaining(DateTime deadline) {
    final diff = deadline.difference(DateTime.now());
    if (!mounted) return;
    setState(() {
      _remaining = diff.isNegative ? Duration.zero : diff;
    });
    if (diff.isNegative) {
      _countdownTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _senderAccountController.dispose();
    _transactionRefController.dispose();
    super.dispose();
  }

  String get _activeDestination =>
      _selectedMethod == PaymentMethodSelectorRow.vodafoneCashMethod
      ? _vodafoneCashNumber
      : _instaPayAccount;

  String get _destinationLabel =>
      _selectedMethod == PaymentMethodSelectorRow.vodafoneCashMethod
      ? AppStrings.vodafoneCashWalletNumber.tr()
      : AppStrings.instaPayDetails.tr();

  String get _formattedTimer {
    final minutes = _remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _fetchTransferSettings() async {
    try {
      final settings = await sl<SupportRemoteDataSource>().getSupportSettings();
      if (settings.isEmpty || !mounted) return;
      final vcNumber =
          settings['vodafone_cash_number']?.toString().trim() ??
          settings['vodafone_cash']?.toString().trim();
      final ipAccount =
          settings['instapay_account']?.toString().trim() ??
          settings['instapay_number']?.toString().trim() ??
          settings['instapay']?.toString().trim();
      setState(() {
        if (vcNumber != null && vcNumber.isNotEmpty) {
          _vodafoneCashNumber = vcNumber;
          _hasVodafoneCash = true;
          _selectedMethod = PaymentMethodSelectorRow.vodafoneCashMethod;
        }
        if (ipAccount != null && ipAccount.isNotEmpty) {
          _instaPayAccount = ipAccount;
          _hasInstaPay = true;
          if (!_hasVodafoneCash) {
            _selectedMethod = PaymentMethodSelectorRow.instaPayMethod;
          }
        }
      });
    } on Object catch (error) {
      AppLogger.debug(
        'TournamentDetailsPaymentSheet._fetchTransferSettings failed: $error',
      );
    }
  }

  void _copyDestination() {
    if (_activeDestination.isEmpty) return;
    Clipboard.setData(ClipboardData(text: _activeDestination));
    HapticFeedback.lightImpact();
    GameHudToast.show(
      context,
      AppStrings.codeCopied.tr(),
      type: ToastType.success,
    );
  }

  Future<void> _pickReceipt(ImageSource source) async {
    try {
      final compressed = await ImagePickerUtils.pickAndCompressImage(source);
      if (compressed == null || !mounted) return;
      setState(() => _receiptFile = compressed);
    } on Object {
      if (!mounted) return;
      GameHudToast.show(
        context,
        AppStrings.somethingWentWrong.tr(),
        type: ToastType.error,
      );
    }
  }

  Future<void> _launchWhatsApp() async {
    final phone = _vodafoneCashNumber.isNotEmpty
        ? _vodafoneCashNumber
        : _instaPayAccount;
    if (phone.isEmpty) return;
    await ContactLauncherService.launchWhatsApp(
      phone: phone,
      message:
          '${widget.loungeName} - $_selectedMethod - ${widget.amount.toStringAsFixed(0)} ${AppStrings.egp.tr()}',
    );
  }

  void _handleSubmit() {
    final senderAccount = _senderAccountController.text.trim();
    final transRef = _transactionRefController.text.trim();
    final accountError = PaymentFormValidators.validateSenderAccount(
      senderAccount,
    );
    final refError = PaymentFormValidators.validateTransactionReference(
      transRef,
    );
    if (accountError != null || refError != null) {
      setState(() {
        _accountError = accountError;
        _referenceError = refError;
      });
      return;
    }

    final receiptFile = _receiptFile;
    if (receiptFile == null) {
      GameHudToast.show(
        context,
        AppStrings.uploadReceipt.tr(),
        type: ToastType.error,
      );
      return;
    }

    setState(() {
      _accountError = null;
      _referenceError = null;
      _isUploading = true;
    });
    Navigator.of(context).pop();
    widget.onConfirm(_selectedMethod, receiptFile);
  }

  @override
  Widget build(BuildContext context) {
    final isExpired = _hasCountdown && _remaining == Duration.zero;
    return KazmoSheet(
      eyebrow: AppStrings.registerForTournament.tr(),
      title: AppStrings.paymentInstructions.tr(),
      onClose: () => Navigator.of(context).maybePop(),
      child: KazmoTransferSheetBody(
        holdBanner: _hasCountdown
            ? KazmoCountdownBanner(
                label: AppStrings.pendingPayment.tr(),
                timerText: _formattedTimer,
                expired: isExpired,
              )
            : null,
        methodSelector: _hasVodafoneCash && _hasInstaPay
            ? PaymentMethodSelectorRow(
                hasVodafoneCash: _hasVodafoneCash,
                hasInstaPay: _hasInstaPay,
                selectedMethod: _selectedMethod,
                onSelectMethod: (method) =>
                    setState(() => _selectedMethod = method),
              )
            : null,
        destinationLabel: _destinationLabel,
        destination: _activeDestination.isNotEmpty
            ? _activeDestination
            : AppStrings.transferDestinationUnavailable.tr(),
        onCopy: _activeDestination.isNotEmpty ? _copyDestination : null,
        amount: widget.amount,
        senderField: AppTextField(
          controller: _senderAccountController,
          label: AppStrings.senderWalletOrInstapay.tr(),
          hint: AppStrings.senderWalletOrInstapayHint.tr(),
          isRequired: true,
          errorText: _accountError,
          onChanged: (_) {
            if (_accountError != null) setState(() => _accountError = null);
          },
        ),
        referenceField: AppTextField(
          controller: _transactionRefController,
          label: AppStrings.transactionReferenceNumber.tr(),
          hint: AppStrings.transactionReferenceHint.tr(),
          helperText: AppStrings.transferReferenceHelper.tr(),
          isRequired: true,
          errorText: _referenceError,
          onChanged: (_) {
            if (_referenceError != null) {
              setState(() => _referenceError = null);
            }
          },
        ),
        uploadBox: KazmoUploadBox(
          receiptFile: _receiptFile,
          onPickSource: _pickReceipt,
          onClear: () => setState(() => _receiptFile = null),
        ),
        onWhatsApp:
            (_vodafoneCashNumber.isNotEmpty || _instaPayAccount.isNotEmpty)
            ? _launchWhatsApp
            : null,
        onSubmit: _handleSubmit,
        submitEnabled:
            _activeDestination.isNotEmpty && !_isUploading && !isExpired,
        isSubmitting: _isUploading,
      ),
    );
  }
}
