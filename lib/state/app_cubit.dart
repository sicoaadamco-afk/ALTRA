import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/util.dart';
import '../data/local_store.dart';
import '../data/models.dart';
import '../logic/schedule.dart';
import 'app_data.dart';

/// Holds the app's data and is the only place that writes it.
class AppCubit extends Cubit<AppData> {
  AppCubit(this.store) : super(read(store)) {
    _sub = store.changes.listen((_) => _scheduleRefresh());
  }

  final LocalStore store;
  late final StreamSubscription<String> _sub;
  bool _pending = false;

  void _scheduleRefresh() {
    if (_pending) return;
    _pending = true;
    scheduleMicrotask(() {
      _pending = false;
      if (!isClosed) emit(read(store));
    });
  }

  static AppData read(LocalStore s) {
    final profileJson = s.get('profile', 'me');
    final settingsJson = s.get('settings', 'me');
    final programJson = s.get('program', 'state');
    final weekJson = s.get('schedule', 'week');
    T? safe<T>(T Function() f) {
      try {
        return f();
      } catch (_) {
        return null;
      }
    }

    List<T> list<T>(String c, T Function(Map<String, Object?>) f) => [for (final j in s.all(c)) ?safe(() => f(j))];

    final readiness = list('readiness', Readiness.fromJson)..sort((a, b) => b.at.compareTo(a.at));
    final workouts = list('workouts', WorkoutLog.fromJson)
      ..sort((a, b) {
        final c = b.date.compareTo(a.date);
        if (c != 0) return c;
        return (b.startedAt ?? DateTime(0)).compareTo(a.startedAt ?? DateTime(0));
      });
    final drinks = list('hydration', DrinkLog.fromJson)..sort((a, b) => b.at.compareTo(a.at));
    final food = list('food', FoodLog.fromJson)..sort((a, b) => b.at.compareTo(a.at));
    final notes = list('notes', Note.fromJson)..sort((a, b) => b.at.compareTo(a.at));
    final benchmarks = list('benchmarks', Benchmark.fromJson)..sort((a, b) => a.date.compareTo(b.date));
    final overrides = {for (final o in list('overrides', DayOverride.fromJson)) o.date: o};
    final skills = {for (final k in list('skills', SkillProgress.fromJson)) k.id: k};
    final swaps = <String, String>{
      for (final j in s.all('swaps'))
        if (j['to'] is String) j['id'] as String: j['to'] as String,
    };

    return AppData(
      profile: profileJson == null ? const Profile() : (safe(() => Profile.fromJson(profileJson)) ?? const Profile()),
      settings: settingsJson == null
          ? const AppSettings()
          : (safe(() => AppSettings.fromJson(settingsJson)) ?? const AppSettings()),
      program: programJson == null
          ? ProgramState.start(DateTime.now())
          : (safe(() => ProgramState.fromJson(programJson)) ?? ProgramState.start(DateTime.now())),
      week: weekJson == null ? WeekTemplate.standard : WeekTemplate.fromJson(weekJson),
      overrides: overrides,
      readiness: readiness,
      workouts: workouts,
      drinks: drinks,
      food: food,
      notes: notes,
      benchmarks: benchmarks,
      skills: skills,
      swaps: swaps,
    );
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }

  // --- Profile, settings, program -------------------------------------------

  Future<void> saveProfile(Profile p) => store.put('profile', 'me', p.toJson());
  Future<void> saveSettings(AppSettings s) => store.put('settings', 'me', s.toJson());

  Future<void> completeOnboarding(Profile p, WeekTemplate week) async {
    await store.put('profile', 'me', p.copyWith(onboarded: true).toJson());
    await store.put('schedule', 'week', week.toJson());
    if (store.get('program', 'state') == null) {
      await store.put('program', 'state', ProgramState.start(DateTime.now()).toJson());
    }
  }

  Future<void> changePhase(int phase, String reason) =>
      store.put('program', 'state', state.program.changePhase(phase.clamp(1, 4), DateTime.now(), reason).toJson());

  Future<void> snoozeAdvance(int days) =>
      store.put('program', 'state', state.program.snooze(DateTime.now().add(Duration(days: days))).toJson());

  Future<void> restartProgram() => store.put('program', 'state', ProgramState.start(DateTime.now()).toJson());

  // --- Schedule ------------------------------------------------------------

  Future<void> setWeek(WeekTemplate w) => store.put('schedule', 'week', w.toJson());
  Future<void> setWeekday(int weekday, DayType t) => setWeek(state.week.set(weekday, t));

  Future<void> overrideDay(DateTime day, DayType type, {String? movedFrom, String note = ''}) {
    final key = dayKey(day);
    return store.put('overrides', key, DayOverride(date: key, type: type, movedFrom: movedFrom, note: note).toJson());
  }

  Future<void> clearOverride(DateTime day) => store.remove('overrides', dayKey(day));

  /// Moves a missed workout to [to]. The original day becomes rest: the
  /// session is never doubled up.
  Future<void> moveWorkout(DateTime from, DateTime to) async {
    final type = typeOn(state, from);
    await overrideDay(to, type, movedFrom: dayKey(from));
    await overrideDay(from, DayType.rest, note: letGoNote);
  }

  Future<void> letGo(DateTime day) => overrideDay(day, typeOn(state, day), note: letGoNote);

  // --- Logs ---------------------------------------------------------------

  Future<void> saveReadiness(Readiness r) => store.put('readiness', r.id, r.toJson());

  Future<void> saveWorkout(WorkoutLog w) => store.put('workouts', w.id, w.toJson());
  Future<void> deleteWorkout(String id) => store.remove('workouts', id);

  Future<void> logRest(DateTime day, {String notes = '', LogKind kind = LogKind.rest, int minutes = 0}) {
    final id = newId();
    return saveWorkout(
      WorkoutLog(
        id: id,
        date: dayKey(day),
        kind: kind,
        startedAt: DateTime.now(),
        durationMin: minutes,
        dayType: typeOn(state, day),
        phase: state.program.phase,
        mode: state.readinessOn(day)?.effective ?? Mode.red,
        notes: notes,
      ),
    );
  }

  Future<void> addDrink(DrinkLog d) => store.put('hydration', d.id, d.toJson());
  Future<void> deleteDrink(String id) => store.remove('hydration', id);

  Future<void> addFood(FoodLog f) => store.put('food', f.id, f.toJson());
  Future<void> deleteFood(String id) => store.remove('food', id);

  Future<void> saveNote(Note n) => store.put('notes', n.id, n.toJson());
  Future<void> deleteNote(String id) => store.remove('notes', id);

  Future<void> saveBenchmark(Benchmark b) => store.put('benchmarks', b.id, b.toJson());
  Future<void> deleteBenchmark(String id) => store.remove('benchmarks', id);

  Future<void> setSkill(String id, int level) {
    final cur = state.skills[id];
    return store.put(
      'skills',
      id,
      SkillProgress(id: id, level: level, practiced: cur?.practiced ?? 0, last: cur?.last ?? DateTime.now()).toJson(),
    );
  }

  Future<void> practiced(Iterable<String> ids) async {
    for (final id in ids) {
      final cur = state.skills[id];
      await store.put(
        'skills',
        id,
        SkillProgress(
          id: id,
          level: (cur?.level ?? 0) == 0 ? 1 : cur!.level,
          practiced: (cur?.practiced ?? 0) + 1,
          last: DateTime.now(),
        ).toJson(),
      );
    }
  }

  Future<void> setSwap(String from, String? to) =>
      to == null ? store.remove('swaps', from) : store.put('swaps', from, {'to': to});

  // --- Data ----------------------------------------------------------------

  Map<String, Object?> exportAll() => store.exportAll();
  Future<void> importAll(Map<String, Object?> backup) => store.importAll(backup);

  /// Deletes symptom and readiness details (keeps workouts, without symptoms).
  Future<void> clearHealthData() async {
    await store.clear(['readiness']);
    for (final w in state.workouts) {
      final j = w.toJson(includeHealth: false);
      await store.put('workouts', w.id, j);
    }
  }

  Future<void> resetAll() => store.clear();
}
