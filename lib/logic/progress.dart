import 'package:material_ui/material_ui.dart';

import '../content/library.dart';
import '../content/movement.dart';
import '../content/program.dart';
import '../core/util.dart';
import '../data/models.dart';
import '../state/app_data.dart';
import 'schedule.dart';

class Criterion {
  const Criterion(this.label, this.met, this.detail);
  final String label;
  final bool met;
  final String detail;
}

class PhaseCheck {
  const PhaseCheck({required this.phase, required this.criteria, required this.sessions, required this.weeksIn});
  final int phase;
  final List<Criterion> criteria;
  final int sessions;
  final int weeksIn;

  bool get ready => criteria.every((c) => c.met);
  int get metCount => criteria.where((c) => c.met).length;
}

/// Progression depends on readiness, not just the calendar.
PhaseCheck phaseCheck(AppData d, DateTime today) {
  final phase = d.program.phase;
  final info = PhaseInfo.of(phase);
  final since = dateOnly(d.program.phaseStartedAt);
  final inPhase = [
    for (final w in d.workouts)
      if (w.kind == LogKind.workout && !w.day.isBefore(since) && (w.dayType?.isStrength ?? false)) w,
  ];
  final days = daysBetween(since, today);
  final weeksIn = days ~/ 7;
  final recent = inPhase.take(4).toList();
  final rpes = [for (final w in recent) ?w.rpe];
  final avgRpe = avg(rpes);
  final soreness = [for (final w in recent) ?w.soreness];
  final discomfort = [for (final w in recent) ?w.discomfort];
  return PhaseCheck(
    phase: phase,
    sessions: inPhase.length,
    weeksIn: weeksIn,
    criteria: [
      Criterion('Time in this phase', days >= 18, 'Day ${days + 1} of about 21'),
      Criterion(
        'Workouts completed',
        inPhase.length >= info.minSessions,
        '${inPhase.length} of ${info.minSessions} strength sessions',
      ),
      Criterion(
        'Effort feels manageable',
        rpes.length >= 2 && avgRpe <= info.rpeHigh + 1,
        rpes.isEmpty ? 'Rate a few workouts first' : 'Recent average RPE ${avgRpe.toStringAsFixed(1)}',
      ),
      Criterion(
        'Recovering well',
        (soreness.isEmpty || avg(soreness) < 2.2) && (discomfort.isEmpty || avg(discomfort) < 5),
        soreness.isEmpty ? 'No soreness reported' : 'Soreness and discomfort are settling',
      ),
    ],
  );
}

/// Signs that the current load is too much: the next sessions are eased.
String? easeReason(AppData d, DateTime today) {
  if (needsGentleRestart(d, today)) return 'Welcome back! The first sessions after a break are eased.';
  final recent = [
    for (final w in d.workouts)
      if (w.kind == LogKind.workout) w,
  ].take(3).toList();
  if (recent.length < 2) return null;
  final rpes = [for (final w in recent) ?w.rpe];
  if (rpes.length >= 2 && avg(rpes) >= 7) {
    return 'Your last workouts felt hard (RPE ${avg(rpes).toStringAsFixed(1)}), so volume is eased.';
  }
  if (recent.take(2).any((w) => (w.soreness ?? 0) >= 3)) return 'You reported high soreness, so volume is eased.';
  if (recent.take(2).any((w) => (w.discomfort ?? 0) >= 6)) {
    return 'You reported discomfort after recent workouts, so volume is eased.';
  }
  return null;
}

/// Week number within the 12-week program, based on the current phase.
int programWeek(AppData d, DateTime today) {
  final info = PhaseInfo.of(d.program.phase);
  final w = daysBetween(dateOnly(d.program.phaseStartedAt), today) ~/ 7;
  return info.firstWeek + w;
}

class WeekStats {
  const WeekStats({
    required this.start,
    required this.workouts,
    required this.planned,
    required this.minutes,
    required this.recoveryDays,
    required this.warmups,
    required this.cooldowns,
    required this.avgEnergy,
    required this.hydrationDays,
    required this.ml,
  });
  final DateTime start;
  final int workouts;
  final int planned;
  final int minutes;
  final int recoveryDays;
  final int warmups;
  final int cooldowns;
  final double avgEnergy;
  final int hydrationDays;
  final int ml;
}

WeekStats weekStats(AppData d, DateTime anyDay, DateTime today) {
  final start = weekStart(anyDay);
  final end = start.add(const Duration(days: 7));
  bool inWeek(DateTime t) => !t.isBefore(start) && t.isBefore(end);
  final logs = [
    for (final w in d.workouts)
      if (inWeek(w.day)) w,
  ];
  final training = logs.where((l) => l.isTraining).toList();
  final plan = weekPlan(d, start, today);
  final energy = [
    for (final r in d.readiness)
      if (inWeek(r.at)) r.energy,
  ];
  final drinkDays = <String>{
    for (final x in d.drinks)
      if (inWeek(x.at)) dayKey(x.at),
  };
  return WeekStats(
    start: start,
    workouts: training.length,
    planned: plan.where((p) => p.type.isStrength).length,
    minutes: logs.fold(0, (a, l) => a + l.durationMin),
    recoveryDays: logs.where((l) => !l.isTraining).length,
    warmups: training.where((l) => l.warmupDone).length,
    cooldowns: training.where((l) => l.cooldownDone).length,
    avgEnergy: avg(energy),
    hydrationDays: drinkDays.length,
    ml: [
      for (final x in d.drinks)
        if (inWeek(x.at)) x.ml,
    ].fold(0, (a, b) => a + b),
  );
}

enum RecoveryStatus {
  fresh('Ready to train', 'Your body seems recovered.'),
  settling('Settling', 'Some soreness or tiredness: a gentle day may feel best.'),
  rest('Rest recommended', 'Today is a good day to rest and recover.'),
  unknown('Check in today', 'Do a quick readiness check to see how you are.');

  const RecoveryStatus(this.label, this.detail);
  final String label;
  final String detail;
}

RecoveryStatus recoveryStatus(AppData d, DateTime today) {
  final r = d.readinessOn(today);
  if (r != null) {
    return switch (r.effective) {
      Mode.green => RecoveryStatus.fresh,
      Mode.yellow => RecoveryStatus.settling,
      Mode.red => RecoveryStatus.rest,
    };
  }
  final last = d.trainingLogs.isEmpty ? null : d.trainingLogs.first;
  if (last == null) return RecoveryStatus.unknown;
  final since = daysBetween(last.day, today);
  if (since <= 1 && ((last.soreness ?? 0) >= 2 || (last.discomfort ?? 0) >= 4)) return RecoveryStatus.settling;
  return RecoveryStatus.unknown;
}

List<Movement> get muayThaiFundamentals => Library.inGroup(MGroup.muayThai).where((m) => m.group == MGroup.muayThai).toList();

class Milestone {
  const Milestone(this.title, this.detail, this.icon, this.achieved);
  final String title;
  final String detail;
  final IconData icon;
  final bool achieved;
}

/// Milestones celebrate steady progress and listening to your body.
/// There are no streaks to break.
List<Milestone> milestones(AppData d) {
  final training = d.trainingLogs;
  final minutes = d.workouts.fold(0, (a, w) => a + w.durationMin);
  final rests = d.workouts.where((w) => !w.isTraining).length;
  final redHonoured = d.readiness.where((r) => r.effective == Mode.red).length;
  final full = training.where((w) => w.warmupDone && w.cooldownDone).length;
  final mtDone = d.skills.values.where((s) => s.level >= 2).length;
  final shadow = training.any((w) => w.main.any((m) => m.id.startsWith('mt_shadowbox') && m.status == ItemStatus.done));
  double best(Metric m) => d.benchmarks.where((b) => b.metric == m).fold(0.0, (a, b) => b.value > a ? b.value : a);
  final hydrationDays = {for (final x in d.drinks) dayKey(x.at)}.length;
  final phase = d.program.phase;
  final reachedPhase = d.program.history.map((h) => h.phase).fold(phase, (a, b) => b > a ? b : a);

  return [
    Milestone('First step', 'Completed your first workout', Icons.flag_outlined, training.isNotEmpty),
    Milestone('Listening to your body', 'Chose rest on a red day', Icons.spa_outlined, redHonoured > 0),
    Milestone('Rest is training too', 'Logged 3 rest or recovery days', Icons.bedtime_outlined, rests >= 3),
    Milestone('Complete session', 'Warm-up, workout and cool-down in one go', Icons.all_inclusive, full > 0),
    Milestone('5 workouts', 'Five sessions done', Icons.looks_5_outlined, training.length >= 5),
    Milestone('10 workouts', 'Ten sessions done', Icons.fitness_center, training.length >= 10),
    Milestone('25 workouts', 'Twenty-five sessions done', Icons.military_tech_outlined, training.length >= 25),
    Milestone('100 minutes', 'Moved for 100 minutes in total', Icons.timer_outlined, minutes >= 100),
    Milestone('500 minutes', 'Moved for 500 minutes in total', Icons.timelapse, minutes >= 500),
    Milestone('First shadowboxing', 'Completed a shadowboxing round', Icons.sports_mma_outlined, shadow),
    Milestone('Steady guard', 'Held your guard for 60 seconds', Icons.shield_outlined, best(Metric.guardHold) >= 60),
    Milestone('10 push-ups', '10 controlled modified push-ups', Icons.trending_up, best(Metric.pushups) >= 10),
    Milestone('Hydration habit', 'Logged water on 7 different days', Icons.water_drop_outlined, hydrationDays >= 7),
    Milestone('Fundamentals', 'Comfortable with 5 Muay Thai basics', Icons.school_outlined, mtDone >= 5),
    Milestone('Foundation built', 'Moved on from Phase 1', Icons.foundation, reachedPhase >= 2),
    Milestone('Getting strong', 'Reached Phase 3', Icons.bolt_outlined, reachedPhase >= 3),
    Milestone('Ready for the gym', 'Reached Muay Thai Readiness', Icons.emoji_events_outlined, reachedPhase >= 4),
  ];
}
