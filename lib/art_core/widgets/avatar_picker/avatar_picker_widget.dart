import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../images/app_images.dart';
import '../images/x_file_image.dart';

class AvatarPickerWidget extends StatelessWidget {
  final XFile? avatarFile;
  final String? imageUrl;
  final String? initials;
  final bool showChangePhotoPill;
  final VoidCallback onTap;
  final double radius;

  const AvatarPickerWidget({
    super.key,
    required this.avatarFile,
    this.imageUrl,
    this.initials,
    this.showChangePhotoPill = false,
    required this.onTap,
    this.radius = 38,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final file = avatarFile;
    final trimmedUrl = imageUrl?.trim();
    final hasRemoteImage = trimmedUrl != null && trimmedUrl.isNotEmpty;
    final cleanInitials = initials?.trim();

    if (showChangePhotoPill) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: radius * AppComponentTokens.extent2,
              height: radius * AppComponentTokens.extent2,
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: file != null
                  ? ClipOval(
                      child: XFileImage(
                        file: file,
                        width: radius * AppComponentTokens.extent2,
                        height: radius * AppComponentTokens.extent2,
                        fit: BoxFit.cover,
                      ),
                    )
                  : hasRemoteImage
                  ? AppImage(
                      urlImg: trimmedUrl,
                      width: radius * AppComponentTokens.extent2,
                      height: radius * AppComponentTokens.extent2,
                      fit: BoxFit.cover,
                      boxShape: BoxShape.circle,
                    )
                  : (cleanInitials != null && cleanInitials.isNotEmpty)
                  ? AppText(
                      text: cleanInitials,
                      color: colors.onAccent,
                      variant: AppTextVariant.heading,
                      fontWeight: FontWeight.w700,
                    )
                  : Icon(
                      Icons.person_rounded,
                      size: (radius * 0.92),
                      color: colors.onAccent,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
            child: PlaySpotStatusPill(
              label: AppStrings.changePhoto.tr(),
              foregroundColor: colors.isDark
                  ? colors.secondaryAccent
                  : colors.accent,
              backgroundColor: colors.accentSoft,
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: AlignmentDirectional.bottomEnd,
        children: [
          Container(
            width: radius * AppComponentTokens.extent2,
            height: radius * AppComponentTokens.extent2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.accentSoft,
              border: Border.all(
                color: colors.isDark ? colors.secondaryAccent : colors.accent,
                width: 1.5,
              ),
            ),
            child: file != null
                ? ClipOval(
                    child: XFileImage(
                      file: file,
                      width: radius * AppComponentTokens.extent2,
                      height: radius * AppComponentTokens.extent2,
                      fit: BoxFit.cover,
                    ),
                  )
                : hasRemoteImage
                ? AppImage(
                    urlImg: trimmedUrl,
                    width: radius * AppComponentTokens.extent2,
                    height: radius * AppComponentTokens.extent2,
                    fit: BoxFit.cover,
                    boxShape: BoxShape.circle,
                  )
                : Icon(
                    Icons.add_rounded,
                    size: AppComponentTokens.extent24,
                    color: colors.isDark
                        ? colors.secondaryAccent
                        : colors.accent,
                  ),
          ),
          PositionedDirectional(
            bottom: -AppComponentTokens.extent2,
            end: -AppComponentTokens.extent2,
            child: Container(
              width: AppComponentTokens.extent24,
              height: AppComponentTokens.extent24,
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surface, width: 2),
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                color: colors.onAccent,
                size: AppComponentTokens.extent12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
