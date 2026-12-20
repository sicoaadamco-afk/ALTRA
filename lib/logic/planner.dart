import '../content/library.dart';
import '../content/movement.dart';
import '../content/program.dart';
import '../data/models.dart';

class Dose {
  const Dose({required this.sets, required this.reps, this.seconds, required this.rest});
  final int sets;
  final String reps;
  final int? seconds;
  final int rest;

  Dose copyWith({int? sets, String? reps, int? seconds, int? rest}) =>
      Dose(sets: sets ?? this.sets, reps: reps ?? this.reps, seconds: seconds ?? this.seconds, rest: rest ?? this.rest);
}

class PlannedItem {
  const PlannedItem(this.movement, this.dose, {this.note, this.swappedFrom});
  final Movement movement;
  final Dose dose;
  final String? note;
  final String? swappedFrom;

  String get doseLabel {
    final side = movement.perSide ? ' each side' : '';
    if (dose.seconds != null) {
      final s = dose.seconds!;
      final t = s >= 120 ? '${(s / 60).round()} min' : '${s}s';
      return dose.sets > 1 ? '${dose.sets} × $t$side' : '$t$side';
    }
    return '${dose.sets} × ${dose.reps}$side';
  }

  /// Rough time in seconds, including rests.
  int get estimateSeconds {
    final sides = movement.perSide ? 2 : 1;
    final work = dose.seconds != null ? dose.seconds! * sides : _repCount(dose.reps) * 4 * sides;
    return dose.sets * work + (dose.sets - 1).clamp(0, 9) * dose.rest + dose.rest ~/ 2;
  }

  static int _repCount(String reps) {
    final m = RegExp(r'\d+').allMatches(reps).map((m) => int.parse(m.group(0)!)).toList();
    if (m.isEmpty) return 10;
    return m.reduce((a, b) => a > b ? a : b);
  }

  PlannedItem withMovement(Movement m, {String? note}) => PlannedItem(
    m,
    Dose(
      sets: dose.sets,
      reps: m.timed ? m.reps : dose.reps,
      seconds: m.timed ? (dose.seconds ?? m.seconds) : null,
      rest: dose.rest,
    ),
    note: note ?? (m.weightNote != null ? this.note : null),
    swappedFrom: movement.id,
  );
}

class Session {
  const Session({
    required this.type,
    required this.phase,
    required this.mode,
    required this.intensity,
    required this.warmupStyle,
    required this.warmup,
    required this.main,
    required this.cooldown,
    required this.rpeLow,
    required this.rpeHigh,
    required this.notes,
    this.recoveryOnly = false,
  });

  final DayType type;
  final int phase;
  final Mode mode;
  final Intensity intensity;
  final WarmupStyle warmupStyle;
  final List<PlannedItem> warmup;
  final List<PlannedItem> main;
  final List<PlannedItem> cooldown;
  final int rpeLow, rpeHigh;
  final List<String> notes;
  final bool recoveryOnly;

  int get warmupSeconds => warmup.fold(0, (a, i) => a + i.estimateSeconds);
  int get mainSeconds => main.fold(0, (a, i) => a + i.estimateSeconds);
  int get cooldownSeconds => cooldown.fold(0, (a, i) => a + i.estimateSeconds);
  int get estimateMinutes => ((warmupSeconds + mainSeconds + cooldownSeconds) / 60).round();

  String get title => recoveryOnly ? 'Recovery routine' : type.label;
}

/// Builds the day's session from the program, the person's profile and the
/// day's readiness. Pure and deterministic, so it is easy to test.
class Planner {
  Planner(this.profile, {this.swaps = const {}});

  final Profile profile;

  /// The person's saved substitutions: exercise id → replacement id.
  final Map<String, String> swaps;

  Session build({
    required int phase,
    required DayType type,
    required Mode mode,
    required Intensity intensity,
    WarmupStyle? warmupStyle,
    bool ease = false,
    bool pelvicDiscomfort = false,
  }) {
    final p = PhaseInfo.of(phase);
    final notes = <String>[];
    final gentle = mode == Mode.yellow || pelvicDiscomfort;

    if (mode == Mode.red || type == DayType.rest) {
      return Session(
        type: type,
        phase: phase,
        mode: mode,
        intensity: Intensity.low,
        warmupStyle: WarmupStyle.recovery,
        warmup: const [],
        main: _resolveAll(Templates.recovery, gentle: true, timed: true),
        cooldown: const [],
        rpeLow: 1,
        rpeHigh: 2,
        notes: ['Every part of this is optional. Resting completely is a valid choice and still counts.'],
        recoveryOnly: true,
      );
    }

    var style = warmupStyle ?? (gentle ? WarmupStyle.gentle : WarmupStyle.normal);
    if (mode == Mode.yellow && style == WarmupStyle.normal) style = WarmupStyle.gentle;

    // Main block.
    var slots = switch (type) {
      DayType.upper || DayType.lower || DayType.full => Templates.main(phase, type),
      DayType.cardio => Templates.cardio(phase),
      DayType.walk => Templates.walk(phase),
      DayType.mobility => Templates.mobility,
      DayType.rest => const <Slot>[],
    };
    if (type.isStrength && intensity == Intensity.challenge && !gentle) {
      slots = [...slots, ...Templates.extras(phase, type)];
      notes.add('Challenge: one extra set on main lifts and bonus exercises.');
    }
    var main = _resolveAll(slots, gentle: gentle);

    if (type.isStrength || type == DayType.cardio) {
      if (gentle || intensity == Intensity.low) {
        main = _trimForLowEnergy(main, type);
        main = [
          for (final i in main)
            PlannedItem(
              i.movement,
              i.dose.copyWith(
                sets: 1,
                rest: gentle ? i.dose.rest + 30 : i.dose.rest,
                seconds: i.dose.seconds == null ? null : (i.dose.seconds! * (gentle ? 0.6 : 0.75)).round(),
              ),
              note: i.note,
              swappedFrom: i.swappedFrom,
            ),
        ];
        notes.add(
          gentle
              ? 'Gentle mode: 1 set each, longer rests, no strenuous core work.'
              : 'Low Energy: the key moves only, 1 set each.',
        );
      } else if (intensity == Intensity.challenge) {
        main = [
          for (final i in main)
            i.movement.group == MGroup.cardio || i.dose.seconds != null && i.dose.seconds! > 120
                ? i
                : PlannedItem(
                    i.movement,
                    i.dose.copyWith(sets: (i.dose.sets + 1).clamp(1, 3)),
                    note: i.note,
                    swappedFrom: i.swappedFrom,
                  ),
        ];
      }
      if (ease && !gentle && intensity != Intensity.low) {
        main = [
          for (final i in main)
            PlannedItem(
              i.movement,
              i.dose.copyWith(sets: (i.dose.sets - 1).clamp(1, 3)),
              note: i.note,
              swappedFrom: i.swappedFrom,
            ),
        ];
        notes.add('Eased: one set fewer while your body settles back in. Nothing to catch up on.');
      }
    }

    final rpeHigh = gentle ? 3 : (intensity == Intensity.low ? p.rpeHigh - 1 : p.rpeHigh);
    final rpeLow = gentle ? 2 : p.rpeLow - (intensity == Intensity.low ? 1 : 0);

    return Session(
      type: type,
      phase: phase,
      mode: mode,
      intensity: intensity,
      warmupStyle: style,
      warmup: buildWarmup(type, style),
      main: main,
      cooldown: buildCooldown(type, gentle: gentle),
      rpeLow: rpeLow,
      rpeHigh: rpeHigh,
      notes: notes,
    );
  }

  List<PlannedItem> buildWarmup(DayType type, WarmupStyle style) {
    final slots = switch (style) {
      WarmupStyle.recovery => Warmups.recoveryOnly,
      WarmupStyle.gentle => [
        ...Warmups.gentle,
        ...switch (type) {
          DayType.upper => Warmups.upper.take(3),
          DayType.full => Warmups.muayThai.where((s) => s.id == 'mt_stance' || s.id == 'mt_guard'),
          _ => Warmups.lower.take(2),
        },
      ],
      WarmupStyle.normal => [
        ...Warmups.general,
        ...switch (type) {
          DayType.upper => Warmups.upper,
          DayType.lower => Warmups.lower,
          DayType.full => Warmups.muayThai,
          _ => Warmups.lower.take(3),
        },
      ],
    };
    return _resolveAll(slots, gentle: style != WarmupStyle.normal, timed: true);
  }

  List<PlannedItem> buildCooldown(DayType type, {required bool gentle}) {
    var slots = switch (type) {
      DayType.upper => Cooldowns.upper,
      DayType.lower => Cooldowns.lower,
      DayType.full => Cooldowns.full,
      _ => Cooldowns.cardio,
    };
    var items = _resolveAll(slots, gentle: gentle, timed: true);
    if (gentle) {
      final shorter = [
        for (final i in items)
          PlannedItem(i.movement, i.dose.copyWith(seconds: ((i.dose.seconds ?? 30) * 0.75).round()), note: i.note),
      ];
      final ids = shorter.map((i) => i.movement.id).toSet();
      final extra = _resolveAll(Cooldowns.gentleSwaps.where((s) => !ids.contains(s.id)).toList(), gentle: true, timed: true);
      // Keep the closing breathing last.
      final breathing = shorter.where((i) => i.movement.id == 'cd_breathing').toList();
      items = [...shorter.where((i) => i.movement.id != 'cd_breathing'), ...extra, ...breathing];
    }
    return items;
  }

  List<PlannedItem> _trimForLowEnergy(List<PlannedItem> items, DayType type) {
    if (items.length <= 3) return items;
    // Prefer the person's focus areas: back and upper body first.
    final upperFocus = profile.goals.contains(Goal.upperBody) || profile.goals.contains(Goal.backShoulders);
    final ranked = [...items];
    if (upperFocus && type == DayType.full) {
      ranked.sort((a, b) => _rank(a).compareTo(_rank(b)));
    }
    return ranked.take(type == DayType.cardio ? 2 : 3).toList();
  }

  int _rank(PlannedItem i) => switch (i.movement.group) {
    MGroup.back => 0,
    MGroup.chest || MGroup.shoulders || MGroup.arms => 1,
    MGroup.legs => 2,
    MGroup.muayThai => 3,
    _ => 4,
  };

  List<PlannedItem> _resolveAll(List<Slot> slots, {required bool gentle, bool timed = false}) {
    final out = <PlannedItem>[];
    final seen = <String>{};
    for (final s in slots) {
      final item = _resolve(s, gentle: gentle, timed: timed);
      if (item == null || !seen.add(item.movement.id)) continue;
      out.add(item);
    }
    return out;
  }

  /// Resolves one slot for a standalone routine (timed).
  PlannedItem? resolveSlot(Slot s, {bool gentle = false}) => _resolve(s, gentle: gentle, timed: true);

  bool allowed(Movement m, {required bool gentle}) {
    if (profile.avoidExercises.contains(m.id)) return false;
    if (m.avoid.any(profile.avoid.contains)) return false;
    if (m.needs.any((e) => !profile.has(e))) return false;
    if (gentle && (m.strenuousCore || m.pelvicCaution)) return false;
    if (profile.avoid.contains(Avoid.abdominal) && m.strenuousCore) return false;
    return true;
  }

  PlannedItem? _resolve(Slot s, {required bool gentle, bool timed = false}) {
    final base = Library.byId(s.id);
    if (base == null) return null;
    var m = base;
    String? swappedFrom;
    final preferred = swaps[m.id];
    if (preferred != null && Library.byId(preferred) != null && allowed(Library.get(preferred), gentle: gentle)) {
      swappedFrom = m.id;
      m = Library.get(preferred);
    }
    if (!allowed(m, gentle: gentle)) {
      final candidates = [?m.noEquip, ...m.alts];
      Movement? pick;
      for (final id in candidates) {
        final c = Library.byId(id);
        if (c != null && allowed(c, gentle: gentle)) {
          pick = c;
          break;
        }
      }
      // Last resort: anything similar from the same muscle group.
      pick ??= Library.inGroup(m.group).where((c) => c.id != m.id && allowed(c, gentle: gentle)).firstOrNull;
      if (pick == null) return null;
      swappedFrom = m.id;
      m = pick;
    }
    final useTime = timed || m.timed;
    final dose = Dose(
      sets: s.sets ?? m.sets,
      reps: s.reps ?? m.reps,
      seconds: useTime ? (s.seconds ?? m.seconds ?? 30) : null,
      rest: s.rest ?? (timed ? 0 : m.rest),
    );
    final note = m.weightNote != null && !profile.has(Equipment.dumbbells) ? m.weightNote : null;
    return PlannedItem(m, dose, note: note, swappedFrom: swappedFrom);
  }

  /// Alternatives the person can switch to during a workout.
  List<Movement> alternativesFor(Movement m, {required bool gentle}) {
    final ids = {...m.alts, ?m.noEquip};
    final list = [
      for (final id in ids)
        if (Library.byId(id) case final c? when allowed(c, gentle: gentle)) c,
    ];
    if (list.length < 3) {
      for (final c in Library.inGroup(m.group)) {
        if (list.length >= 4) break;
        if (c.id != m.id && !list.contains(c) && allowed(c, gentle: gentle)) list.add(c);
      }
    }
    return list;
  }
}
