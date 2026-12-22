import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';

import '../../../core/utils/booking_error_formatter.dart';
import 'booking_cubit.dart';
import 'booking_state.dart';
import 'widgets/booking_body.dart';

class BookingScreen extends StatefulWidget {
  final BookingDetailsParams params;

  const BookingScreen({super.key, required this.params});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<BookingCubit>().refreshAvailability();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocListener<BookingCubit, BookingState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == BookingStatus.error,
      listener: (context, state) {
        final rawError = state.errorMessage;
        if (rawError == null) return;
        final isEnglish = context.locale.languageCode == 'en';
        GameHudToast.show(context, switch (rawError) {
          'OPEN_TIME_BOOKING_FAILED' => AppStrings.openTimeBookingFailed.tr(),
          'OPEN_TIME_UNAVAILABLE' => AppStrings.openTimeUnavailable.tr(),
          _ => getBookingErrorMessage(rawError, isEnglish),
        }, type: ToastType.error);
      },
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              KazmoAppBar(title: _title(context)),
              Expanded(child: BookingBody(params: widget.params)),
            ],
          ),
        ),
      ),
    );
  }

  String _title(BuildContext context) {
    final rooms = widget.params.rooms;
    if (rooms.length > 1) {
      return AppStrings.bookRoomsCount.tr(args: [rooms.length.toString()]);
    }
    final isArabic = context.locale.languageCode == 'ar';
    final roomTitle = rooms.isEmpty
        ? ''
        : rooms.first.getDisplayTitle(isArabic);
    final base = AppStrings.book.tr();
    return roomTitle.isEmpty ? base : '$base $roomTitle';
  }
}
