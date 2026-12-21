import 'package:fasting/data/app_store.dart';
import 'package:fasting/services/ad_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('banner ads are for free users only', () {
    expect(AdService.shouldShowBanner(isPro: false), isTrue);
    expect(AdService.shouldShowBanner(isPro: true), isFalse);
  });

  test('interstitial stays off for Pro, onboarding, first launch, and cooldown', () {
    final now = DateTime(2026, 12, 21, 12);
    expect(
      AdService.shouldShowInterstitial(
        isPro: true,
        onboarded: true,
        isFirstLaunch: false,
        lastShownAt: null,
        now: now,
      ),
      isFalse,
    );
    expect(
      AdService.shouldShowInterstitial(
        isPro: false,
        onboarded: false,
        isFirstLaunch: false,
        lastShownAt: null,
        now: now,
      ),
      isFalse,
    );
    expect(
      AdService.shouldShowInterstitial(
        isPro: false,
        onboarded: true,
        isFirstLaunch: true,
        lastShownAt: null,
        now: now,
      ),
      isFalse,
    );
    expect(
      AdService.shouldShowInterstitial(
        isPro: false,
        onboarded: true,
        isFirstLaunch: false,
        lastShownAt: now.subtract(const Duration(minutes: 2)),
        now: now,
      ),
      isFalse,
    );
    expect(
      AdService.shouldShowInterstitial(
        isPro: false,
        onboarded: true,
        isFirstLaunch: false,
        lastShownAt: now.subtract(const Duration(minutes: 3)),
        now: now,
      ),
      isTrue,
    );
  });

  test('default ad unit IDs are the official Google test units', () {
    expect(AdIds.banner, 'ca-app-pub-3940256099942544/2934735716');
    expect(AdIds.interstitial, 'ca-app-pub-3940256099942544/4411468910');
  });

  test('widget tests skip Mobile Ads initialization', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ads = AdService(store: AppStore(prefs));
    expect(AdService.isSupported, isFalse);
    await ads.initialize();
    expect(ads.initialized, isFalse);
    expect(ads.isFirstLaunchSession, isTrue);
    await ads.initialize();
    expect(ads.isFirstLaunchSession, isTrue);

    final nextLaunch = AdService(store: AppStore(prefs));
    await nextLaunch.initialize();
    expect(nextLaunch.isFirstLaunchSession, isFalse);
  });

  test('saving a fast never shows an interstitial for Pro users', () async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'proUnlocked': true, 'adsHasLaunched': true});
    final prefs = await SharedPreferences.getInstance();
    final ads = AdService(store: AppStore(prefs), clock: () => DateTime(2026, 12, 21, 12));
    await ads.initialize();
    await ads.maybeShowInterstitialAfterFast(isPro: true, onboarded: true);
    expect(AppStore(prefs).lastInterstitialAt, isNull);
  });
}
