import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

/// Central configuration for Google AdMob & Store In-App Purchases (Play Store / App Store).
///
/// BEFORE PUBLISHING TO PRODUCTION:
/// 1. Set [useTestAds] to `false`.
/// 2. Replace the four `prod*` Ad Unit IDs below with your real AdMob IDs.
/// 3. Replace the AdMob App ID in `android/app/src/main/AndroidManifest.xml`
///    and `ios/Runner/Info.plist`.
/// 4. Create the two IAP products in Google Play Console & App Store Connect
///    with the exact IDs in [IapProductIds].
class AdConfig {
  /// Defaults to Google Test Ads in public source. Pass `--dart-define=USE_PROD_ADS=true`
  /// along with your AdMob unit IDs when building a store release.
  static const bool useTestAds =
      !bool.fromEnvironment('USE_PROD_ADS', defaultValue: false);

  // ── Official Google AdMob Test Unit IDs (safe for dev & QA) ──
  static const String _testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';

  // ── Production AdMob Unit IDs (injected at build time via --dart-define) ──
  static const String prodAndroidRewardedId = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_ID',
    defaultValue: _testAndroidRewarded,
  );
  static const String prodAndroidInterstitialId = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
    defaultValue: _testAndroidInterstitial,
  );
  static const String prodIosRewardedId = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
    defaultValue: _testIosRewarded,
  );
  static const String prodIosInterstitialId = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
    defaultValue: _testIosInterstitial,
  );

  static bool get isMobileNative =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static String get rewardedAdUnitId {
    if (kDebugMode || useTestAds) {
      return Platform.isIOS ? _testIosRewarded : _testAndroidRewarded;
    }
    return (Platform.isIOS ? prodIosRewardedId : prodAndroidRewardedId).trim();
  }

  static String get interstitialAdUnitId {
    if (kDebugMode || useTestAds) {
      return Platform.isIOS ? _testIosInterstitial : _testAndroidInterstitial;
    }
    return (Platform.isIOS ? prodIosInterstitialId : prodAndroidInterstitialId)
        .trim();
  }
}

/// Exact IAP product SKUs to register in Google Play Console & App Store Connect.
class IapProductIds {
  static const String removeAds = 'prism_jam_remove_ads';
  static const String starterPack = 'prism_jam_starter_pack';

  static const Set<String> all = {removeAds, starterPack};
}
