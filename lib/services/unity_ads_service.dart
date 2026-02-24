import 'package:flutter/foundation.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';

class UnityAdsService {
  // Config
  static const String gameId = '6040091';
  static const String bannerPlacementId = 'Banner_Android';
  static const String interstitialPlacementId = 'Interstitial_Android';
  static const String rewardedPlacementId = 'Rewarded_Android';

  static bool _isInitialized = false;

  /// Initialize Unity Ads
  /// Must be called at app startup
  static Future<void> init() async {
    if (_isInitialized) return;

    try {
      await UnityAds.init(
        gameId: gameId,
        testMode: false, // Use test mode during development
        onComplete: () {
          debugPrint('Unity Ads Initialization Complete');
          _isInitialized = true;
        },
        onFailed: (error, message) {
          debugPrint('Unity Ads Initialization Failed: $error $message');
        },
      );
    } catch (e) {
      debugPrint('Error initializing Unity Ads: $e');
    }
  }

  /// Load Interstitial Ad
  /// Call this before you intend to show the ad
  static void loadInterstitial({VoidCallback? onComplete}) {
    UnityAds.load(
      placementId: interstitialPlacementId,
      onComplete: (placementId) {
        debugPrint('Interstitial Loaded: $placementId');
        onComplete?.call();
      },
      onFailed: (placementId, error, message) {
        debugPrint('Interstitial Load Failed: $error $message');
      },
    );
  }

  /// Show Interstitial Ad
  /// Ensure it's loaded first or handle onFailed
  static void showInterstitial({
    VoidCallback? onComplete,
    VoidCallback? onSkipped,
  }) {
    UnityAds.showVideoAd(
      placementId: interstitialPlacementId,
      onComplete: (placementId) {
        debugPrint('Interstitial Ad Completed: $placementId');
        onComplete?.call();
      },
      onFailed: (placementId, error, message) {
        debugPrint('Interstitial Ad Failed: $error $message');
      },
      onStart: (placementId) =>
          debugPrint('Interstitial Ad Started: $placementId'),
      onClick: (placementId) =>
          debugPrint('Interstitial Ad Clicked: $placementId'),
      onSkipped: (placementId) {
        debugPrint('Interstitial Ad Skipped: $placementId');
        onSkipped?.call();
      },
    );
  }

  /// Load Rewarded Ad
  static void loadRewarded({VoidCallback? onComplete}) {
    UnityAds.load(
      placementId: rewardedPlacementId,
      onComplete: (placementId) {
        debugPrint('Rewarded Ad Loaded: $placementId');
        onComplete?.call();
      },
      onFailed: (placementId, error, message) {
        debugPrint('Rewarded Load Failed: $error $message');
      },
    );
  }

  /// Show Rewarded Ad
  /// Calls onReward if the user completes the ad
  static void showRewarded({
    required VoidCallback onReward,
    VoidCallback? onFailed,
  }) {
    UnityAds.showVideoAd(
      placementId: rewardedPlacementId,
      onComplete: (placementId) {
        debugPrint('Rewarded Ad Completed: $placementId');
        onReward();
      },
      onFailed: (placementId, error, message) {
        debugPrint('Rewarded Ad Failed: $error $message');
        onFailed?.call();
      },
      onStart: (placementId) => debugPrint('Rewarded Ad Started: $placementId'),
      onClick: (placementId) => debugPrint('Rewarded Ad Clicked: $placementId'),
      onSkipped: (placementId) =>
          debugPrint('Rewarded Ad Skipped: $placementId'),
    );
  }

  /// Check if ad is ready (helper if needed, though usually plugin manages state internally)
  // UnityAds plugin doesn't expose a synchronous 'isReady' easily without maintaining state manually
  // or calling load(). We rely on load callbacks.
}
