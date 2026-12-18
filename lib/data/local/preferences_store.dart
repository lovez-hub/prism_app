import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin JSON-in-key-value wrapper over [SharedPreferences].
///
/// Everything this app persists is small (settings, a subscription flag, a
/// capped list of generation metadata), so a key-value store is the right
/// size of tool — see the README for why there is no database here.
class PreferencesStore {
  PreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<PreferencesStore> open() async =>
      PreferencesStore(await SharedPreferences.getInstance());

  Object? _decode(String key) {
    final raw = readString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      _prefs.remove(key);
      return null;
    }
  }

  Map<String, dynamic>? readObject(String key) {
    final value = _decode(key);
    return value is Map<String, dynamic> ? value : null;
  }

  List<Map<String, dynamic>> readList(String key) {
    final value = _decode(key);
    return value is List<dynamic>
        ? value.whereType<Map<String, dynamic>>().toList(growable: false)
        : const [];
  }

  Future<void> writeObject(String key, Map<String, dynamic> value) =>
      _prefs.setString(key, jsonEncode(value));

  Future<void> writeList(String key, List<Map<String, dynamic>> value) =>
      _prefs.setString(key, jsonEncode(value));

  int readInt(String key, {int fallback = 0}) {
    final value = _prefs.get(key);
    return value is int ? value : fallback;
  }

  Future<void> writeInt(String key, int value) => _prefs.setInt(key, value);

  String? readString(String key) {
    final value = _prefs.get(key);
    return value is String ? value : null;
  }

  Future<void> writeString(String key, String value) =>
      _prefs.setString(key, value);

  /// Approximate on-disk size of one key, for the storage row in settings.
  int byteSizeOf(String key) => utf8.encode(readString(key) ?? '').length;

  Future<void> remove(String key) => _prefs.remove(key);

  Future<void> clear() => _prefs.clear();
}
