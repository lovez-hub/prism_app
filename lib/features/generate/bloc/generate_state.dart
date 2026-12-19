part of 'generate_bloc.dart';

enum GenerateStatus {
  idle,
  generating,
  success,
  failure,

  /// Free quota is spent — the UI turns this into a paywall.
  quotaBlocked,
}

class GenerateState extends Equatable {
  const GenerateState({
    this.status = GenerateStatus.idle,
    this.prompt = '',
    this.options = const GenerationOptions(),
    this.progress = 0,
    this.stageLabel = '',
    this.stageDuration = Duration.zero,
    this.result,
    this.failure,
    this.saveFailed = false,
    this.isPro = false,
    this.remainingToday = UsageRepository.freeDailyLimit,
  });

  final GenerateStatus status;
  final String prompt;
  final GenerationOptions options;

  final double progress;
  final String stageLabel;

  /// How long the UI should take to animate to [progress].
  final Duration stageDuration;

  final Generation? result;
  final GenerationFailure? failure;
  final bool saveFailed;

  final bool isPro;
  final int remainingToday;

  bool get isBusy => status == GenerateStatus.generating;

  bool get canSubmit => prompt.trim().length >= 3 && !isBusy;

  GenerateState copyWith({
    GenerateStatus? status,
    String? prompt,
    GenerationOptions? options,
    double? progress,
    String? stageLabel,
    Duration? stageDuration,
    Generation? result,
    GenerationFailure? failure,
    bool? saveFailed,
    bool? isPro,
    int? remainingToday,
    bool clearResult = false,
    bool clearFailure = false,
  }) => GenerateState(
    status: status ?? this.status,
    prompt: prompt ?? this.prompt,
    options: options ?? this.options,
    progress: progress ?? this.progress,
    stageLabel: stageLabel ?? this.stageLabel,
    stageDuration: stageDuration ?? this.stageDuration,
    result: clearResult ? null : (result ?? this.result),
    failure: clearFailure ? null : (failure ?? this.failure),
    saveFailed: !clearResult && (saveFailed ?? this.saveFailed),
    isPro: isPro ?? this.isPro,
    remainingToday: remainingToday ?? this.remainingToday,
  );

  @override
  List<Object?> get props => [
    status,
    prompt,
    options,
    progress,
    stageLabel,
    stageDuration,
    result,
    failure,
    saveFailed,
    isPro,
    remainingToday,
  ];
}
