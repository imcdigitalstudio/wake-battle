import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'state.dart';

/// Ad unit IDs. These are Google's TEST IDs: they show "Test Ad" and pay
/// nothing. Before upload, put the real IDs from your AdMob account here,
/// and the real app IDs in AndroidManifest.xml and ios/Runner/Info.plist.
class AdIds {
  // Real AdMob IDs on the iPhone release build, once they are filled in below.
  // Android and test runs keep Google's test IDs.
  static const _iosBanner = String.fromEnvironment('AD_BANNER');
  static const _iosInter = String.fromEnvironment('AD_INTER');
  static const _iosReward = String.fromEnvironment('AD_REWARD');
  static bool get _real => kReleaseMode && Platform.isIOS && _iosBanner.isNotEmpty;
  static String get banner => _real
      ? _iosBanner
      : Platform.isIOS ? 'ca-app-pub-3940256099942544/2934735716' : 'ca-app-pub-3940256099942544/6300978111';
  static String get interstitial => _real
      ? _iosInter
      : Platform.isIOS ? 'ca-app-pub-3940256099942544/4411468910' : 'ca-app-pub-3940256099942544/1033173712';
  static String get rewarded => _real
      ? _iosReward
      : Platform.isIOS ? 'ca-app-pub-3940256099942544/1712485313' : 'ca-app-pub-3940256099942544/5224354917';
}

/// Banner at the bottom, a short ad between some levels, and ads the
/// player chooses to watch for an undo, a hint, an extra cup or double coins.
class Ads {
  Ads(this.state);
  final GameState state;
  bool _ready = false;
  InterstitialAd? _inter;
  RewardedAd? _reward;
  DateTime _lastInter = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastReward = DateTime.fromMillisecondsSinceEpoch(0);

  bool get enabled => _ready;

  Future<void> init() async {
    if (demoMode) return;
    try {
      await _consent();
      await MobileAds.instance.initialize();
      // Only family-safe ads (rated G).
      await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(maxAdContentRating: MaxAdContentRating.g));
      _ready = true;
      _loadInter();
      _loadReward();
    } catch (e) {
      debugPrint('ads off: $e');
    }
  }

  Future<void> _consent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        if (!done.isCompleted) done.complete();
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  void _loadInter() {
    if (!_ready || state.noAds) return;
    InterstitialAd.load(
      adUnitId: AdIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(onAdLoaded: (ad) => _inter = ad, onAdFailedToLoad: (_) => _inter = null),
    );
  }

  void _loadReward() {
    if (!_ready) return;
    RewardedAd.load(
      adUnitId: AdIds.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: (ad) => _reward = ad, onAdFailedToLoad: (_) => _reward = null),
    );
  }

  /// After a win. Shows a short ad every 3 wins from win 6, at most once
  /// every 2 minutes. Calls [then] when the player can go on.
  void afterWin(int runs, VoidCallback then) {
    final ad = _inter;
    // Fair ads: never during a level, only every 3rd win from win 6, at least 2 minutes apart,
    // and not right after the player chose to watch a video.
    final now = DateTime.now();
    final due = runs >= 6 && runs % 3 == 0 && now.difference(_lastInter).inSeconds > 120 && now.difference(_lastReward).inSeconds > 120;
    if (!_ready || state.noAds || ad == null || !due) {
      then();
      return;
    }
    _inter = null;
    _lastInter = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInter();
        then();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadInter();
        then();
      },
    );
    ad.show();
  }

  bool get hasReward => _reward != null;

  /// Shows an ad the player chose. [onReward] runs only if they watched it.
  /// Returns false when no ad is ready.
  bool showReward(VoidCallback onReward) {
    final ad = _reward;
    if (!_ready || ad == null) return false;
    _reward = null;
    _lastReward = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadReward();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadReward();
      },
    );
    ad.show(onUserEarnedReward: (_, _) => onReward());
    return true;
  }
}

/// The small ad at the bottom of the game screen.
class BannerSlot extends StatefulWidget {
  const BannerSlot({super.key, required this.ads});
  final Ads ads;
  @override
  State<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<BannerSlot> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ad == null) _load();
  }

  Future<void> _load() async {
    if (!widget.ads.enabled || widget.ads.state.noAds) return;
    // A small standard banner, so the board stays big.
    final size = MediaQuery.sizeOf(context).shortestSide >= 600 ? AdSize.leaderboard : AdSize.banner;
    _ad = BannerAd(
      adUnitId: AdIds.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _loaded = true),
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null || widget.ads.state.noAds) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
