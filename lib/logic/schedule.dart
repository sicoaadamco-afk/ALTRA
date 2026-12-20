import '../core/util.dart';
import '../data/models.dart';
import '../state/app_data.dart';

enum DayStatus {
  done('Done'),
  rested('Rest honoured'),
  missed('Missed'),
  letGo('Let go'),
  today('Today'),
  planned('Planned'),
  restDay('Rest'),
  beforeStart('Before you started');

  const DayStatus(this.label);
  final String label;
}

class DayPlan {
  const DayPlan({required this.date, required this.type, required this.status, this.override, this.logs = const []});
  final DateTime date;
  final DayType type;
  final DayStatus status;
  final DayOverride? override;
  final List<WorkoutLog> logs;

  bool get isMoved => override?.movedFrom != null;
}

const letGoNote = 'let-go';

DayType typeOn(AppData d, DateTime day) => d.overrides[dayKey(day)]?.type ?? d.week.on(day.weekday);

DayPlan planFor(AppData d, DateTime day, DateTime today) {
  final key = dayKey(day);
  final o = d.overrides[key];
  final type = o?.type ?? d.week.on(day.weekday);
  final logs = d.logsOn(day);
  DayStatus status;
  if (logs.any((l) => l.isTraining)) {
    status = DayStatus.done;
  } else if (logs.isNotEmpty) {
    status = DayStatus.rested;
  } else if (o?.note == letGoNote) {
    status = DayStatus.letGo;
  } else if (dateOnly(day) == dateOnly(today)) {
    status = DayStatus.today;
  } else if (day.isBefore(dateOnly(d.program.programStartedAt))) {
    status = DayStatus.beforeStart;
  } else if (day.isBefore(dateOnly(today))) {
    status = type.isStrength ? DayStatus.missed : DayStatus.restDay;
  } else {
    status = type.isStrength || type == DayType.cardio ? DayStatus.planned : DayStatus.restDay;
  }
  return DayPlan(date: dateOnly(day), type: type, status: status, override: o, logs: logs);
}

List<DayPlan> weekPlan(AppData d, DateTime anyDay, DateTime today) {
  final start = weekStart(anyDay);
  return [for (var i = 0; i < 7; i++) planFor(d, start.add(Duration(days: i)), today)];
}

List<DayPlan> missedThisWeek(AppData d, DateTime today) => [
  for (final p in weekPlan(d, today, today))
    if (p.status == DayStatus.missed) p,
];

/// Days later this week where a missed workout could go without stacking two
/// sessions on one day. Never doubles a session.
List<DateTime> rescheduleTargets(AppData d, DateTime today) {
  final start = weekStart(today);
  final out = <DateTime>[];
  for (var i = 0; i < 7; i++) {
    final day = start.add(Duration(days: i));
    if (day.isBefore(dateOnly(today))) continue;
    final p = planFor(d, day, today);
    if (p.type.isStrength || p.logs.any((l) => l.isTraining)) continue;
    out.add(day);
  }
  // Prefer days not right next to another strength day.
  int crowding(DateTime day) {
    var n = 0;
    for (final off in [-1, 1]) {
      if (typeOn(d, day.add(Duration(days: off))).isStrength) n++;
    }
    return n;
  }

  out.sort((a, b) {
    final c = crowding(a).compareTo(crowding(b));
    return c != 0 ? c : a.compareTo(b);
  });
  return out;
}

/// True when it has been a while since the last workout, so the next ones
/// should restart gently instead of picking up where things left off.
bool needsGentleRestart(AppData d, DateTime today) {
  final last = d.trainingLogs.isEmpty ? null : d.trainingLogs.first.day;
  if (last == null) return false;
  return daysBetween(last, today) > 9;
}

/// The workout the plan recommends for [day].
DayType recommendedType(AppData d, DateTime day) => typeOn(d, day);
