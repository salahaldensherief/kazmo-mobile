import 'dart:async';
import 'dart:developer' as dev;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/features/splash/presentation/kazmo_splash_lockup.dart';
import 'package:kazmo/core/di.dart';
import 'package:kazmo/features/app_status/domain/entities/app_status_type.dart';
import 'package:kazmo/features/app_status/presentation/cubit/app_status_cubit.dart';
import 'package:kazmo/features/app_status/presentation/widgets/soft_update_dialog.dart';
import 'package:kazmo/features/auth/domain/repositories/auth_repository.dart';

import '../../../core/cache/caching_key.dart';
import '../../../core/cache/preference_manager.dart';
import '../../../core/services/location_service.dart';

class SplashScreen extends StatefulWidget {
  final bool isRelaunch;
  final VoidCallback? onRevealComplete;

  const SplashScreen({
    super.key,
    this.isRelaunch = false,
    this.onRevealComplete,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Duration _revealDuration = Duration(milliseconds: 1750);
  // Clamp each frame step so a cold-start JIT/GC stall on the main thread
  // cannot swallow the 1.75s reveal animation in a single jump.
  static const Duration _maxFrameDelta = Duration(milliseconds: 50);

  late final AnimationController _revealController;
  Ticker? _revealTicker;

  @override
  void initState() {
    super.initState();

    _revealController = AnimationController(
      vsync: this,
      duration: _revealDuration,
    );

    unawaited(_handleInitialization(_playReveal()));
  }

  Future<void> _playReveal() async {
    // 1. Paint frame 0 (static KAZMO wordmark matching the native splash).
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    // 2. Dismiss the preserved native splash only once frame 0 is on screen,
    //    then wait one settled frame so the animation starts visibly in view.
    if (!widget.isRelaunch) {
      await _removeNativeSplashAndSettle();
      if (!mounted) return;
    }

    if (MediaQuery.disableAnimationsOf(context)) {
      _revealController.value = 1;
      return;
    }

    final completer = Completer<void>();
    Duration? lastElapsed;
    var accumulatedMs = 0.0;
    final totalMs = _revealDuration.inMilliseconds.toDouble();

    final ticker = createTicker((elapsed) {
      if (!mounted) {
        _revealTicker?.stop();
        if (!completer.isCompleted) completer.complete();
        return;
      }
      final previous = lastElapsed;
      final rawDelta = previous == null ? Duration.zero : elapsed - previous;
      lastElapsed = elapsed;

      final clampedMs = rawDelta > _maxFrameDelta
          ? _maxFrameDelta.inMilliseconds.toDouble()
          : rawDelta.inMilliseconds.toDouble();
      accumulatedMs = (accumulatedMs + clampedMs).clamp(0.0, totalMs);
      _revealController.value = accumulatedMs / totalMs;

      if (accumulatedMs >= totalMs) {
        _revealTicker?.stop();
        if (!completer.isCompleted) completer.complete();
      }
    });
    _revealTicker = ticker;
    unawaited(ticker.start());
    await completer.future;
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

    final appStatusCubit = sl<AppStatusCubit>();
    final statusTypeFuture = appStatusCubit.checkAndListen().timeout(
      const Duration(seconds: 4),
      onTimeout: () => AppStatusType.normal,
    );

    await reveal;
    // Start deferred plugin/location services only after the reveal animation
    // completes so cold-start channel bursts never stall splash frames.
    widget.onRevealComplete?.call();
    unawaited(_fetchUserLocation());

    final statusType = await statusTypeFuture;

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

  Future<void> _removeNativeSplashAndSettle() async {
    if (!mounted) return;
    final size = View.of(context).physicalSize;
    if (size.width <= 0 || size.height <= 0) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
    }
    if (!kIsWeb) {
      try {
        FlutterNativeSplash.remove();
      } on Object catch (_) {}
    }
    await WidgetsBinding.instance.endOfFrame;
  }

  @override
  void dispose() {
    _revealTicker?.dispose();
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
