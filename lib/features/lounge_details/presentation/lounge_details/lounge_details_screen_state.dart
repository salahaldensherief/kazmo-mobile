import 'package:kazmo/art_core/presentation/refresh_on_resume.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import 'package:kazmo/core/responsive/app_breakpoints.dart';
import 'lounge_details_screen.dart';
import 'lounge_details_cubit.dart';
import 'widgets/lounge_details_content.dart';

class LoungeDetailsScreenState extends State<LoungeDetailsScreen>
    with WidgetsBindingObserver, RefreshOnResume<LoungeDetailsScreen> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    final lounge = widget.lounge;
    final id = widget.loungeId;
    final cubit = context.read<LoungeDetailsCubit>();
    if (lounge != null) {
      cubit.init(lounge);
    } else if (id != null && id.isNotEmpty) {
      cubit.initById(id);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void refreshAfterResume() {
    final cubit = context.read<LoungeDetailsCubit>();
    final id = cubit.state.lounge?.id ?? widget.loungeId;
    if (id != null && id.isNotEmpty) cubit.getLoungeDetails(id);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: PlaySpotColors.of(context).canvas,
      body: SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppBreakpoints.isMobileWidth(constraints.maxWidth)
                    ? constraints.maxWidth
                    : 840,
              ),
              child: RepaintBoundary(
                child: LoungeDetailsContent(
                  initialLounge: widget.lounge,
                  loungeId: widget.loungeId,
                  heroTag: widget.heroTag,
                  controller: _controller,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
