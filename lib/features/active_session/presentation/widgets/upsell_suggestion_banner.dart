import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/images/app_images.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../domain/entities/order_item.dart';
import '../../domain/entities/upsell_suggestion.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';

/// Optional upsell offer returned by the server. Placing it still calls the
/// existing order cubit; this widget only presents the suggestion.
class UpsellSuggestionBanner extends StatefulWidget {
  const UpsellSuggestionBanner({super.key});

  @override
  State<UpsellSuggestionBanner> createState() => _UpsellSuggestionBannerState();
}

class _UpsellSuggestionBannerState extends State<UpsellSuggestionBanner> {
  String? _recordedSuggestionId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (previous, current) =>
          previous.upsellSuggestions != current.upsellSuggestions ||
          previous.upsellImpressionsCount != current.upsellImpressionsCount ||
          previous.orderStatus != current.orderStatus,
      builder: (context, state) {
        if (state.upsellSuggestions.isEmpty) {
          return const SizedBox.shrink();
        }

        final suggestion = state.upsellSuggestions.first;
        final cubit = context.read<ActiveSessionCubit>();
        if (_recordedSuggestionId != suggestion.ruleId) {
          _recordedSuggestionId = suggestion.ruleId;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) cubit.recordUpsellImpression(suggestion);
          });
        }

        final tokens = AppColorTokens.of(context);
        final isArabic =
            Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
        final title = suggestion.getName(isArabic);
        final imageUrl = suggestion.imageUrl;

        return Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: AppSpacingTokens.s16,
          ),
          child: PlaySpotSurfaceCard(
            tone: PlaySpotCardTone.tight,
            child: Row(
              children: [
                _UpsellThumb(imageUrl: imageUrl, isCombo: suggestion.isCombo),
                const SizedBox(width: AppSpacingTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppBaselineRow(
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Flexible(
                            child: AppText(
                              text: AppStrings.specialOffer.tr(),
                              variant: AppTextVariant.overline,
                              fontWeight: FontWeight.w700,
                              color: tokens.accentText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (suggestion.discountPercent > 0) ...[
                            const SizedBox(width: AppSpacingTokens.s4),
                            AppText(
                              text: '-${suggestion.discountPercent.toInt()}%',
                              variant: AppTextVariant.overline,
                              fontWeight: FontWeight.w700,
                              color: tokens.success,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: title,
                        variant: AppTextVariant.bodyStrong,
                        color: tokens.ink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      PriceWidget(
                        price: suggestion.finalPrice,
                        size: KazmoMoneySize.compact,
                        color: tokens.accentText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                AppButton(
                  variant: AppButtonVariant.soft,
                  size: AppButtonSize.compact,
                  content: ButtonContent(label: AppStrings.addSuggestion.tr()),
                  behavior: ButtonBehavior.tap(
                    isEnabled: state.orderStatus != ActionStatus.loading,
                    onTap: () => _addSuggestion(cubit, suggestion, title),
                  ),
                ),
                IconButton(
                  onPressed: () => cubit.dismissUpsellSuggestion(suggestion),
                  tooltip: AppStrings.close.tr(),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(Icons.close_rounded, size: 18, color: tokens.ink2),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _addSuggestion(
    ActiveSessionCubit cubit,
    UpsellSuggestion suggestion,
    String title,
  ) {
    final orderItem = OrderItem(
      id: suggestion.targetId,
      name: title,
      nameAr: suggestion.nameAr,
      nameEn: suggestion.nameEn,
      price: suggestion.finalPrice,
      quantity: 1,
      isCombo: suggestion.isCombo,
      upsellRuleId: suggestion.ruleId,
    );
    cubit.placeOrder([orderItem]);
  }
}

class _UpsellThumb extends StatelessWidget {
  final String? imageUrl;
  final bool isCombo;

  const _UpsellThumb({required this.imageUrl, required this.isCombo});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final url = imageUrl;
    if (url != null && url.isNotEmpty) {
      return AppImage(
        urlImg: url,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        borderRadius: AppRadiusTokens.control,
      );
    }
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tokens.accentSoft,
        borderRadius: BorderRadius.circular(AppRadiusTokens.control),
      ),
      child: Icon(
        isCombo ? Icons.fastfood_rounded : Icons.local_cafe_rounded,
        color: tokens.accent,
        size: 22,
      ),
    );
  }
}
