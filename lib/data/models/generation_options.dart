import 'package:equatable/equatable.dart';

/// Visual style of the generated image.
///
/// The `pro` flag is the single source of truth for what sits behind the
/// paywall — the UI never hard-codes a list of locked values.
enum ArtStyle {
  photoreal('Photoreal', 'Soft light, natural tones', false),
  illustration('Illustration', 'Flat shapes, bold colour', false),
  anime('Anime', 'Gradient skies, high saturation', false),
  minimal('Minimal', 'Negative space, few elements', false),
  cinematic('Cinematic', 'Teal & orange, deep vignette', true),
  render3d('3D Render', 'Studio light, glossy volumes', true),
  watercolor('Watercolour', 'Bleeding washes, paper grain', true),
  neonNoir('Neon Noir', 'Night city, glowing edges', true);

  const ArtStyle(this.label, this.blurb, this.isPro);

  final String label;
  final String blurb;
  final bool isPro;
}

/// Output aspect ratio.
enum ImageRatio {
  square('1:1', 'Square', 1, 1, false),
  portrait('4:5', 'Portrait', 4, 5, false),
  wide('16:9', 'Widescreen', 16, 9, true),
  story('9:16', 'Story', 9, 16, true),
  landscape('3:2', 'Landscape', 3, 2, true);

  const ImageRatio(this.label, this.description, this.w, this.h, this.isPro);

  final String label;
  final String description;
  final int w;
  final int h;
  final bool isPro;

  double get value => w / h;
}

/// Render quality. Higher quality means more detail — and a longer wait.
enum QualityLevel {
  standard('Standard', '1K · fastest', 1, false),
  high('High', '2K · more detail', 2, true),
  ultra('Ultra', '4K · maximum detail', 3, true);

  const QualityLevel(
    this.label,
    this.description,
    this.detailFactor,
    this.isPro,
  );

  final String label;
  final String description;
  final int detailFactor;
  final bool isPro;
}

/// Everything the user can tune before hitting Generate.
class GenerationOptions extends Equatable {
  const GenerationOptions({
    this.style = ArtStyle.photoreal,
    this.ratio = ImageRatio.square,
    this.quality = QualityLevel.standard,
    this.creativity = 0.5,
    this.negativePrompt = '',
    this.seed,
  });

  final ArtStyle style;
  final ImageRatio ratio;
  final QualityLevel quality;

  /// 0 = faithful to the prompt, 1 = wild reinterpretation.
  final double creativity;

  /// Pro-only: things to keep out of the image.
  final String negativePrompt;

  /// Pro-only: pinned seed. `null` means "surprise me".
  final int? seed;

  bool get hasLockedSeed => seed != null;

  /// Pro features currently in use. Drives the "you need Pro" checks.
  Set<String> get proFeaturesInUse => {
    if (style.isPro) 'style',
    if (ratio.isPro) 'ratio',
    if (quality.isPro) 'quality',
    if (negativePrompt.trim().isNotEmpty) 'negativePrompt',
    if (hasLockedSeed) 'seed',
  };

  /// Strips everything the free tier is not allowed to use.
  GenerationOptions downgradedToFree() => GenerationOptions(
    style: style.isPro ? ArtStyle.photoreal : style,
    ratio: ratio.isPro ? ImageRatio.square : ratio,
    quality: quality.isPro ? QualityLevel.standard : quality,
    creativity: creativity,
  );

  GenerationOptions copyWith({
    ArtStyle? style,
    ImageRatio? ratio,
    QualityLevel? quality,
    double? creativity,
    String? negativePrompt,
    int? seed,
    bool clearSeed = false,
  }) {
    return GenerationOptions(
      style: style ?? this.style,
      ratio: ratio ?? this.ratio,
      quality: quality ?? this.quality,
      creativity: creativity ?? this.creativity,
      negativePrompt: negativePrompt ?? this.negativePrompt,
      seed: clearSeed ? null : (seed ?? this.seed),
    );
  }

  Map<String, dynamic> toJson() => {
    'style': style.name,
    'ratio': ratio.name,
    'quality': quality.name,
    'creativity': creativity,
    'negativePrompt': negativePrompt,
    'seed': seed,
  };

  static GenerationOptions fromJson(Map<String, dynamic> json) {
    return GenerationOptions(
      style: _enumByName(ArtStyle.values, json['style'], ArtStyle.photoreal),
      ratio: _enumByName(ImageRatio.values, json['ratio'], ImageRatio.square),
      quality: _enumByName(
        QualityLevel.values,
        json['quality'],
        QualityLevel.standard,
      ),
      creativity: switch (json['creativity']) {
        final num value when value.isFinite => value.clamp(0, 1).toDouble(),
        _ => 0.5,
      },
      negativePrompt: switch (json['negativePrompt']) {
        final String value => value,
        _ => '',
      },
      seed: switch (json['seed']) {
        final int value when value >= 0 => value,
        _ => null,
      },
    );
  }

  @override
  List<Object?> get props => [
    style,
    ratio,
    quality,
    creativity,
    negativePrompt,
    seed,
  ];
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}
