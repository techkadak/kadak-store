import 'package:flutter/material.dart';

import 'animation_config.dart';
import 'timeline_sequence.dart';
import 'timeline_track.dart';

/// Master Timeline — ek screen ki saari animation timing ka single
/// source of truth. Ek hi AnimationController, overlapping tracks
/// absolute offsets par, half-open boundaries, koi Future.delayed chain nahi.
class MasterTimeline extends ChangeNotifier {
  MasterTimeline({
    required TickerProvider vsync,
    required this.duration,
    List<TimelineTrack> tracks = const [],
    this.reducedMotion = false,
  }) : sequence = TimelineSequence(duration: duration, tracks: tracks) {
    _controller = AnimationController(vsync: vsync, duration: duration)
      ..addListener(notifyListeners);
  }

  final Duration duration;
  final TimelineSequence sequence;
  final bool reducedMotion;
  late final AnimationController _controller;
  bool _disposed = false;
  bool _playing = false;

  void addTrack(TimelineTrack track) => sequence.add(track);

  Duration get currentPosition => Duration(
    microseconds: (_controller.value * duration.inMicroseconds).round(),
  );

  bool get isPlaying => _playing && _controller.isAnimating;
  bool get isCompleted => _controller.value >= 1.0;

  /// Track ki current progress 0..1 — AnimatedBuilder ke andar use karo.
  double valueFor(String id) =>
      sequence.valueFor(id, currentPosition, reducedMotion: reducedMotion);

  Future<void> play() async {
    if (_disposed || _playing) return;
    _playing = true;
    try {
      await _controller.forward().orCancel;
    } on TickerCanceled {
      // Screen band ho gayi — chup chaap ruk jao.
    } finally {
      _playing = false;
    }
  }

  Future<void> reverse() async {
    if (_disposed) return;
    try {
      await _controller.reverse().orCancel;
    } on TickerCanceled {
      // ignore
    }
  }

  Future<void> seekTo(Duration position) async {
    if (_disposed) return;
    final clamped = position < Duration.zero
        ? Duration.zero
        : (position > duration ? duration : position);
    _controller.value = duration.inMicroseconds == 0
        ? 1.0
        : clamped.inMicroseconds / duration.inMicroseconds;
  }

  void pause() {
    _controller.stop();
    _playing = false;
  }

  void resume() {
    if (_disposed || isCompleted) return;
    _playing = true;
    _controller.forward();
  }

  void stop() {
    _controller.stop();
    _playing = false;
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.dispose();
    super.dispose();
  }

  /// Splash ke exact tracks (3500ms master timeline).
  static MasterTimeline splash(
    TickerProvider vsync, {
    bool reducedMotion = false,
  }) {
    Duration ms(int v) => Duration(milliseconds: v);
    return MasterTimeline(
      vsync: vsync,
      duration: AnimationConfig.splashDuration,
      reducedMotion: reducedMotion,
      tracks: [
        TimelineTrack(id: 'background', start: ms(0), end: ms(200)),
        TimelineTrack(
          id: 'glow',
          start: ms(200),
          end: ms(600),
          decorative: true,
        ),
        TimelineTrack(
          id: 'particles',
          start: ms(400),
          end: ms(1000),
          decorative: true,
        ),
        TimelineTrack(id: 'logo', start: ms(650), end: ms(1350)),
        TimelineTrack(
          id: 'ring',
          start: ms(900),
          end: ms(1550),
          curve: AnimationConfig.transitionCurve,
        ),
        TimelineTrack(id: 'mascot', start: ms(1250), end: ms(1850)),
        TimelineTrack(id: 'title', start: ms(1650), end: ms(2150)),
        TimelineTrack(id: 'subtitle', start: ms(1950), end: ms(2400)),
        TimelineTrack(id: 'loader', start: ms(2250), end: ms(2850)),
        TimelineTrack(
          id: 'transition',
          start: ms(2850),
          end: ms(3500),
          curve: AnimationConfig.transitionCurve,
        ),
      ],
    );
  }

  /// Welcome screen tracks (1600ms).
  static MasterTimeline welcome(
    TickerProvider vsync, {
    bool reducedMotion = false,
  }) {
    Duration ms(int v) => Duration(milliseconds: v);
    return MasterTimeline(
      vsync: vsync,
      duration: AnimationConfig.welcomeDuration,
      reducedMotion: reducedMotion,
      tracks: [
        TimelineTrack(id: 'glow', start: ms(0), end: ms(300), decorative: true),
        TimelineTrack(id: 'mascot', start: ms(200), end: ms(650)),
        TimelineTrack(id: 'heading', start: ms(450), end: ms(800)),
        TimelineTrack(id: 'description', start: ms(650), end: ms(1000)),
        TimelineTrack(id: 'button', start: ms(850), end: ms(1250)),
        TimelineTrack(
          id: 'particles',
          start: ms(1100),
          end: ms(1600),
          decorative: true,
        ),
      ],
    );
  }

  /// Onboarding page content tracks (750ms, parallel).
  static MasterTimeline onboardingPage(
    TickerProvider vsync, {
    bool reducedMotion = false,
  }) {
    Duration ms(int v) => Duration(milliseconds: v);
    return MasterTimeline(
      vsync: vsync,
      duration: AnimationConfig.onboardingContent,
      reducedMotion: reducedMotion,
      tracks: [
        TimelineTrack(id: 'illustration', start: ms(0), end: ms(450)),
        TimelineTrack(id: 'heading', start: ms(120), end: ms(470)),
        TimelineTrack(id: 'description', start: ms(220), end: ms(570)),
        TimelineTrack(id: 'indicators', start: ms(300), end: ms(700)),
        TimelineTrack(id: 'buttons', start: ms(400), end: ms(750)),
      ],
    );
  }

  /// Social community tracks (900ms).
  static MasterTimeline social(
    TickerProvider vsync, {
    bool reducedMotion = false,
  }) {
    Duration ms(int v) => Duration(milliseconds: v);
    return MasterTimeline(
      vsync: vsync,
      duration: AnimationConfig.socialDuration,
      reducedMotion: reducedMotion,
      tracks: [
        TimelineTrack(id: 'background', start: ms(0), end: ms(300)),
        TimelineTrack(id: 'instagram', start: ms(150), end: ms(600)),
        TimelineTrack(id: 'youtube', start: ms(300), end: ms(750)),
        TimelineTrack(id: 'buttons', start: ms(500), end: ms(800)),
        TimelineTrack(
          id: 'settling',
          start: ms(750),
          end: ms(900),
          decorative: true,
        ),
      ],
    );
  }
}
