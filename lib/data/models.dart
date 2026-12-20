import '../core/util.dart';

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

enum ActivityLevel {
  mostlyInactive('Mostly inactive', 'Mostly sitting, little planned movement'),
  lightlyActive('Lightly active', 'Some walking or light activity most weeks'),
  moderatelyActive('Moderately active', 'Regular activity a few times a week');

  const ActivityLevel(this.label, this.hint);
  final String label;
  final String hint;
}

enum Experience {
  none('New to structured exercise'),
  some('Tried workouts before'),
  returning('Coming back after a break');

  const Experience(this.label);
  final String label;
}

enum Equipment {
  mat('Exercise mat'),
  band('Resistance band'),
  dumbbells('Light dumbbells'),
  chair('Sturdy chair'),
  wall('Clear wall space'),
  bottles('Water bottles / backpack (as weights)');

  const Equipment(this.label);
  final String label;
}

enum Goal {
  strength('General body strength'),
  upperBody('Upper-body development'),
  backShoulders('Back and shoulder strengthening'),
  arms('Arm strength'),
  core('Core stability'),
  cardio('Cardiovascular endurance'),
  mobility('Flexibility and mobility'),
  muayThai('Muay Thai preparation'),
  consistency('Better consistency and energy management');

  const Goal(this.label);
  final String label;
}

enum Diet {
  general('General diet', 'No specific restrictions'),
  pescatarian('Pescatarian', 'Fish, seafood, eggs, plant proteins. No meat or poultry.');

  const Diet(this.label, this.hint);
  final String label;
  final String hint;
}

enum Budget {
  tight('Tight budget'),
  moderate('Moderate'),
  flexible('Flexible');

  const Budget(this.label);
  final String label;
}

/// Things a person may want to avoid; exercises carry matching tags.
enum Avoid {
  floor('Getting down on the floor'),
  kneeling('Kneeling'),
  handsKnees('Hands-and-knees positions'),
  lyingBack('Lying on my back'),
  deepHip('Deep hip bending or deep stretches'),
  abdominal('Strenuous abdominal exercises'),
  overhead('Overhead arm movements'),
  wrist('Weight on wrists'),
  lunges('Lunges / split stances'),
  balance('Single-leg balance');

  const Avoid(this.label);
  final String label;
}

enum Allergen {
  fish('Fish'),
  shellfish('Shellfish'),
  egg('Eggs'),
  dairy('Dairy / milk'),
  soy('Soy'),
  peanut('Peanuts'),
  treeNut('Tree nuts'),
  gluten('Wheat / gluten'),
  sesame('Sesame');

  const Allergen(this.label);
  final String label;
}

enum DayType {
  upper('Upper Body & Back', 'Strength', true),
  lower('Lower Body & Core', 'Strength', true),
  full('Full Body + Muay Thai Basics', 'Strength', true),
  cardio('Low-Impact Cardio & Mobility', 'Optional', false),
  mobility('Gentle Mobility', 'Recovery', false),
  walk('Light Walking', 'Recovery', false),
  rest('Complete Rest', 'Rest', false);

  const DayType(this.label, this.kind, this.isStrength);
  final String label;
  final String kind;
  final bool isStrength;

  bool get isActive => this != DayType.rest;
}

enum Fatigue {
  low('Low'),
  moderate('Moderate'),
  high('High');

  const Fatigue(this.label);
  final String label;
}

enum Mode {
  green('Green', 'Normal training'),
  yellow('Yellow', 'Gentle training'),
  red('Red', 'Recovery day');

  const Mode(this.label, this.title);
  final String label;
  final String title;
}

enum Intensity {
  low('Low Energy', '10–15 min', 12),
  standard('Standard', '20–30 min', 25),
  challenge('Challenge', '30–40 min', 35);

  const Intensity(this.label, this.range, this.targetMin);
  final String label;
  final String range;
  final int targetMin;
}

enum WarmupStyle {
  normal('Normal warm-up'),
  gentle('Gentle warm-up'),
  recovery('Recovery-only routine');

  const WarmupStyle(this.label);
  final String label;
}

enum ItemStatus { done, skipped, uncomfortable, replaced }

enum LogKind {
  workout('Workout'),
  recovery('Recovery routine'),
  rest('Rest day'),
  walk('Walk / cardio');

  const LogKind(this.label);
  final String label;
}

enum Drink {
  water('Water'),
  electrolyte('Electrolyte drink'),
  other('Other drink');

  const Drink(this.label);
  final String label;
}

enum DrinkContext {
  general('Through the day'),
  pre('Before workout'),
  during('During workout'),
  post('After workout');

  const DrinkContext(this.label);
  final String label;
}

enum Metric {
  pushups('Modified push-ups', 'reps', 'How many controlled reps of your current push-up version?'),
  resistance('Band / dumbbell strength', 'kg', 'Heaviest dumbbell (kg) or band level you used with good form for 10 reps.'),
  guardHold('Boxing guard hold', 'sec', 'How long you can hold a relaxed guard with good posture.'),
  shadowbox('Comfortable shadowboxing', 'min', 'Minutes of controlled shadowboxing that felt comfortable.'),
  walking('Walking endurance', 'min', 'Minutes of comfortable continuous walking.'),
  balance('Single-leg balance', 'sec', 'Seconds standing on one leg (average of both sides).'),
  mobility('Mobility feel', '/5', 'How easy do your daily stretches feel? 1 = stiff, 5 = easy.');

  const Metric(this.label, this.unit, this.hint);
  final String label;
  final String unit;
  final String hint;
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Set<T> _enumSet<T extends Enum>(List<T> values, Object? raw) => {
  for (final n in (raw as List? ?? const [])) ?enumByName(values, n),
};

List<String> _strings(Object? raw) => [for (final s in (raw as List? ?? const [])) s.toString()];

DateTime? _date(Object? raw) => raw is String ? DateTime.tryParse(raw) : null;

// ---------------------------------------------------------------------------
// Profile & settings
// ---------------------------------------------------------------------------

class Profile {
  const Profile({
    this.name = '',
    this.age,
    this.heightCm,
    this.weightKg,
    this.activity = ActivityLevel.mostlyInactive,
    this.experience = Experience.none,
    this.workoutDays = const {1, 3, 5},
    this.sessionMinutes = 20,
    this.equipment = const {Equipment.mat, Equipment.chair, Equipment.wall, Equipment.bottles},
    this.goals = const {Goal.strength, Goal.upperBody, Goal.backShoulders, Goal.muayThai},
    this.diet = Diet.general,
    this.eatsDairy = true,
    this.lactoseIntolerant = false,
    this.allergies = const {},
    this.sensitivities = '',
    this.dislikes = const [],
    this.budget = Budget.tight,
    this.avoid = const {},
    this.avoidExercises = const {},
    this.limitationsNote = '',
    this.onboarded = false,
    this.disclaimerAccepted = false,
  });

  final String name;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final ActivityLevel activity;
  final Experience experience;
  final Set<int> workoutDays; // 1 = Monday … 7 = Sunday
  final int sessionMinutes;
  final Set<Equipment> equipment;
  final Set<Goal> goals;
  final Diet diet;
  final bool eatsDairy;
  final bool lactoseIntolerant;
  final Set<Allergen> allergies;
  final String sensitivities;
  final List<String> dislikes;
  final Budget budget;
  final Set<Avoid> avoid;
  final Set<String> avoidExercises;
  final String limitationsNote;
  final bool onboarded;
  final bool disclaimerAccepted;

  bool has(Equipment e) => equipment.contains(e);

  Profile copyWith({
    String? name,
    int? Function()? age,
    double? Function()? heightCm,
    double? Function()? weightKg,
    ActivityLevel? activity,
    Experience? experience,
    Set<int>? workoutDays,
    int? sessionMinutes,
    Set<Equipment>? equipment,
    Set<Goal>? goals,
    Diet? diet,
    bool? eatsDairy,
    bool? lactoseIntolerant,
    Set<Allergen>? allergies,
    String? sensitivities,
    List<String>? dislikes,
    Budget? budget,
    Set<Avoid>? avoid,
    Set<String>? avoidExercises,
    String? limitationsNote,
    bool? onboarded,
    bool? disclaimerAccepted,
  }) => Profile(
    name: name ?? this.name,
    age: age != null ? age() : this.age,
    heightCm: heightCm != null ? heightCm() : this.heightCm,
    weightKg: weightKg != null ? weightKg() : this.weightKg,
    activity: activity ?? this.activity,
    experience: experience ?? this.experience,
    workoutDays: workoutDays ?? this.workoutDays,
    sessionMinutes: sessionMinutes ?? this.sessionMinutes,
    equipment: equipment ?? this.equipment,
    goals: goals ?? this.goals,
    diet: diet ?? this.diet,
    eatsDairy: eatsDairy ?? this.eatsDairy,
    lactoseIntolerant: lactoseIntolerant ?? this.lactoseIntolerant,
    allergies: allergies ?? this.allergies,
    sensitivities: sensitivities ?? this.sensitivities,
    dislikes: dislikes ?? this.dislikes,
    budget: budget ?? this.budget,
    avoid: avoid ?? this.avoid,
    avoidExercises: avoidExercises ?? this.avoidExercises,
    limitationsNote: limitationsNote ?? this.limitationsNote,
    onboarded: onboarded ?? this.onboarded,
    disclaimerAccepted: disclaimerAccepted ?? this.disclaimerAccepted,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'age': age,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'activity': activity.name,
    'experience': experience.name,
    'workoutDays': workoutDays.toList()..sort(),
    'sessionMinutes': sessionMinutes,
    'equipment': [for (final e in equipment) e.name],
    'goals': [for (final g in goals) g.name],
    'diet': diet.name,
    'eatsDairy': eatsDairy,
    'lactoseIntolerant': lactoseIntolerant,
    'allergies': [for (final a in allergies) a.name],
    'sensitivities': sensitivities,
    'dislikes': dislikes,
    'budget': budget.name,
    'avoid': [for (final a in avoid) a.name],
    'avoidExercises': avoidExercises.toList(),
    'limitationsNote': limitationsNote,
    'onboarded': onboarded,
    'disclaimerAccepted': disclaimerAccepted,
  };

  factory Profile.fromJson(Map<String, Object?> j) => Profile(
    name: j['name'] as String? ?? '',
    age: (j['age'] as num?)?.toInt(),
    heightCm: (j['heightCm'] as num?)?.toDouble(),
    weightKg: (j['weightKg'] as num?)?.toDouble(),
    activity: enumByName(ActivityLevel.values, j['activity']) ?? ActivityLevel.mostlyInactive,
    experience: enumByName(Experience.values, j['experience']) ?? Experience.none,
    workoutDays: {
      for (final d in (j['workoutDays'] as List? ?? const [1, 3, 5])) (d as num).toInt(),
    },
    sessionMinutes: (j['sessionMinutes'] as num?)?.toInt() ?? 20,
    equipment: _enumSet(Equipment.values, j['equipment']),
    goals: _enumSet(Goal.values, j['goals']),
    diet: enumByName(Diet.values, j['diet']) ?? Diet.general,
    eatsDairy: j['eatsDairy'] as bool? ?? true,
    lactoseIntolerant: j['lactoseIntolerant'] as bool? ?? false,
    allergies: _enumSet(Allergen.values, j['allergies']),
    sensitivities: j['sensitivities'] as String? ?? '',
    dislikes: _strings(j['dislikes']),
    budget: enumByName(Budget.values, j['budget']) ?? Budget.tight,
    avoid: _enumSet(Avoid.values, j['avoid']),
    avoidExercises: _strings(j['avoidExercises']).toSet(),
    limitationsNote: j['limitationsNote'] as String? ?? '',
    onboarded: j['onboarded'] as bool? ?? false,
    disclaimerAccepted: j['disclaimerAccepted'] as bool? ?? false,
  );
}

class AppSettings {
  const AppSettings({
    this.dark = false,
    this.discreet = false,
    this.syncHealth = true,
    this.hydrationReminders = false,
    this.hydrationEveryMin = 90,
    this.reminderFromHour = 8,
    this.reminderToHour = 20,
    this.workoutReminder = false,
    this.workoutHour = 17,
    this.workoutMinute = 0,
    this.waterGoalMl,
    this.cupMl = 250,
  });

  final bool dark;

  /// Shows neutral wording ("symptoms") on screens others might glance at.
  final bool discreet;

  /// When false, readiness and symptom details never leave this device.
  final bool syncHealth;
  final bool hydrationReminders;
  final int hydrationEveryMin;
  final int reminderFromHour;
  final int reminderToHour;
  final bool workoutReminder;
  final int workoutHour;
  final int workoutMinute;

  /// Optional personal target the user chose; the app never sets one.
  final int? waterGoalMl;
  final int cupMl;

  AppSettings copyWith({
    bool? dark,
    bool? discreet,
    bool? syncHealth,
    bool? hydrationReminders,
    int? hydrationEveryMin,
    int? reminderFromHour,
    int? reminderToHour,
    bool? workoutReminder,
    int? workoutHour,
    int? workoutMinute,
    int? Function()? waterGoalMl,
    int? cupMl,
  }) => AppSettings(
    dark: dark ?? this.dark,
    discreet: discreet ?? this.discreet,
    syncHealth: syncHealth ?? this.syncHealth,
    hydrationReminders: hydrationReminders ?? this.hydrationReminders,
    hydrationEveryMin: hydrationEveryMin ?? this.hydrationEveryMin,
    reminderFromHour: reminderFromHour ?? this.reminderFromHour,
    reminderToHour: reminderToHour ?? this.reminderToHour,
    workoutReminder: workoutReminder ?? this.workoutReminder,
    workoutHour: workoutHour ?? this.workoutHour,
    workoutMinute: workoutMinute ?? this.workoutMinute,
    waterGoalMl: waterGoalMl != null ? waterGoalMl() : this.waterGoalMl,
    cupMl: cupMl ?? this.cupMl,
  );

  Map<String, Object?> toJson() => {
    'dark': dark,
    'discreet': discreet,
    'syncHealth': syncHealth,
    'hydrationReminders': hydrationReminders,
    'hydrationEveryMin': hydrationEveryMin,
    'reminderFromHour': reminderFromHour,
    'reminderToHour': reminderToHour,
    'workoutReminder': workoutReminder,
    'workoutHour': workoutHour,
    'workoutMinute': workoutMinute,
    'waterGoalMl': waterGoalMl,
    'cupMl': cupMl,
  };

  factory AppSettings.fromJson(Map<String, Object?> j) => AppSettings(
    dark: j['dark'] as bool? ?? false,
    discreet: j['discreet'] as bool? ?? false,
    syncHealth: j['syncHealth'] as bool? ?? true,
    hydrationReminders: j['hydrationReminders'] as bool? ?? false,
    hydrationEveryMin: (j['hydrationEveryMin'] as num?)?.toInt() ?? 90,
    reminderFromHour: (j['reminderFromHour'] as num?)?.toInt() ?? 8,
    reminderToHour: (j['reminderToHour'] as num?)?.toInt() ?? 20,
    workoutReminder: j['workoutReminder'] as bool? ?? false,
    workoutHour: (j['workoutHour'] as num?)?.toInt() ?? 17,
    workoutMinute: (j['workoutMinute'] as num?)?.toInt() ?? 0,
    waterGoalMl: (j['waterGoalMl'] as num?)?.toInt(),
    cupMl: (j['cupMl'] as num?)?.toInt() ?? 250,
  );
}

// ---------------------------------------------------------------------------
// Program & schedule
// ---------------------------------------------------------------------------

class PhaseChange {
  const PhaseChange(this.phase, this.at, this.reason);
  final int phase;
  final DateTime at;
  final String reason; // start, advanced, repeat, stepBack

  Map<String, Object?> toJson() => {'phase': phase, 'at': at.toIso8601String(), 'reason': reason};
  factory PhaseChange.fromJson(Map j) =>
      PhaseChange((j['phase'] as num).toInt(), DateTime.parse(j['at'] as String), j['reason'] as String? ?? '');
}

class ProgramState {
  const ProgramState({
    required this.phase,
    required this.phaseStartedAt,
    required this.programStartedAt,
    this.history = const [],
    this.snoozeAdvanceUntil,
  });

  final int phase; // 1..4
  final DateTime phaseStartedAt;
  final DateTime programStartedAt;
  final List<PhaseChange> history;
  final DateTime? snoozeAdvanceUntil;

  factory ProgramState.start(DateTime now) =>
      ProgramState(phase: 1, phaseStartedAt: now, programStartedAt: now, history: [PhaseChange(1, now, 'start')]);

  ProgramState changePhase(int next, DateTime now, String reason) => ProgramState(
    phase: next,
    phaseStartedAt: now,
    programStartedAt: programStartedAt,
    history: [...history, PhaseChange(next, now, reason)],
  );

  ProgramState snooze(DateTime until) => ProgramState(
    phase: phase,
    phaseStartedAt: phaseStartedAt,
    programStartedAt: programStartedAt,
    history: history,
    snoozeAdvanceUntil: until,
  );

  Map<String, Object?> toJson() => {
    'phase': phase,
    'phaseStartedAt': phaseStartedAt.toIso8601String(),
    'programStartedAt': programStartedAt.toIso8601String(),
    'history': [for (final h in history) h.toJson()],
    'snoozeAdvanceUntil': snoozeAdvanceUntil?.toIso8601String(),
  };

  factory ProgramState.fromJson(Map<String, Object?> j) => ProgramState(
    phase: (j['phase'] as num?)?.toInt().clamp(1, 4) ?? 1,
    phaseStartedAt: _date(j['phaseStartedAt']) ?? DateTime.now(),
    programStartedAt: _date(j['programStartedAt']) ?? DateTime.now(),
    history: [for (final h in (j['history'] as List? ?? const [])) PhaseChange.fromJson(h as Map)],
    snoozeAdvanceUntil: _date(j['snoozeAdvanceUntil']),
  );
}

/// The repeating week. Keys are weekdays 1..7.
class WeekTemplate {
  const WeekTemplate(this.days);
  final Map<int, DayType> days;

  static const standard = WeekTemplate({
    1: DayType.upper,
    2: DayType.mobility,
    3: DayType.lower,
    4: DayType.walk,
    5: DayType.full,
    6: DayType.cardio,
    7: DayType.rest,
  });

  DayType on(int weekday) => days[weekday] ?? DayType.rest;

  WeekTemplate set(int weekday, DayType type) => WeekTemplate({...days, weekday: type});

  /// Builds a sensible week from the days someone can train.
  factory WeekTemplate.fromAvailability(Set<int> available) {
    final days = <int, DayType>{for (var d = 1; d <= 7; d++) d: DayType.rest};
    final sorted = available.toList()..sort();
    const order = [DayType.upper, DayType.lower, DayType.full];
    // Spread up to three strength days, never two in a row when avoidable.
    final picked = <int>[];
    for (final d in sorted) {
      if (picked.length >= 3) break;
      if (picked.isEmpty || d - picked.last >= 2) picked.add(d);
    }
    for (final d in sorted) {
      if (picked.length >= 3 || picked.length >= sorted.length) break;
      if (!picked.contains(d)) picked.add(d);
    }
    picked.sort();
    final types = picked.length == 1
        ? [DayType.full]
        : picked.length == 2
        ? [DayType.upper, DayType.lower]
        : order;
    for (var i = 0; i < picked.length; i++) {
      days[picked[i]] = types[i];
    }
    // Remaining available days: one optional cardio, others gentle movement.
    var cardioSet = false;
    for (final d in sorted) {
      if (picked.contains(d)) continue;
      days[d] = cardioSet ? DayType.walk : DayType.cardio;
      cardioSet = true;
    }
    // Days right after a strength day become gentle mobility instead of rest,
    // except Sunday, which stays complete rest.
    for (var d = 1; d < 7; d++) {
      if (days[d] == DayType.rest && (days[d - 1]?.isStrength ?? false) && !available.contains(d)) {
        days[d] = DayType.mobility;
      }
    }
    return WeekTemplate(days);
  }

  Map<String, Object?> toJson() => {for (final e in days.entries) '${e.key}': e.value.name};

  factory WeekTemplate.fromJson(Map<String, Object?> j) =>
      WeekTemplate({for (var d = 1; d <= 7; d++) d: enumByName(DayType.values, j['$d']) ?? standard.on(d)});
}

/// A change to one date: moved workout, swapped type, or a deliberate skip.
class DayOverride {
  const DayOverride({required this.date, required this.type, this.movedFrom, this.note = ''});
  final String date;
  final DayType type;
  final String? movedFrom;
  final String note;

  Map<String, Object?> toJson() => {'date': date, 'type': type.name, 'movedFrom': movedFrom, 'note': note};
  factory DayOverride.fromJson(Map<String, Object?> j) => DayOverride(
    date: j['date'] as String,
    type: enumByName(DayType.values, j['type']) ?? DayType.rest,
    movedFrom: j['movedFrom'] as String?,
    note: j['note'] as String? ?? '',
  );
}

// ---------------------------------------------------------------------------
// Logs
// ---------------------------------------------------------------------------

class Readiness {
  const Readiness({
    required this.id,
    required this.at,
    required this.energy,
    required this.pain,
    required this.fatigue,
    required this.flare,
    required this.ready,
    required this.mode,
    this.chosen,
    this.note = '',
  });

  final String id;
  final DateTime at;
  final int energy; // 1..5
  final int pain; // 0..10
  final Fatigue fatigue;
  final bool flare;
  final bool ready;
  final Mode mode; // recommended
  final Mode? chosen; // what the person picked
  final String note;

  String get date => dayKey(at);
  Mode get effective => chosen ?? mode;

  Readiness withChosen(Mode m) => Readiness(
    id: id,
    at: at,
    energy: energy,
    pain: pain,
    fatigue: fatigue,
    flare: flare,
    ready: ready,
    mode: mode,
    chosen: m,
    note: note,
  );

  Map<String, Object?> toJson() => {
    'at': at.toIso8601String(),
    'energy': energy,
    'pain': pain,
    'fatigue': fatigue.name,
    'flare': flare,
    'ready': ready,
    'mode': mode.name,
    'chosen': chosen?.name,
    'note': note,
  };

  factory Readiness.fromJson(Map<String, Object?> j) => Readiness(
    id: j['id'] as String,
    at: _date(j['at']) ?? DateTime.now(),
    energy: (j['energy'] as num?)?.toInt() ?? 3,
    pain: (j['pain'] as num?)?.toInt() ?? 0,
    fatigue: enumByName(Fatigue.values, j['fatigue']) ?? Fatigue.low,
    flare: j['flare'] as bool? ?? false,
    ready: j['ready'] as bool? ?? true,
    mode: enumByName(Mode.values, j['mode']) ?? Mode.green,
    chosen: enumByName(Mode.values, j['chosen']),
    note: j['note'] as String? ?? '',
  );
}

class ItemLog {
  const ItemLog({
    required this.id,
    required this.name,
    this.status = ItemStatus.done,
    this.setsPlanned = 0,
    this.setsDone = 0,
    this.reps = '',
    this.load = '',
    this.replacedWith,
  });

  final String id;
  final String name;
  final ItemStatus status;
  final int setsPlanned;
  final int setsDone;
  final String reps;
  final String load;
  final String? replacedWith;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'status': status.name,
    'setsPlanned': setsPlanned,
    'setsDone': setsDone,
    'reps': reps,
    'load': load,
    'replacedWith': replacedWith,
  };

  factory ItemLog.fromJson(Map j) => ItemLog(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    status: enumByName(ItemStatus.values, j['status']) ?? ItemStatus.done,
    setsPlanned: (j['setsPlanned'] as num?)?.toInt() ?? 0,
    setsDone: (j['setsDone'] as num?)?.toInt() ?? 0,
    reps: j['reps'] as String? ?? '',
    load: j['load'] as String? ?? '',
    replacedWith: j['replacedWith'] as String?,
  );
}

class WorkoutLog {
  const WorkoutLog({
    required this.id,
    required this.date,
    required this.kind,
    this.startedAt,
    this.durationMin = 0,
    this.dayType,
    this.phase = 1,
    this.mode = Mode.green,
    this.intensity = Intensity.standard,
    this.warmup = const [],
    this.main = const [],
    this.cooldown = const [],
    this.warmupDone = false,
    this.cooldownDone = false,
    this.rpe,
    this.energyAfter,
    this.soreness,
    this.discomfort,
    this.symptoms = '',
    this.food = '',
    this.waterMl = 0,
    this.ateBefore,
    this.notes = '',
    this.endedEarly = false,
  });

  final String id;
  final String date; // yyyy-MM-dd
  final LogKind kind;
  final DateTime? startedAt;
  final int durationMin;
  final DayType? dayType;
  final int phase;
  final Mode mode;
  final Intensity intensity;
  final List<ItemLog> warmup;
  final List<ItemLog> main;
  final List<ItemLog> cooldown;
  final bool warmupDone;
  final bool cooldownDone;
  final int? rpe; // 1..10
  final int? energyAfter; // 1..5
  final int? soreness; // 0 none .. 3 high
  final int? discomfort; // 0..10
  final String symptoms;
  final String food;
  final int waterMl;
  final bool? ateBefore;
  final String notes;
  final bool endedEarly;

  DateTime get day => parseDay(date);
  bool get isTraining => kind == LogKind.workout || kind == LogKind.walk;
  int get exercisesDone => main.where((m) => m.status == ItemStatus.done || m.status == ItemStatus.replaced).length;

  /// Removes health details (for people who keep them on this device only).
  Map<String, Object?> toJson({bool includeHealth = true}) => {
    'date': date,
    'kind': kind.name,
    'startedAt': startedAt?.toIso8601String(),
    'durationMin': durationMin,
    'dayType': dayType?.name,
    'phase': phase,
    'mode': includeHealth ? mode.name : null,
    'intensity': intensity.name,
    'warmup': [for (final i in warmup) i.toJson()],
    'main': [for (final i in main) i.toJson()],
    'cooldown': [for (final i in cooldown) i.toJson()],
    'warmupDone': warmupDone,
    'cooldownDone': cooldownDone,
    'rpe': rpe,
    'energyAfter': includeHealth ? energyAfter : null,
    'soreness': soreness,
    'discomfort': includeHealth ? discomfort : null,
    'symptoms': includeHealth ? symptoms : '',
    'food': food,
    'waterMl': waterMl,
    'ateBefore': ateBefore,
    'notes': notes,
    'endedEarly': endedEarly,
  };

  factory WorkoutLog.fromJson(Map<String, Object?> j) => WorkoutLog(
    id: j['id'] as String,
    date: j['date'] as String? ?? dayKey(DateTime.now()),
    kind: enumByName(LogKind.values, j['kind']) ?? LogKind.workout,
    startedAt: _date(j['startedAt']),
    durationMin: (j['durationMin'] as num?)?.toInt() ?? 0,
    dayType: enumByName(DayType.values, j['dayType']),
    phase: (j['phase'] as num?)?.toInt() ?? 1,
    mode: enumByName(Mode.values, j['mode']) ?? Mode.green,
    intensity: enumByName(Intensity.values, j['intensity']) ?? Intensity.standard,
    warmup: [for (final i in (j['warmup'] as List? ?? const [])) ItemLog.fromJson(i as Map)],
    main: [for (final i in (j['main'] as List? ?? const [])) ItemLog.fromJson(i as Map)],
    cooldown: [for (final i in (j['cooldown'] as List? ?? const [])) ItemLog.fromJson(i as Map)],
    warmupDone: j['warmupDone'] as bool? ?? false,
    cooldownDone: j['cooldownDone'] as bool? ?? false,
    rpe: (j['rpe'] as num?)?.toInt(),
    energyAfter: (j['energyAfter'] as num?)?.toInt(),
    soreness: (j['soreness'] as num?)?.toInt(),
    discomfort: (j['discomfort'] as num?)?.toInt(),
    symptoms: j['symptoms'] as String? ?? '',
    food: j['food'] as String? ?? '',
    waterMl: (j['waterMl'] as num?)?.toInt() ?? 0,
    ateBefore: j['ateBefore'] as bool?,
    notes: j['notes'] as String? ?? '',
    endedEarly: j['endedEarly'] as bool? ?? false,
  );
}

class DrinkLog {
  const DrinkLog({
    required this.id,
    required this.at,
    required this.ml,
    this.drink = Drink.water,
    this.context = DrinkContext.general,
  });
  final String id;
  final DateTime at;
  final int ml;
  final Drink drink;
  final DrinkContext context;

  Map<String, Object?> toJson() => {'at': at.toIso8601String(), 'ml': ml, 'drink': drink.name, 'context': context.name};
  factory DrinkLog.fromJson(Map<String, Object?> j) => DrinkLog(
    id: j['id'] as String,
    at: _date(j['at']) ?? DateTime.now(),
    ml: (j['ml'] as num?)?.toInt() ?? 0,
    drink: enumByName(Drink.values, j['drink']) ?? Drink.water,
    context: enumByName(DrinkContext.values, j['context']) ?? DrinkContext.general,
  );
}

class FoodLog {
  const FoodLog({required this.id, required this.at, required this.name, this.mealId, this.timing = 'meal', this.notes = ''});
  final String id;
  final DateTime at;
  final String name;
  final String? mealId;
  final String timing; // pre, post, meal, snack
  final String notes;

  Map<String, Object?> toJson() => {'at': at.toIso8601String(), 'name': name, 'mealId': mealId, 'timing': timing, 'notes': notes};
  factory FoodLog.fromJson(Map<String, Object?> j) => FoodLog(
    id: j['id'] as String,
    at: _date(j['at']) ?? DateTime.now(),
    name: j['name'] as String? ?? '',
    mealId: j['mealId'] as String?,
    timing: j['timing'] as String? ?? 'meal',
    notes: j['notes'] as String? ?? '',
  );
}

class Note {
  const Note({required this.id, required this.at, required this.text, this.tag = 'General'});
  final String id;
  final DateTime at;
  final String text;
  final String tag;

  Map<String, Object?> toJson() => {'at': at.toIso8601String(), 'text': text, 'tag': tag};
  factory Note.fromJson(Map<String, Object?> j) => Note(
    id: j['id'] as String,
    at: _date(j['at']) ?? DateTime.now(),
    text: j['text'] as String? ?? '',
    tag: j['tag'] as String? ?? 'General',
  );
}

class Benchmark {
  const Benchmark({required this.id, required this.date, required this.metric, required this.value, this.note = ''});
  final String id;
  final String date;
  final Metric metric;
  final double value;
  final String note;

  Map<String, Object?> toJson() => {'date': date, 'metric': metric.name, 'value': value, 'note': note};
  factory Benchmark.fromJson(Map<String, Object?> j) => Benchmark(
    id: j['id'] as String,
    date: j['date'] as String? ?? dayKey(DateTime.now()),
    metric: enumByName(Metric.values, j['metric']) ?? Metric.pushups,
    value: (j['value'] as num?)?.toDouble() ?? 0,
    note: j['note'] as String? ?? '',
  );
}

/// Progress on one Muay Thai fundamental: 0 new, 1 practising, 2 comfortable.
class SkillProgress {
  const SkillProgress({required this.id, required this.level, this.practiced = 0, this.last});
  final String id;
  final int level;
  final int practiced;
  final DateTime? last;

  Map<String, Object?> toJson() => {'level': level, 'practiced': practiced, 'last': last?.toIso8601String()};
  factory SkillProgress.fromJson(Map<String, Object?> j) => SkillProgress(
    id: j['id'] as String,
    level: (j['level'] as num?)?.toInt() ?? 0,
    practiced: (j['practiced'] as num?)?.toInt() ?? 0,
    last: _date(j['last']),
  );
}
