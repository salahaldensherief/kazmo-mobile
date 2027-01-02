import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/layout/app_loader.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/layout/safe_bottom_spacer.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

import '../data/models/notification_model.dart';
import 'notification_target.dart';
import 'notifications_cubit.dart';
import 'notifications_state.dart';
import 'widgets/notification_item.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
        context.read<NotificationsCubit>().loadNotifications(lang);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (maxScroll - currentScroll <= 200) {
      final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
      context.read<NotificationsCubit>().loadMoreNotifications(lang);
    }
  }

  Future<void> _handleNotificationTap(NotificationModel notification) async {
    context.read<NotificationsCubit>().markAsRead(notification.id);

    final data = notification.data ?? {};
    final type = notification.type;

    if (type == NotificationType.booking) {
      if (data['event'] == 'waitlist_available') {
        final loungeId = notificationTarget(data, const [
          'lounge_id',
          'loungeId',
        ]);
        if (loungeId.isNotEmpty) {
          await context.pushNamed(
            RouterKeys.loungeDetails,
            extra: {'loungeId': loungeId},
          );
        } else {
          context.goNamed(RouterKeys.home, extra: 1);
        }
        return;
      }
      final bookingId = _extractBookingId(
        data,
        '${notification.body} ${notification.title}',
      );
      final textToCheck =
          '${notification.title} ${notification.body} ${data['type']} ${data['status']} ${data['action']}'
              .toLowerCase();
      final isCancelled =
          textToCheck.contains('cancel') ||
          textToCheck.contains('reject') ||
          textToCheck.contains('declin') ||
          textToCheck.contains('إلغاء') ||
          textToCheck.contains('ملغ') ||
          textToCheck.contains('رفض');
      final initialTab = isCancelled ? 2 : null;

      if (bookingId.isNotEmpty) {
        await context.pushNamed(
          RouterKeys.bookingDetails,
          pathParameters: {'id': bookingId},
          extra: {'initialTab': initialTab},
        );
      } else {
        context.goNamed(RouterKeys.home, extra: 1);
      }
    } else if (type == NotificationType.offer) {
      final promoCode = _extractPromoCode(data);
      if (promoCode.isNotEmpty) {
        try {
          await Clipboard.setData(ClipboardData(text: promoCode));
          if (!mounted) return;
          GameHudToast.show(
            context,
            AppStrings.promoCodeCopied.tr(args: [promoCode]),
            type: ToastType.success,
          );
        } on PlatformException {
          if (!mounted) return;
          GameHudToast.show(
            context,
            AppStrings.somethingWentWrong.tr(),
            type: ToastType.error,
          );
        }
      }
      if (mounted) await context.pushNamed(RouterKeys.myVouchers);
    } else if (type == NotificationType.loyalty) {
      await context.pushNamed(RouterKeys.redeemPoints);
    } else if (type == NotificationType.tournament) {
      final tournamentId = _extractTournamentId(data, notification.body);
      if (tournamentId.isNotEmpty) {
        await context.pushNamed(
          RouterKeys.tournamentDetails,
          pathParameters: {'id': tournamentId},
        );
      } else {
        await context.pushNamed(RouterKeys.tournaments);
      }
    } else if (type == NotificationType.canteen ||
        type == NotificationType.staff) {
      final bookingId = _extractBookingId(
        data,
        '${notification.body} ${notification.title}',
      );
      if (bookingId.isNotEmpty) {
        await context.pushNamed(RouterKeys.activeSession, extra: bookingId);
      } else {
        context.goNamed(RouterKeys.home, extra: 1);
      }
    } else if (type == NotificationType.kyc ||
        type == NotificationType.system) {
      // System & KYC notifications are informational; already marked read.
      return;
    } else {
      context.goNamed(RouterKeys.home, extra: 1);
    }
  }

  String _extractTournamentId(Map<String, dynamic> data, String textFallback) =>
      notificationTarget(data, const [
        'tournament_id',
        'tournamentId',
        'entity_id',
        'target_id',
        'id',
      ], textFallback);

  String _extractBookingId(Map<String, dynamic> data, String textFallback) =>
      notificationTarget(data, const [
        'booking_id',
        'bookingId',
        'target_id',
        'reference_id',
        'entity_id',
        'id',
      ], textFallback);

  String _extractPromoCode(Map<String, dynamic> data) {
    const possibleKeys = ['promo_code', 'code', 'promoCode', 'coupon'];
    for (final key in possibleKeys) {
      final raw = data[key];
      if (raw is! String && raw is! int) continue;
      final val = raw.toString().trim();
      if (val.isNotEmpty && val.toLowerCase() != 'null') return val;
    }
    return '';
  }

  Future<void> _onRefresh() async {
    final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    await context.read<NotificationsCubit>().refreshNotifications(lang);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            BlocBuilder<NotificationsCubit, NotificationsState>(
              buildWhen: (prev, curr) =>
                  prev.status != curr.status ||
                  prev.unreadCount != curr.unreadCount ||
                  prev.notifications.isEmpty != curr.notifications.isEmpty,
              builder: (context, state) {
                final showReadAll =
                    state.status != NotificationsStatus.loading &&
                    state.notifications.isNotEmpty &&
                    state.unreadCount > 0;
                return KazmoAppBar(
                  title: AppStrings.notifications.tr(),
                  end: showReadAll
                      ? AppButton(
                          variant: AppButtonVariant.ghost,
                          size: AppButtonSize.compact,
                          content: ButtonContent(
                            label: AppStrings.markAllAsRead.tr(),
                          ),
                          behavior: ButtonBehavior.tap(
                            isEnabled: true,
                            onTap: () => context
                                .read<NotificationsCubit>()
                                .markAllAsRead(),
                          ),
                        )
                      : null,
                );
              },
            ),
            Expanded(
              child: BlocListener<NotificationsCubit, NotificationsState>(
                listenWhen: (previous, current) =>
                    current.errorMessage != null &&
                    (previous.errorMessage != current.errorMessage ||
                        (previous.status != current.status &&
                            current.status == NotificationsStatus.error)),
                listener: (context, state) {
                  final err = state.errorMessage;
                  if (err != null && err.isNotEmpty) {
                    GameHudToast.show(context, err, type: ToastType.error);
                  }
                },
                child: BlocBuilder<NotificationsCubit, NotificationsState>(
                  buildWhen: (previous, current) =>
                      previous.status != current.status ||
                      previous.notifications != current.notifications ||
                      previous.isLoadingMore != current.isLoadingMore ||
                      previous.hasMore != current.hasMore,
                  builder: (context, state) {
                    if (state.status == NotificationsStatus.loading &&
                        state.notifications.isEmpty) {
                      return const SingleChildScrollView(
                        padding: EdgeInsets.all(AppSpacingTokens.s16),
                        child: KazmoSkeleton(
                          variant: KazmoSkeletonVariant.list,
                          rows: 3,
                        ),
                      );
                    }

                    if (state.status == NotificationsStatus.error &&
                        state.notifications.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s16),
                        child: AppStateView.error(
                          title:
                              state.errorMessage ??
                              AppStrings.somethingWentWrong.tr(),
                          onRetry: _onRefresh,
                        ),
                      );
                    }

                    if (state.notifications.isEmpty) {
                      return AppRefreshIndicator(
                        onRefresh: _onRefresh,
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacingTokens.s16,
                                    ),
                                    child: Center(
                                      child: AppStateView.empty(
                                        title: AppStrings.noNotificationsYet
                                            .tr(),
                                        subtitle: AppStrings.noNotificationsDesc
                                            .tr(),
                                        icon: TablerIcons.bell_off,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        ),
                      );
                    }

                    final groupedRows = _groupNotifications(
                      state.notifications,
                    );

                    return AppRefreshIndicator(
                      onRefresh: _onRefresh,
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.all(AppSpacingTokens.s16),
                        itemCount:
                            groupedRows.length +
                            (state.isLoadingMore ? 1 : 0) +
                            1,
                        itemBuilder: (context, index) {
                          if (index < groupedRows.length) {
                            final row = groupedRows[index];
                            if (row is String) {
                              return Padding(
                                padding: EdgeInsetsDirectional.only(
                                  top: index == 0 ? 0 : AppSpacingTokens.s16,
                                  bottom: AppSpacingTokens.s8,
                                ),
                                child: AppText(
                                  text: row,
                                  variant: AppTextVariant.overline,
                                  color: tokens.inkMuted,
                                ),
                              );
                            }
                            final notification = row as NotificationModel;
                            return NotificationItem(
                              notification: notification,
                              onTap: () => _handleNotificationTap(notification),
                            );
                          }

                          if (index == groupedRows.length &&
                              state.isLoadingMore) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacingTokens.s16,
                              ),
                              child: Center(
                                child: AppLoader(
                                  size: 24,
                                  strokeWidth: 2.5,
                                  color: tokens.accent,
                                ),
                              ),
                            );
                          }

                          return const SafeBottomSpacer();
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Object> _groupNotifications(List<NotificationModel> notifications) {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final yesterdayItems = <NotificationModel>[];
    final todayItems = <NotificationModel>[];
    final earlierItems = <NotificationModel>[];
    for (final item in notifications) {
      final d = item.createdAt.toLocal();
      if (d.year == now.year && d.month == now.month && d.day == now.day) {
        todayItems.add(item);
      } else if (DateUtils.isSameDay(d, yesterday)) {
        yesterdayItems.add(item);
      } else {
        earlierItems.add(item);
      }
    }
    return <Object>[
      if (todayItems.isNotEmpty) ...[
        AppStrings.today.tr().toUpperCase(),
        ...todayItems,
      ],
      if (yesterdayItems.isNotEmpty) ...[
        AppStrings.notificationYesterday.tr().toUpperCase(),
        ...yesterdayItems,
      ],
      if (earlierItems.isNotEmpty) ...[
        AppStrings.earlier.tr().toUpperCase(),
        ...earlierItems,
      ],
    ];
  }
}
