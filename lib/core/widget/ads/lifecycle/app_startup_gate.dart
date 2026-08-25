import 'package:flutter/material.dart';

import '../app_open_ad_manager.dart';

class AppStartupGate extends StatefulWidget {
  const AppStartupGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<AppStartupGate> createState() => _AppStartupGateState();
}

class _AppStartupGateState extends State<AppStartupGate> {
  bool _isReady = false;

  @override
  void initState() {
    super.initState();

    _prepareStartup();
  }

  Future<void> _prepareStartup() async {
    final manager = AppOpenAdManager.instance;

    try {
      /*
       * Jangan menunggu iklan terlalu lama.
       *
       * Jika iklan sudah siap, tampilkan.
       * Jika belum siap, aplikasi tetap boleh masuk.
       */
      if (manager.isAdAvailable) {
        await manager.showAdIfAvailable();
      }
    } catch (e) {
      debugPrint(
        '[AppStartupGate] Error: $e',
      );
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isReady = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady) {
      return const _AppLoadingScreen();
    }

    return widget.child;
  }
}

class _AppLoadingScreen extends StatelessWidget {
  const _AppLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Material(
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: Image(
              image: AssetImage(
                'material/assets/logo/doclock-primary-logo.png',
              ),
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}