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

  Map<String, dynamic>? readObject(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } on FormatException {
      // Corrupt or migrated-away payload: drop it rather than crash on boot.
      _prefs.remove(key);
      return null;
    }
  }

  List<Map<String, dynamic>> readList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on FormatException {
      _prefs.remove(key);
      return const [];
    }
  }

  Future<void> writeObject(String key, Map<String, dynamic> value) =>
      _prefs.setString(key, jsonEncode(value));

  Future<void> writeList(String key, List<Map<String, dynamic>> value) =>
      _prefs.setString(key, jsonEncode(value));

  int readInt(String key, {int fallback = 0}) =>
      _prefs.getInt(key) ?? fallback;

  Future<void> writeInt(String key, int value) => _prefs.setInt(key, value);

  String? readString(String key) => _prefs.getString(key);

  Future<void> writeString(String key, String value) =>
      _prefs.setString(key, value);

  /// Approximate on-disk size of one key, for the storage row in settings.
  int byteSizeOf(String key) => (_prefs.getString(key) ?? '').length;

  Future<void> remove(String key) => _prefs.remove(key);

  Future<void> clear() => _prefs.clear();
}
