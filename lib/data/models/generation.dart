import 'package:equatable/equatable.dart';

import 'generation_options.dart';

/// One finished image. The image itself is not stored as bytes — it is a pure
/// function of (seed, prompt, options), so persisting those few fields is
/// enough to redraw it identically after a restart.
class Generation extends Equatable {
  const Generation({
    required this.id,
    required this.prompt,
    required this.options,
    required this.seed,
    required this.createdAt,
    required this.watermarked,
    required this.renderMillis,
  });

  final String id;
  final String prompt;
  final GenerationOptions options;
  final int seed;
  final DateTime createdAt;

  /// Free-tier output carries a watermark. Pro can lift it afterwards.
  final bool watermarked;

  /// How long the render took, shown in the details sheet.
  final int renderMillis;

  Generation copyWith({bool? watermarked}) => Generation(
    id: id,
    prompt: prompt,
    options: options,
    seed: seed,
    createdAt: createdAt,
    watermarked: watermarked ?? this.watermarked,
    renderMillis: renderMillis,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'prompt': prompt,
    'options': options.toJson(),
    'seed': seed,
    'createdAt': createdAt.toIso8601String(),
    'watermarked': watermarked,
    'renderMillis': renderMillis,
  };

  static Generation fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final String id,
      'prompt': final String prompt,
      'options': final Map<String, dynamic> options,
      'seed': final int seed,
      'createdAt': final String timestamp,
    }) {
      final createdAt = DateTime.tryParse(timestamp);
      if (id.isNotEmpty && createdAt != null) {
        return Generation(
          id: id,
          prompt: prompt,
          options: GenerationOptions.fromJson(options),
          seed: seed,
          createdAt: createdAt,
          watermarked: json['watermarked'] != false,
          renderMillis: switch (json['renderMillis']) {
            final int value when value >= 0 => value,
            _ => 0,
          },
        );
      }
    }
    throw const FormatException('Invalid generation');
  }

  @override
  List<Object?> get props => [
    id,
    prompt,
    options,
    seed,
    createdAt,
    watermarked,
    renderMillis,
  ];
}
