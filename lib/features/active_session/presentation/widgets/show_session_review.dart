import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../art_core/router/router_keys.dart';
import '../../../../art_core/widgets/layout/app_bottom_sheet.dart';
import '../../domain/entities/active_session.dart';
import '../active_session_cubit.dart';
import 'lounge_review_bottom_sheet.dart';

Future<void> showSessionReview(
  BuildContext context,
  ActiveSession session,
) async {
  final cubit = context.read<ActiveSessionCubit>();
  final router = GoRouter.maybeOf(context);
  final origin = router?.state;
  final submitted = await AppBottomSheet.show<bool>(
    context: context,
    enableDrag: false,
    isDismissible: false,
    child: LoungeReviewBottomSheet(
      loungeName: session.loungeName.isNotEmpty
          ? session.loungeName
          : session.roomName,
      onSubmit: (rating, comment) => cubit.submitReview(
        rating: rating,
        comment: comment,
        reviewSession: session,
      ),
    ),
  );
  if (submitted != true ||
      !context.mounted ||
      router == null ||
      origin == null ||
      cubit.isClosed) {
    return;
  }
  if (origin.name == RouterKeys.activeSession &&
      router.state.pageKey == origin.pageKey &&
      router.state.name == origin.name &&
      cubit.state.session == null &&
      cubit.state.completedSession == null) {
    router.goNamed(RouterKeys.home, extra: 1);
  }
}
