import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import '../lounge_details_cubit.dart';
import '../lounge_details_state.dart';
import 'lounge_details_bottom_bar.dart';

class LoungeBookingAction extends StatelessWidget {
  final double panelHeight;
  final LoungeModel? initialLounge;
  final ValueListenable<int>? openMenuSignal;
  final bool showSecondaryExtrasButton;
  final bool autoPromptExtrasOnContinue;

  const LoungeBookingAction({
    super.key,
    required this.panelHeight,
    this.initialLounge,
    this.openMenuSignal,
    this.showSecondaryExtrasButton = true,
    this.autoPromptExtrasOnContinue = false,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
        buildWhen: (a, b) => a.lounge != b.lounge,
        builder: (context, state) {
          final lounge = state.lounge ?? initialLounge;
          return lounge == null
              ? const SizedBox.shrink()
              : LoungeDetailsBottomBar(
                  lounge: lounge,
                  panelHeight: panelHeight,
                  openMenuSignal: openMenuSignal,
                  showSecondaryExtrasButton: showSecondaryExtrasButton,
                  autoPromptExtrasOnContinue: autoPromptExtrasOnContinue,
                );
        },
      );
}
