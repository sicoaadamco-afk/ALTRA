import '../data/models.dart';

class ReadinessResult {
  const ReadinessResult(this.mode, this.reasons);
  final Mode mode;
  final List<String> reasons;
}

/// Turns the daily check-in into a training mode. Deliberately cautious:
/// any sign of a flare-up or significant pain means a recovery day.
/// Menstrual cycle phase is never used to predict readiness.
ReadinessResult evaluateReadiness({
  required int energy,
  required int pain,
  required Fatigue fatigue,
  required bool flare,
  required bool ready,
}) {
  final red = <String>[];
  if (flare) red.add('You are having a flare-up.');
  if (pain >= 6) red.add('Your pain is $pain/10. Exercising through significant pain is never needed.');
  if (energy <= 1) red.add('Your energy is very low today.');
  if (fatigue == Fatigue.high && energy <= 2) red.add('High fatigue with low energy.');
  if (!ready && (energy <= 2 || pain >= 4)) red.add('You don\'t feel ready, and your body is asking for rest.');
  if (red.isNotEmpty) return ReadinessResult(Mode.red, red);

  final yellow = <String>[];
  if (pain >= 3) yellow.add('Some discomfort today ($pain/10).');
  if (energy <= 2) yellow.add('Energy is on the low side.');
  if (fatigue == Fatigue.high) yellow.add('You are feeling quite tired.');
  if (fatigue == Fatigue.moderate && energy <= 3) yellow.add('Moderate fatigue.');
  if (!ready) yellow.add('You don\'t feel fully ready.');
  if (yellow.isNotEmpty) return ReadinessResult(Mode.yellow, yellow);

  return const ReadinessResult(Mode.green, ['Energy is good and symptoms are manageable.']);
}

/// Which intensities fit a mode. Red days have no main workout.
List<Intensity> intensitiesFor(Mode mode) => switch (mode) {
  Mode.green => Intensity.values,
  Mode.yellow => const [Intensity.low],
  Mode.red => const [],
};

WarmupStyle warmupFor(Mode mode) => switch (mode) {
  Mode.green => WarmupStyle.normal,
  Mode.yellow => WarmupStyle.gentle,
  Mode.red => WarmupStyle.recovery,
};

String modeAdvice(Mode mode) => switch (mode) {
  Mode.green => 'Your scheduled workout at a comfortable beginner intensity. Keep most of it at RPE 3–5.',
  Mode.yellow =>
    'A shorter, gentler session: fewer sets, longer rests, lower-impact moves and no strenuous abdominal work. Stop anytime.',
  Mode.red => 'Rest is the plan today. If it feels good, try some comfortable breathing or very gentle mobility. There is no pressure to do anything.',
};
