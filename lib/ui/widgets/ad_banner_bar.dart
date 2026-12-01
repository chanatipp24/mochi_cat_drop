import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../services/ad_service.dart';
import '../../theme/mochi_theme.dart';

/// Safe bottom AdMob Adaptive Banner container clearly separated from gameplay buttons.
/// Automatically hides when the player owns No-Ads.
class AdBannerBar extends StatefulWidget {
  const AdBannerBar({super.key, required this.adService});

  final AdService adService;

  @override
  State<AdBannerBar> createState() => _AdBannerBarState();
}

class _AdBannerBarState extends State<AdBannerBar> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _loadingStarted = false;

  @override
  void initState() {
    super.initState();
    widget.adService.addListener(_onAdServiceChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeLoadBanner();
  }

  void _onAdServiceChanged() {
    if (!mounted) return;
    if (widget.adService.noAds) {
      _disposeBanner();
      setState(() {});
    } else if (!_loadingStarted) {
      _maybeLoadBanner();
    }
  }

  void _maybeLoadBanner() {
    if (widget.adService.noAds ||
        !widget.adService.isInitialized ||
        _loadingStarted) {
      return;
    }
    final widthDp = MediaQuery.sizeOf(context).width.truncate();
    if (widthDp <= 0) return;
    _loadingStarted = true;

    unawaited(
      widget.adService
          .createAdaptiveBanner(
        widthDp: widthDp,
        onLoaded: () {
          if (mounted) setState(() => _isLoaded = true);
        },
        onFailed: () {
          if (mounted) {
            setState(() {
              _bannerAd = null;
              _isLoaded = false;
            });
          }
        },
      )
          .then((ad) {
        if (!mounted) {
          ad?.dispose();
          return;
        }
        if (widget.adService.noAds) {
          ad?.dispose();
          return;
        }
        setState(() => _bannerAd = ad);
      }),
    );
  }

  void _disposeBanner() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _isLoaded = false;
    _loadingStarted = false;
  }

  @override
  void dispose() {
    widget.adService.removeListener(_onAdServiceChanged);
    _disposeBanner();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.adService.noAds) {
      return const SizedBox.shrink();
    }

    final banner = _bannerAd;
    final height = (banner != null && _isLoaded)
        ? banner.size.height.toDouble()
        : 54.0;

    return Container(
      width: double.infinity,
      height: height,
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEBD4B5).withValues(alpha: 0.65),
        border: Border(
          top: BorderSide(
            color: MochiColors.espresso.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
      ),
      alignment: Alignment.center,
      child: (banner != null && _isLoaded)
          ? SizedBox(
              width: banner.size.width.toDouble(),
              height: banner.size.height.toDouble(),
              child: AdWidget(ad: banner),
            )
          : const Text(
              'Mochi Cafe • Ad Space',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: MochiColors.softCocoa,
              ),
            ),
    );
  }
}
