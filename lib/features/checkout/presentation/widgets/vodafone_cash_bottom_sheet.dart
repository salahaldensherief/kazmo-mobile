import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/utils/app_logger.dart';
import 'package:playspot/art_core/widgets/bottom_sheets/kazmo_transfer_sheet_body.dart';
import 'package:playspot/art_core/widgets/bottom_sheets/payment_method_selector_row.dart';
import 'package:playspot/art_core/widgets/bottom_sheets/payment_receipt_picker_card.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_countdown_banner.dart';
import 'package:playspot/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/text_field/app_text_field.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/core/services/contact_launcher_service.dart';
import 'package:playspot/core/utils/image_picker_utils.dart';
import 'package:playspot/core/utils/payment_form_validators.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';
import 'package:playspot/features/profile/data/datasources/remote/support_remote_data_source.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';

CheckoutCubit? _maybeCheckoutCubit(BuildContext context) {
  try {
    return context.read<CheckoutCubit>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// `transfer-sheet`: bottom-anchored 90% `AppBottomSheet` with the step eyebrow,
/// host details, proof fields and the two submit actions.
class VodafoneCashBottomSheet extends StatefulWidget {
  final double amount;
  final String walletNumber;
  final String? instaPayAccount;
  final String loungeName;
  final String? initialMethod;
  final CheckoutParams? checkoutParams;
  final Function(
    String paymentMethod,
    XFile receiptFile,
    String senderAccount,
    String transactionReference,
  )
  onConfirm;

  const VodafoneCashBottomSheet({
    super.key,
    required this.amount,
    this.walletNumber = '',
    this.instaPayAccount,
    required this.loungeName,
    this.initialMethod,
    this.checkoutParams,
    required this.onConfirm,
  });

  static Future<void> show({
    required BuildContext context,
    required double amount,
    required String loungeName,
    required Function(
      String paymentMethod,
      XFile receiptFile,
      String senderAccount,
      String transactionReference,
    )
    onConfirm,
    String walletNumber = '',
    String? instaPayAccount,
    String? initialMethod,
    CheckoutParams? checkoutParams,
  }) {
    final cubit = _maybeCheckoutCubit(context);
    final sheet = VodafoneCashBottomSheet(
      amount: amount,
      walletNumber: walletNumber,
      instaPayAccount: instaPayAccount,
      loungeName: loungeName,
      initialMethod: initialMethod,
      checkoutParams: checkoutParams,
      onConfirm: onConfirm,
    );
    return AppBottomSheet.show<void>(
      context: context,
      child: cubit == null
          ? sheet
          : BlocProvider<CheckoutCubit>.value(value: cubit, child: sheet),
    );
  }

  @override
  State<VodafoneCashBottomSheet> createState() =>
      _VodafoneCashBottomSheetState();
}

class _VodafoneCashBottomSheetState extends State<VodafoneCashBottomSheet> {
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
  CheckoutCubit? _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = _maybeCheckoutCubit(context);
    _vodafoneCashNumber = widget.walletNumber.trim();
    _instaPayAccount = widget.instaPayAccount?.trim() ?? '';

    _hasVodafoneCash = _vodafoneCashNumber.isNotEmpty;
    _hasInstaPay = _instaPayAccount.isNotEmpty;

    final cubit = _cubit;
    final savedMethod = cubit?.state.draftTransferMethod;
    final savedSupported =
        (savedMethod == PaymentMethodSelectorRow.vodafoneCashMethod &&
            _hasVodafoneCash) ||
        (savedMethod == PaymentMethodSelectorRow.instaPayMethod &&
            _hasInstaPay);
    final initialMethod =
        (savedSupported ? savedMethod : null) ?? widget.initialMethod;
    if (initialMethod != null && initialMethod.isNotEmpty) {
      _selectedMethod = initialMethod;
    } else if (_hasVodafoneCash) {
      _selectedMethod = PaymentMethodSelectorRow.vodafoneCashMethod;
    } else if (_hasInstaPay) {
      _selectedMethod = PaymentMethodSelectorRow.instaPayMethod;
    }

    if (cubit != null) {
      final savedAccount = cubit.state.senderWalletNumber;
      final savedRef = cubit.state.transactionReference;
      if (savedAccount != null && savedAccount.isNotEmpty) {
        _senderAccountController.text = savedAccount;
      }
      if (savedRef != null && savedRef.isNotEmpty) {
        _transactionRefController.text = savedRef;
      }
      _receiptFile = cubit.state.pendingReceiptFile;
      cubit.requestExtendHoldForTransfer(widget.checkoutParams);
    }

    _senderAccountController.addListener(_syncDraftToCubit);
    _transactionRefController.addListener(_syncDraftToCubit);

    _fetchFallbackSettingsIfNeeded();
  }

  @override
  void dispose() {
    _senderAccountController.removeListener(_syncDraftToCubit);
    _transactionRefController.removeListener(_syncDraftToCubit);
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

  void _syncDraftToCubit() {
    if (!mounted) return;
    _cubit?.saveTransferDraft(
      senderAccount: _senderAccountController.text,
      transactionReference: _transactionRefController.text,
      transferMethod: _selectedMethod,
    );
  }

  Future<void> _fetchFallbackSettingsIfNeeded() async {
    if (_hasVodafoneCash || _hasInstaPay) return;
    if (!sl.isRegistered<SupportRemoteDataSource>()) return;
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
        final draftMethod = _cubit?.state.draftTransferMethod;
        if (vcNumber != null && vcNumber.isNotEmpty) {
          _vodafoneCashNumber = vcNumber;
          _hasVodafoneCash = true;
        }
        if (ipAccount != null && ipAccount.isNotEmpty) {
          _instaPayAccount = ipAccount;
          _hasInstaPay = true;
        }
        if (draftMethod == PaymentMethodSelectorRow.instaPayMethod &&
            _hasInstaPay) {
          _selectedMethod = PaymentMethodSelectorRow.instaPayMethod;
        } else if (draftMethod == PaymentMethodSelectorRow.vodafoneCashMethod &&
            _hasVodafoneCash) {
          _selectedMethod = PaymentMethodSelectorRow.vodafoneCashMethod;
        } else if (_hasVodafoneCash) {
          _selectedMethod = PaymentMethodSelectorRow.vodafoneCashMethod;
        } else if (_hasInstaPay) {
          _selectedMethod = PaymentMethodSelectorRow.instaPayMethod;
        }
      });
    } on Object catch (error) {
      AppLogger.debug(
        'VodafoneCashBottomSheet._fetchFallbackSettingsIfNeeded failed: $error',
      );
    }
  }

  void _selectMethod(String method) {
    setState(() => _selectedMethod = method);
    _cubit?.selectPaymentMethod(
      method == PaymentMethodSelectorRow.instaPayMethod
          ? PaymentMethod.instaPay
          : PaymentMethod.vodafoneCash,
    );
    _cubit?.saveTransferDraft(transferMethod: method);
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
      final compressedFile = await ImagePickerUtils.pickAndCompressXFile(
        source,
      );
      if (compressedFile == null || !mounted) return;
      setState(() => _receiptFile = compressedFile);
      _cubit?.saveTransferDraft(
        receiptFile: compressedFile,
        transferMethod: _selectedMethod,
      );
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
    final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final targetPhone = _vodafoneCashNumber.isNotEmpty
        ? _vodafoneCashNumber
        : widget.walletNumber.trim();

    if (targetPhone.isEmpty) {
      GameHudToast.show(
        context,
        isArabic
            ? 'رقم هاتف الصالة غير متوفر حالياً لتأكيد الواتساب'
            : 'Lounge phone number is currently unavailable',
        type: ToastType.error,
      );
      return;
    }

    final senderAccount = _senderAccountController.text.trim();
    final transRef = _transactionRefController.text.trim();
    final formattedAmount = widget.amount.toStringAsFixed(2);
    final message =
        "أهلاً PlaySpot 👋\n"
        "أود تأكيد تحويل $_selectedMethod بقيمة $formattedAmount ${AppStrings.egp.tr()} "
        "لصالة ${widget.loungeName}.\n"
        "${senderAccount.isNotEmpty ? 'حساب / رقم التحويل: $senderAccount\n' : ''}"
        "${transRef.isNotEmpty ? 'الرقم المرجعي: $transRef' : ''}";

    await ContactLauncherService.launchWhatsApp(
      phone: targetPhone,
      message: message,
    );
  }

  Future<void> _handleSubmit() async {
    if (_isUploading || _activeDestination.isEmpty) return;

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

    final receipt = _receiptFile;
    if (receipt == null) {
      GameHudToast.show(
        context,
        AppStrings.uploadReceipt.tr(),
        type: ToastType.error,
      );
      return;
    }

    final cubit = _cubit;
    cubit?.saveTransferDraft(
      senderAccount: senderAccount,
      transactionReference: transRef,
      receiptFile: receipt,
      transferMethod: _selectedMethod,
    );

    setState(() {
      _accountError = null;
      _referenceError = null;
      _isUploading = true;
    });

    if (cubit != null && cubit.state.isHoldExpired) {
      final reacquired = await cubit.ensureHoldForTransferSubmit(
        widget.checkoutParams,
      );
      if (!mounted) return;
      if (!reacquired) {
        setState(() => _isUploading = false);
        final message =
            cubit.state.errorMessage ?? AppStrings.slotTakenTransferSaved.tr();
        GameHudToast.show(context, message, type: ToastType.error);
        return;
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onConfirm(_selectedMethod, receipt, senderAccount, transRef);
  }

  @override
  Widget build(BuildContext context) {
    return KazmoSheet(
      eyebrow: AppStrings.bookingStepTwoOfTwo.tr(),
      title: AppStrings.paymentInstructions.tr(),
      onClose: () => Navigator.of(context).maybePop(),
      child: KazmoTransferSheetBody(
        holdBanner: _TransferHoldBanner(cubit: _cubit),
        methodSelector:
            (_hasVodafoneCash && _hasInstaPay) || _activeDestination.isEmpty
            ? PaymentMethodSelectorRow(
                hasVodafoneCash: _hasVodafoneCash,
                hasInstaPay: _hasInstaPay,
                selectedMethod: _selectedMethod,
                onSelectMethod: _selectMethod,
              )
            : null,
        destinationLabel: _destinationLabel,
        destination: _activeDestination.isNotEmpty
            ? _activeDestination
            : AppStrings.transferDestinationUnavailable.tr(),
        onCopy: _activeDestination.isNotEmpty ? _copyDestination : null,
        amount: widget.amount,
        originalAmount: _originalQuoteAmount(),
        depositNote: _depositNote(),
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
          onClear: () {
            setState(() => _receiptFile = null);
            _cubit?.saveTransferDraft(clearReceipt: true);
          },
        ),
        onWhatsApp: _launchWhatsApp,
        onSubmit: _handleSubmit,
        submitEnabled: _activeDestination.isNotEmpty && !_isUploading,
        isSubmitting: _isUploading,
      ),
    );
  }

  double? _originalQuoteAmount() {
    final state = _cubit?.state;
    // Never cross out the full booking total against a reservation deposit.
    if (state == null || state.serverDepositRequired) return null;
    final quote = state.serverQuote;
    if (quote == null) return null;
    final finalTotal = (quote['final_total'] as num?)?.toDouble();
    final original =
        (quote['original_total'] as num?)?.toDouble() ??
        (quote['subtotal'] as num?)?.toDouble();
    if (finalTotal == null || (finalTotal - widget.amount).abs() > 0.01) {
      return null;
    }
    if (original == null || original <= widget.amount) return null;
    return original;
  }

  String? _depositNote() {
    final state = _cubit?.state;
    if (state == null || !state.serverDepositRequired) return null;
    final quote = state.serverQuote;
    final total = state.serverFinalTotal;
    final remaining =
        (quote?['reservation_deposit']?['remaining_at_lounge'] as num?)
            ?.toDouble() ??
        (total != null ? (total - widget.amount).clamp(0.0, total) : null);
    if (remaining == null) return null;
    return AppStrings.checkoutDepositDeductedNote.tr(
      args: [remaining.toStringAsFixed(2)],
    );
  }
}

/// Hold countdown plus the slot-taken warning inside the transfer sheet.
class _TransferHoldBanner extends StatelessWidget {
  final CheckoutCubit? cubit;

  const _TransferHoldBanner({required this.cubit});

  @override
  Widget build(BuildContext context) {
    final checkoutCubit = cubit;
    if (checkoutCubit == null) return const SizedBox.shrink();

    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.remainingSeconds != current.remainingSeconds ||
          previous.isHoldExpired != current.isHoldExpired ||
          previous.isSlotTaken != current.isSlotTaken ||
          previous.errorMessage != current.errorMessage,
      builder: (context, state) {
        final expired = state.isHoldExpired;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KazmoCountdownBanner(
              label: expired
                  ? AppStrings.checkoutHoldExpiredLabel.tr()
                  : AppStrings.transferHoldTimerLabel.tr(),
              timerText: expired ? '00:00' : state.formattedRemainingTime,
              note: AppStrings.transferHoldExtendedNote.tr(),
              expired: expired,
            ),
            if (state.isSlotTaken) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              KazmoAlert(
                tone: KazmoAlertTone.danger,
                icon: Icons.error_outline_rounded,
                body:
                    state.errorMessage ??
                    AppStrings.slotTakenTransferSaved.tr(),
              ),
            ],
          ],
        );
      },
    );
  }
}
