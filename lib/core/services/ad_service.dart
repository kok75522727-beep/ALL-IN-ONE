import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  // Google Official Test IDs (Release မတင်ခင် Real IDs ပြောင်းပါ)
  static const String bannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialId = 'ca-app-pub-3940256099942544/1033173712';

  static InterstitialAd? _interstitialAd;
  static int _actionCount = 0;

  static void loadInterstitial() {
    InterstitialAd.load(
      adUnitId: interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  static void showInterstitial({required bool isVip}) {
    if (isVip) return;
    _actionCount++;
    if (_actionCount % 3 == 0 && _interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          loadInterstitial();
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          loadInterstitial();
        },
      );
      _interstitialAd!.show();
      _interstitialAd = null;
    }
  }
}

class AdBannerBox extends StatefulWidget {
  final bool isVip;
  const AdBannerBox({super.key, required this.isVip});

  @override
  State<AdBannerBox> createState() => _AdBannerBoxState();
}

class _AdBannerBoxState extends State<AdBannerBox> {
  BannerAd? _banner;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (!widget.isVip) {
      _banner = BannerAd(
        adUnitId: AdService.bannerId,
        request: const AdRequest(),
        size: AdSize.banner,
        listener: BannerAdListener(
          onAdLoaded: (_) => setState(() => _loaded = true),
          onAdFailedToLoad: (ad, _) => ad.dispose(),
        ),
      )..load();
    }
  }

  @override
  void dispose() {
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isVip || !_loaded || _banner == null) return const SizedBox.shrink();
    return Container(
      alignment: Alignment.center,
      width: _banner!.size.width.toDouble(),
      height: _banner!.size.height.toDouble(),
      child: AdWidget(ad: _banner!),
    );
  }
}
