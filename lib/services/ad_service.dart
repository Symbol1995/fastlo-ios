import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/app_store.dart';

/// Google test units stay as the checked-in defaults. Release CI injects
/// production IDs with `--dart-define`.
class AdIds {
  static const banner = String.fromEnvironment(
    'ADMOB_BANNER_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/2934735716',
  );
  static const interstitial = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/4411468910',
  );
}

class AdService extends ChangeNotifier {
  AdService({this._store, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const interstitialCooldown = Duration(minutes: 3);
  static const request = AdRequest(nonPersonalizedAds: true);
  static const bannerSlotKey = Key('fastly-banner-ad');

  final AppStore? _store;
  final DateTime Function() _clock;

  bool _initialized = false;
  bool _launchRecorded = false;
  bool _firstLaunchSession = true;
  InterstitialAd? _interstitial;
  bool _loadingInterstitial = false;

  bool get initialized => _initialized;
  bool get isFirstLaunchSession => _firstLaunchSession;

  /// Ads run on iOS/Android devices only. Widget tests stay offline and fast.
  static bool get isSupported {
    if (kIsWeb) return false;
    if (_inWidgetTest) return false;
    return defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
  }

  static bool get _inWidgetTest {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('TestWidgetsFlutterBinding')) return true;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  static bool shouldShowBanner({required bool isPro}) => !isPro;

  static bool shouldShowInterstitial({
    required bool isPro,
    required bool onboarded,
    required bool isFirstLaunch,
    required DateTime? lastShownAt,
    required DateTime now,
    Duration cooldown = interstitialCooldown,
  }) {
    if (isPro || !onboarded || isFirstLaunch) return false;
    if (lastShownAt != null && now.difference(lastShownAt) < cooldown) return false;
    return true;
  }

  Future<void> initialize() async {
    final store = _store;
    if (store != null && !_launchRecorded) {
      _firstLaunchSession = !store.adsHasLaunched;
      if (_firstLaunchSession) {
        await store.setAdsHasLaunched(true);
      }
      _launchRecorded = true;
    }
    if (!isSupported || _initialized) {
      notifyListeners();
      return;
    }
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
    } catch (error) {
      debugPrint('Fastly ads init failed: $error');
    }
    notifyListeners();
  }

  Future<void> preloadInterstitial({required bool isPro}) async {
    if (isPro || !isSupported || !_initialized || _interstitial != null || _loadingInterstitial) {
      return;
    }
    _loadingInterstitial = true;
    try {
      await InterstitialAd.load(
        adUnitId: AdIds.interstitial,
        request: request,
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingInterstitial = false;
            _interstitial = ad;
          },
          onAdFailedToLoad: (error) {
            _loadingInterstitial = false;
            _interstitial = null;
            debugPrint('Fastly interstitial failed: $error');
          },
        ),
      );
    } catch (error) {
      _loadingInterstitial = false;
      debugPrint('Fastly interstitial load failed: $error');
    }
  }

  Future<void> maybeShowInterstitialAfterFast({
    required bool isPro,
    required bool onboarded,
  }) async {
    if (!shouldShowInterstitial(
      isPro: isPro,
      onboarded: onboarded,
      isFirstLaunch: _firstLaunchSession,
      lastShownAt: _store?.lastInterstitialAt,
      now: _clock(),
    )) {
      return;
    }
    if (!isSupported) return;
    final ad = _interstitial;
    if (ad == null) {
      await preloadInterstitial(isPro: isPro);
      return;
    }
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (shown) {
        shown.dispose();
        preloadInterstitial(isPro: isPro);
      },
      onAdFailedToShowFullScreenContent: (shown, error) {
        debugPrint('Fastly interstitial show failed: $error');
        shown.dispose();
        preloadInterstitial(isPro: isPro);
      },
    );
    try {
      await ad.show();
      await _store?.setLastInterstitialAt(_clock());
    } catch (error) {
      debugPrint('Fastly interstitial show failed: $error');
      ad.dispose();
    }
  }

  Future<void> hideForPro() async {
    final ad = _interstitial;
    _interstitial = null;
    if (ad != null) {
      await ad.dispose();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _interstitial?.dispose();
    _interstitial = null;
    super.dispose();
  }
}
