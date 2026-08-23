import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/data/local/preferences_store.dart';
import 'package:test_app/data/models/generation.dart';
import 'package:test_app/data/models/generation_failure.dart';
import 'package:test_app/data/models/generation_options.dart';
import 'package:test_app/data/models/subscription.dart';
import 'package:test_app/data/repositories/history_repository.dart';
import 'package:test_app/data/repositories/settings_repository.dart';
import 'package:test_app/data/repositories/subscription_repository.dart';
import 'package:test_app/data/repositories/usage_repository.dart';
import 'package:test_app/data/services/mock_image_generator.dart';
import 'package:test_app/features/generate/bloc/generate_bloc.dart';

void main() {
  late PreferencesStore store;
  late HistoryRepository history;
  late SettingsRepository settings;
  late SubscriptionRepository subscriptions;
  late UsageRepository usage;
  late MockImageGenerator generator;

  const settled = Duration(milliseconds: 500);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await PreferencesStore.open();
    history = HistoryRepository(store);
    settings = SettingsRepository(store);
    subscriptions = SubscriptionRepository(store);
    usage = UsageRepository(store);
    // Seeded and time-scaled: renders finish in milliseconds and never fail
    // by chance.
    generator = MockImageGenerator(
      random: Random(7),
      timeScale: 0.01,
      simulateFailures: false,
    );
  });

  GenerateBloc buildBloc() => GenerateBloc(
    generator: generator,
    history: history,
    settings: settings,
    subscriptions: subscriptions,
    usage: usage,
  );

  group('a free user', () {
    blocTest<GenerateBloc, GenerateState>(
      'gets a watermarked image, saved to the library, and spends one credit',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const GeneratePromptChanged('a quiet harbour at dawn'))
        ..add(const GenerateRequested()),
      wait: settled,
      verify: (bloc) {
        expect(bloc.state.status, GenerateStatus.success);
        expect(bloc.state.result!.watermarked, isTrue);
        expect(history.items, hasLength(1));
        expect(history.items.single.prompt, 'a quiet harbour at dawn');
        expect(usage.usedToday(), 1);
      },
    );

    blocTest<GenerateBloc, GenerateState>(
      'is blocked once the daily allowance is gone',
      setUp: () async {
        for (var i = 0; i < UsageRepository.freeDailyLimit; i++) {
          await usage.recordGeneration();
        }
      },
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const GeneratePromptChanged('one more please'))
        ..add(const GenerateRequested()),
      wait: settled,
      verify: (bloc) {
        expect(bloc.state.status, GenerateStatus.quotaBlocked);
        expect(history.items, isEmpty);
      },
    );

    blocTest<GenerateBloc, GenerateState>(
      'cannot sneak a Pro option past the composer',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const GeneratePromptChanged('neon city'))
        ..add(const GenerateStyleSelected(ArtStyle.neonNoir))
        ..add(const GenerateQualitySelected(QualityLevel.ultra))
        ..add(const GenerateRequested()),
      wait: settled,
      verify: (bloc) {
        expect(bloc.state.result!.options.style, ArtStyle.photoreal);
        expect(bloc.state.result!.options.quality, QualityLevel.standard);
      },
    );
  });

  group('a Pro user', () {
    setUp(() async {
      await subscriptions.purchase(PlanId.annual, now: DateTime.now());
    });

    blocTest<GenerateBloc, GenerateState>(
      'gets a clean image and spends no credits',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const GeneratePromptChanged('cinematic desert highway'))
        ..add(const GenerateStyleSelected(ArtStyle.cinematic))
        ..add(const GenerateRequested()),
      wait: settled,
      verify: (bloc) {
        expect(bloc.state.result!.watermarked, isFalse);
        expect(bloc.state.result!.options.style, ArtStyle.cinematic);
        expect(usage.usedToday(), 0);
      },
    );

    blocTest<GenerateBloc, GenerateState>(
      'loses Pro-only options again if the subscription lapses',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const GenerateStyleSelected(ArtStyle.watercolor));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await subscriptions.cancel();
      },
      wait: const Duration(milliseconds: 100),
      verify: (bloc) {
        expect(bloc.state.isPro, isFalse);
        expect(bloc.state.options.style, ArtStyle.photoreal);
      },
    );
  });

  group('the library', () {
    blocTest<GenerateBloc, GenerateState>(
      'deleting the shown result elsewhere clears it from the composer too',
      build: buildBloc,
      act: (bloc) async {
        bloc
          ..add(const GeneratePromptChanged('a quiet harbour at dawn'))
          ..add(const GenerateRequested());
        await Future<void>.delayed(settled);
        await history.remove(bloc.state.result!.id);
      },
      wait: const Duration(milliseconds: 50),
      verify: (bloc) {
        expect(bloc.state.status, GenerateStatus.idle);
        expect(bloc.state.result, isNull);
      },
    );

    blocTest<GenerateBloc, GenerateState>(
      'an unrelated library change does not disturb an unsaved result',
      setUp: () async {
        await settings.save(settings.current.copyWith(saveToHistory: false));
      },
      build: buildBloc,
      act: (bloc) async {
        bloc
          ..add(const GeneratePromptChanged('a quiet harbour at dawn'))
          ..add(const GenerateRequested());
        await Future<void>.delayed(settled);
        // Never saved (saveToHistory is off), so this add/remove pair is a
        // change to a genuinely different item, not the one on screen.
        final result = bloc.state.result!;
        final other = Generation(
          id: 'unrelated',
          prompt: result.prompt,
          options: result.options,
          seed: result.seed,
          createdAt: result.createdAt,
          watermarked: result.watermarked,
          renderMillis: result.renderMillis,
        );
        await history.add(other);
        await history.remove(other.id);
      },
      wait: const Duration(milliseconds: 50),
      verify: (bloc) {
        expect(bloc.state.status, GenerateStatus.success);
        expect(bloc.state.result, isNotNull);
      },
    );
  });

  group('failures', () {
    blocTest<GenerateBloc, GenerateState>(
      'a rejected prompt is reported and costs nothing',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const GeneratePromptChanged('nsfw something'))
        ..add(const GenerateRequested()),
      wait: settled,
      verify: (bloc) {
        expect(bloc.state.status, GenerateStatus.failure);
        expect(bloc.state.failure!.kind, FailureKind.contentPolicy);
        expect(bloc.state.failure!.isRetryable, isFalse);
        expect(usage.usedToday(), 0);
        expect(history.items, isEmpty);
      },
    );

    blocTest<GenerateBloc, GenerateState>(
      'cancelling mid-render leaves nothing behind',
      build: buildBloc,
      act: (bloc) async {
        bloc
          ..add(const GeneratePromptChanged('a long slow render'))
          ..add(const GenerateRequested());
        await Future<void>.delayed(const Duration(milliseconds: 8));
        bloc.add(const GenerateCancelled());
      },
      wait: settled,
      verify: (bloc) {
        expect(bloc.state.status, GenerateStatus.idle);
        expect(bloc.state.result, isNull);
        expect(history.items, isEmpty);
        expect(usage.usedToday(), 0);
      },
    );
  });
}
