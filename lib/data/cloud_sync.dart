import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'local_store.dart';

/// Optional email sign-in so phone, tablet and computer share one journal.
///
/// Uses the same Supabase `docs` table as 30 Before 30 (row level security
/// keeps every person to their own rows); ALTRA's rows use collection
/// names starting with `altra/` (30 Before 30 uses `t30/`). Switched on by building with
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...`.
/// Without them the app works fully on this device only.
class CloudSync {
  CloudSync(this.store);

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_KEY');
  static bool get configured => url.isNotEmpty && key.isNotEmpty;

  static const _table = 'docs';
  static const _prefix = 'altra/';
  static const _healthFields = ['mode', 'energyAfter', 'discomfort', 'symptoms'];

  final LocalStore store;
  final email = ValueNotifier<String?>(null);
  final status = ValueNotifier<String>('');
  final lastSynced = ValueNotifier<DateTime?>(null);

  bool _ready = false;
  Timer? _pull;
  Timer? _push;
  final _dirty = <(String, String)>{};

  bool get available => _ready;
  SupabaseClient get _client => Supabase.instance.client;
  String? get _userId => _ready ? _client.auth.currentUser?.id : null;

  bool get _syncHealth => store.get('settings', 'me')?['syncHealth'] as bool? ?? true;

  Future<void> init() async {
    if (!configured || _ready) return;
    try {
      await Supabase.initialize(url: url, publishableKey: key);
      _ready = true;
      email.value = _client.auth.currentUser?.email;
      _client.auth.onAuthStateChange.listen((s) {
        final next = s.session?.user.email;
        final changed = next != email.value;
        email.value = next;
        if (next != null && changed) unawaited(start());
        if (next == null) stop();
      });
      if (email.value != null) unawaited(start());
    } catch (e) {
      debugPrint('sync init: $e');
    }
  }

  /// Email + password sign-in. Magic links break when opened inside a mail
  /// app's built-in browser, so they are not used.
  Future<void> signIn(String address, String password) =>
      _client.auth.signInWithPassword(email: address.trim(), password: password);

  /// Creates an account. Returns true when the person is signed in straight
  /// away, false when Supabase first asks them to confirm their email.
  Future<bool> signUp(String address, String password) async {
    final r = await _client.auth.signUp(
      email: address.trim(),
      password: password,
      emailRedirectTo: kIsWeb ? Uri.base.replace(fragment: '', query: '').toString() : null,
    );
    return r.session != null;
  }

  Future<void> signOut() async {
    stop();
    await _client.auth.signOut();
  }

  Future<void> start() async {
    // Data on this device belongs to the account it last synced with. When a
    // different account signs in, start from that account's cloud copy.
    final uid = _userId;
    if (uid == null) return;
    final owner = store.syncOwner;
    if (owner != null && owner != uid) await store.wipeLocal();
    await store.setSyncOwner(uid);
    store.onLocalWrite = (c, id) {
      _dirty.add((c, id));
      _push?.cancel();
      _push = Timer(const Duration(seconds: 2), () => unawaited(_flush()));
    };
    await syncNow();
    _pull?.cancel();
    _pull = Timer.periodic(const Duration(minutes: 2), (_) => unawaited(syncNow()));
  }

  void stop() {
    _pull?.cancel();
    _push?.cancel();
    store.onLocalWrite = null;
    status.value = '';
  }

  /// Pulls everything, merges newest-wins per document, then pushes what
  /// this device has that is newer.
  Future<void> syncNow() async {
    final uid = _userId;
    if (uid == null) return;
    status.value = 'Syncing…';
    try {
      final changed = <String>{};
      for (final c in LocalStore.collections) {
        if (c == 'readiness' && !_syncHealth) continue;
        final remote = <String, Map<String, Object?>>{};
        for (var from = 0; ; from += 500) {
          final rows = await _client
              .from(_table)
              .select('id, data')
              .eq('user_id', uid)
              .eq('collection', '$_prefix$c')
              .range(from, from + 499);
          for (final r in rows) {
            remote[r['id'] as String] = (r['data'] as Map).cast<String, Object?>();
          }
          if (rows.length < 500) break;
        }
        remote.forEach((id, data) {
          final merged = _keepLocalHealth(c, id, data);
          if (store.mergeRemote(c, id, merged)) changed.add(c);
        });
        final local = store.raw(c);
        for (final e in local.entries) {
          final r = remote[e.key];
          final localAt = (e.value['updatedAt'] as num?)?.toInt() ?? 0;
          final remoteAt = (r?['updatedAt'] as num?)?.toInt() ?? -1;
          if (localAt > remoteAt) await _upload(uid, c, e.key, e.value);
        }
      }
      await store.flush(changed);
      lastSynced.value = DateTime.now();
      status.value = 'Up to date';
    } catch (e) {
      debugPrint('sync: $e');
      status.value = 'Offline: changes are saved on this device and will sync later.';
    }
  }

  Future<void> _flush() async {
    final uid = _userId;
    if (uid == null) return;
    final items = _dirty.toList();
    _dirty.clear();
    try {
      for (final (c, id) in items) {
        final doc = store.raw(c)[id];
        if (doc != null) await _upload(uid, c, id, doc);
      }
      lastSynced.value = DateTime.now();
      status.value = 'Up to date';
    } catch (e) {
      _dirty.addAll(items);
      status.value = 'Offline: changes are saved on this device and will sync later.';
    }
  }

  Future<void> _upload(String uid, String c, String id, Map<String, Object?> doc) async {
    if (c == 'readiness' && !_syncHealth) return;
    var data = doc;
    if (c == 'workouts' && !_syncHealth && doc['deleted'] != true) {
      data = {...doc, for (final f in _healthFields) f: null};
    }
    await _client.from(_table).upsert({
      'user_id': uid,
      'collection': '$_prefix$c',
      'id': id,
      'data': data,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,collection,id');
  }

  /// When health details stay on this device, a workout coming back from
  /// the cloud keeps the local symptom fields.
  Map<String, Object?> _keepLocalHealth(String c, String id, Map<String, Object?> remote) {
    if (c != 'workouts' || _syncHealth) return remote;
    final local = store.raw(c)[id];
    if (local == null) return remote;
    return {
      ...remote,
      for (final f in _healthFields)
        if (remote[f] == null && local[f] != null) f: local[f],
    };
  }
}
