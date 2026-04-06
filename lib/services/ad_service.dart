import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  // ── Test IDs (Google official — always show test ads) ─────────────────────
  static const String _testAppId        = 'ca-app-pub-3940256099942544~3347511713';
  static const String _testBannerId     = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';

  // ── Your real IDs ─────────────────────────────────────────────────────────
  static const String _realAppId        = 'ca-app-pub-8085760843621773~9077942147';
  static const String _realBannerId     = 'ca-app-pub-8085760843621773/5295549156';
  static const String _realInterstitialId = 'ca-app-pub-8085760843621773/9538046497';

  // ── Switch this to false when publishing to Play Store ────────────────────
  static const bool _useTestAds = false;

  static String get bannerId       => _useTestAds ? _testBannerId       : _realBannerId;
  static String get interstitialId => _useTestAds ? _testInterstitialId : _realInterstitialId;

  static InterstitialAd? _interstitialAd;
  static bool _interstitialReady = false;

  static Future<void> init() async {
    await MobileAds.instance.initialize();
    _loadInterstitial();
    if (kDebugMode) {
      debugPrint('[AdService] Using ${_useTestAds ? "TEST" : "REAL"} ads');
      debugPrint('[AdService] Banner ID: ${bannerId}');
    }
  }

  static BannerAd createBanner() {
    return BannerAd(
      adUnitId: bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: const BannerAdListener(),
    )..load();
  }

  static void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd    = ad;
          _interstitialReady = true;
          if (kDebugMode) debugPrint('[AdService] Interstitial loaded');
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _interstitialReady = false;
              _interstitialAd    = null;
              _loadInterstitial();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _interstitialReady = false;
              if (kDebugMode) debugPrint('[AdService] Interstitial failed: $error');
            },
          );
        },
        onAdFailedToLoad: (error) {
          _interstitialReady = false;
          if (kDebugMode) debugPrint('[AdService] Interstitial failed to load: $error');
        },
      ),
    );
  }

  static void showInterstitial() {
    if (_interstitialReady && _interstitialAd != null) {
      _interstitialAd!.show();
    } else {
      if (kDebugMode) debugPrint('[AdService] Interstitial not ready yet');
    }
  }

  static bool get isInterstitialReady => _interstitialReady;
}
