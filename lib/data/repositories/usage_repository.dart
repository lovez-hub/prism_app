import 'dart:async';

import '../local/preferences_store.dart';

/// Tracks the free tier's daily allowance.
///
/// Stored as (day-stamp, count) so the reset is implicit: a new day makes the
/// stored count irrelevant without needing a timer or a background job.
class UsageRepository {
  UsageRepository(this._store);

  final PreferencesStore _store;
  static const _key = 'usage.v2';
  static const _dayKey = 'usage.day.v1';
  static const _countKey = 'usage.count.v1';

  static const freeDailyLimit = 5;

  final _controller = StreamController<int>.broadcast();

  static int _dayStamp(DateTime now) =>
      now.year * 10000 + now.month * 100 + now.day;

  int usedToday({DateTime? now}) {
    final today = _dayStamp(now ?? DateTime.now());
    final record = _store.readObject(_key);
    if (record != null) {
      final count = record['count'];
      return record['day'] == today && count is int && count > 0 ? count : 0;
    }
    if (_store.readInt(_dayKey, fallback: -1) != today) return 0;
    final count = _store.readInt(_countKey);
    return count > 0 ? count : 0;
  }

  int remainingToday({DateTime? now}) =>
      (freeDailyLimit - usedToday(now: now)).clamp(0, freeDailyLimit);

  Stream<int> watchUsedToday() async* {
    yield usedToday();
    yield* _controller.stream;
  }

  /// Called only after a *successful* generation — a failed render must not
  /// cost the user one of their five.
  Future<void> recordGeneration({DateTime? now}) async {
    final moment = now ?? DateTime.now();
    final used = usedToday(now: moment) + 1;
    await _store.writeObject(_key, {'day': _dayStamp(moment), 'count': used});
    _controller.add(used);
  }

  void refresh() => _controller.add(usedToday());

  Future<void> reset() async {
    await Future.wait([
      _store.remove(_dayKey),
      _store.remove(_countKey),
      _store.remove(_key),
    ]);
    _controller.add(0);
  }

  Future<void> dispose() => _controller.close();
}
