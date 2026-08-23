import 'dart:async';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Shows [child] after a short, self-contained brand beat.
///
/// The native `LaunchScreen.storyboard` is a plain colour (matched to
/// [AppTheme]'s surface, light/dark aware) because a native launch screen
/// cannot animate — it is drawn before the Flutter engine exists. This is
/// where the actual motion lives: the very first Flutter frame continues on
/// the identical background colour, so there is no flash between the two.
class SplashGate extends StatefulWidget {
  const SplashGate({required this.child, super.key});

  final Widget child;

  static const _holdDuration = Duration(milliseconds: 1000);
  static const _crossfadeDuration = Duration(milliseconds: 380);

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _revealApp = false;

  @override
  void initState() {
    super.initState();
    Timer(SplashGate._holdDuration, () {
      if (mounted) setState(() => _revealApp = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: SplashGate._crossfadeDuration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _revealApp
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : const _SplashContent(key: ValueKey('splash')),
    );
  }
}

class _SplashContent extends StatefulWidget {
  const _SplashContent({super.key});

  @override
  State<_SplashContent> createState() => _SplashContentState();
}

class _SplashContentState extends State<_SplashContent>
    with TickerProviderStateMixin {
  // Plays once: the mark pops in, the wordmark follows a beat behind.
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
  )..forward();

  // Loops for as long as the splash is visible: a slow breathing glow.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  late final Animation<double> _markScale = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.72, curve: Curves.easeOutBack),
  );
  late final Animation<double> _markOpacity = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.5, curve: Curves.easeOut),
  );
  late final Animation<double> _wordmarkOpacity = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.45, 1, curve: Curves.easeOut),
  );
  late final Animation<Offset> _wordmarkOffset =
      Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _entrance,
          curve: const Interval(0.45, 1, curve: Curves.easeOutCubic),
        ),
      );

  @override
  void dispose() {
    _entrance.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([_entrance, _pulse]),
              builder: (context, _) => Transform.scale(
                scale: _markScale.value,
                child: Opacity(
                  opacity: _markOpacity.value,
                  child: _GlowingMark(pulse: _pulse.value),
                ),
              ),
            ),
            const SizedBox(height: 20),
            AnimatedBuilder(
              animation: _entrance,
              builder: (context, child) => Opacity(
                opacity: _wordmarkOpacity.value,
                child: Transform.translate(
                  offset: _wordmarkOffset.value * 16,
                  child: child,
                ),
              ),
              child: Text(
                'PRISM',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 6,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowingMark extends StatelessWidget {
  const _GlowingMark({required this.pulse});

  /// 0..1, breathing in and out.
  final double pulse;

  @override
  Widget build(BuildContext context) {
    final glow = 0.35 + pulse * 0.25;
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppPalette.proGradient,
              boxShadow: [
                BoxShadow(
                  color: AppPalette.proMid.withValues(alpha: glow),
                  blurRadius: 32 + pulse * 14,
                  spreadRadius: pulse * 2,
                ),
              ],
            ),
          ),
          const Icon(
            Icons.auto_awesome_rounded,
            size: 44,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
