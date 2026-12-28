import 'package:flutter/widgets.dart';

/// Coalesces app resumes while another page or a sheet covers this route.
mixin RefreshOnResume<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  bool _pendingRefresh = false;
  bool _scheduled = false;

  void refreshAfterResume();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || state != AppLifecycleState.resumed) return;
    _pendingRefresh = true;
    _refreshIfVisible();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) != false &&
        _pendingRefresh &&
        !_scheduled) {
      _scheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scheduled = false;
        if (mounted) _refreshIfVisible();
      });
    }
  }

  void _refreshIfVisible() {
    if (!_pendingRefresh ||
        ModalRoute.isCurrentOf(context) == false ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _pendingRefresh = false;
    refreshAfterResume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
