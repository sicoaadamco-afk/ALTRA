import '../core/util.dart';
import '../data/models.dart';

/// An immutable snapshot of everything the app knows, read from the store.
class AppData {
  AppData({
    required this.profile,
    required this.settings,
    required this.program,
    required this.week,
    required this.overrides,
    required this.readiness,
    required this.workouts,
    required this.drinks,
    required this.food,
    required this.notes,
    required this.benchmarks,
    required this.skills,
    required this.swaps,
  });

  final Profile profile;
  final AppSettings settings;
  final ProgramState program;
  final WeekTemplate week;
  final Map<String, DayOverride> overrides;
  final List<Readiness> readiness; // newest first
  final List<WorkoutLog> workouts; // newest first
  final List<DrinkLog> drinks; // newest first
  final List<FoodLog> food; // newest first
  final List<Note> notes; // newest first
  final List<Benchmark> benchmarks; // oldest first
  final Map<String, SkillProgress> skills;
  final Map<String, String> swaps;

  factory AppData.empty() => AppData(
    profile: const Profile(),
    settings: const AppSettings(),
    program: ProgramState.start(DateTime.now()),
    week: WeekTemplate.standard,
    overrides: const {},
    readiness: const [],
    workouts: const [],
    drinks: const [],
    food: const [],
    notes: const [],
    benchmarks: const [],
    skills: const {},
    swaps: const {},
  );

  Readiness? readinessOn(DateTime day) {
    final key = dayKey(day);
    for (final r in readiness) {
      if (r.date == key) return r;
    }
    return null;
  }

  List<WorkoutLog> logsOn(DateTime day) {
    final key = dayKey(day);
    return [
      for (final w in workouts)
        if (w.date == key) w,
    ];
  }

  List<DrinkLog> drinksOn(DateTime day) {
    final key = dayKey(day);
    return [
      for (final d in drinks)
        if (dayKey(d.at) == key) d,
    ];
  }

  int mlOn(DateTime day) => drinksOn(day).fold(0, (a, d) => a + d.ml);

  List<FoodLog> foodOn(DateTime day) {
    final key = dayKey(day);
    return [
      for (final f in food)
        if (dayKey(f.at) == key) f,
    ];
  }

  List<WorkoutLog> get trainingLogs => [
    for (final w in workouts)
      if (w.isTraining) w,
  ];
}
