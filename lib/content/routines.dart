import 'program.dart';

/// Standalone routines started from Muay Thai Basics and Prepare & Recover.
class RoutineDef {
  const RoutineDef(this.kind, this.title, this.subtitle, this.slots, {this.logAs});
  final String kind;
  final String title;
  final String subtitle;
  final List<Slot> slots;

  /// 'workout' (counts as training), 'recovery', or null (not logged).
  final String? logAs;
}

class Routines {
  Routines._();

  static const muayThai = [
    RoutineDef('mt_basics', 'Stance & guard basics', 'About 6 minutes · great for Phase 1–2', [
      Slot('mt_stance', sets: 2, seconds: 30, rest: 15),
      Slot('mt_guard', sets: 2, seconds: 30, rest: 20),
      Slot('mt_weight_shift', seconds: 45),
      Slot('mt_balance', seconds: 20),
      Slot('mt_hip_mobility', seconds: 40),
    ], logAs: 'workout'),
    RoutineDef('mt_footwork', 'Footwork flow', 'About 8 minutes · steps, side steps and weight shifts', [
      Slot('mt_stance', seconds: 30),
      Slot('mt_step_fb', sets: 2, seconds: 45, rest: 20),
      Slot('mt_side_step', sets: 2, seconds: 40, rest: 20),
      Slot('mt_weight_shift', seconds: 45),
      Slot('mt_hip_mobility', seconds: 60),
    ], logAs: 'workout'),
    RoutineDef('mt_shadow', 'Shadowboxing basics', 'About 10 minutes · jab, cross and easy rounds', [
      Slot('mt_stance', seconds: 30),
      Slot('mt_jab', seconds: 60),
      Slot('mt_cross', seconds: 60),
      Slot('mt_combo', seconds: 60),
      Slot('mt_shadowbox', sets: 3, seconds: 60, rest: 45),
      Slot('mt_guard_hold', seconds: 45),
    ], logAs: 'workout'),
  ];

  static const recovery = [
    RoutineDef(
      'recovery',
      'Gentle recovery routine',
      'For symptom days · every part optional',
      Templates.recovery,
      logAs: 'recovery',
    ),
    RoutineDef('mobility', 'Gentle mobility', 'About 8 minutes · standing and easy', Templates.mobility, logAs: 'recovery'),
    RoutineDef('breathing', 'Comfortable breathing', '3–5 minutes · any position', [
      Slot('rc_breath', seconds: 180),
      Slot('rc_body_scan', seconds: 120),
    ], logAs: 'recovery'),
  ];

  static RoutineDef? byKind(String kind) {
    for (final r in [...muayThai, ...recovery]) {
      if (r.kind == kind) return r;
    }
    return null;
  }
}
