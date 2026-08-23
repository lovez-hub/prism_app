import 'dart:async';
import 'dart:math';

import '../models/generation_failure.dart';
import '../models/generation_options.dart';

/// One step of the fake render pipeline.
class GenerationProgress {
  const GenerationProgress({
    required this.label,
    required this.value,
    required this.stepDuration,
  });

  final String label;

  /// Target progress at the end of this step, 0..1. The UI animates towards it
  /// over [stepDuration] instead of us emitting dozens of tiny states.
  final double value;
  final Duration stepDuration;
}

/// Stands in for a real image backend.
///
/// It is deliberately not instant and not perfectly reliable — those are the
/// two things the UI has to be built around, so the mock reproduces them.
class MockImageGenerator {
  MockImageGenerator({
    Random? random,
    this.timeScale = 1,
    this.simulateFailures = true,
  }) : _random = random ?? Random();

  final Random _random;

  /// Shrinks every delay. Production uses 1; tests drop it so a render that
  /// takes three seconds on device takes milliseconds in a unit test.
  final double timeScale;

  /// Off only in tests that need a deterministic success path — the app
  /// itself always renders through the same odds a real backend would have.
  final bool simulateFailures;

  static const _failureRate = 0.18;

  /// Prompts that always get rejected, so the non-retryable error path is
  /// reachable on demand rather than only by luck.
  static const _blockedTerms = ['gore', 'nsfw', 'explicit', 'deepfake'];

  static const _stages = [
    'Reading your prompt',
    'Sketching composition',
    'Rendering detail',
    'Final pass',
  ];

  /// Emits progress, then completes. Throws [GenerationFailure] on failure.
  Stream<GenerationProgress> render({
    required String prompt,
    required GenerationOptions options,
  }) async* {
    final lowered = prompt.toLowerCase();
    if (_blockedTerms.any(lowered.contains)) {
      await Future<void>.delayed(_scaled(700));
      throw const GenerationFailure.contentPolicy();
    }

    // Higher quality genuinely takes longer — the trade-off should be felt.
    final total = Duration(
      milliseconds: 1900 + options.quality.detailFactor * 850 +
          _random.nextInt(600),
    );
    final stepMillis = total.inMilliseconds ~/ _stages.length;

    final failing = simulateFailures && _random.nextDouble() < _failureRate;
    // Fail part-way through, not at t=0 — a wall of progress that then breaks
    // is what a real backend does.
    final failAtStep = failing ? 1 + _random.nextInt(_stages.length - 1) : -1;

    for (var i = 0; i < _stages.length; i++) {
      yield GenerationProgress(
        label: _stages[i],
        value: (i + 1) / _stages.length,
        stepDuration: Duration(milliseconds: stepMillis),
      );
      await Future<void>.delayed(_scaled(stepMillis));
      if (i == failAtStep) {
        throw _random.nextBool()
            ? const GenerationFailure.capacity()
            : const GenerationFailure.timeout();
      }
    }
  }

  Duration _scaled(int millis) =>
      Duration(microseconds: (millis * 1000 * timeScale).round());

  int newSeed() => _random.nextInt(1 << 31);
}
