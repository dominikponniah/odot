import 'db.dart';

/// Hybrid logical clock: every local write is stamped so it orders after
/// anything the device has already seen, and so a clock that runs ahead of the
/// server cannot make an edit jump the queue forever.
class HybridClock {
  HybridClock._(this._db, this._last, this._offset);

  final OdotDb _db;
  int _last;
  int _offset;

  static Future<HybridClock> load(OdotDb db) async {
    final last = await db.metaInt('clock.last');
    final offset = await db.metaInt('clock.offset');
    // A clock poisoned by a far-future observation must not keep stamping every
    // local write into the future. Keep the stored offset, but cap the carry.
    final ceiling = DateTime.now().millisecondsSinceEpoch + offset + _maxAhead;
    if (last > ceiling) await db.setMetaInt('clock.last', ceiling);
    return HybridClock._(db, last > ceiling ? ceiling : last, offset);
  }

  static const _maxAhead = Duration.millisecondsPerDay;

  /// Set when a server op carried an implausible timestamp; the UI can explain
  /// why local ordering ignored it.
  bool _sawFuture = false;
  bool get sawFuture => _sawFuture;

  int get last => _last;

  /// The next stamp: `max(now + offset, last + 1)`.
  ///
  /// Serialized and persisted before `_last` advances, so two concurrent writes
  /// cannot hand out the same stamp and a kill cannot leave the in-memory clock
  /// ahead of the stored one.
  Future<void> _serial = Future<void>.value();

  Future<int> next() {
    final run = _serial.then((_) async {
      final now = DateTime.now().millisecondsSinceEpoch + _offset;
      final ts = now > _last + 1 ? now : _last + 1;
      await _db.setMetaInt('clock.last', ts);
      _last = ts;
      return ts;
    });
    _serial = run.then((_) {}, onError: (_) {});
    return run;
  }

  /// Moves the clock past a value received from the server, unless it is more
  /// than a day ahead of this device: one bad clock (or a hostile server) must
  /// not make every later local edit sort into the future forever.
  void observe(int ts) {
    final ceiling = DateTime.now().millisecondsSinceEpoch + _offset + _maxAhead;
    if (ts > ceiling) {
      _sawFuture = true;
      return;
    }
    if (ts > _last) _last = ts;
  }

  /// Adopts the server's idea of now when the two differ by more than 2 s, so
  /// a device with a wrong clock does not keep stamping far in the future.
  Future<void> adopt(int serverTime) async {
    final skew = serverTime - DateTime.now().millisecondsSinceEpoch;
    final offset = skew.abs() > 2000 ? skew : 0;
    if (offset != _offset) {
      _offset = offset;
      await _db.setMetaInt('clock.offset', _offset);
    }
    await _db.setMetaInt('clock.last', _last);
  }
}
