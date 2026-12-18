import 'dart:async';

import '../local/preferences_store.dart';
import '../models/generation.dart';

/// Owns the persisted library of generations and broadcasts every change, so
/// the composer can add an image and the library updates without being told.
class HistoryRepository {
  HistoryRepository(this._store) {
    final restored = <String, Generation>{};
    for (final entry in _store.readList(_key)) {
      try {
        final item = Generation.fromJson(entry);
        restored.putIfAbsent(item.id, () => item);
        if (restored.length == maxItems) break;
      } on FormatException {
        continue;
      }
    }
    _items = List.unmodifiable(restored.values);
  }

  final PreferencesStore _store;
  static const _key = 'history.v1';

  /// Oldest entries are dropped past this point. Nobody scrolls 200 images
  /// back, and prefs is not the place for unbounded growth.
  static const maxItems = 120;

  late List<Generation> _items;
  final _controller = StreamController<List<Generation>>.broadcast();

  List<Generation> get items => _items;

  Stream<List<Generation>> watch() async* {
    yield _items;
    yield* _controller.stream;
  }

  int get storageBytes => _store.byteSizeOf(_key);

  Future<void> add(Generation generation) => _commit([
    generation,
    ..._items.where((item) => item.id != generation.id).take(maxItems - 1),
  ]);

  Future<void> remove(String id) =>
      _commit(_items.where((item) => item.id != id).toList(growable: false));

  Future<void> removeWatermark(String id) => _commit([
    for (final item in _items)
      if (item.id == id) item.copyWith(watermarked: false) else item,
  ]);

  Future<void> clear() => _commit(const []);

  Future<void> _commit(List<Generation> next) async {
    _items = List.unmodifiable(next);
    _controller.add(_items);
    await _store.writeList(
      _key,
      next.map((item) => item.toJson()).toList(growable: false),
    );
  }

  Future<void> dispose() => _controller.close();
}
