import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AppOpenAdManager {
  AppOpenAdManager._();

  static final AppOpenAdManager instance = AppOpenAdManager._();

  AppOpenAd? _appOpenAd;
  DateTime? _loadedAt;

  bool _isLoading = false;
  bool _isShowing = false;

  DateTime? _lastShownAt;

  static const Duration minimumShowInterval = Duration(minutes: 10);
  static const Duration maxAdAge = Duration(hours: 4);

  String get _adUnitId {
    if (Platform.isAndroid) {
      // TEST ONLY
      return 'ca-app-pub-3940256099942544/9257395921';
    }

    if (Platform.isIOS) {
      // TEST ONLY
      return 'ca-app-pub-3940256099942544/5575463023';
    }

    throw UnsupportedError('App Open Ads tidak didukung pada platform ini.');
  }

  bool get isAdAvailable {
    return _appOpenAd != null && !_isExpired;
  }

  bool get isShowing => _isShowing;

  bool get _isExpired {
    if (_appOpenAd == null || _loadedAt == null) {
      return true;
    }

    return DateTime.now().difference(_loadedAt!) > maxAdAge;
  }

  Future<void> loadAd() async {
    if (_isLoading) {
      return;
    }

    if (isAdAvailable) {
      return;
    }

    _disposeCurrentAd();

    _isLoading = true;

    final completer = Completer<void>();

    try {
      AppOpenAd.load(
        adUnitId: _adUnitId,
        request: const AdRequest(),

        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            _isLoading = false;

            _appOpenAd = ad;
            _loadedAt = DateTime.now();

            debugPrint('[AppOpenAd] Loaded successfully.');

            if (!completer.isCompleted) {
              completer.complete();
            }
          },

          onAdFailedToLoad: (error) {
            _isLoading = false;

            debugPrint(
              '[AppOpenAd] Load failed: '
              '${error.code} - ${error.message}',
            );

            if (!completer.isCompleted) {
              completer.complete();
            }
          },
        ),
      );
    } catch (e, stackTrace) {
      _isLoading = false;

      debugPrint('[AppOpenAd] Load exception: $e');

      if (kDebugMode) {
        debugPrintStack(stackTrace: stackTrace);
      }

      if (!completer.isCompleted) {
        completer.complete();
      }
    }

    await completer.future;
  }

  Future<void> showAdIfAvailable({VoidCallback? onComplete}) async {
    if (_isShowing) {
      onComplete?.call();
      return;
    }

    if (!isAdAvailable) {
      debugPrint('[AppOpenAd] No valid ad available.');

      onComplete?.call();

      // Load untuk kesempatan berikutnya.
      unawaited(loadAd());

      return;
    }

    if (_lastShownAt != null) {
      final elapsed = DateTime.now().difference(_lastShownAt!);

      if (elapsed < minimumShowInterval) {
        debugPrint('[AppOpenAd] Skipped because cooldown is active.');

        onComplete?.call();
        return;
      }
    }

    final ad = _appOpenAd;

    if (ad == null) {
      onComplete?.call();
      return;
    }

    _isShowing = true;

    _lastShownAt = DateTime.now();

    // Ad hanya boleh digunakan satu kali.
    _appOpenAd = null;
    _loadedAt = null;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('[AppOpenAd] Showing.');
      },

      onAdImpression: (ad) {
        debugPrint('[AppOpenAd] Impression.');
      },

      onAdClicked: (ad) {
        debugPrint('[AppOpenAd] Clicked.');
      },

      onAdDismissedFullScreenContent: (ad) {
        debugPrint('[AppOpenAd] Dismissed.');

        _isShowing = false;

        ad.dispose();

        // Siapkan iklan berikutnya.
        unawaited(loadAd());

        onComplete?.call();
      },

      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint(
          '[AppOpenAd] Show failed: '
          '${error.code} - ${error.message}',
        );

        _isShowing = false;

        ad.dispose();

        // Siapkan iklan berikutnya.
        unawaited(loadAd());

        onComplete?.call();
      },
    );

    try {
      await ad.show();
    } catch (e, stackTrace) {
      debugPrint('[AppOpenAd] Show exception: $e');

      if (kDebugMode) {
        debugPrintStack(stackTrace: stackTrace);
      }

      _isShowing = false;

      ad.dispose();

      unawaited(loadAd());

      onComplete?.call();
    }
  }

  void dispose() {
    _disposeCurrentAd();
  }

  void _disposeCurrentAd() {
    _appOpenAd?.dispose();

    _appOpenAd = null;
    _loadedAt = null;
  }
}
