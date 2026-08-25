import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class InterstitialAdService {
  InterstitialAd? _interstitialAd;

  bool _isLoading = false;
  bool _isShowing = false;

  /// Test Ad Unit ID dari Google.
  ///
  /// Android:
  /// ca-app-pub-3940256099942544/1033173712
  ///
  /// iOS:
  /// ca-app-pub-3940256099942544/4411468910
  ///
  /// Ganti dengan Ad Unit ID production Anda sebelum release.
  String get _adUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/1033173712';
    }

    if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910';
    }

    return '';
  }

  bool get isReady => _interstitialAd != null;

  bool get isLoading => _isLoading;

  void load() {
    if (kIsWeb) return;

    if (_adUnitId.isEmpty) {
      debugPrint('Interstitial Ad: platform tidak didukung.');
      return;
    }

    if (_isLoading) {
      return;
    }

    if (_interstitialAd != null) {
      return;
    }

    _isLoading = true;

    debugPrint('Interstitial Ad: mulai loading...');

    InterstitialAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _isLoading = false;
          _interstitialAd = ad;

          debugPrint('Interstitial Ad: berhasil dimuat.');

          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (Ad ad) {
              _isShowing = true;

              debugPrint('Interstitial Ad: berhasil ditampilkan.');
            },
            onAdDismissedFullScreenContent: (Ad ad) {
              debugPrint('Interstitial Ad: ditutup oleh pengguna.');

              _isShowing = false;

              ad.dispose();

              _interstitialAd = null;

              load();
            },
            onAdFailedToShowFullScreenContent: (Ad ad, AdError error) {
              debugPrint('Interstitial Ad: gagal ditampilkan: $error');

              _isShowing = false;

              ad.dispose();

              _interstitialAd = null;

              load();
            },
            onAdClicked: (Ad ad) {
              debugPrint('Interstitial Ad: diklik.');
            },
            onAdImpression: (Ad ad) {
              debugPrint('Interstitial Ad: impression tercatat.');
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isLoading = false;
          _interstitialAd = null;

          debugPrint('Interstitial Ad: gagal dimuat: $error');
        },
      ),
    );
  }

  /// Menampilkan iklan.
  ///
  /// [onFinished] akan dipanggil ketika:
  /// - iklan selesai ditutup
  /// - iklan gagal ditampilkan
  /// - iklan belum tersedia
  Future<void> show({required Future<void> Function() onFinished}) async {
    if (_isShowing) {
      await onFinished();
      return;
    }

    final ad = _interstitialAd;

    if (ad == null) {
      debugPrint('Interstitial Ad: belum tersedia, lanjutkan aplikasi.');

      load();

      await onFinished();
      return;
    }

    _interstitialAd = null;

    var finished = false;

    Future<void> finish() async {
      if (finished) return;

      finished = true;
      await onFinished();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (Ad ad) {
        _isShowing = true;

        debugPrint('Interstitial Ad: ditampilkan.');
      },
      onAdDismissedFullScreenContent: (Ad ad) async {
        _isShowing = false;

        debugPrint('Interstitial Ad: ditutup.');

        ad.dispose();

        load();

        await finish();
      },
      onAdFailedToShowFullScreenContent: (Ad ad, AdError error) async {
        _isShowing = false;

        debugPrint('Interstitial Ad: gagal tampil: $error');

        ad.dispose();

        load();

        await finish();
      },
      onAdClicked: (Ad ad) {
        debugPrint('Interstitial Ad: diklik.');
      },
      onAdImpression: (Ad ad) {
        debugPrint('Interstitial Ad: impression.');
      },
    );

    try {
      await ad.show();
    } catch (e) {
      debugPrint('Interstitial Ad: exception ketika show: $e');

      _isShowing = false;

      ad.dispose();

      load();

      await finish();
    }
  }

  void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isLoading = false;
    _isShowing = false;
  }
}
