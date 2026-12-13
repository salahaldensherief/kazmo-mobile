import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../buttons/app_button.dart';
import '../buttons/res/button_behavior.dart';
import '../buttons/res/button_content.dart';
import '../text/app_text.dart';

enum AppStateViewType { error, empty }

class AppStateView extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final AppStateViewType type;
  final VoidCallback? onRetry;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool retrying;

  const AppStateView({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.type = AppStateViewType.empty,
    this.onRetry,
    this.actionLabel,
    this.onAction,
    this.retrying = false,
  });

  factory AppStateView.error({
    String title = 'somethingWentWrong',
    String? subtitle,
    VoidCallback? onRetry,
  }) => AppStateView(
    title: title,
    subtitle: subtitle,
    icon: Icons.error_outline_rounded,
    type: AppStateViewType.error,
    onRetry: onRetry,
  );

  factory AppStateView.empty({
    required String title,
    String? subtitle,
    IconData icon = Icons.hourglass_empty_rounded,
    String? actionLabel,
    VoidCallback? onAction,
  }) => AppStateView(
    title: title,
    subtitle: subtitle,
    icon: icon,
    type: AppStateViewType.empty,
    actionLabel: actionLabel,
    onAction: onAction,
  );

  String _safeTranslate(String text) {
    if (text.isEmpty || text.contains(' ') || text.contains('\n')) return text;
    return text.tr();
  }

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final tokens = AppColorTokens.of(context);
    final isError = type == AppStateViewType.error;
    final soft = isError ? tokens.dangerSoft : tokens.accentSoft;
    final strong = isError ? tokens.danger : tokens.accent;
    final action = onAction ?? onRetry;
    final label = actionLabel ?? (onRetry != null ? AppStrings.retry : null);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacingTokens.s32,
          horizontal: AppSpacingTokens.s16,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: soft,
                borderRadius: AppRadiusTokens.dialogBorderRadius,
              ),
              child: Icon(
                icon ??
                    (isError
                        ? Icons.error_outline_rounded
                        : Icons.inbox_outlined),
                size: 32,
                color: strong,
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: _safeTranslate(title),
              variant: AppTextVariant.heading,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: AppText(
                  text: _safeTranslate(subtitle ?? ''),
                  variant: AppTextVariant.body,
                  color: tokens.ink2,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (action != null && label != null) ...[
              const SizedBox(height: AppSpacingTokens.s24),
              AppButton(
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                loading: retrying,
                content: ButtonContent(label: _safeTranslate(label)),
                behavior: ButtonBehavior.tap(
                  onTap: retrying ? null : action,
                  isEnabled: !retrying,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class KazmoEmptyState extends AppStateView {
  const KazmoEmptyState({
    super.key,
    required super.title,
    super.subtitle,
    super.icon,
    super.actionLabel,
    super.onAction,
  }) : super(type: AppStateViewType.empty);
}

class KazmoErrorState extends AppStateView {
  const KazmoErrorState({
    super.key,
    required super.title,
    super.subtitle,
    super.icon,
    super.onRetry,
    super.retrying,
  }) : super(type: AppStateViewType.error);
}

class SliverAppStateView extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final AppStateViewType type;
  final VoidCallback? onRetry;
  final bool fillRemaining;

  const SliverAppStateView({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.type = AppStateViewType.empty,
    this.onRetry,
    this.fillRemaining = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = AppStateView(
      title: title,
      subtitle: subtitle,
      icon: icon,
      type: type,
      onRetry: onRetry,
    );
    return fillRemaining
        ? SliverFillRemaining(hasScrollBody: false, child: child)
        : SliverToBoxAdapter(child: child);
  }
}
