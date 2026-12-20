import '../data/models.dart';

/// The four phases of the 12-week program.
class PhaseInfo {
  const PhaseInfo({
    required this.n,
    required this.name,
    required this.weeks,
    required this.objective,
    required this.days,
    required this.minutes,
    required this.rpe,
    required this.focus,
    required this.minSessions,
    required this.rpeLow,
    required this.rpeHigh,
  });

  final int n;
  final String name;
  final String weeks;
  final String objective;
  final String days;
  final String minutes;
  final String rpe;
  final List<String> focus;

  /// Strength sessions completed in the phase before moving on is suggested.
  final int minSessions;
  final int rpeLow, rpeHigh;

  int get firstWeek => (n - 1) * 3 + 1;
  int get lastWeek => n * 3;

  static const all = [
    PhaseInfo(
      n: 1,
      name: 'Foundation',
      weeks: 'Weeks 1–3',
      objective: 'Build the habit and learn the basic movement patterns.',
      days: '2–3 workout days a week',
      minutes: '15–20 minutes',
      rpe: 'RPE 3–4: easy to moderate',
      focus: ['Low-impact bodyweight moves', 'Basic mobility', 'Gentle walking', 'Learning good form'],
      minSessions: 5,
      rpeLow: 3,
      rpeHigh: 4,
    ),
    PhaseInfo(
      n: 2,
      name: 'Strength Development',
      weeks: 'Weeks 4–6',
      objective: 'Improve foundational strength and movement control.',
      days: '3 workout days a week',
      minutes: '20–30 minutes',
      rpe: 'RPE 3–5',
      focus: ['Light resistance (bands, light dumbbells)', 'Incline push-ups', 'Controlled core work', 'Low-impact cardio'],
      minSessions: 7,
      rpeLow: 3,
      rpeHigh: 5,
    ),
    PhaseInfo(
      n: 3,
      name: 'Conditioning & Functional Strength',
      weeks: 'Weeks 7–9',
      objective: 'Develop muscular endurance, coordination and stamina.',
      days: '3–4 workout days a week, depending on recovery',
      minutes: '25–35 minutes',
      rpe: 'RPE 4–5',
      focus: ['Rows and presses', 'Modified lunges and planks', 'Boxing stance and footwork', 'Low-impact intervals'],
      minSessions: 8,
      rpeLow: 4,
      rpeHigh: 5,
    ),
    PhaseInfo(
      n: 4,
      name: 'Muay Thai Readiness',
      weeks: 'Weeks 10–12',
      objective: 'Get ready for beginner Muay Thai classes.',
      days: '3–4 workout days a week, depending on recovery',
      minutes: '30–40 minutes',
      rpe: 'RPE 4–6',
      focus: ['Shadowboxing fundamentals', 'Basic 1-2 combinations', 'Guard endurance', 'Low-impact conditioning circuits'],
      minSessions: 8,
      rpeLow: 4,
      rpeHigh: 6,
    ),
  ];

  static PhaseInfo of(int n) => all[(n - 1).clamp(0, 3)];
}

/// One planned exercise slot with optional dose overrides.
class Slot {
  const Slot(this.id, {this.sets, this.reps, this.seconds, this.rest});
  final String id;
  final int? sets;
  final String? reps;
  final int? seconds;
  final int? rest;
}

/// Main-workout templates for each phase and training day.
class Templates {
  Templates._();

  static const _p1Sets = 2;

  static List<Slot> main(int phase, DayType type) {
    final byType = switch (phase) {
      1 => _phase1,
      2 => _phase2,
      3 => _phase3,
      _ => _phase4,
    };
    return byType[type] ?? const [];
  }

  /// Extra exercises added on Challenge days.
  static List<Slot> extras(int phase, DayType type) => switch (type) {
    DayType.upper =>
      phase < 3
          ? const [Slot('lateral_raise', sets: 2, reps: '10'), Slot('hammer_curl', sets: 2, reps: '10')]
          : const [Slot('reverse_fly', sets: 2, reps: '12'), Slot('mt_guard_hold', sets: 2, seconds: 45)],
    DayType.lower =>
      phase < 3
          ? const [Slot('calf_raise', sets: 2, reps: '12'), Slot('standing_rotation', sets: 2, reps: '8')]
          : const [Slot('mt_balance', sets: 2, seconds: 25), Slot('pallof_press', sets: 2, reps: '8')],
    DayType.full =>
      phase < 3
          ? const [Slot('band_pull_apart', sets: 2, reps: '12'), Slot('standing_march', sets: 1, seconds: 120)]
          : const [Slot('low_impact_intervals', sets: 1, seconds: 300), Slot('reverse_fly', sets: 2, reps: '12')],
    _ => const [Slot('step_touch', sets: 1, seconds: 120)],
  };

  static const _phase1 = <DayType, List<Slot>>{
    DayType.upper: [
      Slot('wall_pushup', sets: _p1Sets, reps: '8'),
      Slot('band_row', sets: _p1Sets, reps: '10'),
      Slot('wall_angel', sets: _p1Sets, reps: '8'),
      Slot('shoulder_circles', sets: 1, seconds: 40),
      Slot('bird_dog', sets: _p1Sets, reps: '5'),
    ],
    DayType.lower: [
      Slot('chair_squat', sets: _p1Sets, reps: '8'),
      Slot('glute_bridge', sets: _p1Sets, reps: '8'),
      Slot('standing_march', sets: 2, seconds: 45),
      Slot('bird_dog', sets: _p1Sets, reps: '5'),
      Slot('standing_rotation', sets: 1, reps: '8'),
    ],
    DayType.full: [
      Slot('chair_squat', sets: _p1Sets, reps: '8'),
      Slot('wall_pushup', sets: _p1Sets, reps: '8'),
      Slot('wall_angel', sets: 1, reps: '8'),
      Slot('glute_bridge', sets: _p1Sets, reps: '8'),
      Slot('mt_stance', sets: 2, seconds: 30),
      Slot('brisk_walk', sets: 1, seconds: 300),
    ],
  };

  static const _phase2 = <DayType, List<Slot>>{
    DayType.upper: [
      Slot('incline_pushup', sets: 2, reps: '8–10'),
      Slot('band_row', sets: 2, reps: '10–12'),
      Slot('shoulder_press', sets: 2, reps: '10'),
      Slot('bicep_curl', sets: 2, reps: '10'),
      Slot('tricep_ext', sets: 2, reps: '10'),
      Slot('dead_bug', sets: 2, reps: '5'),
    ],
    DayType.lower: [
      Slot('squat', sets: 2, reps: '10'),
      Slot('glute_bridge', sets: 2, reps: '12'),
      Slot('standing_knee_raise', sets: 2, reps: '8'),
      Slot('side_leg_raise', sets: 2, reps: '10'),
      Slot('dead_bug', sets: 2, reps: '5'),
      Slot('standing_march', sets: 1, seconds: 120),
    ],
    DayType.full: [
      Slot('squat', sets: 2, reps: '10'),
      Slot('incline_pushup', sets: 2, reps: '8'),
      Slot('band_row', sets: 2, reps: '12'),
      Slot('glute_bridge', sets: 2, reps: '10'),
      Slot('mt_stance', sets: 2, seconds: 30),
      Slot('mt_guard', sets: 2, seconds: 30),
      Slot('standing_march', sets: 1, seconds: 180),
    ],
  };

  static const _phase3 = <DayType, List<Slot>>{
    DayType.upper: [
      Slot('incline_pushup', sets: 3, reps: '10'),
      Slot('db_row', sets: 3, reps: '10'),
      Slot('band_pull_apart', sets: 2, reps: '12'),
      Slot('shoulder_press', sets: 2, reps: '10–12'),
      Slot('hammer_curl', sets: 2, reps: '12'),
      Slot('tricep_ext', sets: 2, reps: '12'),
      Slot('side_plank_mod', sets: 2, seconds: 15),
    ],
    DayType.lower: [
      Slot('squat', sets: 3, reps: '10–12'),
      Slot('modified_lunge', sets: 2, reps: '8'),
      Slot('glute_bridge', sets: 3, reps: '12'),
      Slot('calf_raise', sets: 2, reps: '12'),
      Slot('modified_plank', sets: 2, seconds: 20),
      Slot('pallof_press', sets: 2, reps: '8'),
    ],
    DayType.full: [
      Slot('mt_stance', sets: 1, seconds: 30),
      Slot('mt_step_fb', sets: 2, seconds: 45),
      Slot('mt_shadowbox', sets: 2, seconds: 60),
      Slot('squat', sets: 2, reps: '12'),
      Slot('incline_pushup', sets: 2, reps: '10'),
      Slot('db_row', sets: 2, reps: '10'),
      Slot('modified_lunge', sets: 2, reps: '8'),
      Slot('modified_plank', sets: 2, seconds: 20),
    ],
  };

  static const _phase4 = <DayType, List<Slot>>{
    DayType.upper: [
      Slot('knee_pushup', sets: 3, reps: '6–10'),
      Slot('band_row', sets: 3, reps: '12'),
      Slot('reverse_fly', sets: 2, reps: '12'),
      Slot('shoulder_press', sets: 3, reps: '10'),
      Slot('lateral_raise', sets: 2, reps: '10'),
      Slot('mt_guard_hold', sets: 3, seconds: 45),
      Slot('bird_dog', sets: 2, reps: '8'),
    ],
    DayType.lower: [
      Slot('squat', sets: 3, reps: '12'),
      Slot('modified_lunge', sets: 3, reps: '8'),
      Slot('glute_bridge', sets: 3, reps: '12'),
      Slot('side_leg_raise', sets: 2, reps: '12'),
      Slot('calf_raise', sets: 2, reps: '15'),
      Slot('mt_balance', sets: 2, seconds: 25),
      Slot('dead_bug', sets: 2, reps: '6'),
    ],
    DayType.full: [
      Slot('mt_step_fb', sets: 2, seconds: 45),
      Slot('mt_side_step', sets: 2, seconds: 40),
      Slot('mt_combo', sets: 3, reps: '8'),
      Slot('mt_shadowbox', sets: 3, seconds: 60),
      Slot('mt_knee', sets: 2, reps: '6'),
      Slot('squat', sets: 2, reps: '12'),
      Slot('knee_pushup', sets: 2, reps: '8'),
      Slot('band_row', sets: 2, reps: '12'),
      Slot('modified_plank', sets: 2, seconds: 25),
    ],
  };

  /// Optional cardio & mobility days.
  static List<Slot> cardio(int phase) => switch (phase) {
    1 => const [Slot('brisk_walk', seconds: 600), Slot('standing_march', seconds: 60), Slot('step_touch', seconds: 60)],
    2 => const [Slot('brisk_walk', seconds: 900), Slot('step_touch', seconds: 90), Slot('standing_march', seconds: 90)],
    3 => const [
      Slot('brisk_walk', seconds: 600),
      Slot('low_impact_intervals', seconds: 480),
      Slot('mt_shadowbox', sets: 2, seconds: 60),
    ],
    _ => const [
      Slot('brisk_walk', seconds: 600),
      Slot('low_impact_intervals', seconds: 600),
      Slot('mt_shadowbox', sets: 3, seconds: 60),
    ],
  };

  static List<Slot> walk(int phase) => [
    Slot('brisk_walk', seconds: const [600, 900, 1200, 1200][phase - 1]),
  ];

  static const mobility = [
    Slot('shoulder_circles', seconds: 40),
    Slot('cd_neck', seconds: 45),
    Slot('wu_scap', seconds: 30),
    Slot('wu_hip_circles', seconds: 40),
    Slot('rc_hip_sway', seconds: 60),
    Slot('wu_ankle_circles', seconds: 40),
    Slot('cd_reach_sway', seconds: 45),
    Slot('cd_calf', seconds: 30),
    Slot('cd_upper_back', seconds: 30),
    Slot('cd_breathing', seconds: 90),
  ];

  /// Recovery routine for red days and symptom days. Everything is optional.
  static const recovery = [
    Slot('rc_breath', seconds: 180),
    Slot('cd_neck', seconds: 45),
    Slot('shoulder_circles', seconds: 40),
    Slot('rc_hip_sway', seconds: 60),
    Slot('rc_knee_sway', seconds: 60),
    Slot('rc_walk', seconds: 300),
    Slot('rc_legs_up', seconds: 180),
    Slot('rc_body_scan', seconds: 240),
  ];
}

/// Warm-ups matched to the day.
class Warmups {
  Warmups._();

  static const general = [
    Slot('standing_march', seconds: 60),
    Slot('wu_side_steps', seconds: 45),
    Slot('wu_arm_swing', seconds: 30),
    Slot('shoulder_circles', seconds: 30),
    Slot('wu_ankle_circles', seconds: 30),
    Slot('standing_rotation', seconds: 30),
  ];

  static const upper = [
    Slot('wu_arm_circles', seconds: 30),
    Slot('wall_angel', seconds: 40),
    Slot('wu_scap', seconds: 30),
    Slot('wu_chest_opener', seconds: 30),
    Slot('wu_wrist', seconds: 30),
  ];

  static const lower = [
    Slot('wu_hip_circles', seconds: 40),
    Slot('standing_knee_raise', seconds: 40),
    Slot('wu_ankle_rock', seconds: 40),
    Slot('wu_leg_swings', seconds: 40),
    Slot('wu_quarter_squat', seconds: 30),
  ];

  static const muayThai = [
    Slot('mt_step_fb', seconds: 45),
    Slot('mt_stance', seconds: 30),
    Slot('mt_guard', seconds: 30),
    Slot('mt_shadowbox', seconds: 45),
    Slot('mt_hip_mobility', seconds: 40),
    Slot('mt_weight_shift', seconds: 30),
  ];

  static const gentle = [
    Slot('standing_march', seconds: 45),
    Slot('wu_arm_swing', seconds: 30),
    Slot('shoulder_circles', seconds: 30),
    Slot('wu_ankle_circles', seconds: 30),
  ];

  static const recoveryOnly = [
    Slot('cd_breathing', seconds: 60),
    Slot('cd_neck', seconds: 45),
    Slot('shoulder_circles', seconds: 40),
    Slot('rc_hip_sway', seconds: 60),
    Slot('cd_slow_walk', seconds: 60),
  ];
}

/// Cool-downs matched to the day.
class Cooldowns {
  Cooldowns._();

  static const upper = [
    Slot('cd_slow_walk', seconds: 60),
    Slot('cd_shoulder', seconds: 30),
    Slot('cd_chest', seconds: 30),
    Slot('cd_upper_back', seconds: 30),
    Slot('cd_tricep', seconds: 25),
    Slot('cd_neck', seconds: 45),
    Slot('cd_breathing', seconds: 60),
  ];

  static const lower = [
    Slot('cd_slow_walk', seconds: 60),
    Slot('cd_hamstring', seconds: 30),
    Slot('cd_calf', seconds: 30),
    Slot('cd_hip_flexor', seconds: 30),
    Slot('cd_glute', seconds: 30),
    Slot('cd_breathing', seconds: 60),
  ];

  static const full = [
    Slot('cd_slow_walk', seconds: 60),
    Slot('cd_shoulder', seconds: 25),
    Slot('cd_upper_back', seconds: 30),
    Slot('cd_calf', seconds: 25),
    Slot('cd_hamstring', seconds: 25),
    Slot('cd_hip_flexor', seconds: 25),
    Slot('cd_breathing', seconds: 60),
  ];

  static const cardio = [
    Slot('cd_slow_walk', seconds: 90),
    Slot('cd_calf', seconds: 30),
    Slot('cd_hamstring', seconds: 30),
    Slot('cd_reach_sway', seconds: 45),
    Slot('cd_breathing', seconds: 60),
  ];

  /// Used instead of deeper stretches on gentle days.
  static const gentleSwaps = [Slot('cd_reach_sway', seconds: 45), Slot('cd_relax', seconds: 90)];
}
