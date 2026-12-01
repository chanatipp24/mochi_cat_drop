import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'game/state/game_controller.dart';
import 'services/ad_service.dart';
import 'services/audio_service.dart';
import 'services/iap_service.dart';
import 'services/storage_service.dart';
import 'theme/mochi_theme.dart';
import 'ui/screens/home_screen.dart';

/// Root widget bootstrapping storage, audio, AdMob consent, IAP, and gameplay controller.
class MochiCatDropApp extends StatefulWidget {
  const MochiCatDropApp({
    super.key,
    required this.storage,
    this.enablePlatformServices = true,
  });

  final StorageService storage;
  final bool enablePlatformServices;

  @override
  State<MochiCatDropApp> createState() => _MochiCatDropAppState();
}

class _MochiCatDropAppState extends State<MochiCatDropApp> with WidgetsBindingObserver {
  late final AudioService _audio;
  late final AdService _adService;
  late final IapService _iapService;
  late final GameController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audio = AudioService(widget.storage);
    _adService = AdService(widget.storage);
    _iapService = IapService(_adService);
    _controller = GameController(storage: widget.storage);

    if (widget.enablePlatformServices) {
      // Defer audio, AdMob consent, and billing init until after first frame
      // to keep cold startup fast and prevent Android ANRs.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_bootServices());
      });
    }
  }

  Future<void> _bootServices() async {
    await _adService.initialize();
    await _audio.init();
    await _iapService.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enablePlatformServices) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      unawaited(_audio.stopBgm());
    } else if (state == AppLifecycleState.resumed && _audio.bgmEnabled) {
      unawaited(_audio.startBgm());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _iapService.dispose();
    _adService.dispose();
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mochi Cat Drop',
      debugShowCheckedModeBanner: false,
      theme: MochiTheme.build(),
      home: HomeScreen(
        controller: _controller,
        audio: _audio,
        adService: _adService,
        iapService: _iapService,
      ),
    );
  }
}
