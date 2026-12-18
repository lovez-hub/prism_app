import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/local/preferences_store.dart';
import '../../data/models/app_settings.dart';
import '../../data/repositories/history_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/subscription_repository.dart';
import '../../data/repositories/usage_repository.dart';

class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit({
    required SettingsRepository settings,
    required this._history,
    required this._subscriptions,
    required this._usage,
    required this._store,
  }) : _settings = settings,
       super(settings.current) {
    _subscription = _settings.watch().listen(emit);
  }

  final SettingsRepository _settings;
  final HistoryRepository _history;
  final SubscriptionRepository _subscriptions;
  final UsageRepository _usage;
  final PreferencesStore _store;
  late final StreamSubscription<AppSettings> _subscription;

  void setThemeMode(ThemeMode mode) =>
      _settings.save(_settings.current.copyWith(themeMode: mode));

  void setHaptics({required bool enabled}) =>
      _settings.save(_settings.current.copyWith(hapticsEnabled: enabled));

  void setSaveToHistory({required bool enabled}) =>
      _settings.save(_settings.current.copyWith(saveToHistory: enabled));

  void setRememberLastOptions({required bool enabled}) =>
      _settings.save(_settings.current.copyWith(rememberLastOptions: enabled));

  int get storageBytes => _history.storageBytes;

  Future<void> clearHistory() => _history.clear();

  /// Full factory reset — library, subscription, quota and preferences.
  Future<void> resetEverything() async {
    await _history.clear();
    await _subscriptions.cancel();
    await _usage.reset();
    await _settings.save(const AppSettings());
    await _store.remove('history.v1');
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
