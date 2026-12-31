import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

class RoomExtrasLine extends StatelessWidget {
  const RoomExtrasLine({
    super.key,
    required this.items,
    required this.roomId,
    required this.primary,
  });
  final List<Map<String, dynamic>> items;
  final String roomId;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final ar = context.locale.languageCode == 'ar';
    final lines = <String>[];
    for (final item in items) {
      if (item['room_id'] == null ? !primary : item['room_id'] != roomId) {
        continue;
      }
      final local = item[ar ? 'name_ar' : 'name_en']?.toString().trim() ?? '';
      final name = local.isEmpty ? item['name']?.toString() ?? '' : local;
      final quantity = item['quantity'] ?? 1;
      if (name.isNotEmpty) lines.add('\u2066$quantity×\u2069 $name');
    }
    if (lines.isEmpty) return const SizedBox.shrink();
    return AppText(
      text: lines.join(' · '),
      variant: AppTextVariant.caption,
      color: AppColorTokens.of(context).accentText,
    );
  }
}
