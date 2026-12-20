import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A small document store kept in the browser (SharedPreferences, which is
/// localStorage on the web). Each collection is one JSON object of documents
/// keyed by id. Every document carries `updatedAt` (ms since epoch); deleted
/// documents stay as tombstones (`deleted: true`) so sync can pass deletes on.
class LocalStore {
  LocalStore(this._prefs);

  static const _prefix = 'altra.v1.';
  static const collections = [
    'profile',
    'settings',
    'program',
    'schedule',
    'overrides',
    'readiness',
    'workouts',
    'hydration',
    'food',
    'notes',
    'benchmarks',
    'skills',
    'swaps',
  ];

  final SharedPreferences _prefs;
  final Map<String, Map<String, Map<String, Object?>>> _data = {};
  final _changes = StreamController<String>.broadcast();

  /// Called after every local edit, with the collection and id (for sync).
  void Function(String collection, String id)? onLocalWrite;

  Stream<String> get changes => _changes.stream;

  static Future<LocalStore> open() async {
    final store = LocalStore(await SharedPreferences.getInstance());
    store._load();
    return store;
  }

  void _load() {
    for (final c in collections) {
      final raw = _prefs.getString('$_prefix$c');
      final map = <String, Map<String, Object?>>{};
      if (raw != null) {
        try {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          decoded.forEach((k, v) => map[k] = (v as Map).cast<String, Object?>());
        } catch (_) {
          // A damaged collection is skipped rather than crashing the app.
        }
      }
      _data[c] = map;
    }
  }

  Future<void> _save(String c) async {
    await _prefs.setString('$_prefix$c', jsonEncode(_data[c]));
    _changes.add(c);
  }

  /// Live documents in [c].
  List<Map<String, Object?>> all(String c) => (_data[c] ?? const {}).values.where((d) => d['deleted'] != true).toList();

  Map<String, Object?>? get(String c, String id) {
    final d = _data[c]?[id];
    return d == null || d['deleted'] == true ? null : d;
  }

  /// All documents including tombstones (for sync).
  Map<String, Map<String, Object?>> raw(String c) => _data[c] ?? const {};

  Future<void> put(String c, String id, Map<String, Object?> data) async {
    _data[c]![id] = {...data, 'id': id, 'updatedAt': DateTime.now().millisecondsSinceEpoch};
    await _save(c);
    onLocalWrite?.call(c, id);
  }

  Future<void> remove(String c, String id) async {
    if (_data[c]?[id] == null) return;
    _data[c]![id] = {'id': id, 'deleted': true, 'updatedAt': DateTime.now().millisecondsSinceEpoch};
    await _save(c);
    onLocalWrite?.call(c, id);
  }

  /// Applies a document from another device. Returns true if it changed.
  bool mergeRemote(String c, String id, Map<String, Object?> data) {
    final local = _data[c]?[id];
    final remoteAt = (data['updatedAt'] as num?)?.toInt() ?? 0;
    final localAt = (local?['updatedAt'] as num?)?.toInt() ?? -1;
    if (remoteAt <= localAt) return false;
    _data[c]![id] = Map<String, Object?>.from(data);
    return true;
  }

  Future<void> flush(Iterable<String> changed) async {
    for (final c in changed.toSet()) {
      await _save(c);
    }
  }

  /// Everything, for export / backup.
  Map<String, Object?> exportAll() => {
    'app': 'ALTRA',
    'version': 1,
    'exportedAt': DateTime.now().toIso8601String(),
    'data': {for (final c in collections) c: all(c)},
  };

  /// Restores a backup made by [exportAll]. Existing data is replaced.
  Future<void> importAll(Map<String, Object?> backup) async {
    final data = backup['data'];
    if (backup['app'] != 'ALTRA' || data is! Map) {
      throw const FormatException('This file is not an ALTRA backup.');
    }
    for (final c in collections) {
      final list = data[c];
      final now = DateTime.now().millisecondsSinceEpoch;
      // Keep tombstones for what the backup no longer has, so sync agrees.
      final next = <String, Map<String, Object?>>{
        for (final id in _data[c]!.keys) id: {'id': id, 'deleted': true, 'updatedAt': now},
      };
      if (list is List) {
        for (final item in list) {
          if (item is Map && item['id'] is String) {
            next[item['id'] as String] = {...item.cast<String, Object?>(), 'updatedAt': now};
          }
        }
      }
      _data[c] = next;
      await _save(c);
      for (final id in next.keys) {
        onLocalWrite?.call(c, id);
      }
    }
  }

  /// Deletes every document in [cs] (or all collections).
  Future<void> clear([Iterable<String>? cs]) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final c in cs ?? collections) {
      final ids = _data[c]!.keys.toList();
      for (final id in ids) {
        _data[c]![id] = {'id': id, 'deleted': true, 'updatedAt': now};
      }
      await _save(c);
      for (final id in ids) {
        onLocalWrite?.call(c, id);
      }
    }
  }

  /// Removes everything from this device without leaving deletion markers,
  /// so a different account's cloud copy can load cleanly.
  Future<void> wipeLocal() async {
    for (final c in collections) {
      _data[c] = {};
      await _save(c);
    }
  }

  /// The account this device's data was last synced with.
  String? get syncOwner => _prefs.getString('${_prefix}syncOwner');
  Future<void> setSyncOwner(String? id) =>
      id == null ? _prefs.remove('${_prefix}syncOwner') : _prefs.setString('${_prefix}syncOwner', id);
}
