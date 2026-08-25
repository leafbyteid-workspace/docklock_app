import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../app_open_ad_manager.dart';

class AppLifecycleReactor {
  AppLifecycleReactor({required this.adManager});

  final AppOpenAdManager adManager;

  StreamSubscription<AppState>? _subscription;

  bool _started = false;

  void start() {
    if (_started) {
      return;
    }

    _started = true;

    AppStateEventNotifier.startListening();

    _subscription = AppStateEventNotifier.appStateStream.listen(
      _onAppStateChanged,
    );

    debugPrint('[AppLifecycle] Started.');
  }

  void _onAppStateChanged(AppState state) {
    debugPrint('[AppLifecycle] State: $state');

    if (state != AppState.foreground) {
      return;
    }

    if (adManager.isShowing) {
      return;
    }

    unawaited(adManager.showAdIfAvailable());
  }

  void dispose() {
    _subscription?.cancel();

    _subscription = null;
    _started = false;

    debugPrint('[AppLifecycle] Disposed.');
  }
}
