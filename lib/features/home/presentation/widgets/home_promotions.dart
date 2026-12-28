import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_motion_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import '../../data/models/promo_model.dart';
import '../home_cubit.dart';
import '../home_state.dart';
import 'promo_card.dart';

class HomePromotions extends StatelessWidget {
  const HomePromotions({super.key});

  static const _preview = kDebugMode
      ? String.fromEnvironment('KAZMO_PROMO_PREVIEW')
      : '';

  static final List<PromoModel> _samples = _decodeSamples();

  static List<PromoModel> _decodeSamples() {
    if (_preview.isEmpty) return const <PromoModel>[];
    try {
      final decoded = jsonDecode(_preview);
      if (decoded is! List) return const <PromoModel>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => PromoModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } on Object {
      return const <PromoModel>[];
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocSelector<HomeCubit, HomeState, List<PromoModel>>(
        selector: (state) => state.promotions,
        builder: (context, items) {
          final visible = [
            ..._samples.where((item) => !item.isExpired),
            ...items.where((item) => !item.isExpired),
          ];
          if (visible.isEmpty) return const SizedBox.shrink();
          return _Slides(
            key: ValueKey(Object.hashAll(visible)),
            items: visible,
          );
        },
      );
}

class _Slides extends StatefulWidget {
  const _Slides({super.key, required this.items});
  final List<PromoModel> items;

  @override
  State<_Slides> createState() => _SlidesState();
}

class _SlidesState extends State<_Slides> with WidgetsBindingObserver {
  final _pages = PageController(keepPage: false);
  Timer? _timer;
  int _index = 0;
  bool _auto = false;
  bool _isResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isResumed = state == AppLifecycleState.resumed;
    if (_isResumed) {
      _schedule();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auto =
        widget.items.length > 1 &&
        ModalRoute.isCurrentOf(context) != false &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_auto || !_isResumed) return;
    _timer = Timer(AppMotionTokens.promoInterval, () {
      if (!mounted || !_pages.hasClients) return;
      if (!_pages.position.isScrollingNotifier.value) {
        unawaited(
          _pages.animateToPage(
            (_index + 1) % widget.items.length,
            duration: AppMotionTokens.standard,
            curve: AppMotionTokens.standardCurve,
          ),
        );
      }
      _schedule();
    });
  }

  void _handlePromoTap(PromoModel promo) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final loungeId = promo.loungeId?.trim();
    if (loungeId != null && loungeId.isNotEmpty) {
      unawaited(
        router.pushNamed(
          RouterKeys.loungeDetails,
          extra: <String, dynamic>{'loungeId': loungeId},
        ),
      );
      return;
    }
    final deepLink = promo.deepLink?.trim();
    if (deepLink != null && deepLink.startsWith('/')) {
      if (deepLink == RouterKeys.tournaments) {
        unawaited(router.pushNamed(RouterKeys.tournaments));
      } else if (deepLink == RouterKeys.search) {
        unawaited(router.pushNamed(RouterKeys.search));
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacingTokens.s12),
      child: Column(
        children: [
          SizedBox(
            height:
                AppComponentTokens.promoBannerHeight * scale.clamp(1.0, 3.0),
            child: Listener(
              onPointerDown: (_) => _timer?.cancel(),
              onPointerUp: (_) => _schedule(),
              onPointerCancel: (_) => _schedule(),
              child: PageView.builder(
                controller: _pages,
                itemCount: widget.items.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final promo = widget.items[i];
                  return Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacingTokens.s16,
                    ),
                    child: PromoCard(
                      promo: promo,
                      onTap: () => _handlePromoTap(promo),
                    ),
                  );
                },
              ),
            ),
          ),
          if (widget.items.length > 1) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacingTokens.s4,
              runSpacing: AppSpacingTokens.s4,
              children: [
                for (var i = 0; i < widget.items.length; i++)
                  Container(
                    height: AppSpacingTokens.s4,
                    width: i == _index
                        ? AppSpacingTokens.s16
                        : AppSpacingTokens.s8,
                    decoration: BoxDecoration(
                      color: i == _index ? tokens.accent : tokens.borderStrong,
                      borderRadius: AppRadiusTokens.pillBorderRadius,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
