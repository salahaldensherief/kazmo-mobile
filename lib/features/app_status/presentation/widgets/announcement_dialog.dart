import 'package:playspot/art_core/widgets/layout/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:playspot/art_core/widgets/images/app_images.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../art_core/app_strings.dart';

class AnnouncementDialog extends StatelessWidget {
  final String title;
  final String body;
  final String? imageUrl;
  final String? actionUrl;

  const AnnouncementDialog({
    super.key,
    required this.title,
    required this.body,
    this.imageUrl,
    this.actionUrl,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String body,
    String? imageUrl,
    String? actionUrl,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AnnouncementDialog(
        title: title,
        body: body,
        imageUrl: imageUrl,
        actionUrl: actionUrl,
      ),
    );
  }

  Future<void> _handleAction() async {
    final target = actionUrl;
    if (target != null && target.isNotEmpty) {
      final uri = Uri.parse(target);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = imageUrl;
    final hasAction = actionUrl != null && actionUrl!.isNotEmpty;

    return AppDialog(
      type: AppDialogType.info,
      icon: TablerIcons.speakerphone,
      localized: true,
      title: title,
      description: body,
      illustration: img == null || img.isEmpty
          ? null
          : AppImage(
              urlImg: img,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: const SizedBox.shrink(),
            ),
      cancelText: hasAction ? AppStrings.close : null,
      confirmText: hasAction ? AppStrings.next : AppStrings.close,
      onConfirm: hasAction ? _handleAction : null,
    );
  }
}
