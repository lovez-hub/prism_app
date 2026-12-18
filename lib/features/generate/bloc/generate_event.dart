part of 'generate_bloc.dart';

sealed class GenerateEvent extends Equatable {
  const GenerateEvent();

  @override
  List<Object?> get props => const [];
}

class GeneratePromptChanged extends GenerateEvent {
  const GeneratePromptChanged(this.prompt);
  final String prompt;
  @override
  List<Object?> get props => [prompt];
}

class GenerateNegativePromptChanged extends GenerateEvent {
  const GenerateNegativePromptChanged(this.value);
  final String value;
  @override
  List<Object?> get props => [value];
}

class GenerateStyleSelected extends GenerateEvent {
  const GenerateStyleSelected(this.style);
  final ArtStyle style;
  @override
  List<Object?> get props => [style];
}

class GenerateRatioSelected extends GenerateEvent {
  const GenerateRatioSelected(this.ratio);
  final ImageRatio ratio;
  @override
  List<Object?> get props => [ratio];
}

class GenerateQualitySelected extends GenerateEvent {
  const GenerateQualitySelected(this.quality);
  final QualityLevel quality;
  @override
  List<Object?> get props => [quality];
}

class GenerateCreativityChanged extends GenerateEvent {
  const GenerateCreativityChanged(this.value);
  final double value;
  @override
  List<Object?> get props => [value];
}

class GenerateSeedLockToggled extends GenerateEvent {
  const GenerateSeedLockToggled({required this.locked});
  final bool locked;
  @override
  List<Object?> get props => [locked];
}

class GenerateSeedChanged extends GenerateEvent {
  const GenerateSeedChanged(this.seed);
  final int seed;
  @override
  List<Object?> get props => [seed];
}

/// Reuse an earlier generation's prompt and options.
class GenerateTemplateApplied extends GenerateEvent {
  const GenerateTemplateApplied(this.source);
  final Generation source;
  @override
  List<Object?> get props => [source];
}

class GenerateRequested extends GenerateEvent {
  const GenerateRequested();
}

class GenerateReset extends GenerateEvent {
  const GenerateReset();
}

class GenerateCancelled extends GenerateEvent {
  const GenerateCancelled();
}

class GenerateResultDismissed extends GenerateEvent {
  const GenerateResultDismissed();
}

/// The paywall triggered by an exhausted quota has been dealt with.
class GenerateQuotaAcknowledged extends GenerateEvent {
  const GenerateQuotaAcknowledged();
}

/// Pro action: lift the watermark from the image on screen.
class GenerateWatermarkRemoved extends GenerateEvent {
  const GenerateWatermarkRemoved();
}

class _GenerateEntitlementsChanged extends GenerateEvent {
  const _GenerateEntitlementsChanged({
    required this.isPro,
    required this.remainingToday,
  });
  final bool isPro;
  final int remainingToday;
  @override
  List<Object?> get props => [isPro, remainingToday];
}

class _GenerateHistoryChanged extends GenerateEvent {
  const _GenerateHistoryChanged(this.items);
  final List<Generation> items;
  @override
  List<Object?> get props => [items];
}
