import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/layout/safe_bottom_spacer.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text_field/app_text_field.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/core/services/contact_launcher_service.dart';
import 'package:playspot/features/profile/data/datasources/remote/support_remote_data_source.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  static const _categories = [
    AppStrings.issueCategoryBooking,
    AppStrings.issueCategoryPayment,
    AppStrings.issueCategoryTechnical,
    AppStrings.issueCategoryOther,
  ];

  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  String _selectedCategory = AppStrings.issueCategoryBooking;
  bool _isSubmitting = false;
  bool _ticketSent = false;

  String _whatsappPhone = '';
  String _supportPhone = '';
  String _supportEmail = '';
  List<Map<String, String>> _faqs = [];
  bool _supportLoading = true;
  bool _supportLoadError = false;

  @override
  void initState() {
    super.initState();
    _loadSupportData();
  }

  Future<void> _loadSupportData() async {
    setState(() {
      _supportLoading = true;
      _supportLoadError = false;
    });
    try {
      final dataSource = sl<SupportRemoteDataSource>();
      final settings = await dataSource.getSupportSettings();
      if (!mounted) return;
      final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
      final remoteFaqs = await dataSource.getFaqs(lang);
      if (!mounted) return;
      final faqs = remoteFaqs
          .map((item) {
            final q =
                item['question_$lang'] ??
                item['question_ar'] ??
                item['question_en'] ??
                item['question'] ??
                '';
            final a =
                item['answer_$lang'] ??
                item['answer_ar'] ??
                item['answer_en'] ??
                item['answer'] ??
                '';
            return {'q': q.toString(), 'a': a.toString()};
          })
          .where((f) => (f['q'] ?? '').isNotEmpty)
          .toList();
      setState(() {
        _whatsappPhone = settings['whatsapp_phone']?.toString().trim() ?? '';
        _supportPhone = settings['support_phone']?.toString().trim() ?? '';
        _supportEmail = settings['support_email']?.toString().trim() ?? '';
        _faqs = faqs;
        _supportLoading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _supportLoading = false;
        _supportLoadError = true;
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitTicket() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSubmitting = true;
      _ticketSent = false;
    });

    try {
      await sl<SupportRemoteDataSource>().createSupportTicket(
        issueType: _selectedCategory,
        message: _messageController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _ticketSent = true;
        _messageController.clear();
      });
      GameHudToast.show(
        context,
        AppStrings.ticketSentSuccess.tr(),
        type: ToastType.success,
      );
    } on Object {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      GameHudToast.show(
        context,
        AppStrings.ticketSendFailed.tr(),
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final hasContacts =
        _whatsappPhone.isNotEmpty ||
        _supportPhone.isNotEmpty ||
        _supportEmail.isNotEmpty;

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            KazmoAppBar(title: AppStrings.helpSupportTitle.tr()),
            if (_supportLoading)
              LinearProgressIndicator(
                minHeight: 2,
                color: tokens.accent,
                backgroundColor: tokens.surfaceSubtle,
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s8,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_ticketSent) ...[
                      KazmoAlert(
                        tone: KazmoAlertTone.success,
                        icon: Icons.check_circle_outline_rounded,
                        body: AppStrings.ticketSentSuccess.tr(),
                      ),
                      const SizedBox(height: AppSpacingTokens.s12),
                    ],
                    if (_supportLoadError) ...[
                      PlaySpotSurfaceCard(
                        key: const ValueKey('support-load-error'),
                        child: Row(
                          children: [
                            Expanded(
                              child: AppText(
                                text: AppStrings.supportDataLoadFailed.tr(),
                                variant: AppTextVariant.caption,
                                color: tokens.ink2,
                              ),
                            ),
                            const SizedBox(width: AppSpacingTokens.s12),
                            AppButton(
                              variant: AppButtonVariant.soft,
                              size: AppButtonSize.compact,
                              content: ButtonContent(
                                label: AppStrings.retry.tr(),
                              ),
                              behavior: ButtonBehavior.tap(
                                isEnabled: true,
                                onTap: _loadSupportData,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacingTokens.s12),
                    ],
                    AppText(
                      text: AppStrings.sendSupportTicket.tr(),
                      variant: AppTextVariant.heading,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: AppStrings.supportFormIntro.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                    ),
                    const SizedBox(height: AppSpacingTokens.s12),
                    _SupportFormCard(
                      formKey: _formKey,
                      categories: _categories,
                      selectedCategory: _selectedCategory,
                      messageController: _messageController,
                      isSubmitting: _isSubmitting,
                      onCategoryChanged: (val) =>
                          setState(() => _selectedCategory = val),
                      onSubmit: _submitTicket,
                    ),
                    if (hasContacts) ...[
                      const SizedBox(height: AppSpacingTokens.s24),
                      AppText(
                        text: AppStrings.supportContactUs.tr(),
                        variant: AppTextVariant.heading,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                      const SizedBox(height: AppSpacingTokens.s12),
                      _DirectContactGroup(
                        whatsappPhone: _whatsappPhone,
                        supportPhone: _supportPhone,
                        supportEmail: _supportEmail,
                      ),
                    ],
                    if (_faqs.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s24),
                      AppText(
                        text: AppStrings.faqTitle.tr(),
                        variant: AppTextVariant.heading,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                      const SizedBox(height: AppSpacingTokens.s12),
                      _FaqList(faqs: _faqs),
                    ],
                    const SizedBox(height: AppSpacingTokens.s16),
                    AppText(
                      text: AppStrings.supportTypicalReplyTime.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.inkMuted,
                      textAlign: TextAlign.center,
                    ),
                    const SafeBottomSpacer(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportFormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final List<String> categories;
  final String selectedCategory;
  final TextEditingController messageController;
  final bool isSubmitting;
  final ValueChanged<String> onCategoryChanged;
  final VoidCallback onSubmit;

  const _SupportFormCard({
    required this.formKey,
    required this.categories,
    required this.selectedCategory,
    required this.messageController,
    required this.isSubmitting,
    required this.onCategoryChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(
              text: AppStrings.selectIssueCategory.tr(),
              variant: AppTextVariant.label,
              color: tokens.ink2,
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            Container(
              height: AppComponentTokens.fieldHeight,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacingTokens.s12,
              ),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: AppRadiusTokens.controlBorderRadius,
                border: Border.all(color: tokens.borderControl),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  dropdownColor: tokens.surface,
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: tokens.ink2,
                  ),
                  items: [
                    for (final catKey in categories)
                      DropdownMenuItem<String>(
                        value: catKey,
                        child: AppText(
                          text: catKey.tr(),
                          variant: AppTextVariant.body,
                          color: tokens.ink,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) onCategoryChanged(value);
                  },
                ),
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            AppTextField(
              controller: messageController,
              label: AppStrings.describeIssue.tr(),
              hint: AppStrings.describeIssue.tr(),
              maxLines: 4,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return AppStrings.isRequired.tr();
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacingTokens.s16),
            AppButton(
              block: true,
              variant: AppButtonVariant.primary,
              loading: isSubmitting,
              content: ButtonContent(
                label: isSubmitting
                    ? AppStrings.processing.tr()
                    : AppStrings.sendSupportTicket.tr(),
              ),
              behavior: ButtonBehavior.tap(
                isEnabled: !isSubmitting,
                onTap: onSubmit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectContactGroup extends StatelessWidget {
  final String whatsappPhone;
  final String supportPhone;
  final String supportEmail;

  const _DirectContactGroup({
    required this.whatsappPhone,
    required this.supportPhone,
    required this.supportEmail,
  });

  @override
  Widget build(BuildContext context) {
    final entries =
        <(IconData, KazmoListRowTone, String, Future<bool> Function())>[
          if (whatsappPhone.isNotEmpty)
            (
              TablerIcons.brand_whatsapp,
              KazmoListRowTone.success,
              AppStrings.supportWhatsApp.tr(),
              () => ContactLauncherService.launchWhatsApp(
                phone: whatsappPhone,
                message: AppStrings.supportWhatsAppGreeting.tr(),
              ),
            ),
          if (supportPhone.isNotEmpty)
            (
              TablerIcons.phone_call,
              KazmoListRowTone.accent,
              AppStrings.supportCall.tr(),
              () => ContactLauncherService.launchPhoneCall(supportPhone),
            ),
          if (supportEmail.isNotEmpty)
            (
              TablerIcons.mail,
              KazmoListRowTone.warning,
              AppStrings.supportEmail.tr(),
              () => ContactLauncherService.launchEmail(
                email: supportEmail,
                subject: AppStrings.supportEmailSubject.tr(),
              ),
            ),
        ];

    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.flush,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacingTokens.s16,
        ),
        child: Column(
          children: [
            for (var i = 0; i < entries.length; i++)
              KazmoListRow(
                icon: entries[i].$1,
                tone: entries[i].$2,
                label: entries[i].$3,
                isLast: i == entries.length - 1,
                onTap: () async {
                  final success = await entries[i].$4();
                  if (!success && context.mounted) {
                    GameHudToast.show(
                      context,
                      AppStrings.somethingWentWrong.tr(),
                      type: ToastType.error,
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _FaqList extends StatelessWidget {
  final List<Map<String, String>> faqs;

  const _FaqList({required this.faqs});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Column(
      children: [
        for (var i = 0; i < faqs.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacingTokens.s12),
          PlaySpotSurfaceCard(
            tone: PlaySpotCardTone.flush,
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              tilePadding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacingTokens.s16,
                vertical: AppSpacingTokens.s4,
              ),
              iconColor: tokens.accent,
              collapsedIconColor: tokens.ink2,
              title: AppText(
                text: faqs[i]['q'] ?? '',
                variant: AppTextVariant.bodyStrong,
                color: tokens.ink,
              ),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacingTokens.s16,
                    0,
                    AppSpacingTokens.s16,
                    AppSpacingTokens.s16,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppText(
                      text: faqs[i]['a'] ?? '',
                      variant: AppTextVariant.body,
                      color: tokens.ink2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
