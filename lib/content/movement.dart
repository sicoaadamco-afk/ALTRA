import '../data/models.dart';
import 'pose.dart';

enum MGroup {
  back('Back'),
  shoulders('Shoulders'),
  arms('Arms'),
  chest('Chest'),
  core('Core'),
  legs('Lower body'),
  cardio('Low-impact cardio'),
  muayThai('Muay Thai'),
  warmup('Warm-up'),
  cooldown('Cool-down'),
  recovery('Gentle recovery');

  const MGroup(this.label);
  final String label;
}

enum Level {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  const Level(this.label);
  final String label;
}

/// One exercise, warm-up, stretch or drill, with everything needed to teach it.
class Movement {
  const Movement({
    required this.id,
    required this.name,
    required this.group,
    required this.demo,
    required this.summary,
    required this.steps,
    this.also = const [],
    this.muscles = const [],
    this.level = Level.beginner,
    this.needs = const {},
    this.mods = const [],
    this.mistakes = const [],
    this.safety = const [],
    this.alts = const [],
    this.noEquip,
    this.sets = 2,
    this.reps = '10',
    this.rest = 60,
    this.seconds,
    this.breathing,
    this.avoid = const {},
    this.strenuousCore = false,
    this.pelvicCaution = false,
    this.why,
    this.weightNote,
    this.perSide = false,
  });

  final String id;
  final String name;
  final MGroup group;
  final List<MGroup> also;
  final List<String> muscles;
  final Level level;

  /// Equipment that is required (no way to do it without).
  final Set<Equipment> needs;
  final Demo demo;
  final String summary;
  final List<String> steps;
  final List<String> mods;
  final List<String> mistakes;
  final List<String> safety;
  final List<String> alts;

  /// Equipment-free version (an id in the library).
  final String? noEquip;
  final int sets;
  final String reps;
  final int rest;

  /// Timed items (holds, warm-ups, stretches), seconds.
  final int? seconds;
  final String? breathing;
  final Set<Avoid> avoid;

  /// Never picked automatically on gentle days or when abdominal work is avoided.
  final bool strenuousCore;

  /// Deeper hip or pelvic positions: left out on gentle days and discomfort.
  final bool pelvicCaution;

  /// Why it matters for Muay Thai.
  final String? why;

  /// What to use when there are no dumbbells.
  final String? weightNote;
  final bool perSide;

  bool get timed => seconds != null;
  bool inGroup(MGroup g) => group == g || also.contains(g);

  String get doseLabel {
    final side = perSide ? ' each side' : '';
    if (timed) return sets > 1 ? '$sets × ${seconds}s$side' : '${seconds}s$side';
    return '$sets × $reps$side';
  }
}
