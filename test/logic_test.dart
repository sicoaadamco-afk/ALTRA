import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stronger/content/library.dart';
import 'package:stronger/content/nutrition.dart';
import 'package:stronger/content/program.dart';
import 'package:stronger/core/util.dart';
import 'package:stronger/data/local_store.dart';
import 'package:stronger/data/models.dart';
import 'package:stronger/logic/planner.dart';
import 'package:stronger/logic/progress.dart';
import 'package:stronger/logic/readiness.dart';
import 'package:stronger/logic/schedule.dart';
import 'package:stronger/state/app_cubit.dart';

void main() {
  group('readiness', () {
    test('good day is green', () {
      expect(evaluateReadiness(energy: 4, pain: 0, fatigue: Fatigue.low, flare: false, ready: true).mode, Mode.green);
    });
    test('mild discomfort or low energy is yellow', () {
      expect(evaluateReadiness(energy: 4, pain: 3, fatigue: Fatigue.low, flare: false, ready: true).mode, Mode.yellow);
      expect(evaluateReadiness(energy: 2, pain: 0, fatigue: Fatigue.low, flare: false, ready: true).mode, Mode.yellow);
    });
    test('flare-up or significant pain is always red', () {
      expect(evaluateReadiness(energy: 5, pain: 0, fatigue: Fatigue.low, flare: true, ready: true).mode, Mode.red);
      expect(evaluateReadiness(energy: 5, pain: 6, fatigue: Fatigue.low, flare: false, ready: true).mode, Mode.red);
      expect(evaluateReadiness(energy: 2, pain: 0, fatigue: Fatigue.high, flare: false, ready: true).mode, Mode.red);
    });
    test('red days offer no main workout intensity', () {
      expect(intensitiesFor(Mode.red), isEmpty);
      expect(intensitiesFor(Mode.yellow), [Intensity.low]);
    });
  });

  group('planner', () {
    const profile = Profile(onboarded: true);
    final planner = Planner(profile);

    test('every phase and strength day builds warm-up, main and cool-down', () {
      for (final phase in [1, 2, 3, 4]) {
        for (final type in [DayType.upper, DayType.lower, DayType.full]) {
          for (final i in Intensity.values) {
            final s = planner.build(phase: phase, type: type, mode: Mode.green, intensity: i);
            expect(s.warmup, isNotEmpty, reason: 'warmup $phase $type');
            expect(s.main, isNotEmpty, reason: 'main $phase $type');
            expect(s.cooldown, isNotEmpty, reason: 'cooldown $phase $type');
          }
        }
      }
    });

    test('red mode gives a recovery-only session', () {
      final s = planner.build(phase: 2, type: DayType.upper, mode: Mode.red, intensity: Intensity.standard);
      expect(s.recoveryOnly, isTrue);
      expect(s.main.every((i) => !i.movement.strenuousCore), isTrue);
    });

    test('yellow mode is shorter than green and has no strenuous core work', () {
      final g = planner.build(phase: 3, type: DayType.lower, mode: Mode.green, intensity: Intensity.standard);
      final y = planner.build(phase: 3, type: DayType.lower, mode: Mode.yellow, intensity: Intensity.low);
      int secs(s) => (s.main as List<PlannedItem>).fold(0, (a, b) => a + b.estimateSeconds);
      expect(secs(y), lessThan(secs(g)));
      expect(y.main.any((i) => i.movement.strenuousCore), isFalse);
    });

    test('without equipment every exercise has a no-equipment version', () {
      final p = planner.build(phase: 2, type: DayType.upper, mode: Mode.green, intensity: Intensity.standard);
      final bare = Planner(const Profile(equipment: {Equipment.wall}))
          .build(phase: 2, type: DayType.upper, mode: Mode.green, intensity: Intensity.standard);
      expect(bare.main.length, p.main.length);
      for (final i in bare.main) {
        expect(i.movement.needs.difference({Equipment.wall}), isEmpty, reason: i.movement.id);
      }
    });

    test('avoided movements are never planned', () {
      final p = Planner(const Profile(avoid: {Avoid.floor, Avoid.kneeling, Avoid.handsKnees, Avoid.lyingBack}));
      for (final phase in [1, 2, 3, 4]) {
        for (final type in [DayType.upper, DayType.lower, DayType.full]) {
          final s = p.build(phase: phase, type: type, mode: Mode.green, intensity: Intensity.standard);
          for (final i in [...s.warmup, ...s.main, ...s.cooldown]) {
            expect(i.movement.avoid.intersection(p.profile.avoid), isEmpty, reason: '${i.movement.id} phase $phase $type');
          }
        }
      }
    });

    test('alternatives and library references all resolve', () {
      for (final m in Library.all) {
        for (final a in m.alts) {
          expect(Library.byId(a) != null, isTrue, reason: '${m.id} → $a');
        }
        if (m.noEquip != null) expect(Library.byId(m.noEquip!) != null, isTrue, reason: '${m.id} noEquip');
        expect(m.steps, isNotEmpty, reason: m.id);
      }
    });

    test('program template ids exist in the library', () {
      for (final w in [
        Warmups.general,
        Warmups.upper,
        Warmups.lower,
        Warmups.muayThai,
        Warmups.gentle,
        Warmups.recoveryOnly,
        Cooldowns.upper,
        Cooldowns.lower,
        Cooldowns.full,
        Cooldowns.cardio,
      ]) {
        for (final s in w) {
          expect(Library.byId(s.id) != null, isTrue, reason: s.id);
        }
      }
    });
  });

  group('nutrition', () {
    test('pescatarian never gets meat; no-dairy never gets dairy', () {
      const p = Profile(diet: Diet.pescatarian, eatsDairy: false);
      final f = MealFilter(p);
      for (final m in Meals.all.where(f.fits)) {
        expect(m.meat, isFalse, reason: m.name);
        expect(m.allergens.contains(Allergen.dairy) && m.lactoseSwap == null, isFalse, reason: m.name);
      }
    });
    test('allergies are respected', () {
      const p = Profile(allergies: {Allergen.fish, Allergen.peanut});
      for (final m in Meals.all.where(MealFilter(p).fits)) {
        expect(m.allergens.intersection({Allergen.fish, Allergen.peanut}), isEmpty, reason: m.name);
      }
    });
  });

  group('store, schedule and progress', () {
    late LocalStore store;
    late AppCubit cubit;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = await LocalStore.open();
      cubit = AppCubit(store);
      await cubit.completeOnboarding(const Profile(onboarded: true, disclaimerAccepted: true), WeekTemplate.standard);
      await pumpEventQueue();
    });
    tearDown(() => cubit.close());

    test('onboarding saves profile and starts Phase 1', () {
      expect(cubit.state.profile.onboarded, isTrue);
      expect(cubit.state.program.phase, 1);
    });

    test('a missed workout is never doubled up', () async {
      final today = DateTime.now();
      final mon = weekStart(today);
      final targets = rescheduleTargets(cubit.state, today);
      for (final t in targets) {
        expect(typeOn(cubit.state, t).isStrength, isFalse, reason: 'target $t already has a workout');
      }
      expect(mon.weekday, 1);
    });

    test('logging a workout updates stats and history', () async {
      final today = DateTime.now();
      await cubit.saveWorkout(
        WorkoutLog(id: 'w1', date: dayKey(today), kind: LogKind.workout, durationMin: 20, dayType: DayType.upper, rpe: 4),
      );
      await pumpEventQueue();
      expect(cubit.state.workouts.single.id, 'w1');
      expect(weekStats(cubit.state, today, today).minutes, 20);
    });

    test('phase does not advance early', () {
      final c = phaseCheck(cubit.state, DateTime.now());
      expect(c.ready, isFalse);
    });

    test('backup round-trips and clearing health data removes symptoms', () async {
      await cubit.saveWorkout(
        WorkoutLog(id: 'w2', date: dayKey(DateTime.now()), kind: LogKind.workout, discomfort: 4, symptoms: 'cramps'),
      );
      await pumpEventQueue();
      final backup = cubit.exportAll();
      await cubit.resetAll();
      await pumpEventQueue();
      expect(cubit.state.workouts, isEmpty);
      await cubit.importAll(backup);
      await pumpEventQueue();
      expect(cubit.state.workouts.single.symptoms, 'cramps');
      await cubit.clearHealthData();
      await pumpEventQueue();
      expect(cubit.state.workouts.single.symptoms, '');
      expect(cubit.state.workouts.single.discomfort, isNull);
    });
  });
}
