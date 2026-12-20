import '../data/models.dart';
import '../state/app_data.dart';
import 'planner.dart';
import 'progress.dart';
import 'schedule.dart';

Intensity defaultIntensity(Profile p) => p.sessionMinutes <= 15
    ? Intensity.low
    : p.sessionMinutes >= 40
    ? Intensity.challenge
    : Intensity.standard;

/// The session the plan suggests for [day], adjusted for today's check-in.
Session sessionFor(
  AppData d,
  DateTime day, {
  DayType? type,
  Mode? mode,
  Intensity? intensity,
  WarmupStyle? warmupStyle,
  bool? pelvicDiscomfort,
}) {
  final r = d.readinessOn(day);
  final m = mode ?? r?.effective ?? Mode.green;
  return Planner(d.profile, swaps: d.swaps).build(
    phase: d.program.phase,
    type: type ?? typeOn(d, day),
    mode: m,
    intensity: intensity ?? (m == Mode.yellow ? Intensity.low : defaultIntensity(d.profile)),
    warmupStyle: warmupStyle,
    ease: easeReason(d, day) != null,
    pelvicDiscomfort: pelvicDiscomfort ?? ((r?.pain ?? 0) >= 3),
  );
}
