import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'storage_service.dart';

/// Pure, testable rule engine for user-friendly Interstitial ad pacing.
class InterstitialPolicy {
  InterstitialPolicy({
    this.minGamesBeforeInterstitial = 3,
    this.cooldown = const Duration(seconds: 150),
    DateTime Function()? nowProvider,
  }) : _now = nowProvider ?? DateTime.now;

  final int minGamesBeforeInterstitial;
  final Duration cooldown;
  final DateTime Function() _now;

  DateTime? _lastShownAt;

  DateTime? get lastShownAt => _lastShownAt;

  bool canShow({required bool noAds, required int gamesPlayed}) {
    if (noAds) return false;
    if (gamesPlayed < minGamesBeforeInterstitial) return false;
    final last = _lastShownAt;
    if (last == null) return true;
    return _now().difference(last) >= cooldown;
  }

  void markShown() {
    _lastShownAt = _now();
  }
}

/// Centralized Google AdMob + UMP GDPR Consent + iOS ATT manager.
class AdService extends ChangeNotifier {
  AdService(this._storage, {InterstitialPolicy? interstitialPolicy})
      : _noAds = _storage.noAds,
        _interstitialPolicy = interstitialPolicy ?? InterstitialPolicy();

  final StorageService _storage;
  final InterstitialPolicy _interstitialPolicy;

  bool _noAds;
  bool _initialized = false;
  bool _canRequestAds = false;

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  DateTime? _interstitialLoadedAt;
  DateTime? _rewardedLoadedAt;
  bool _isLoadingRewarded = false;
  int _interstitialRetry = 0;
  int _rewardedRetry = 0;

  /// AdMob preloaded ads expire after ~60 minutes; refresh proactively at 50 min.
  static const Duration _adExpiry = Duration(minutes: 50);
  static const Duration _adLoadTimeout = Duration(seconds: 5);
  static const Duration _adShowWatchdog = Duration(seconds: 5);

  bool get noAds => _noAds;
  bool get isInitialized => _initialized;
  bool get isRewardedReady => _rewardedAd != null && !_isExpired(_rewardedLoadedAt);
  bool get isInterstitialReady =>
      _interstitialAd != null && !_isExpired(_interstitialLoadedAt);
  InterstitialPolicy get interstitialPolicy => _interstitialPolicy;

  bool _isExpired(DateTime? loadedAt) {
    if (loadedAt == null) return true;
    return DateTime.now().difference(loadedAt) > _adExpiry;
  }

  // --- Official Google Test Ad Unit IDs (safe defaults in debug or unset release) ---
  static const _testAndroidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _testAndroidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testAndroidRewarded = 'ca-app-pub-3940256099942544/5224354917';

  static const _testIosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const _testIosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const _testIosRewarded = 'ca-app-pub-3940256099942544/1712485313';

  // --- Production Ad Unit IDs passed via --dart-define on release build ---
  static const _prodAndroidBanner =
      String.fromEnvironment('ADMOB_ANDROID_BANNER');
  static const _prodAndroidInterstitial =
      String.fromEnvironment('ADMOB_ANDROID_INTERSTITIAL');
  static const _prodAndroidRewarded =
      String.fromEnvironment('ADMOB_ANDROID_REWARDED');

  static const _prodIosBanner = String.fromEnvironment('ADMOB_IOS_BANNER');
  static const _prodIosInterstitial =
      String.fromEnvironment('ADMOB_IOS_INTERSTITIAL');
  static const _prodIosRewarded = String.fromEnvironment('ADMOB_IOS_REWARDED');

  String get bannerAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isIOS) {
      return (!kDebugMode && _prodIosBanner.isNotEmpty)
          ? _prodIosBanner
          : _testIosBanner;
    }
    return (!kDebugMode && _prodAndroidBanner.isNotEmpty)
        ? _prodAndroidBanner
        : _testAndroidBanner;
  }

  String get interstitialAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isIOS) {
      return (!kDebugMode && _prodIosInterstitial.isNotEmpty)
          ? _prodIosInterstitial
          : _testIosInterstitial;
    }
    return (!kDebugMode && _prodAndroidInterstitial.isNotEmpty)
        ? _prodAndroidInterstitial
        : _testAndroidInterstitial;
  }

  String get rewardedAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isIOS) {
      return (!kDebugMode && _prodIosRewarded.isNotEmpty)
          ? _prodIosRewarded
          : _testIosRewarded;
    }
    return (!kDebugMode && _prodAndroidRewarded.isNotEmpty)
        ? _prodAndroidRewarded
        : _testAndroidRewarded;
  }

  bool get _isMobilePlatform => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> initialize() async {
    if (_initialized || !_isMobilePlatform) return;
    _initialized = true;

    // 1. iOS App Tracking Transparency (ATT)
    if (Platform.isIOS) {
      try {
        final status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      } catch (e) {
        debugPrint('ATT prompt skipped: $e');
      }
    }

    // 2. Google UMP Consent (GDPR / Privacy Regulations)
    await _requestUmpConsent();

    // 3. Initialize Mobile Ads SDK
    try {
      await MobileAds.instance.initialize();
      _canRequestAds = true;
      preloadRewarded();
      if (!_noAds) {
        preloadInterstitial();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('MobileAds init failed (offline or unsupported): $e');
    }
  }

  Future<void> _requestUmpConsent() async {
    final completer = Completer<void>();
    try {
      final params = ConsentRequestParameters();
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () async {
          try {
            ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
              if (error != null) {
                debugPrint('UMP form error: ${error.message}');
              }
              if (!completer.isCompleted) completer.complete();
            });
          } catch (e) {
            debugPrint('UMP form load exception: $e');
            if (!completer.isCompleted) completer.complete();
          }
        },
        (FormError error) {
          debugPrint('UMP info update skipped: ${error.message}');
          if (!completer.isCompleted) completer.complete();
        },
      );
    } catch (e) {
      debugPrint('UMP exception: $e');
      if (!completer.isCompleted) completer.complete();
    }

    // Never block app startup indefinitely if offline
    await completer.future.timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
  }

  /// Updates No-Ads entitlement (from IAP purchase or restore).
  Future<void> setNoAds(bool value) async {
    if (_noAds == value) return;
    _noAds = value;
    await _storage.setNoAds(value);
    if (_noAds) {
      _interstitialAd?.dispose();
      _interstitialAd = null;
    } else if (_canRequestAds) {
      preloadInterstitial();
    }
    notifyListeners();
  }

  /// Preloads an Interstitial ad if eligible.
  void preloadInterstitial() {
    if (_noAds || !_canRequestAds || !_isMobilePlatform || _interstitialAd != null) {
      return;
    }
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _interstitialLoadedAt = DateTime.now();
          _interstitialRetry = 0;
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial load failed: ${error.message}');
          _interstitialAd = null;
          _interstitialLoadedAt = null;
          _interstitialRetry = (_interstitialRetry + 1).clamp(1, 5);
          Future<void>.delayed(
            Duration(seconds: 8 * _interstitialRetry),
            preloadInterstitial,
          );
        },
      ),
    );
  }

  /// Preloads a Rewarded ad for Power-Ups & Revive.
  void preloadRewarded() {
    if (!_canRequestAds || !_isMobilePlatform || _isLoadingRewarded) return;
    if (_rewardedAd != null && !_isExpired(_rewardedLoadedAt)) return;
    _rewardedAd?.dispose();
    _rewardedAd = null;
    _rewardedLoadedAt = null;
    _isLoadingRewarded = true;

    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _isLoadingRewarded = false;
          _rewardedAd = ad;
          _rewardedLoadedAt = DateTime.now();
          _rewardedRetry = 0;
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded load failed: ${error.message}');
          _isLoadingRewarded = false;
          _rewardedAd = null;
          _rewardedLoadedAt = null;
          _rewardedRetry = (_rewardedRetry + 1).clamp(1, 5);
          Future<void>.delayed(
            Duration(seconds: 6 * _rewardedRetry),
            preloadRewarded,
          );
        },
      ),
    );
  }

  /// Attempts an on-demand Rewarded load bounded by [_adLoadTimeout] so UI never hangs.
  Future<RewardedAd?> _loadRewardedOnDemand() async {
    if (!_canRequestAds || !_isMobilePlatform) return null;
    final completer = Completer<RewardedAd?>();
    try {
      RewardedAd.load(
        adUnitId: rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (!completer.isCompleted) {
              completer.complete(ad);
            } else {
              // Timed out earlier; keep it cached for the next attempt
              _rewardedAd?.dispose();
              _rewardedAd = ad;
              _rewardedLoadedAt = DateTime.now();
              notifyListeners();
            }
          },
          onAdFailedToLoad: (error) {
            debugPrint('On-demand Rewarded load failed: ${error.message}');
            if (!completer.isCompleted) completer.complete(null);
          },
        ),
      );
    } catch (e) {
      debugPrint('On-demand Rewarded exception: $e');
      return null;
    }

    return completer.future.timeout(_adLoadTimeout, onTimeout: () => null);
  }

  /// Shows an Interstitial ad on game-over replay ONLY if cooldown & session policy allow.
  /// Protected by a watchdog timeout so Play Again can never hang if AdMob fails silently.
  Future<void> maybeShowInterstitial({required int gamesPlayed}) async {
    if (!_interstitialPolicy.canShow(noAds: _noAds, gamesPlayed: gamesPlayed)) {
      return;
    }
    var ad = _interstitialAd;
    if (ad != null && _isExpired(_interstitialLoadedAt)) {
      ad.dispose();
      ad = null;
      _interstitialAd = null;
      _interstitialLoadedAt = null;
    }
    if (ad == null) {
      preloadInterstitial();
      return;
    }

    final completer = Completer<void>();
    var adPresented = false;
    _interstitialAd = null;
    _interstitialLoadedAt = null;

    final watchdog = Timer(_adShowWatchdog, () {
      if (!adPresented && !completer.isCompleted) {
        debugPrint('Interstitial show watchdog timed out; resuming game.');
        ad?.dispose();
        preloadInterstitial();
        completer.complete();
      }
    });

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        adPresented = true;
        watchdog.cancel();
      },
      onAdDismissedFullScreenContent: (ad) {
        watchdog.cancel();
        ad.dispose();
        preloadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial failed to show: ${error.message}');
        watchdog.cancel();
        ad.dispose();
        preloadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
    );

    try {
      _interstitialPolicy.markShown();
      await ad.show();
      await completer.future;
    } catch (e) {
      debugPrint('Interstitial show exception: $e');
      watchdog.cancel();
      ad.dispose();
      preloadInterstitial();
    }
  }

  /// Shows a Rewarded Ad. Returns true ONLY when the user earns the reward.
  /// Never hangs: tries a bounded on-demand load if needed and enforces a 5s show watchdog.
  Future<bool> showRewardedAd() async {
    if (!_isMobilePlatform) return false;
    if (!_canRequestAds) {
      await initialize();
      if (!_canRequestAds) return false;
    }

    var ad = _rewardedAd;
    if (ad != null && _isExpired(_rewardedLoadedAt)) {
      ad.dispose();
      ad = null;
      _rewardedAd = null;
      _rewardedLoadedAt = null;
    }

    if (ad == null) {
      ad = await _loadRewardedOnDemand();
      if (ad == null) {
        preloadRewarded();
        return false;
      }
    } else {
      _rewardedAd = null;
      _rewardedLoadedAt = null;
      notifyListeners();
    }

    final completer = Completer<bool>();
    var earned = false;
    var adPresented = false;

    // If AdMob fails silently without presenting the full-screen ad within 5s, abort cleanly!
    final watchdog = Timer(_adShowWatchdog, () {
      if (!adPresented && !completer.isCompleted) {
        debugPrint('Rewarded show watchdog timed out; unlocking UI.');
        ad?.dispose();
        preloadRewarded();
        completer.complete(false);
      }
    });

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        adPresented = true;
        watchdog.cancel();
      },
      onAdDismissedFullScreenContent: (ad) {
        watchdog.cancel();
        ad.dispose();
        preloadRewarded();
        if (!completer.isCompleted) completer.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded failed to show: ${error.message}');
        watchdog.cancel();
        ad.dispose();
        preloadRewarded();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          earned = true;
        },
      );
      return await completer.future;
    } catch (e) {
      debugPrint('Rewarded show exception: $e');
      watchdog.cancel();
      ad.dispose();
      preloadRewarded();
      return false;
    }
  }

  /// Creates an Adaptive Banner Ad sized to [widthDp]. Returns null if No-Ads or unsupported.
  Future<BannerAd?> createAdaptiveBanner({
    required int widthDp,
    required VoidCallback onLoaded,
    required VoidCallback onFailed,
  }) async {
    if (_noAds || !_isMobilePlatform) return null;

    AdSize? size;
    try {
      size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(widthDp);
    } catch (_) {
      size = null;
    }

    final banner = BannerAd(
      adUnitId: bannerAdUnitId,
      size: size ?? AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner failed to load: ${error.message}');
          ad.dispose();
          onFailed();
        },
      ),
    );
    await banner.load();
    return banner;
  }

  /// Opens privacy options form if required by UMP (e.g., EU users from Settings).
  Future<void> showPrivacyOptionsIfAvailable() async {
    try {
      ConsentForm.showPrivacyOptionsForm((FormError? error) {
        if (error != null) {
          debugPrint('Privacy options form: ${error.message}');
        }
      });
    } catch (e) {
      debugPrint('Privacy options unavailable: $e');
    }
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }
}
