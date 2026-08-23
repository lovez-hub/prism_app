import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/data/models/generation_options.dart';

void main() {
  test('the free tier has a usable but limited set of options', () {
    // If this ever drifts, the paywall stops being a real choice.
    expect(ArtStyle.values.where((s) => !s.isPro), hasLength(4));
    expect(ImageRatio.values.where((r) => !r.isPro), hasLength(2));
    expect(QualityLevel.values.where((q) => !q.isPro), hasLength(1));
  });

  test('downgrading strips every Pro option and keeps the free ones', () {
    const options = GenerationOptions(
      style: ArtStyle.neonNoir,
      ratio: ImageRatio.wide,
      quality: QualityLevel.ultra,
      creativity: 0.9,
      negativePrompt: 'blurry',
      seed: 42,
    );

    final free = options.downgradedToFree();

    expect(free.style.isPro, isFalse);
    expect(free.ratio.isPro, isFalse);
    expect(free.quality.isPro, isFalse);
    expect(free.negativePrompt, isEmpty);
    expect(free.seed, isNull);
    // Creativity is free, so it must not be lost.
    expect(free.creativity, 0.9);
  });

  test('reports which Pro features a selection actually uses', () {
    expect(const GenerationOptions().proFeaturesInUse, isEmpty);
    expect(
      const GenerationOptions(
        style: ArtStyle.cinematic,
        negativePrompt: 'text',
      ).proFeaturesInUse,
      {'style', 'negativePrompt'},
    );
  });

  test('unknown values from an older build fall back instead of throwing', () {
    final options = GenerationOptions.fromJson(const {
      'style': 'someStyleWeRemoved',
      'ratio': 'square',
    });

    expect(options.style, ArtStyle.photoreal);
    expect(options.ratio, ImageRatio.square);
  });
}
