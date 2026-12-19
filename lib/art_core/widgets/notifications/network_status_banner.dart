import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_motion_tokens.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/services/network_connectivity_service.dart';

class NetworkStatusWrapper extends StatefulWidget {
  final Widget child;

  const NetworkStatusWrapper({super.key, required this.child});

  @override
  State<NetworkStatusWrapper> createState() => _NetworkStatusWrapperState();
}

class _NetworkStatusWrapperState extends State<NetworkStatusWrapper> {
  bool _wasOffline = false;
  bool _showRestoredBanner = false;
  Timer? _restoredTimer;

  @override
  void initState() {
    super.initState();
    NetworkConnectivityService().isConnectedNotifier.addListener(
      _onConnectivityChanged,
    );
  }

  @override
  void dispose() {
    NetworkConnectivityService().isConnectedNotifier.removeListener(
      _onConnectivityChanged,
    );
    _restoredTimer?.cancel();
    super.dispose();
  }

  void _onConnectivityChanged() {
    final isConnected = NetworkConnectivityService().isConnectedNotifier.value;
    if (!isConnected) {
      setState(() {
        _wasOffline = true;
        _showRestoredBanner = false;
      });
      _restoredTimer?.cancel();
    } else if (_wasOffline) {
      setState(() {
        _wasOffline = false;
        _showRestoredBanner = true;
      });
      _restoredTimer?.cancel();
      _restoredTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _showRestoredBanner = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: NetworkConnectivityService().isConnectedNotifier,
      builder: (context, isConnected, _) {
        final isOffline = !isConnected;
        final showBanner = isOffline || _showRestoredBanner;
        final bannerColor = isOffline ? colors.danger : colors.success;

        return Column(
          children: [
            if (showBanner)
              Material(
                color: Colors.transparent,
                elevation: 6,
                child: AnimatedContainer(
                  duration: AppMotionTokens.resolveDuration(
                    context,
                    AppMotionTokens.standard,
                  ),
                  padding: EdgeInsets.only(
                    top:
                        MediaQuery.of(context).padding.top +
                        AppComponentTokens.extent6,
                    bottom: AppSpacingTokens.s8,
                    left: AppSpacingTokens.s16,
                    right: AppSpacingTokens.s16,
                  ),
                  decoration: BoxDecoration(
                    color: bannerColor.withAlpha((255 * 0.92).round()),
                    boxShadow: AppElevationTokens.shadowBar(
                      Theme.of(context).brightness,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FirstLineIcon(
                        extent: 18,
                        variant: AppTextVariant.label,
                        child: Icon(
                          isOffline ? TablerIcons.wifi_off : TablerIcons.wifi,
                          color: colors.onAccent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s8),
                      Flexible(
                        child: AppText(
                          text: isOffline
                              ? AppStrings.noInternetConnection.tr()
                              : AppStrings.internetRestored.tr(),
                          color: Colors.white,
                          variant: AppTextVariant.label,
                          fontWeight: FontWeight.bold,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: showBanner,
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }
}
