import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../services/ad_service.dart';
import '../state/fastly_controller.dart';
import '../theme/app_theme.dart';

class BannerAdBar extends StatefulWidget {
  const BannerAdBar({super.key, required this.controller});

  final FastlyController controller;

  @override
  State<BannerAdBar> createState() => _BannerAdBarState();
}

class _BannerAdBarState extends State<BannerAdBar> {
  BannerAd? _banner;
  bool _loaded = false;
  bool _loading = false;

  FastlyController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_onController);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBanner());
  }

  @override
  void didUpdateWidget(covariant BannerAdBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onController);
      widget.controller.addListener(_onController);
    }
    _syncBanner();
  }

  @override
  void dispose() {
    c.removeListener(_onController);
    _disposeBanner();
    super.dispose();
  }

  void _onController() {
    if (c.isPro) {
      _disposeBanner();
    } else {
      _syncBanner();
    }
    if (mounted) setState(() {});
  }

  Future<void> _syncBanner() async {
    if (!AdService.shouldShowBanner(isPro: c.isPro)) {
      _disposeBanner();
      return;
    }
    if (!AdService.isSupported || _banner != null || _loading) return;
    _loading = true;
    try {
      if (!c.ads.initialized) {
        await c.ads.initialize();
      }
      if (!mounted || c.isPro) {
        _loading = false;
        return;
      }
      final banner = BannerAd(
        size: AdSize.banner,
        adUnitId: AdIds.banner,
        request: AdService.request,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || c.isPro) {
              ad.dispose();
              return;
            }
            setState(() {
              _banner = ad as BannerAd;
              _loaded = true;
              _loading = false;
            });
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('Fastly banner failed: $error');
            ad.dispose();
            _loading = false;
            if (mounted) {
              setState(() {
                _banner = null;
                _loaded = false;
              });
            }
          },
        ),
      );
      _banner = banner;
      await banner.load();
    } catch (error) {
      debugPrint('Fastly banner load failed: $error');
      _loading = false;
    }
  }

  void _disposeBanner() {
    _banner?.dispose();
    _banner = null;
    _loaded = false;
    _loading = false;
  }

  @override
  Widget build(BuildContext context) {
    if (!AdService.shouldShowBanner(isPro: c.isPro)) {
      return const SizedBox.shrink();
    }
    final banner = _banner;
    return Material(
      key: AdService.bannerSlotKey,
      color: Colors.white,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: !_loaded || banner == null
            ? const SizedBox(width: double.infinity, height: 0)
            : SizedBox(
                width: double.infinity,
                height: banner.size.height.toDouble(),
                child: Center(
                  child: SizedBox(
                    width: banner.size.width.toDouble(),
                    height: banner.size.height.toDouble(),
                    child: AdWidget(ad: banner),
                  ),
                ),
              ),
      ),
    );
  }
}
