import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../app_strings.dart';
import '../../utils/app_logger.dart';
import '../layout/app_bottom_sheet.dart';
import '../notifications/game_hud_toast.dart';
import '../text_field/app_text_field.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/core/services/contact_launcher_service.dart';
import 'package:playspot/core/utils/image_picker_utils.dart';
import 'package:playspot/core/utils/payment_form_validators.dart';
import 'package:playspot/features/profile/data/datasources/remote/support_remote_data_source.dart';

import 'kazmo_transfer_sheet_body.dart';
import 'payment_method_selector_row.dart';
import 'payment_receipt_picker_card.dart';

/// Standalone manual transfer proof sheet for surfaces that do not own a
/// checkout hold (for example tournament payments).
class ManualPaymentBottomSheet extends StatefulWidget {
  final double amount;
  final String? walletNumber;
  final String? instaPayAccount;
  final String loungeName;
  final Function(
    String paymentMethod,
    XFile receiptFile,
    String senderAccount,
    String transactionReference,
  )
  onConfirm;

  const ManualPaymentBottomSheet({
    super.key,
    required this.amount,
    this.walletNumber,
    this.instaPayAccount,
    required this.loungeName,
    required this.onConfirm,
  });

  static Future<void> show({
    required BuildContext context,
    required double amount,
    required String loungeName,
    String? walletNumber,
    String? instaPayAccount,
    required Function(
      String paymentMethod,
      XFile receiptFile,
      String senderAccount,
      String transactionReference,
    )
    onConfirm,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      child: ManualPaymentBottomSheet(
        amount: amount,
        walletNumber: walletNumber,
        instaPayAccount: instaPayAccount,
        loungeName: loungeName,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<ManualPaymentBottomSheet> createState() =>
      _ManualPaymentBottomSheetState();
}

class _ManualPaymentBottomSheetState extends State<ManualPaymentBottomSheet> {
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

  @override
  void initState() {
    super.initState();
    _vodafoneCashNumber = widget.walletNumber?.trim() ?? '';
    _instaPayAccount = widget.instaPayAccount?.trim() ?? '';
    _hasVodafoneCash = _vodafoneCashNumber.isNotEmpty;
    _hasInstaPay = _instaPayAccount.isNotEmpty;

    if (_hasVodafoneCash) {
      _selectedMethod = PaymentMethodSelectorRow.vodafoneCashMethod;
    } else if (_hasInstaPay) {
      _selectedMethod = PaymentMethodSelectorRow.instaPayMethod;
    }

    _fetchFallbackSettingsIfNeeded();
  }

  @override
  void dispose() {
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

  Future<void> _fetchFallbackSettingsIfNeeded() async {
    if (_hasVodafoneCash || _hasInstaPay) return;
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
        'ManualPaymentBottomSheet._fetchFallbackSettingsIfNeeded failed: $error',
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
      final compressedFile = await ImagePickerUtils.pickAndCompressImage(
        source,
      );
      if (compressedFile == null || !mounted) return;
      setState(() => _receiptFile = compressedFile);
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
    final senderAccount = _senderAccountController.text.trim();
    final transRef = _transactionRefController.text.trim();
    final message =
        "أهلاً PlaySpot 👋\n"
        "أود تأكيد تحويل $_selectedMethod بقيمة ${widget.amount.toStringAsFixed(0)} ج.م "
        "لصالة ${widget.loungeName}.\n"
        "${senderAccount.isNotEmpty ? 'حساب / رقم التحويل: $senderAccount\n' : ''}"
        "${transRef.isNotEmpty ? 'الرقم المرجعي: $transRef' : ''}";

    await ContactLauncherService.launchWhatsApp(
      phone: _vocNumberForWhatsApp(),
      message: message,
    );
  }

  String _vocNumberForWhatsApp() {
    if (_vodafoneCashNumber.isNotEmpty) return _vodafoneCashNumber;
    return _instaPayAccount;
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
    widget.onConfirm(_selectedMethod, receiptFile, senderAccount, transRef);
  }

  @override
  Widget build(BuildContext context) {
    return KazmoSheet(
      eyebrow: AppStrings.bookingStepTwoOfTwo.tr(),
      title: AppStrings.paymentInstructions.tr(),
      onClose: () => Navigator.of(context).maybePop(),
      child: KazmoTransferSheetBody(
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
            if (_referenceError != null) setState(() => _referenceError = null);
          },
        ),
        uploadBox: PaymentReceiptPickerCard(
          receiptFile: _receiptFile,
          onPickSource: _pickReceipt,
          onClear: () => setState(() => _receiptFile = null),
        ),
        onWhatsApp: _vocNumberForWhatsApp().isEmpty ? null : _launchWhatsApp,
        onSubmit: _handleSubmit,
        submitEnabled: _activeDestination.isNotEmpty && !_isUploading,
        isSubmitting: _isUploading,
      ),
    );
  }
}
