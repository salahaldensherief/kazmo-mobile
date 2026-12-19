import 'package:playspot/art_core/widgets/layout/app_dialog.dart';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../art_core/app_strings.dart';
import '../../domain/entities/app_status_entity.dart';

class SoftUpdateDialog extends StatelessWidget {
  final AppStatusEntity? statusEntity;
  final VoidCallback onDismiss;

  const SoftUpdateDialog({
    super.key,
    this.statusEntity,
    required this.onDismiss,
  });

  static Future<void> show(
    BuildContext context, {
    AppStatusEntity? statusEntity,
    required VoidCallback onDismiss,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) =>
          SoftUpdateDialog(statusEntity: statusEntity, onDismiss: onDismiss),
    );
  }

  Future<void> _openStore() async {
    String? url;
    if (!kIsWeb && Platform.isAndroid) {
      url =
          statusEntity?.storeUrlAndroid ??
          'https://play.google.com/store/apps/details?id=com.playspot.app';
    } else if (!kIsWeb && Platform.isIOS) {
      url =
          statusEntity?.storeUrlIos ??
          'https://apps.apple.com/app/playspot/id123456789';
    } else {
      url = statusEntity?.storeUrlAndroid;
    }

    if (url != null && url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = AppStrings.newUpdateAvailableTitle.tr();
    final localizedMessage = statusEntity?.updateMessageFor(
      context.locale.languageCode,
    );
    final message = localizedMessage != null && localizedMessage.isNotEmpty
        ? localizedMessage
        : AppStrings.newUpdateAvailableDesc.tr();

    return AppDialog(
      type: AppDialogType.info,
      icon: Icons.system_update_rounded,
      localized: true,
      title: title,
      description: message,
      cancelText: AppStrings.later,
      confirmText: AppStrings.updateNow,
      onCancel: onDismiss,
      onConfirm: _openStore,
    );
  }
}
