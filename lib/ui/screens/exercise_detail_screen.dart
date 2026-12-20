import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/library.dart';
import '../../content/movement.dart';
import '../../content/pose.dart';
import '../../data/models.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../session_preview.dart';
import '../widgets.dart';

class ExerciseDetailScreen extends StatelessWidget {
  const ExerciseDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final m = Library.byId(id);
    if (m == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.help_outline, title: 'Exercise not found', text: 'It may have been renamed.'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(m.name)),
      body: MovementDetail(m: m),
    );
  }
}

class MovementDetail extends StatefulWidget {
  const MovementDetail({super.key, required this.m, this.embedded = false});
  final Movement m;
  final bool embedded;

  @override
  State<MovementDetail> createState() => _MovementDetailState();
}

class _MovementDetailState extends State<MovementDetail> {
  bool _playing = true;

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final d = context.watch<AppCubit>().state;
    final noEquip = m.noEquip == null ? null : Library.byId(m.noEquip!);
    final wide = MediaQuery.sizeOf(context).width >= 760;

    final demo = Column(
      children: [
        LayoutBuilder(
          builder: (context, c) => DemoView(m.demo, size: c.maxWidth.clamp(180, 340), playing: _playing),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _playing = !_playing),
          icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
          label: Text(_playing ? 'Pause demo' : 'Play demo'),
        ),
      ],
    );

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            Pill(m.group.label, color: scheme.primaryContainer),
            Pill(m.level.label),
            for (final e in m.needs) Pill(e.label, icon: Icons.build_outlined),
            if (m.needs.isEmpty && m.weightNote == null) const Pill('No equipment needed'),
          ],
        ),
        const Gap(10),
        Text(m.summary, style: t.bodyLarge),
        if (m.muscles.isNotEmpty) ...[
          const Gap(10),
          Text('Target muscles', style: t.labelLarge),
          const Gap(4),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final x in m.muscles) Pill(x, color: scheme.secondaryContainer)]),
        ],
        const Gap(12),
        Grid(
          minWidth: 110,
          spacing: 8,
          children: [
            _Fact(label: m.timed ? 'Time' : 'Sets × reps', value: m.doseLabel),
            _Fact(label: 'Rest', value: m.rest == 0 ? 'As needed' : '${m.rest}s'),
            _Fact(label: 'Effort', value: m.group == MGroup.cooldown || m.group == MGroup.recovery ? 'Gentle' : 'RPE 3–5'),
          ],
        ),
      ],
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 320, child: demo),
                      const Gap(20),
                      Expanded(child: header),
                    ],
                  )
                else ...[
                  demo,
                  header,
                ],
                if (m.why != null) ...[
                  const Gap(14),
                  InfoNote(m.why!, title: 'Why it helps for Muay Thai', icon: Icons.sports_mma_outlined),
                ],
                if (m.weightNote != null) ...[const Gap(10), InfoNote(m.weightNote!, icon: Icons.local_drink_outlined)],
                const SectionTitle('How to do it'),
                Tile(child: Bullets(m.steps, numbered: true)),
                if (m.breathing != null) ...[
                  const SectionTitle('Breathing'),
                  Tile(
                    child: Row(
                      children: [
                        const Icon(Icons.air),
                        const Gap(10),
                        Expanded(child: Text(m.breathing!)),
                      ],
                    ),
                  ),
                ],
                if (m.mods.isNotEmpty) ...[
                  const SectionTitle('Beginner modifications'),
                  Tile(child: Bullets(m.mods, icon: Icons.arrow_downward)),
                ],
                if (m.mistakes.isNotEmpty) ...[
                  const SectionTitle('Common mistakes'),
                  Tile(child: Bullets(m.mistakes, icon: Icons.close)),
                ],
                const SectionTitle('Safety'),
                Tile(
                  child: Bullets([
                    ...m.safety,
                    if (m.strenuousCore) 'Left out automatically on gentle days and when you have pelvic discomfort.',
                    if (m.pelvicCaution) 'Skipped automatically on gentle days or with pelvic discomfort.',
                    'Skip any movement that feels uncomfortable. Stop for pain, dizziness or unusual breathlessness.',
                  ], icon: Icons.health_and_safety_outlined),
                ),
                if (noEquip != null || m.alts.isNotEmpty) ...[
                  const SectionTitle('Alternatives'),
                  Tile(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    child: Column(
                      children: [
                        if (noEquip != null)
                          MovementRow(
                            movement: noEquip,
                            subtitle: 'No-equipment option',
                            onTap: () => context.pushReplacement('/exercise/${noEquip.id}'),
                          ),
                        for (final id in m.alts)
                          if (Library.byId(id) case final a? when a.id != noEquip?.id)
                            MovementRow(movement: a, onTap: () => context.pushReplacement('/exercise/${a.id}')),
                      ],
                    ),
                  ),
                ],
                if (m.group != MGroup.warmup && m.group != MGroup.cooldown && m.group != MGroup.recovery) ...[
                  const SectionTitle('Personalise'),
                  _Personalise(m: m, d: d),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.labelSmall),
          Text(value, style: t.titleSmall),
        ],
      ),
    );
  }
}

class _Personalise extends StatelessWidget {
  const _Personalise({required this.m, required this.d});
  final Movement m;
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AppCubit>();
    final avoided = d.profile.avoidExercises.contains(m.id);
    final swap = d.swaps[m.id];
    final options = [
      for (final id in {...m.alts, ?m.noEquip}) ?Library.byId(id),
    ];
    return Tile(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Never suggest this exercise'),
            subtitle: const Text('Your plan will use an alternative instead.'),
            value: avoided,
            onChanged: (v) {
              final set = {...d.profile.avoidExercises};
              v ? set.add(m.id) : set.remove(m.id);
              cubit.saveProfile(d.profile.copyWith(avoidExercises: set));
            },
          ),
          ListTile(
            title: const Text('Always swap for'),
            subtitle: Text(swap == null ? 'No swap' : Library.byId(swap)?.name ?? swap),
            trailing: DropdownButton<String?>(
              value: swap,
              underline: const SizedBox.shrink(),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('No swap')),
                for (final o in options) DropdownMenuItem<String?>(value: o.id, child: Text(o.name)),
              ],
              onChanged: (v) => cubit.setSwap(m.id, v),
            ),
          ),
          if (m.weightNote != null && !d.profile.has(Equipment.dumbbells))
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('You don\'t have dumbbells set in your profile, so we suggest household weights.'),
            ),
        ],
      ),
    );
  }
}
