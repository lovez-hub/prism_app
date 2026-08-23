import 'package:flutter/material.dart';

import '../../data/models/generation.dart';
import '../../data/models/generation_options.dart';
import 'artwork_painter.dart';
import 'artwork_recipe.dart';

/// Renders a [Generation] at its own aspect ratio.
class ArtworkView extends StatelessWidget {
  const ArtworkView({
    required this.generation,
    this.borderRadius = 20,
    this.fillParent = false,
    super.key,
  });

  /// Renders arbitrary parameters — used by the style picker previews.
  ArtworkView.preview({
    required String prompt,
    required int seed,
    required GenerationOptions options,
    this.borderRadius = 12,
    this.fillParent = false,
    super.key,
  }) : generation = Generation(
         id: 'preview',
         prompt: prompt,
         options: options,
         seed: seed,
         createdAt: DateTime.fromMillisecondsSinceEpoch(0),
         watermarked: false,
         renderMillis: 0,
       );

  final Generation generation;
  final double borderRadius;

  /// When true the artwork fills the box instead of honouring its ratio.
  final bool fillParent;

  @override
  Widget build(BuildContext context) {
    final canvas = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CustomPaint(
        painter: ArtworkPainter(
          recipe: ArtworkRecipe.of(
            prompt: generation.prompt,
            seed: generation.seed,
            options: generation.options,
          ),
          watermarked: generation.watermarked,
        ),
        size: Size.infinite,
        isComplex: true,
        willChange: false,
      ),
    );

    if (fillParent) return canvas;
    return AspectRatio(
      aspectRatio: generation.options.ratio.value,
      child: canvas,
    );
  }
}
