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

  static Generation fromJson(Map<String, dynamic> json) => Generation(
    id: json['id'] as String,
    prompt: json['prompt'] as String,
    options: GenerationOptions.fromJson(
      Map<String, dynamic>.from(json['options'] as Map),
    ),
    seed: json['seed'] as int,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    watermarked: json['watermarked'] as bool? ?? true,
    renderMillis: json['renderMillis'] as int? ?? 0,
  );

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
