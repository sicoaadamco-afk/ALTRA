import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/routines.dart';
import '../../content/safety.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../widgets.dart';
import '../workout/players.dart';

class PrepareScreen extends StatefulWidget {
  const PrepareScreen({super.key});

  @override
  State<PrepareScreen> createState() => _PrepareScreenState();
}

class _PrepareScreenState extends State<PrepareScreen> {
  DayType _focus = DayType.upper;
  WarmupStyle _style = WarmupStyle.normal;
  bool _gentleCool = false;

  static const _foci = [DayType.upper, DayType.lower, DayType.full, DayType.cardio];

  String _focusLabel(DayType d) => switch (d) {
    DayType.upper => 'Upper body',
    DayType.lower => 'Lower body',
    DayType.full => 'Muay Thai / full body',
    _ => 'General / cardio',
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Prepare & Recover')),
      body: PageBody(
        children: [
          Text(
            'Warm-ups prepare your body in 5–10 minutes. Cool-downs help you settle afterwards. Gentle routines are there for days when your body needs care.',
            style: t.bodyLarge,
          ),
          const SectionTitle('Warm-up', subtitle: 'Matched to what you will train'),
          Tile(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Focus', style: t.titleSmall),
                const Gap(6),
                ChoiceChips<DayType>(
                  values: _foci,
                  selected: _focus,
                  label: _focusLabel,
                  onChanged: (v) => setState(() => _focus = v),
                ),
                const Gap(12),
                Text('Style', style: t.titleSmall),
                const Gap(6),
                ChoiceChips<WarmupStyle>(
                  values: WarmupStyle.values,
                  selected: _style,
                  label: (w) => w.label,
                  onChanged: (v) => setState(() => _style = v),
                ),
                const Gap(14),
                FilledButton.icon(
                  onPressed: () => context.push('/routine/warmup-${_style.name}?focus=${_focus.name}'),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start warm-up'),
                ),
              ],
            ),
          ),
          const SectionTitle('Cool-down', subtitle: 'About 5–10 minutes of easy stretches and breathing'),
          Tile(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ChoiceChips<DayType>(
                  values: _foci,
                  selected: _focus,
                  label: _focusLabel,
                  onChanged: (v) => setState(() => _focus = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gentle version'),
                  subtitle: const Text('Shorter holds, no deep hip stretches. Good for days with pelvic discomfort.'),
                  value: _gentleCool,
                  onChanged: (v) => setState(() => _gentleCool = v),
                ),
                FilledButton.icon(
                  onPressed: () => context.push('/routine/cooldown${_gentleCool ? '-gentle' : ''}?focus=${_focus.name}'),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start cool-down'),
                ),
              ],
            ),
          ),
          const SectionTitle('Gentle routines for symptom days', subtitle: 'Rest is always allowed. Nothing here is required.'),
          Grid(
            minWidth: 260,
            children: [
              for (final r in Routines.recovery)
                Tile(
                  onTap: () => context.push('/routine/${r.kind}'),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: scheme.primaryContainer,
                        child: Icon(r.kind == 'breathing' ? Icons.air : Icons.spa_outlined, color: scheme.primary),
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
          const Gap(12),
          const InfoNote(
            'These routines aim to help you feel more comfortable and keep gently moving if you want to. They do not relieve or treat endometriosis.',
            icon: Icons.favorite_border,
          ),
          const SectionTitle('Breathe with me'),
          Tile(
            child: Row(
              children: [
                const BreathingPacer(size: 140),
                const Gap(16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('In for 4, out for 6', style: t.titleMedium),
                      const Gap(4),
                      const Text(
                        'Follow the circle. Slow breathing can help you settle after training or on an uncomfortable day.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('When to stop'),
          Tile(
            color: Palette.red.withValues(alpha: 0.06),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Bullets(Safety.stopSigns, icon: Icons.warning_amber_rounded),
                TextButton(onPressed: () => showStopSigns(context), child: const Text('What to do')),
              ],
            ),
          ),
          const SectionTitle('Recovery basics'),
          const Tile(
            child: Bullets([
              'Sleep 7–9 hours when you can. Recovery happens while you rest.',
              'Some muscle soreness 1–2 days after a new exercise is normal. Sharp or worsening pain is not.',
              'Rest days and gentle days are part of the plan, never a failure.',
              'Eat enough, including protein and carbohydrates, especially on training days.',
              'Track your symptoms in the daily check-in, so you can spot patterns and share them with your doctor.',
            ]),
          ),
          const Gap(10),
          const InfoNote(Safety.seeDoctor, icon: Icons.medical_services_outlined),
        ],
      ),
    );
  }
}
