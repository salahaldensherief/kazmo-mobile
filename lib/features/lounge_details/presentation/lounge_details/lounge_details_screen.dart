import 'package:flutter/material.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'lounge_details_screen_state.dart';

/// Lounge details route entry point. The KAZMO hero, facts, date strip, room
/// list and booking footer are composed by `LoungeDetailsContent`.
class LoungeDetailsScreen extends StatefulWidget {
  final LoungeModel? lounge;
  final String? loungeId;
  final String? heroTag;
  const LoungeDetailsScreen({
    super.key,
    this.lounge,
    this.loungeId,
    this.heroTag,
  });
  @override
  State<LoungeDetailsScreen> createState() => LoungeDetailsScreenState();
}
