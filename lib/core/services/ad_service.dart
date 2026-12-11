import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'purchase_service.dart';

class AdService {
  AdService._();
  static final AdService instance = AdService._();

  InterstitialAd? _interstitialAd;
  bool _isInterstitialLoading = false;
  DateTime? _lastInterstitialShown;

  Timer? _interstitialTimer;

  // Minimum time between interstitial ads (2 minutes)
  static const Duration _interstitialCooldown = Duration(minutes: 2);

  static const bool _useTestAds =
      kDebugMode || bool.fromEnvironment('USE_TEST_ADS', defaultValue: false);

  static String get bannerAdUnitId {
    if (_useTestAds) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/6300978111'
          : 'ca-app-pub-3940256099942544/2934735716';
    }
    return Platform.isAndroid
        ? 'ca-app-pub-8386051374466236/2761404327'
        : 'ca-app-pub-3940256099942544/2934735716';
  }

  static String get interstitialAdUnitId {
    if (_useTestAds) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-3940256099942544/4411468910';
    }
    return Platform.isAndroid
        ? 'ca-app-pub-3940256099942544/1033173712'
        : 'ca-app-pub-3940256099942544/4411468910';
  }

  Future<void> initialize() async {
    await MobileAds.instance.initialize();
    loadInterstitialAd(showOnLoad: true);
    _interstitialTimer?.cancel();
    _interstitialTimer = Timer.periodic(_interstitialCooldown, (_) {
      showInterstitialAd();
    });
  }

  void loadInterstitialAd({bool showOnLoad = false}) {
    if (_isInterstitialLoading || _interstitialAd != null) return;
    _isInterstitialLoading = true;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoading = false;
          if (showOnLoad) {
            showInterstitialAd();
          }
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
          _interstitialAd = null;
          _isInterstitialLoading = false;
        },
      ),
    );
  }

  /// Shows an interstitial ad if one is loaded, user is not Pro, and cooldown has passed.
  void showInterstitialAd({VoidCallback? onAdDismissed}) {
    if (PurchaseService.instance.isPro) {
      onAdDismissed?.call();
      return;
    }

    if (_lastInterstitialShown != null &&
        DateTime.now().difference(_lastInterstitialShown!) < _interstitialCooldown) {
      onAdDismissed?.call();
      return;
    }

    if (_interstitialAd == null) {
      loadInterstitialAd();
      onAdDismissed?.call();
      return;
    }

    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        _lastInterstitialShown = DateTime.now();
        loadInterstitialAd();
        onAdDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _interstitialAd = null;
        loadInterstitialAd();
        onAdDismissed?.call();
      },
    );

    _interstitialAd!.show();
    _interstitialAd = null;
  }
}
