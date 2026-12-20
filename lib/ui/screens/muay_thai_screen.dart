import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/library.dart';
import '../../content/pose.dart';
import '../../content/routines.dart';
import '../../content/safety.dart';
import '../../core/theme.dart';
import '../../logic/progress.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../widgets.dart';

class MuayThaiScreen extends StatelessWidget {
  const MuayThaiScreen({super.key});

  static const _sections = [
    ('Stance & guard', ['mt_stance', 'mt_guard', 'mt_guard_hold']),
    ('Footwork', ['mt_step_fb', 'mt_side_step', 'mt_weight_shift']),
    ('Punches', ['mt_jab', 'mt_cross', 'mt_combo', 'mt_shadowbox']),
    ('Knees, hips & balance', ['mt_knee', 'mt_hip_mobility', 'mt_balance']),
    ('Coordination', ['mt_coordination']),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppCubit, AppData>(
      builder: (context, d) {
        final t = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;
        final all = muayThaiFundamentals;
        final comfortable = all.where((m) => (d.skills[m.id]?.level ?? 0) >= 2).length;
        final practising = all.where((m) => (d.skills[m.id]?.level ?? 0) == 1).length;
        return Scaffold(
          appBar: AppBar(title: const Text('Muay Thai Basics')),
          body: PageBody(
            children: [
              Tile(
                color: scheme.secondaryContainer.withValues(alpha: 0.6),
                border: false,
                child: Row(
                  children: [
                    DemoView(Library.get('mt_shadowbox').demo, size: 110, background: Colors.white.withValues(alpha: 0.5)),
                    const Gap(16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Prepare for your first class', style: t.titleLarge),
                          const Gap(4),
                          const Text(
                            'Posture, balance, coordination and control first. Speed and power come later, with a coach.',
                          ),
                          const Gap(10),
                          Text(
                            '$comfortable comfortable · $practising practising · ${all.length} fundamentals',
                            style: t.labelLarge,
                          ),
                          const Gap(6),
                          LinearProgressIndicator(
                            value: (comfortable + practising * 0.5) / all.length,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(12),
              const InfoNote(Safety.coach, icon: Icons.sports_mma_outlined),
              const SectionTitle('Practice routines', subtitle: 'Follow along with timers and demonstrations'),
              Grid(
                minWidth: 260,
                children: [
                  for (final r in Routines.muayThai)
                    Tile(
                      onTap: () => context.push('/routine/${r.kind}'),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: scheme.secondary,
                            foregroundColor: scheme.onSecondary,
                            child: const Icon(Icons.play_arrow_rounded),
                          ),
                          const Gap(12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.title, style: t.titleSmall),
                                Text(r.subtitle, style: t.bodySmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              for (final (title, ids) in _sections) ...[
                SectionTitle(title),
                Tile(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(
                    children: [
                      for (final id in ids)
                        _SkillRow(id: id, level: d.skills[id]?.level ?? 0, practiced: d.skills[id]?.practiced ?? 0),
                    ],
                  ),
                ),
              ],
              const SectionTitle('Before your first class'),
              const Tile(
                child: Bullets([
                  'Look for a gym with a beginner or fundamentals class. Ask for a trial session.',
                  'Tell the coach you are a beginner and about any health conditions, including endometriosis, so they can adapt drills.',
                  'Bring water, a small towel and comfortable clothes. Many gyms lend gloves and hand wraps at first.',
                  'Go at your own pace. It is fine to rest between rounds or sit out a drill.',
                  'Leave kicking drills, clinch work and sparring until a coach says you are ready.',
                ], icon: Icons.check_circle_outline),
              ),
              const Gap(8),
              Text(
                'Shadowboxing and combinations are part of Phases 3–4. You can explore them anytime at an easy, controlled pace.',
                style: t.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SkillRow extends StatelessWidget {
  const _SkillRow({required this.id, required this.level, required this.practiced});
  final String id;
  final int level;
  final int practiced;

  @override
  Widget build(BuildContext context) {
    final m = Library.get(id);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          InkWell(
            onTap: () => context.push('/exercise/$id'),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DemoView(m.demo, size: 60, playing: false),
                const Gap(12),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name, style: t.titleSmall),
                        Text(
                          practiced == 0 ? m.summary : 'Practised $practiced time${practiced == 1 ? '' : 's'}',
                          style: t.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SegmentedButton<int>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: const [
              ButtonSegment(value: 0, label: Text('New')),
              ButtonSegment(value: 1, label: Text('Practising')),
              ButtonSegment(
                value: 2,
                label: Text('Comfortable'),
                icon: Icon(Icons.check, size: 16, color: Palette.green),
              ),
            ],
            selected: {level},
            onSelectionChanged: (s) => context.read<AppCubit>().setSkill(id, s.first),
          ),
        ],
      ),
    );
  }
}
