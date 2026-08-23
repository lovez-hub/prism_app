import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/data/local/preferences_store.dart';
import 'package:test_app/data/models/app_settings.dart';
import 'package:test_app/data/models/generation.dart';
import 'package:test_app/data/models/generation_options.dart';
import 'package:test_app/data/models/subscription.dart';
import 'package:test_app/data/repositories/history_repository.dart';
import 'package:test_app/data/repositories/settings_repository.dart';
import 'package:test_app/data/repositories/subscription_repository.dart';
import 'package:test_app/data/repositories/usage_repository.dart';

/// Everything here is really one question: does the app come back the way the
/// user left it? Each test writes through one repository, then builds a fresh
/// one over the same store to stand in for a relaunch.
void main() {
  late PreferencesStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await PreferencesStore.open();
  });

  Generation sample(String id) => Generation(
    id: id,
    prompt: 'a paper crane city at dusk',
    options: const GenerationOptions(
      style: ArtStyle.watercolor,
      ratio: ImageRatio.story,
      quality: QualityLevel.ultra,
      creativity: 0.8,
      negativePrompt: 'text',
      seed: 12345,
    ),
    seed: 12345,
    createdAt: DateTime(2026, 8, 21, 10, 30),
    watermarked: false,
    renderMillis: 3200,
  );

  test('the library survives a relaunch, options and all', () async {
    await HistoryRepository(store).add(sample('a'));

    final restored = HistoryRepository(store).items;

    expect(restored, hasLength(1));
    expect(restored.single, sample('a'));
  });

  test('the library is capped so preferences cannot grow forever', () async {
    final repository = HistoryRepository(store);
    for (var i = 0; i < HistoryRepository.maxItems + 10; i++) {
      await repository.add(sample('id-$i'));
    }

    expect(repository.items, hasLength(HistoryRepository.maxItems));
    // Newest first, oldest dropped.
    expect(repository.items.first.id, 'id-${HistoryRepository.maxItems + 9}');
  });

  test('removing a watermark sticks', () async {
    final repository = HistoryRepository(store);
    await repository.add(sample('a').copyWith(watermarked: true));

    await repository.removeWatermark('a');

    expect(HistoryRepository(store).items.single.watermarked, isFalse);
  });

  test('the subscription survives a relaunch', () async {
    await SubscriptionRepository(store).purchase(
      PlanId.annual,
      now: DateTime(2026, 8, 21),
    );

    final restored = SubscriptionRepository(store).current;

    expect(restored.isPro, isTrue);
    expect(restored.plan, PlanId.annual);
    expect(restored.renewsAt, DateTime(2027, 8, 21));
  });

  test('cancelling clears Pro for good', () async {
    final repository = SubscriptionRepository(store);
    await repository.purchase(PlanId.monthly, now: DateTime(2026, 8, 21));

    await repository.cancel();

    expect(SubscriptionRepository(store).current.isPro, isFalse);
  });

  test('settings survive a relaunch', () async {
    await SettingsRepository(store).save(
      const AppSettings(
        themeMode: ThemeMode.dark,
        hapticsEnabled: false,
        lastOptions: GenerationOptions(style: ArtStyle.anime),
      ),
    );

    final restored = SettingsRepository(store).current;

    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.hapticsEnabled, isFalse);
    expect(restored.lastOptions.style, ArtStyle.anime);
  });

  test('the free allowance carries over within a day and resets the next',
      () async {
    final repository = UsageRepository(store);
    final today = DateTime(2026, 8, 21, 23, 30);

    await repository.recordGeneration(now: today);
    await repository.recordGeneration(now: today);

    expect(UsageRepository(store).usedToday(now: today), 2);
    expect(
      UsageRepository(store).remainingToday(now: today),
      UsageRepository.freeDailyLimit - 2,
    );
    // Same stored counter, next calendar day.
    expect(UsageRepository(store).usedToday(now: DateTime(2026, 8, 22)), 0);
  });

  test('a corrupt payload is dropped instead of crashing the launch', () async {
    await store.writeString('history.v1', 'not json at all');

    expect(HistoryRepository(store).items, isEmpty);
  });
}
