import 'package:flutter/material.dart';
import 'package:playspot/art_core/widgets/layout/section_header.dart';

import 'package:playspot/art_core/theme/app_spacing_tokens.dart';

class KazmoHomeSectionHeader extends StatelessWidget {
  final String text;
  final String? trailing;
  final Widget? action;

  const KazmoHomeSectionHeader({
    super.key,
    required this.text,
    this.trailing,
    this.action,
  });

  @override
  Widget build(BuildContext context) => SectionHeader(
    localized: true,
    title: text,
    detail: trailing?.trim(),
    action: action,
    padding: const EdgeInsetsDirectional.fromSTEB(
      AppSpacingTokens.s16,
      AppSpacingTokens.s16,
      AppSpacingTokens.s16,
      AppSpacingTokens.s12,
    ),
  );
}
