import 'package:flutter/material.dart';

import '../../../data/models/generation.dart';
import '../../../data/models/generation_failure.dart';
import '../../../ui/artwork/artwork_view.dart';
import '../bloc/generate_bloc.dart';

/// The hero area of the composer. It is the same box in all four states so
/// the layout never jumps between empty, working, done and failed.
class GenerationCanvas extends StatelessWidget {
  const GenerationCanvas({
    required this.state,
    required this.onRetry,
    required this.onOpenResult,
    required this.onExampleTap,
    super.key,
  });

  final GenerateState state;
  final VoidCallback onRetry;
  final VoidCallback onOpenResult;
  final ValueChanged<String> onExampleTap;

  @override
  Widget build(BuildContext context) {
    // Before anything has ever been generated there is nothing to show but
    // the placeholder, so it is capped well short of its ratio's full size —
    // otherwise a square (the default) alone pushes Style and Format below
    // the fold on first launch. Once something is happening (rendering,
    // done, failed) the canvas is worth its full footprint again.
    final isEmpty =
        state.status != GenerateStatus.generating &&
        state.status != GenerateStatus.failure &&
        !(state.status == GenerateStatus.success && state.result != null);

    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: isEmpty ? 300 : double.infinity),
        child: AspectRatio(
          aspectRatio: _ratioFor(state),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            child: switch (state.status) {
              GenerateStatus.generating => _Working(
                key: const ValueKey('working'),
                state: state,
              ),
              GenerateStatus.failure => _Failed(
                key: const ValueKey('failed'),
                failure: state.failure!,
                onRetry: onRetry,
              ),
              GenerateStatus.success when state.result != null => _Result(
                key: ValueKey(state.result!.id),
                generation: state.result!,
                onTap: onOpenResult,
              ),
              _ => _Empty(
                key: const ValueKey('empty'),
                onExampleTap: onExampleTap,
              ),
            },
          ),
        ),
      ),
    );
  }

  /// While idle the canvas previews the selected ratio, so picking "Story"
  /// visibly reshapes the frame before anything is generated.
  static double _ratioFor(GenerateState state) {
    if (state.status == GenerateStatus.success && state.result != null) {
      return state.result!.options.ratio.value;
    }
    if (state.status == GenerateStatus.failure) return 4 / 3;
    return state.options.ratio.value;
  }
}

class _CanvasShell extends StatelessWidget {
  const _CanvasShell({required this.child, this.dashed = false});

  final Widget child;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: dashed
              ? scheme.outlineVariant
              : scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onExampleTap, super.key});

  final ValueChanged<String> onExampleTap;

  static const examples = [
    'Neon ramen stall on a rainy street',
    'Lighthouse in a storm, long exposure',
    'Paper crane city at dusk',
    'Astronaut made of stained glass',
    'Terraced rice fields at sunrise',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _CanvasShell(
      dashed: true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 34,
                color: theme.colorScheme.primary.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 12),
              Text(
                'Your image appears here',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Describe something, or start from an idea:',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final example in examples.take(3))
                    ActionChip(
                      label: Text(example),
                      onPressed: () => onExampleTap(example),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      side: BorderSide(color: theme.colorScheme.outlineVariant),
                      backgroundColor: theme.colorScheme.surfaceContainerHigh,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Working extends StatefulWidget {
  const _Working({required this.state, super.key});

  final GenerateState state;

  @override
  State<_Working> createState() => _WorkingState();
}

class _WorkingState extends State<_Working>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return _CanvasShell(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _sweep,
            builder: (context, _) => DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-1 + _sweep.value * 3, -1),
                  end: Alignment(_sweep.value * 3, 1),
                  colors: [
                    scheme.surfaceContainer,
                    scheme.primary.withValues(alpha: 0.18),
                    scheme.surfaceContainer,
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.state.stageLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: widget.state.progress),
                    duration: widget.state.stageDuration,
                    curve: Curves.linear,
                    builder: (context, value, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        backgroundColor: scheme.surfaceContainerHigh,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${(widget.state.progress * 100).round()}%',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.failure, required this.onRetry, super.key});

  final GenerationFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _CanvasShell(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  failure.isRetryable
                      ? Icons.cloud_off_rounded
                      : Icons.block_rounded,
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                failure.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                failure.message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              if (failure.isRetryable)
                FilledButton.tonalIcon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Try again'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                )
              else
                Text(
                  'Edit the prompt below and generate again.',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.generation, required this.onTap, super.key});

  final Generation generation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Hero(
        tag: 'artwork-${generation.id}',
        child: ArtworkView(
          generation: generation,
          borderRadius: 24,
          fillParent: true,
        ),
      ),
    );
  }
}
