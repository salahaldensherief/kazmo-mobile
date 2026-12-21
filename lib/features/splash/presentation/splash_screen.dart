import 'dart:async';
import 'dart:developer' as dev;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/features/splash/presentation/kazmo_splash_lockup.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/features/app_status/domain/entities/app_status_type.dart';
import 'package:playspot/features/app_status/presentation/cubit/app_status_cubit.dart';
import 'package:playspot/features/app_status/presentation/widgets/soft_update_dialog.dart';
import 'package:playspot/features/auth/domain/repositories/auth_repository.dart';

import '../../../core/cache/caching_key.dart';
import '../../../core/cache/preference_manager.dart';
import '../../../core/services/location_service.dart';

class SplashScreen extends StatefulWidget {
  final bool isRelaunch;

  const SplashScreen({super.key, this.isRelaunch = false});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _revealController;

  @override
  void initState() {
    super.initState();

    _safeRemoveNativeSplash();

    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    unawaited(_handleInitialization(_playReveal()));
  }

  Future<void> _playReveal() async {
    // Startup work can delay the first rendered frame. Never let a wall-clock
    // timer navigate away before the visible reveal has finished.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _revealController.value = 1;
      return;
    }
    try {
      await _revealController.forward().orCancel;
    } on TickerCanceled {
      // Disposed while another route took over.
    }
  }

  Future<void> _handleInitialization(Future<void> reveal) async {
    if (widget.isRelaunch) {
      await reveal;
      if (!mounted) return;
      final authRepo = sl<AuthRepository>();
      final user = authRepo.getCurrentUser();
      final pref = sl<PreferenceManager>();
      if (user != null) {
        context.goNamed(RouterKeys.home, extra: 0);
      } else if (pref.isFirstTime()) {
        context.goNamed(RouterKeys.onboarding);
      } else {
        context.goNamed(RouterKeys.signIn);
      }
      return;
    }

    unawaited(_fetchUserLocation());
    final minDisplayFuture = Future.wait<void>([
      reveal,
      Future<void>.delayed(const Duration(milliseconds: 1100)),
    ]);

    final appStatusCubit = sl<AppStatusCubit>();
    final statusTypeFuture = appStatusCubit.checkAndListen().timeout(
      const Duration(seconds: 4),
      onTimeout: () => AppStatusType.normal,
    );

    final results = await Future.wait([minDisplayFuture, statusTypeFuture]);
    final statusType = results[1] as AppStatusType;

    if (!mounted) return;

    if (statusType == AppStatusType.maintenance) {
      context.goNamed(
        RouterKeys.maintenance,
        extra: appStatusCubit.state.statusEntity,
      );
      return;
    }

    if (statusType == AppStatusType.forceUpdate) {
      context.goNamed(
        RouterKeys.forceUpdate,
        extra: {
          'entity': appStatusCubit.state.statusEntity,
          'version': appStatusCubit.state.currentAppVersion,
        },
      );
      return;
    }

    if (statusType == AppStatusType.softUpdate) {
      await SoftUpdateDialog.show(
        context,
        statusEntity: appStatusCubit.state.statusEntity,
        onDismiss: () => appStatusCubit.dismissSoftUpdate(),
      );
    }

    if (!mounted) return;

    final authRepo = sl<AuthRepository>();
    final user = authRepo.getCurrentUser();
    final pref = sl<PreferenceManager>();

    if (user != null) {
      context.goNamed(RouterKeys.home);
    } else if (pref.isFirstTime()) {
      context.goNamed(RouterKeys.onboarding);
    } else {
      context.goNamed(RouterKeys.signIn);
    }
  }

  Future<void> _fetchUserLocation() async {
    try {
      final locationService = sl<LocationService>();
      final permission = await locationService.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final position = await locationService.getCurrentLocation();
        if (position != null) {
          final pref = sl<PreferenceManager>();
          await pref.saveCoordinates(position.latitude, position.longitude);

          final address = await locationService.getAddressFromLatLng(
            position.latitude,
            position.longitude,
          );
          if (address != null) {
            await pref.saveValue(CachingKey.currentAddress, address);
          }
        }
      }
    } on Object catch (e) {
      dev.log("SPLASH_LOCATION_FETCH_ERROR: $e");
    }
  }

  void _safeRemoveNativeSplash() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final size = View.of(context).physicalSize;
      if (size.width > 0 && size.height > 0) {
        FlutterNativeSplash.remove();
      } else {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            FlutterNativeSplash.remove();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Cold launch matches the OS launch surface; relaunch after a theme or
    // locale change renders directly in the user's selected app brightness.
    final brightness = widget.isRelaunch
        ? Theme.of(context).brightness
        : MediaQuery.platformBrightnessOf(context);
    final tokens = brightness == Brightness.dark
        ? AppColorTokens.dark
        : AppColorTokens.light;

    return Directionality(
      textDirection: ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: Theme(
          data: Theme.of(
            context,
          ).copyWith(brightness: brightness, extensions: [tokens]),
          child: Center(child: KazmoSplashLockup(animation: _revealController)),
        ),
      ),
    );
  }
}
