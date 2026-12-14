import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/home/domain/repositories/home_repository.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import 'package:playspot/features/lounge_details/domain/repositories/lounge_details_repository.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/room_details_view.dart';

/// Room details deep-link screen: loads the room and its lounge, seeds the
/// shared lounge cubit and renders the KAZMO room page.
class RoomDetailsScreen extends StatefulWidget {
  final String roomId;
  const RoomDetailsScreen({super.key, required this.roomId});

  @override
  State<RoomDetailsScreen> createState() => _RoomDetailsScreenState();
}

class _RoomDetailsScreenState extends State<RoomDetailsScreen> {
  bool _isLoading = true;
  String? _error;
  LoungeModel? _lounge;
  RoomModel? _room;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final roomRes = await sl<LoungeDetailsRepository>().getRoomById(
      widget.roomId,
    );
    if (!mounted) return;
    await roomRes.fold<Future<void>>(
      (failure) async => _showError(failure.message),
      (room) async {
        if (room == null) {
          _showError(AppStrings.roomNotFound.tr());
          return;
        }
        final loungeRes = await sl<HomeRepository>().getLoungeById(
          room.loungeId,
        );
        if (!mounted) return;
        loungeRes.fold((failure) => _showError(failure.message), (lounge) {
          if (lounge == null) {
            _showError(AppStrings.loungeNotFound.tr());
            return;
          }
          context.read<LoungeDetailsCubit>().init(lounge);
          setState(() {
            _lounge = lounge;
            _room = room;
            _isLoading = false;
          });
        });
      },
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _isLoading = false;
    });
  }

  void _selectRoom() {
    final lounge = _lounge;
    if (lounge == null) return;
    context.pushReplacementNamed(
      RouterKeys.loungeDetails,
      extra: {'lounge': lounge, 'loungeId': lounge.id},
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final lounge = _lounge;
    final room = _room;
    final error = _error;

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        top: false,
        bottom: false,
        child: switch ((error, _isLoading, lounge, room)) {
          (final failure?, _, _, _) => _StateShell(
            child: KazmoErrorState(
              title: AppStrings.somethingWentWrong,
              subtitle: failure,
              onRetry: _loadData,
            ),
          ),
          (_, true, _, _) => const _StateShell(
            child: Padding(
              padding: EdgeInsets.all(AppSpacingTokens.s16),
              child: KazmoSkeleton(variant: KazmoSkeletonVariant.page),
            ),
          ),
          (_, _, final loadedLounge?, final loadedRoom?) => RoomDetailsView(
            lounge: loadedLounge,
            room: loadedRoom,
            onSelectRoom: _selectRoom,
          ),
          _ => const _StateShell(
            child: KazmoErrorState(title: AppStrings.somethingWentWrong),
          ),
        },
      ),
    );
  }
}

class _StateShell extends StatelessWidget {
  final Widget child;

  const _StateShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          KazmoAppBar(
            title: AppStrings.loungeVenue.tr(),
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
