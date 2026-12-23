import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/tokens/kadak_tokens.dart';
import '../../providers/app_providers.dart';

/// Figma "Kadak Motion v5.9" spec — playful pull refresh:
/// elastic scale + rotate pill, spring settle, reduced-motion safe.
class KadakRefresh extends ConsumerStatefulWidget {
  const KadakRefresh({
    super.key,
    required this.tokens,
    required this.onRefresh,
    required this.child,
  });

  final KadakTokens tokens;
  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  ConsumerState<KadakRefresh> createState() => _KadakRefreshState();
}

class _KadakRefreshState extends ConsumerState<KadakRefresh> {
  double _pull = 0;
  bool _refreshing = false;
  static const _trigger = 76.0;

  bool _onNotification(ScrollNotification n) {
    if (_refreshing) return false;
    if (n is OverscrollNotification && n.metrics.pixels <= 0) {
      setState(() => _pull = (_pull - n.overscroll).clamp(0, 130));
    } else if (n is ScrollUpdateNotification &&
        n.metrics.pixels < 0 &&
        n.scrollDelta != null) {
      setState(() => _pull = (-n.metrics.pixels).clamp(0, 130));
    } else if (n is ScrollEndNotification) {
      if (_pull >= _trigger) {
        _start();
      } else if (_pull > 0) {
        setState(() => _pull = 0);
      }
    }
    return false;
  }

  Future<void> _start() async {
    setState(() {
      _refreshing = true;
      _pull = _trigger;
    });
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _pull = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduce = ref.watch(settingsProvider).reduceMotion;
    final progress = (_pull / _trigger).clamp(0.0, 1.0);
    final show = _pull > 4 || _refreshing;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onNotification,
          child: widget.child,
        ),
        if (show)
          Positioned(
            top: 10 + (reduce ? 0 : _pull * 0.22),
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedScale(
                scale: reduce ? 1 : 0.72 + progress * 0.38,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: Container(
                  key: const Key('kadak-refresh-pill'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: widget.tokens.accent,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: widget.tokens.border,
                      width: widget.tokens.borderWidth,
                    ),
                    boxShadow: widget.tokens.shadow(strong: true),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.rotate(
                        angle: reduce
                            ? 0
                            : progress * math.pi * 1.6 +
                                  (_refreshing ? _pull : 0),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 20,
                          color: widget.tokens.onAccent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _refreshing
                            ? 'Refresh ho raha hai…'
                            : progress >= 1
                            ? 'Chhodo, refresh hoga!'
                            : 'Neeche kheecho',
                        style: TextStyle(
                          color: widget.tokens.onAccent,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Staggered motion-graphics entrance — fade + slide + elastic scale.
/// Reduced-motion par seedha child, koi jank nahi.
class KadakMotionEntrance extends ConsumerStatefulWidget {
  const KadakMotionEntrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  ConsumerState<KadakMotionEntrance> createState() =>
      _KadakMotionEntranceState();
}

class _KadakMotionEntranceState extends ConsumerState<KadakMotionEntrance>
    with SingleTickerProviderStateMixin {
  Timer? _delay;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final delay = Duration(milliseconds: (widget.index.abs() % 6) * 55);
      _delay = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(settingsProvider).reduceMotion) return widget.child;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (context, child) {
        final t = curved.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 26),
            child: Transform.scale(scale: 0.94 + t * 0.06, child: child),
          ),
        );
      },
    );
  }
}
