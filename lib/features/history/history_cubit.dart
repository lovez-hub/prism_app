import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/local/preferences_store.dart';
import '../../data/models/generation.dart';
import '../../data/models/generation_options.dart';
import '../../data/repositories/history_repository.dart';

class HistoryState extends Equatable {
  const HistoryState({
    this.items = const [],
    this.styleFilter,
    required this.lastViewedAt,
  });

  final List<Generation> items;

  /// `null` means "all styles".
  final ArtStyle? styleFilter;

  /// Everything created after this point counts as unseen. Epoch zero (the
  /// default before the library has ever been opened) means every existing
  /// image starts out unseen, which is the correct first impression.
  final DateTime lastViewedAt;

  List<Generation> get visibleItems => styleFilter == null
      ? items
      : items.where((item) => item.options.style == styleFilter).toList();

  /// Styles that actually appear in the library — no point offering a filter
  /// that would return nothing.
  List<ArtStyle> get availableStyles {
    final styles = items.map((item) => item.options.style).toSet().toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return styles;
  }

  bool isNew(Generation generation) =>
      generation.createdAt.isAfter(lastViewedAt);

  int get unseenCount => items.where(isNew).length;

  bool get isEmpty => items.isEmpty;

  HistoryState copyWith({
    List<Generation>? items,
    ArtStyle? styleFilter,
    DateTime? lastViewedAt,
    bool clearFilter = false,
  }) => HistoryState(
    items: items ?? this.items,
    styleFilter: clearFilter ? null : (styleFilter ?? this.styleFilter),
    lastViewedAt: lastViewedAt ?? this.lastViewedAt,
  );

  @override
  List<Object?> get props => [items, styleFilter, lastViewedAt];
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repository, this._store)
    : super(
        HistoryState(
          items: _repository.items,
          lastViewedAt: DateTime.fromMillisecondsSinceEpoch(
            _lastViewedMillis(_store),
          ),
        ),
      ) {
    _subscription = _repository.watch().listen((items) {
      // A filtered-out style can disappear when its last image is deleted.
      final filter = state.styleFilter;
      final stillPresent =
          filter == null || items.any((item) => item.options.style == filter);
      emit(
        state.copyWith(
          items: items,
          styleFilter: stillPresent ? filter : null,
          clearFilter: !stillPresent,
        ),
      );
    });
  }

  final HistoryRepository _repository;
  final PreferencesStore _store;
  late final StreamSubscription<List<Generation>> _subscription;

  static const _lastViewedKey = 'history.lastViewed.v1';

  static int _lastViewedMillis(PreferencesStore store) {
    final value = store.readInt(_lastViewedKey);
    return value > 0 && value <= DateTime.now().millisecondsSinceEpoch
        ? value
        : 0;
  }

  void filterByStyle(ArtStyle? style) => emit(
    style == null
        ? state.copyWith(clearFilter: true)
        : state.copyWith(styleFilter: style),
  );

  /// Called when the user navigates away from the library, so the badge
  /// clears for what they just looked at without erasing the "new" markers
  /// while they're still on screen looking at them.
  Future<void> markViewed() async {
    final now = DateTime.now();
    emit(state.copyWith(lastViewedAt: now));
    await _store.writeInt(_lastViewedKey, now.millisecondsSinceEpoch);
  }

  Future<void> resetViewed() async {
    emit(
      state.copyWith(
        lastViewedAt: DateTime.fromMillisecondsSinceEpoch(0),
        clearFilter: true,
      ),
    );
    await _store.remove(_lastViewedKey);
  }

  Future<void> delete(String id) => _repository.remove(id);

  Future<void> removeWatermark(String id) => _repository.removeWatermark(id);

  Future<void> clearAll() => _repository.clear();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
