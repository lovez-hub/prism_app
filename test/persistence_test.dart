import 'dart:convert';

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
import 'package:test_app/features/history/history_cubit.dart';
import 'package:test_app/features/settings/settings_cubit.dart';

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
    await SubscriptionRepository(store)
        .purchase(PlanId.annual, now: DateTime(2026, 8, 21));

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

  test(
    'the free allowance carries over within a day and resets the next',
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
      expect(UsageRepository(store).usedToday(now: DateTime(2026, 8, 22)), 0);
    },
  );

  test(
    'the library salvages valid entries in order and skips duplicates',
    () async {
      await store.writeString(
        'history.v1',
        jsonEncode([
          null,
          sample('first').toJson(),
          11,
          {'id': 'missing'},
          {...sample('bad-date').toJson(), 'createdAt': 'yesterday'},
          sample('second').toJson(),
          sample('first').toJson(),
        ]),
      );
      final history = HistoryRepository(store);
      expect(history.items, [sample('first'), sample('second')]);
      await history.remove('first');
      expect(HistoryRepository(store).items, [sample('second')]);
    },
  );

  test('wrong JSON roots and preference types do not prevent launch', () async {
    await store.writeString('history.v1', '{}');
    await store.writeString('settings.v1', '[]');
    await store.writeInt('subscription.v1', 42);
    await store.writeString('usage.day.v1', 'invalid');
    expect(HistoryRepository(store).items, isEmpty);
    expect(SettingsRepository(store).current, const AppSettings());
    expect(SubscriptionRepository(store).current.isPro, isFalse);
    expect(
      UsageRepository(store).remainingToday(),
      UsageRepository.freeDailyLimit,
    );
  });

  test(
    'invalid fields fall back individually without losing valid settings',
    () async {
      await store.writeObject('settings.v1', {
        'hapticsEnabled': 'false',
        'saveToHistory': false,
        'themeMode': 'dark',
        'lastOptions': {
          'style': 'anime',
          'creativity': 8,
          'seed': 'broken',
          'negativePrompt': 42,
        },
      });
      final settings = SettingsRepository(store).current;
      expect(settings.hapticsEnabled, isTrue);
      expect(settings.saveToHistory, isFalse);
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.lastOptions.style, ArtStyle.anime);
      expect(settings.lastOptions.creativity, inInclusiveRange(0, 1));
      expect(settings.lastOptions.seed, isNull);
      expect(settings.lastOptions.negativePrompt, isEmpty);
    },
  );

  test('invalid plan records do not grant Pro on relaunch', () async {
    for (final value in [
      {'plan': 'monthly', 'purchasedAt': 'invalid'},
      {'plan': 'annual'},
      {'plan': 12},
    ]) {
      await store.writeObject('subscription.v1', value);
      expect(SubscriptionRepository(store).current.isPro, isFalse);
    }
  });

  test('renewal uses the same calendar day or the last day of the month', () {
    final monthly = Subscription(
      plan: PlanId.monthly,
      purchasedAt: DateTime.utc(2028, 1, 31, 14),
    );
    final annual = Subscription(
      plan: PlanId.annual,
      purchasedAt: DateTime(2027, 11, 5),
    );
    expect(monthly.renewsAt, DateTime.utc(2028, 2, 29, 14));
    expect(annual.renewsAt, DateTime(2028, 11, 5));
  });

  test(
    'simultaneous successes cannot lose a credit on rollover or relaunch',
    () async {
      final usage = UsageRepository(store);
      final day = DateTime(2026, 8, 22);
      await usage.recordGeneration(now: DateTime(2026, 8, 21));
      await Future.wait(
        List.generate(4, (_) => usage.recordGeneration(now: day)),
      );
      expect(UsageRepository(store).remainingToday(now: day), 1);
      expect(usage.usedToday(now: day), 4);
    },
  );

  test('the existing allowance survives migration and can be reset', () async {
    await store.writeInt('usage.day.v1', 20260822);
    await store.writeInt('usage.count.v1', 3);
    final day = DateTime(2026, 8, 22);
    final usage = UsageRepository(store);
    expect(usage.usedToday(now: day), 3);
    await usage.recordGeneration(now: day);
    expect(UsageRepository(store).usedToday(now: day), 4);
    await usage.reset();
    expect(UsageRepository(store).usedToday(now: day), 0);
  });

  test('storage reports UTF-8 bytes for multilingual prompts', () async {
    const prompt = 'Санкт-Петербург 🌇';
    await store.writeString('history.v1', prompt);
    expect(store.byteSizeOf('history.v1'), utf8.encode(prompt).length);
  });

  test('a damaged timestamp cannot stop the library from opening', () async {
    await store.writeInt('history.lastViewed.v1', 9223372036854775807);
    final history = HistoryCubit(HistoryRepository(store), store);
    addTearDown(history.close);
    expect(history.state.lastViewedAt, DateTime.fromMillisecondsSinceEpoch(0));
  });

  test('changing settings in the same frame keeps both preferences', () async {
    final settings = SettingsRepository(store);
    final cubit = SettingsCubit(
      settings: settings,
      history: HistoryRepository(store),
      subscriptions: SubscriptionRepository(store),
      usage: UsageRepository(store),
      store: store,
    );
    addTearDown(cubit.close);
    cubit.setHaptics(enabled: false);
    cubit.setSaveToHistory(enabled: false);
    final restored = SettingsRepository(store).current;
    expect(restored.hapticsEnabled, isFalse);
    expect(restored.saveToHistory, isFalse);
  });

  test('a corrupt payload is dropped instead of crashing the launch', () async {
    await store.writeString('history.v1', 'not json at all');

    expect(HistoryRepository(store).items, isEmpty);
  });
}
