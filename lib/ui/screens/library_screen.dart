import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/equipment.dart';
import '../../content/library.dart';
import '../../content/movement.dart';
import '../../content/pose.dart';
import '../widgets.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  MGroup? _group;
  Level? _level;

  static const _groups = [
    MGroup.back,
    MGroup.shoulders,
    MGroup.arms,
    MGroup.chest,
    MGroup.core,
    MGroup.legs,
    MGroup.cardio,
    MGroup.warmup,
    MGroup.cooldown,
    MGroup.recovery,
  ];

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final m in Library.all)
        if (_group == null
            ? !{MGroup.warmup, MGroup.cooldown, MGroup.recovery, MGroup.muayThai}.contains(m.group)
            : m.inGroup(_group!))
          if (_level == null || m.level == _level)
            if (_query.isEmpty || m.name.toLowerCase().contains(_query) || m.muscles.any((x) => x.toLowerCase().contains(_query)))
              m,
    ];
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Exercise Library'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Exercises'),
              Tab(text: 'Equipment guide'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            PageBody(
              children: [
                TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search exercises or muscles'),
                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                ),
                const Gap(12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All strength'),
                          selected: _group == null,
                          onSelected: (_) => setState(() => _group = null),
                        ),
                      ),
                      for (final g in _groups)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(g.label),
                            selected: _group == g,
                            onSelected: (_) => setState(() => _group = g),
                          ),
                        ),
                    ],
                  ),
                ),
                const Gap(8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final l in Level.values)
                      FilterChip(
                        label: Text(l.label),
                        selected: _level == l,
                        onSelected: (on) => setState(() => _level = on ? l : null),
                      ),
                  ],
                ),
                const Gap(14),
                if (items.isEmpty)
                  const EmptyState(icon: Icons.search_off, title: 'No exercises found', text: 'Try another word or filter.')
                else
                  Grid(minWidth: 300, children: [for (final m in items) _ExerciseCard(m: m)]),
              ],
            ),
            const _EquipmentGuide(),
          ],
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.m});
  final Movement m;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('/exercise/${m.id}'),
      child: Row(
        children: [
          DemoView(m.demo, size: 84, playing: false),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name, style: t.titleSmall),
                const Gap(2),
                Text(m.muscles.take(3).join(' · '), style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                const Gap(6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Pill(m.level.label, color: _levelColor(context, m.level)),
                    Pill(m.doseLabel),
                    if (m.needs.isEmpty && m.weightNote == null) const Pill('No equipment'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _levelColor(BuildContext context, Level l) {
  final scheme = Theme.of(context).colorScheme;
  return switch (l) {
    Level.beginner => scheme.primaryContainer,
    Level.intermediate => scheme.secondaryContainer,
    Level.advanced => scheme.surfaceContainerHighest,
  };
}

class _EquipmentGuide extends StatelessWidget {
  const _EquipmentGuide();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return PageBody(
      children: [
        const InfoNote(EquipmentGuide.gymNote, icon: Icons.home_outlined),
        const SectionTitle('What is useful', subtitle: 'And what you can use instead'),
        Grid(
          minWidth: 300,
          children: [
            for (final g in EquipmentGuide.gear)
              Tile(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(g.name, style: t.titleMedium)),
                        if (g.price != null) Pill(g.price!),
                      ],
                    ),
                    const Gap(6),
                    Text(g.why),
                    const Gap(8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.swap_horiz, size: 18, color: scheme.secondary),
                        const Gap(6),
                        Expanded(child: Text('Instead: ${g.substitute}', style: t.bodySmall)),
                      ],
                    ),
                    const Gap(4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lightbulb_outline, size: 18, color: scheme.primary),
                        const Gap(6),
                        Expanded(child: Text(g.tip, style: t.bodySmall)),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SectionTitle('When to add resistance'),
        const Tile(child: Bullets(EquipmentGuide.whenToAddResistance, icon: Icons.check_circle_outline)),
        const SectionTitle('Choosing beginner-friendly resistance'),
        const Tile(child: Bullets(EquipmentGuide.howToChoose, numbered: true)),
        const SectionTitle('Progression ladder'),
        Tile(
          child: Column(
            children: [
              for (final (i, step) in const [
                'Bodyweight, slow and controlled',
                'More reps (up to 12–15)',
                'More sets (2 → 3)',
                'Light band or 1–2 kg',
                'Next band colour or +0.5–1 kg',
              ].indexed)
                ListTile(
                  dense: true,
                  leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
                  title: Text(step),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
