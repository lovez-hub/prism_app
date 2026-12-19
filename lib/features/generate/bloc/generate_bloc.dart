import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/generation.dart';
import '../../../data/models/generation_failure.dart';
import '../../../data/models/generation_options.dart';
import '../../../data/models/subscription.dart';
import '../../../data/repositories/history_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/subscription_repository.dart';
import '../../../data/repositories/usage_repository.dart';
import '../../../data/services/mock_image_generator.dart';

part 'generate_event.dart';
part 'generate_state.dart';

/// Owns the composer: the prompt, the options, and the lifecycle of a render.
class GenerateBloc extends Bloc<GenerateEvent, GenerateState> {
  GenerateBloc({
    required this._generator,
    required this._history,
    required SettingsRepository settings,
    required SubscriptionRepository subscriptions,
    required UsageRepository usage,
  }) : _settings = settings,
       _subscriptions = subscriptions,
       _usage = usage,
       super(
         GenerateState(
           options: subscriptions.current.isPro
               ? settings.startingOptions
               : settings.startingOptions.downgradedToFree(),
           isPro: subscriptions.current.isPro,
           remainingToday: usage.remainingToday(),
         ),
       ) {
    on<GeneratePromptChanged>(
      (event, emit) => emit(state.copyWith(prompt: event.prompt)),
    );
    on<GenerateNegativePromptChanged>(
      (event, emit) => emit(
        state.copyWith(
          options: state.options.copyWith(negativePrompt: event.value),
        ),
      ),
    );
    on<GenerateStyleSelected>(
      (event, emit) => emit(
        state.copyWith(options: state.options.copyWith(style: event.style)),
      ),
    );
    on<GenerateRatioSelected>(
      (event, emit) => emit(
        state.copyWith(options: state.options.copyWith(ratio: event.ratio)),
      ),
    );
    on<GenerateQualitySelected>(
      (event, emit) => emit(
        state.copyWith(options: state.options.copyWith(quality: event.quality)),
      ),
    );
    on<GenerateCreativityChanged>(
      (event, emit) => emit(
        state.copyWith(
          options: state.options.copyWith(creativity: event.value),
        ),
      ),
    );
    on<GenerateSeedLockToggled>(
      (event, emit) => emit(
        state.copyWith(
          options: event.locked
              ? state.options.copyWith(seed: _generator.newSeed() % 1000000)
              : state.options.copyWith(clearSeed: true),
        ),
      ),
    );
    on<GenerateSeedChanged>(
      (event, emit) => emit(
        state.copyWith(options: state.options.copyWith(seed: event.seed)),
      ),
    );
    on<GenerateTemplateApplied>((event, emit) {
      unawaited(_stopRender());
      emit(
        GenerateState(
          prompt: event.source.prompt,
          options: _subscriptions.current.isPro
              ? event.source.options
              : event.source.options.downgradedToFree(),
          isPro: _subscriptions.current.isPro,
          remainingToday: _usage.remainingToday(),
        ),
      );
    });
    on<GenerateResultDismissed>((event, emit) {
      unawaited(_stopRender());
      emit(
        state.copyWith(
          status: GenerateStatus.idle,
          clearResult: true,
          clearFailure: true,
        ),
      );
    });
    on<GenerateQuotaAcknowledged>((event, emit) {
      if (state.status != GenerateStatus.quotaBlocked) return;
      emit(
        state.copyWith(
          status: state.result == null
              ? GenerateStatus.idle
              : GenerateStatus.success,
        ),
      );
    });
    on<GenerateReset>((event, emit) {
      unawaited(_stopRender());
      emit(const GenerateState());
    });
    on<GenerateCancelled>(_onCancelled);
    on<GenerateRequested>(_onRequested);
    on<GenerateWatermarkRemoved>(_onWatermarkRemoved);
    on<_GenerateEntitlementsChanged>(_onEntitlementsChanged);
    on<_GenerateHistoryChanged>(_onHistoryChanged);

    _historySub = _history.watch().listen(
      (items) => add(_GenerateHistoryChanged(items)),
    );

    _subscriptionSub = _subscriptions.watch().listen(
      (value) => add(
        _GenerateEntitlementsChanged(
          isPro: value.isPro,
          remainingToday: _usage.remainingToday(),
        ),
      ),
    );
    _usageSub = _usage.watchUsedToday().listen(
      (_) => add(
        _GenerateEntitlementsChanged(
          isPro: _subscriptions.current.isPro,
          remainingToday: _usage.remainingToday(),
        ),
      ),
    );
  }

  final MockImageGenerator _generator;
  final HistoryRepository _history;
  final SettingsRepository _settings;
  final SubscriptionRepository _subscriptions;
  final UsageRepository _usage;

  late final StreamSubscription<Subscription> _subscriptionSub;
  late final StreamSubscription<int> _usageSub;
  late final StreamSubscription<List<Generation>> _historySub;

  /// Ids seen in the library as of the last emission, so a real deletion
  /// (present, then gone) can be told apart from a result that was simply
  /// never saved (saveToHistory off) and so was never in this set at all.
  Set<String> _knownHistoryIds = {};

  StreamIterator<GenerationProgress>? _activeRender;

  Future<void> _stopRender() async {
    final active = _activeRender;
    _activeRender = null;
    try {
      await active?.cancel();
    } on GenerationFailure {
      return;
    }
  }

  Future<void> _onRequested(
    GenerateRequested event,
    Emitter<GenerateState> emit,
  ) async {
    final prompt = state.prompt.trim();
    if (prompt.length < 3 || state.status == GenerateStatus.generating) return;

    // Read entitlements from the repository, not from state: a purchase that
    // just completed may not have reached the state yet.
    final isPro = _subscriptions.current.isPro;
    if (!isPro && _usage.remainingToday() <= 0) {
      emit(state.copyWith(status: GenerateStatus.quotaBlocked));
      return;
    }

    final options = isPro ? state.options : state.options.downgradedToFree();
    final render = StreamIterator(
      _generator.render(prompt: prompt, options: options),
    );
    _activeRender = render;
    final startedAt = DateTime.now();

    emit(
      state.copyWith(
        status: GenerateStatus.generating,
        options: options,
        progress: 0,
        stageLabel: 'Warming up',
        stageDuration: Duration.zero,
        clearFailure: true,
        clearResult: true,
      ),
    );

    try {
      while (await render.moveNext()) {
        if (!identical(_activeRender, render) || emit.isDone) return;
        final step = render.current;
        emit(
          state.copyWith(
            status: GenerateStatus.generating,
            progress: step.value,
            stageLabel: step.label,
            stageDuration: step.stepDuration,
          ),
        );
      }
    } on GenerationFailure catch (failure) {
      if (!identical(_activeRender, render) || emit.isDone) return;
      _activeRender = null;
      emit(state.copyWith(status: GenerateStatus.failure, failure: failure));
      return;
    }

    if (!identical(_activeRender, render) || emit.isDone) return;

    final generation = Generation(
      id: '${startedAt.microsecondsSinceEpoch}',
      prompt: prompt,
      options: options,
      seed: options.seed ?? _generator.newSeed(),
      createdAt: DateTime.now(),
      watermarked: !isPro,
      renderMillis: DateTime.now().difference(startedAt).inMilliseconds,
    );

    _activeRender = null;
    final saving = Future.wait([
      if (_settings.current.saveToHistory) _history.add(generation),
      if (!isPro) _usage.recordGeneration(),
      _settings.rememberOptions(options),
    ]);
    emit(
      state.copyWith(
        status: GenerateStatus.success,
        result: generation,
        progress: 1,
        remainingToday: _usage.remainingToday(),
      ),
    );
    try {
      await saving;
    } on Exception {
      if (emit.isDone || state.result?.id != generation.id) return;
      emit(state.copyWith(saveFailed: true));
    }
  }

  void _onCancelled(GenerateCancelled event, Emitter<GenerateState> emit) {
    if (state.status != GenerateStatus.generating) return;
    unawaited(_stopRender());
    emit(
      state.copyWith(
        status: GenerateStatus.idle,
        progress: 0,
        stageLabel: '',
        clearResult: true,
        clearFailure: true,
      ),
    );
  }

  Future<void> _onWatermarkRemoved(
    GenerateWatermarkRemoved event,
    Emitter<GenerateState> emit,
  ) async {
    final result = state.result;
    if (result == null || !result.watermarked) return;
    if (!_subscriptions.current.isPro) return;
    if (_history.items.any((item) => item.id == result.id)) {
      await _history.removeWatermark(result.id);
    }
    if (emit.isDone || state.result?.id != result.id) return;
    emit(state.copyWith(result: result.copyWith(watermarked: false)));
  }

  void _onHistoryChanged(
    _GenerateHistoryChanged event,
    Emitter<GenerateState> emit,
  ) {
    final result = state.result;
    final wasSaved = result != null && _knownHistoryIds.contains(result.id);
    _knownHistoryIds = event.items.map((item) => item.id).toSet();
    if (result == null) return;
    final saved = event.items.where((item) => item.id == result.id).firstOrNull;
    if (saved != null) {
      if (saved != result) emit(state.copyWith(result: saved));
      return;
    }
    if (!wasSaved) return;
    // The image on screen was removed from the library elsewhere (the
    // Result page reached from here, or the Library tab) — showing it as
    // if it still exists would let "Regenerate"/"Details" act on nothing.
    emit(
      state.copyWith(
        status: GenerateStatus.idle,
        clearResult: true,
        clearFailure: true,
      ),
    );
  }

  void _onEntitlementsChanged(
    _GenerateEntitlementsChanged event,
    Emitter<GenerateState> emit,
  ) {
    emit(
      state.copyWith(
        isPro: event.isPro,
        remainingToday: event.remainingToday,
        // A lapsed subscription must not leave Pro-only options selected.
        options: event.isPro ? state.options : state.options.downgradedToFree(),
      ),
    );
  }

  @override
  Future<void> close() async {
    final stopping = _stopRender();
    await _subscriptionSub.cancel();
    await _usageSub.cancel();
    await _historySub.cancel();
    await super.close();
    await stopping;
  }
}
