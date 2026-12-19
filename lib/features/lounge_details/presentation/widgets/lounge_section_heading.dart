import 'package:flutter/material.dart';
import 'package:playspot/art_core/widgets/layout/section_header.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';

/// Shared KAZMO section heading for the lounge details surfaces.
class LoungeSectionHeading extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const LoungeSectionHeading({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) => SectionHeader(
    localized: true,
    title: title,
    action: trailing,
    padding: const EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s12),
  );
}
