import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'platform/user_activation.dart';
import 'theme/app_theme.dart';

/// Pełnoekranowy filmik na start, wyświetlany na planszy.
///
/// Przeglądarka nie pozwala odtworzyć dźwięku w oknie, w które nikt jeszcze
/// nie kliknął. Wtedy filmik rusza od razu bez dźwięku, a kliknięcie
/// w dowolnym miejscu planszy włącza dźwięk.
///
/// [onFinished] wywołuje się, gdy filmik dobiegnie końca albo nie da się go
/// odtworzyć (np. brak pliku) — gra nie utknie na czarnym ekranie.
class IntroVideo extends StatefulWidget {
  const IntroVideo({super.key, required this.asset, required this.onFinished});

  final String asset;
  final VoidCallback onFinished;

  @override
  State<IntroVideo> createState() => _IntroVideoState();
}

class _IntroVideoState extends State<IntroVideo> {
  late final VideoPlayerController _controller =
      VideoPlayerController.asset(widget.asset);
  bool _finished = false;
  bool _muted = false;

  /// Kliknięcie w sam film trafia do elementu <video>, a nie do Fluttera,
  /// więc sprawdzamy, czy okno zostało kliknięte gdziekolwiek.
  Timer? _activationWatch;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onUpdate);
    _controller.initialize().then((_) {
      if (!mounted) return;
      _start();
    }).catchError((Object e) {
      debugPrint('IntroVideo: nie udało się wczytać filmiku: $e');
      _finish();
    });
  }

  Future<void> _start() async {
    if (!hasUserActivation()) {
      // Wyciszone odtwarzanie przeglądarka zawsze przepuszcza.
      _muted = true;
      await _controller.setVolume(0);
      _activationWatch = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) {
          if (hasUserActivation()) _unmute();
        },
      );
    }
    await _controller.play();
    if (mounted) setState(() {});
  }

  Future<void> _unmute() async {
    _activationWatch?.cancel();
    if (!_muted) return;
    await _controller.setVolume(1);
    if (mounted) setState(() => _muted = false);
  }

  void _onUpdate() {
    final value = _controller.value;
    if (value.hasError) {
      debugPrint('IntroVideo: błąd odtwarzania: ${value.errorDescription}');
      _finish();
      return;
    }
    if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration &&
        !value.isPlaying) {
      _finish();
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _activationWatch?.cancel();
    _controller.removeListener(_onUpdate);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _controller.value;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _muted ? _unmute : null,
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (value.isInitialized)
              Center(
                child: AspectRatio(
                  aspectRatio: value.aspectRatio,
                  child: VideoPlayer(_controller),
                ),
              )
            else
              const Center(child: CircularProgressIndicator()),
            if (_muted)
              Positioned(
                left: 0,
                right: 0,
                bottom: 32,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: context.palette.accent),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.volume_off, color: context.palette.accent),
                          const SizedBox(width: 12),
                          const Text(
                            'Kliknij, aby włączyć dźwięk',
                            style: TextStyle(color: Colors.white, fontSize: 24),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
