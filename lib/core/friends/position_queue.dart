import 'dart:convert';
import 'dart:io';

import 'models.dart';

/// Positions waiting to be sent, persisted to a small JSON file so they
/// survive the app being killed while offline.
///
/// The queue is deliberately tiny: friends only care where you are now (plus a
/// short trail), so when it overflows the oldest entries are dropped.
class PositionQueue {
  final File file;
  final int maxLength;
  final List<SharedPosition> _items = [];
  bool _loaded = false;
  Future<void>? _persisting;
  bool _persistDirty = false;

  PositionQueue(this.file, {this.maxLength = 30});

  int get length => _items.length;
  bool get isEmpty => _items.isEmpty;
  List<SharedPosition> get items => List.unmodifiable(_items);

  /// Read the persisted queue. Safe to call more than once; a missing or
  /// corrupt file just means an empty queue.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      if (!await file.exists()) return;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! List) return;
      for (final o in decoded) {
        final p = SharedPosition.fromJson(o);
        if (p != null) _items.add(p);
      }
      _items.sort((a, b) => a.t.compareTo(b.t));
      _trim();
    } catch (_) {
      _items.clear();
    }
  }

  /// Add a position (replacing one with the same fix time) and persist.
  Future<void> add(SharedPosition p) async {
    if (!p.lat.isFinite ||
        !p.lon.isFinite ||
        (p.alt != null && !p.alt!.isFinite) ||
        (p.speed != null && !p.speed!.isFinite) ||
        (p.heading != null && !p.heading!.isFinite) ||
        (p.accuracy != null && !p.accuracy!.isFinite)) {
      return;
    }
    await load();
    _items.removeWhere((e) => e.t == p.t);
    _items.add(p);
    _items.sort((a, b) => a.t.compareTo(b.t));
    _trim();
    await _persist();
  }

  /// The newest [count] positions, oldest first.
  List<SharedPosition> latest(int count) =>
      _items.length <= count ? List.of(_items) : _items.sublist(_items.length - count);

  /// Drop everything with a fix time up to and including [t] and persist.
  Future<void> removeUpTo(int t) async {
    await load();
    final before = _items.length;
    _items.removeWhere((e) => e.t <= t);
    if (_items.length != before) await _persist();
  }

  /// Drop entries older than [minT] except the newest one (the latest known
  /// position is still worth sending however old it is).
  Future<void> dropOlderThan(int minT) async {
    await load();
    if (_items.length <= 1) return;
    final newest = _items.last;
    final before = _items.length;
    _items.removeWhere((e) => e.t < minT && !identical(e, newest));
    if (_items.length != before) await _persist();
  }

  Future<void> clear() async {
    await load();
    if (_items.isEmpty) return;
    _items.clear();
    await _persist();
  }

  void _trim() {
    if (_items.length > maxLength) _items.removeRange(0, _items.length - maxLength);
  }

  Future<void> _persist() async {
    _persistDirty = true;
    final inFlight = _persisting;
    if (inFlight != null) {
      await inFlight;
      return;
    }
    final loop = _drainPersist();
    _persisting = loop;
    try {
      await loop;
    } finally {
      _persisting = null;
    }
  }

  Future<void> _drainPersist() async {
    while (_persistDirty) {
      _persistDirty = false;
      try {
        // Snapshot synchronously before awaiting I/O; write-then-rename so a
        // kill mid-write cannot leave a half file.
        final payload = jsonEncode([for (final p in _items) p.toJson()]);
        final tmp = File('${file.path}.tmp');
        await tmp.writeAsString(payload, flush: true);
        await tmp.rename(file.path);
      } catch (_) {
        // Persistence is best effort; the in-memory queue still works.
      }
    }
  }
}
