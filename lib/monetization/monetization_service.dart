import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../core/progress_store.dart';
import '../core/prism_colors.dart';
import '../ui/tactile_widgets.dart';
import 'ad_config.dart';

/// Production monetization service integrating:
/// - Google AdMob (`google_mobile_ads`): Preloaded Rewarded & frequency-capped Interstitial ads
/// - Google Play Billing & Apple StoreKit (`in_app_purchase`): Remove Ads, Starter Pack & Restore
/// - Safe interactive preview fallback on Web / Desktop during development.
class MonetizationService {
  MonetizationService._();
  static final MonetizationService instance = MonetizationService._();

  bool _initialized = false;
  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;
  bool _loadingRewarded = false;
  bool _loadingInterstitial = false;
  int _rewardedRetries = 0;
  int _interstitialRetries = 0;
  Timer? _rewardedRetryTimer;
  Timer? _interstitialRetryTimer;
  Completer<RewardedAd?>? _rewardedLoadCompleter;
  DateTime _lastInterstitialAt = DateTime.fromMillisecondsSinceEpoch(0);

  StreamSubscription<List<PurchaseDetails>>? _iapSub;
  Map<String, ProductDetails> _products = {};
  bool _storeAvailable = false;

  /// Call once at app startup (in `main.dart`). Safe on Android, iOS, Web & Desktop.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (!AdConfig.isMobileNative) return;

    // 1. Initialize Google AdMob SDK
    try {
      await MobileAds.instance.initialize();
      _preloadRewarded();
      _preloadInterstitial();
    } catch (e) {
      debugPrint('AdMob init warning: $e');
    }

    // 2. Initialize In-App Purchase store listener
    try {
      final iap = InAppPurchase.instance;
      _storeAvailable = await iap.isAvailable();
      if (_storeAvailable) {
        _iapSub = iap.purchaseStream.listen(
          _handlePurchaseUpdates,
          onError: (Object e) => debugPrint('IAP stream error: $e'),
        );
        final response = await iap.queryProductDetails(IapProductIds.all);
        _products = {for (final p in response.productDetails) p.id: p};
      }
    } catch (e) {
      debugPrint('IAP init warning: $e');
    }
  }

  void dispose() {
    _rewardedRetryTimer?.cancel();
    _interstitialRetryTimer?.cancel();
    _rewardedAd?.dispose();
    _interstitialAd?.dispose();
    _iapSub?.cancel();
  }

  /// Localized store price string if loaded from Play Store / App Store, else default.
  String priceLabel(String productId, String fallback) {
    return _products[productId]?.price ?? fallback;
  }

  Future<RewardedAd?> _preloadRewarded({bool resetRetries = false}) {
    if (!AdConfig.isMobileNative) return Future.value(null);
    if (_rewardedAd != null) return Future.value(_rewardedAd);
    if (_loadingRewarded && _rewardedLoadCompleter != null) {
      return _rewardedLoadCompleter!.future;
    }
    if (resetRetries) _rewardedRetries = 0;
    _rewardedRetryTimer?.cancel();
    _loadingRewarded = true;
    final loadCompleter = Completer<RewardedAd?>();
    _rewardedLoadCompleter = loadCompleter;

    RewardedAd.load(
      adUnitId: AdConfig.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _loadingRewarded = false;
          _rewardedRetries = 0;
          if (!loadCompleter.isCompleted) loadCompleter.complete(ad);
        },
        onAdFailedToLoad: (err) {
          debugPrint('RewardedAd failed to load (${err.code}): ${err.message}');
          _rewardedAd = null;
          _loadingRewarded = false;
          if (!loadCompleter.isCompleted) loadCompleter.complete(null);
          if (_rewardedRetries < 3) {
            _rewardedRetries++;
            final delaySec = 5 * _rewardedRetries * _rewardedRetries;
            _rewardedRetryTimer = Timer(Duration(seconds: delaySec), () {
              _preloadRewarded();
            });
          }
        },
      ),
    );
    return loadCompleter.future;
  }

  void _preloadInterstitial() {
    if (!AdConfig.isMobileNative ||
        _loadingInterstitial ||
        _interstitialAd != null ||
        ProgressStore.instance.adsRemoved) {
      return;
    }
    _interstitialRetryTimer?.cancel();
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _loadingInterstitial = false;
          _interstitialRetries = 0;
        },
        onAdFailedToLoad: (err) {
          debugPrint(
            'InterstitialAd failed to load (${err.code}): ${err.message}',
          );
          _interstitialAd = null;
          _loadingInterstitial = false;
          if (_interstitialRetries < 3) {
            _interstitialRetries++;
            final delaySec = 8 * _interstitialRetries * _interstitialRetries;
            _interstitialRetryTimer = Timer(Duration(seconds: delaySec), () {
              _preloadInterstitial();
            });
          }
        },
      ),
    );
  }

  /// Shows a voluntary Rewarded Video Ad (native AdMob on Android/iOS; preview on Web/Desktop).
  /// Returns `true` ONLY when the player completes the ad and earns the reward.
  Future<bool> showRewardedAd(
    BuildContext context, {
    required String rewardLabel,
  }) async {
    if (AdConfig.isMobileNative) {
      // Actively wait up to 4.5s for an on-demand load if not yet preloaded.
      final ad =
          _rewardedAd ??
          await _preloadRewarded(
            resetRetries: true,
          ).timeout(const Duration(milliseconds: 4500), onTimeout: () => null);
      if (ad == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                ProgressStore.instance.s.isTr
                    ? 'Reklam yükleniyor, lütfen birkaç saniye sonra tekrar dene.'
                    : 'Ad is loading, please try again in a moment.',
              ),
            ),
          );
        }
        return false;
      }

      _rewardedAd = null;
      final completer = Completer<bool>();
      bool earned = false;

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          _preloadRewarded(resetRetries: true);
          if (!completer.isCompleted) completer.complete(earned);
        },
        onAdFailedToShowFullScreenContent: (a, err) {
          a.dispose();
          _preloadRewarded(resetRetries: true);
          if (!completer.isCompleted) completer.complete(false);
        },
      );

      await ad.show(
        onUserEarnedReward: (_, _) {
          earned = true;
        },
      );
      return completer.future;
    }

    // Web / Desktop interactive test preview
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _RewardedAdPreviewDialog(rewardLabel: rewardLabel),
    );
    return result == true;
  }

  /// Shows a respectful, frequency-capped Interstitial between levels:
  /// - Never if Remove Ads is owned
  /// - Never in the first 5 levels (let players fall in love first!)
  /// - At most once every 3 completed levels and >= 90 seconds apart.
  Future<void> maybeShowInterstitial(
    BuildContext context, {
    required int completedLevelNumber,
  }) async {
    final store = ProgressStore.instance;
    if (store.adsRemoved) return;
    if (completedLevelNumber <= 5) return;
    if (store.levelsCompletedSinceLastAd < 3) return;
    if (DateTime.now().difference(_lastInterstitialAt).inSeconds < 90) return;

    store.levelsCompletedSinceLastAd = 0;
    _lastInterstitialAt = DateTime.now();

    if (!AdConfig.isMobileNative) return;

    final ad = _interstitialAd;
    if (ad == null) {
      _preloadInterstitial();
      return;
    }
    _interstitialAd = null;
    final completer = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _preloadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _preloadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
    );
    await ad.show();
    await completer.future;
  }

  /// Triggers native Google Play / App Store purchase for Remove Ads.
  Future<bool> purchaseRemoveAds(BuildContext context) async {
    return _buyProduct(
      context,
      productId: IapProductIds.removeAds,
      onLocalTestGrant: () {
        ProgressStore.instance.setAdsRemoved(true);
      },
    );
  }

  /// Triggers native Google Play / App Store purchase for Starter Pack.
  Future<bool> purchaseStarterPack(BuildContext context) async {
    return _buyProduct(
      context,
      productId: IapProductIds.starterPack,
      onLocalTestGrant: () {
        final store = ProgressStore.instance;
        store.setAdsRemoved(true);
        store.grantCoins(500);
        store.grantHints(3);
        store.grantHammers(3);
      },
    );
  }

  /// Restores previous non-consumable purchases (required for App Store review).
  Future<void> restorePurchases(BuildContext context) async {
    if (AdConfig.isMobileNative && _storeAvailable) {
      await InAppPurchase.instance.restorePurchases();
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ProgressStore.instance.s.isTr
                ? 'Satın alımlar kontrol edildi!'
                : 'Purchases restored!',
          ),
        ),
      );
    }
  }

  Future<bool> _buyProduct(
    BuildContext context, {
    required String productId,
    required VoidCallback onLocalTestGrant,
  }) async {
    if (AdConfig.isMobileNative && _storeAvailable) {
      final details = _products[productId];
      if (details != null) {
        final param = PurchaseParam(productDetails: details);
        return InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ProgressStore.instance.s.isTr
                  ? 'Ürün mağazada henüz aktif değil (Play Console kurulumu gerekli).'
                  : 'Product not active on store yet (configure in Store Console).',
            ),
          ),
        );
      }
      return false;
    }

    // Web / Desktop preview mode grants immediately for testing UX
    onLocalTestGrant();
    return true;
  }

  void _handlePurchaseUpdates(List<PurchaseDetails> purchases) {
    final store = ProgressStore.instance;
    for (final p in purchases) {
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        if (p.productID == IapProductIds.removeAds) {
          store.setAdsRemoved(true);
        } else if (p.productID == IapProductIds.starterPack) {
          final alreadyOwned = store.adsRemoved;
          store.setAdsRemoved(true);
          if (!alreadyOwned && p.status == PurchaseStatus.purchased) {
            store.grantCoins(500);
            store.grantHints(3);
            store.grantHammers(3);
          }
        }
      }
      if (p.pendingCompletePurchase) {
        InAppPurchase.instance.completePurchase(p);
      }
    }
  }
}

class _RewardedAdPreviewDialog extends StatefulWidget {
  final String rewardLabel;
  const _RewardedAdPreviewDialog({required this.rewardLabel});

  @override
  State<_RewardedAdPreviewDialog> createState() =>
      _RewardedAdPreviewDialogState();
}

class _RewardedAdPreviewDialogState extends State<_RewardedAdPreviewDialog> {
  int _secondsLeft = 2;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  Future<void> _tick() async {
    while (_secondsLeft > 0 && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      setState(() => _secondsLeft--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final isTr = store.s.isTr;

    return Dialog(
      backgroundColor: theme.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: theme.surfaceBorder, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: kPrismColorSpecs[PrismColor.emerald]!
                    .main
                    .withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isTr ? 'ÖDÜLLÜ REKLAM (WEB ÖNİZLEME)' : 'REWARDED AD (WEB PREVIEW)',
                style: TextStyle(
                  color: kPrismColorSpecs[PrismColor.emerald]!.light,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Icon(
              Icons.play_circle_fill_rounded,
              size: 56,
              color: kPrismColorSpecs[PrismColor.amber]!.main,
            ),
            const SizedBox(height: 12),
            Text(
              widget.rewardLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isTr
                  ? 'Android & iOS cihazlarda burada gerçek Google AdMob videosu oynatılır.'
                  : 'On Android & iOS devices, a native Google AdMob video plays here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TactileButton.surface(
                    theme: theme,
                    width: double.infinity,
                    borderRadius: 14,
                    lipHeight: 3.5,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    onTap: () => Navigator.pop(context, false),
                    child: Text(
                      isTr ? 'İptal' : 'Cancel',
                      style: TextStyle(
                        color: theme.textSecondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TactileButton.prism(
                    color: PrismColor.emerald,
                    width: double.infinity,
                    enabled: _secondsLeft == 0,
                    borderRadius: 14,
                    lipHeight: 4.0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    onTap: () => Navigator.pop(context, true),
                    child: Text(
                      _secondsLeft > 0
                          ? (isTr ? 'Ödül ($_secondsLeft sn)' : 'Reward (${_secondsLeft}s)')
                          : (isTr ? 'Ödülü Al!' : 'Claim Reward!'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
