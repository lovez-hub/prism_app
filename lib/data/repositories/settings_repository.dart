import 'dart:async';

import '../local/preferences_store.dart';
import '../models/app_settings.dart';
import '../models/generation_options.dart';

class SettingsRepository {
  SettingsRepository(this._store) {
    final json = _store.readObject(_key);
    _current = json == null ? const AppSettings() : AppSettings.fromJson(json);
  }

  final PreferencesStore _store;
  static const _key = 'settings.v1';

  late AppSettings _current;
  final _controller = StreamController<AppSettings>.broadcast();

  AppSettings get current => _current;

  Stream<AppSettings> watch() async* {
    yield _current;
    yield* _controller.stream;
  }

  /// The options the composer should open with.
  GenerationOptions get startingOptions => _current.rememberLastOptions
      ? _current.lastOptions
      : const GenerationOptions();

  Future<void> save(AppSettings next) async {
    _current = next;
    _controller.add(next);
    await _store.writeObject(_key, next.toJson());
  }

  /// Written after a successful generation rather than on every chip tap.
  Future<void> rememberOptions(GenerationOptions options) =>
      save(_current.copyWith(lastOptions: options));

  Future<void> dispose() => _controller.close();
}
