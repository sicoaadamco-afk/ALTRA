import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/program.dart';
import '../../core/theme.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../logic/progress.dart';
import '../../logic/schedule.dart';
import '../../logic/today.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../plan_widgets.dart';
import '../session_preview.dart';
import '../widgets.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  int _weekOffset = 0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppCubit, AppData>(
      builder: (context, d) {
        final now = DateTime.now();
        final shown = now.add(Duration(days: 7 * _weekOffset));
        final plan = weekPlan(d, shown, now);
        final t = Theme.of(context).textTheme;
        final missed = missedThisWeek(d, now);
        return Scaffold(
          appBar: AppBar(title: const Text('My Workout Plan')),
          body: PageBody(
            children: [
              _PhaseCard(d: d),
              if (missed.isNotEmpty) ...[const Gap(12), MissedCard(d: d, missed: missed, now: now)],
              SectionTitle(
                'Calendar',
                subtitle: _weekOffset == 0 ? 'This week' : 'Week of ${fmtDate(weekStart(shown))}',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Previous week',
                      onPressed: () => setState(() => _weekOffset--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    if (_weekOffset != 0)
                      TextButton(onPressed: () => setState(() => _weekOffset = 0), child: const Text('Today')),
                    IconButton(
                      tooltip: 'Next week',
                      onPressed: () => setState(() => _weekOffset++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              for (final p in plan)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DayTile(p: p, onTap: () => _openDay(context, d, p)),
                ),
              const Gap(4),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  for (final s in [DayStatus.done, DayStatus.rested, DayStatus.planned, DayStatus.missed, DayStatus.restDay])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon(s), size: 14, color: statusColor(context, s)),
                        const SizedBox(width: 4),
                        Text(s.label, style: t.labelSmall),
                      ],
                    ),
                ],
              ),
              SectionTitle(
                'Your weekly rhythm',
                subtitle: 'Tap a day to change what it usually holds',
                trailing: TextButton.icon(
                  onPressed: () async {
                    final ok = await confirm(
                      context,
                      'Rebuild your week?',
                      'We will spread strength days across your available days (${d.profile.workoutDays.map(weekdayShort).join(', ')}) with rest between them.',
                      yes: 'Rebuild',
                    );
                    if (ok && context.mounted) {
                      await context.read<AppCubit>().setWeek(WeekTemplate.fromAvailability(d.profile.workoutDays));
                    }
                  },
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Rebuild'),
                ),
              ),
              Tile(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (var w = 1; w <= 7; w++)
                      ListTile(
                        leading: SizedBox(width: 40, child: Text(weekdayShort(w), style: t.titleSmall)),
                        title: Text(d.week.on(w).label),
                        subtitle: Text(d.week.on(w).kind),
                        trailing: const Icon(Icons.edit_outlined, size: 18),
                        onTap: () async {
                          final type = await pickDayType(context, d.week.on(w), title: 'Every ${weekdayName(w)}');
                          if (type != null && context.mounted) await context.read<AppCubit>().setWeekday(w, type);
                        },
                      ),
                  ],
                ),
              ),
              const Gap(8),
              Builder(
                builder: (context) {
                  final strength = [
                    for (var w = 1; w <= 7; w++)
                      if (d.week.on(w).isStrength) w,
                  ];
                  final back2back = [
                    for (final w in strength)
                      if (strength.contains(w + 1)) w,
                  ];
                  final phase = PhaseInfo.of(d.program.phase);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (back2back.isNotEmpty)
                        InfoNote(
                          'You have strength days back to back (${back2back.map((w) => '${weekdayShort(w)}–${weekdayShort(w + 1)}').join(', ')}). A rest or gentle day between them helps your muscles recover.',
                          icon: Icons.tips_and_updates_outlined,
                          color: Palette.yellow,
                        ),
                      if (strength.length > 4)
                        const InfoNote(
                          'More than 4 strength days is a lot for a beginner. 2–4 days lets you recover and keep going.',
                        ),
                      const Gap(8),
                      InfoNote('Phase ${phase.n} suggests ${phase.days}. You have ${strength.length} strength days planned.'),
                    ],
                  );
                },
              ),
              const SectionTitle('Rest days'),
              const Tile(
                child: Bullets([
                  'Rest at least one full day a week. Sunday is complete rest by default.',
                  'On rest days, light walking, gentle stretching or simply relaxing are all good choices.',
                  'Muscles get stronger during recovery, not during the workout itself.',
                  'Sleep, food and water are part of your training.',
                  'If you feel sore, tired or are having symptoms, an extra rest day is a smart choice, not a setback.',
                ]),
              ),
              const SectionTitle('Optional extra activities', subtitle: 'Fun, low-impact ways to move on lighter days'),
              Grid(
                minWidth: 220,
                children: [
                  for (final (icon, name, text) in [
                    (Icons.hiking, 'Walking', 'Explore your neighbourhood, a park or the mall.'),
                    (Icons.pool_outlined, 'Swimming', 'Gentle on the joints; great for stamina.'),
                    (Icons.directions_bike_outlined, 'Easy cycling', 'Flat routes at a chatty pace.'),
                    (Icons.music_note_outlined, 'Dancing', 'Put on a playlist and move for 10 minutes.'),
                    (Icons.self_improvement, 'Gentle stretching', 'Use the mobility routine in Prepare & Recover.'),
                    (Icons.stairs_outlined, 'Taking the stairs', 'Small bits of movement add up.'),
                  ])
                    Tile(
                      child: Row(
                        children: [
                          Icon(icon, color: Theme.of(context).colorScheme.primary),
                          const Gap(12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: t.titleSmall),
                                Text(text, style: t.bodySmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openDay(BuildContext context, AppData d, DayPlan p) async {
    final now = DateTime.now();
    final isToday = dateOnly(p.date) == dateOnly(now);
    final past = p.date.isBefore(dateOnly(now));
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        final session = sessionFor(d, p.date, type: p.type);
        final t = Theme.of(c).textTheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          builder: (c, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text(fmtShort(p.date), style: t.labelLarge),
              Text(p.type.label, style: t.headlineSmall),
              const Gap(4),
              Wrap(
                spacing: 8,
                children: [
                  Pill(p.status.label, color: statusColor(c, p.status).withValues(alpha: 0.18)),
                  if (p.isMoved) Pill('Moved from ${weekdayShort(parseDay(p.override!.movedFrom!).weekday)}'),
                  if (p.override != null && !p.isMoved && p.override!.note != letGoNote) const Pill('Changed for this day'),
                ],
              ),
              const Gap(16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (isToday)
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(c);
                        context.push('/workout?type=${p.type.name}');
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start this workout'),
                    ),
                  if (!past)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final type = await pickDayType(c, p.type, title: 'Change ${weekdayName(p.date.weekday)} only');
                        if (type != null && context.mounted) {
                          await context.read<AppCubit>().overrideDay(p.date, type);
                          if (c.mounted) Navigator.pop(c);
                        }
                      },
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Change this day'),
                    ),
                  if (p.override != null)
                    TextButton(
                      onPressed: () async {
                        await context.read<AppCubit>().clearOverride(p.date);
                        if (c.mounted) Navigator.pop(c);
                      },
                      child: const Text('Reset to weekly plan'),
                    ),
                  if (p.status == DayStatus.missed)
                    TextButton(
                      onPressed: () async {
                        await context.read<AppCubit>().letGo(p.date);
                        if (c.mounted) Navigator.pop(c);
                      },
                      child: const Text('Let it go'),
                    ),
                  if (past && p.logs.isEmpty)
                    TextButton(
                      onPressed: () async {
                        await context.read<AppCubit>().logRest(p.date, notes: 'Rest day (logged later)');
                        if (c.mounted) Navigator.pop(c);
                      },
                      child: const Text('Log as rest day'),
                    ),
                ],
              ),
              if (p.logs.isNotEmpty) ...[
                const SectionTitle('Logged'),
                for (final l in p.logs)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(l.isTraining ? Icons.check_circle : Icons.spa_outlined, color: Palette.green),
                    title: Text(l.dayType?.label ?? l.kind.label),
                    subtitle: Text('${l.kind.label} · ${l.durationMin} min${l.rpe != null ? ' · RPE ${l.rpe}' : ''}'),
                  ),
              ],
              if (p.type != DayType.rest) ...[
                const SectionTitle('Planned session', subtitle: 'Adjusts to your check-in on the day'),
                SessionPreview(session: session),
              ],
            ],
          ),
        );
      },
    );
  }
}

Future<DayType?> pickDayType(BuildContext context, DayType current, {required String title}) => showModalBottomSheet<DayType>(
  context: context,
  builder: (c) => SafeArea(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(title, style: Theme.of(c).textTheme.titleMedium),
          ),
          for (final t in DayType.values)
            ListTile(
              leading: DayTypeIcon(t),
              title: Text(t.label),
              subtitle: Text(t.kind),
              selected: t == current,
              trailing: t == current ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, t),
            ),
        ],
      ),
    ),
  ),
);

class _DayTile extends StatelessWidget {
  const _DayTile({required this.p, required this.onTap});
  final DayPlan p;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final c = statusColor(context, p.status);
    return Tile(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: p.status == DayStatus.today ? scheme.secondaryContainer.withValues(alpha: 0.5) : null,
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Text(weekdayShort(p.date.weekday), style: t.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                Text(
                  '${p.date.day}',
                  style: t.titleLarge?.copyWith(fontFamily: AppTheme.body, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const Gap(10),
          DayTypeIcon(p.type),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.type.label, style: t.titleSmall),
                Text(
                  [
                    p.type.kind,
                    if (p.isMoved) 'moved here',
                    if (p.logs.isNotEmpty) '${p.logs.fold(0, (a, l) => a + l.durationMin)} min logged',
                  ].join(' · '),
                  style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon(p.status), size: 16, color: c),
              const SizedBox(width: 4),
              Text(
                p.status.label,
                style: t.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhaseCard extends StatelessWidget {
  const _PhaseCard({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final info = PhaseInfo.of(d.program.phase);
    final check = phaseCheck(d, now);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final cubit = context.read<AppCubit>();
    return Tile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhaseTrack(current: info.n),
          const Gap(14),
          Text(
            'PHASE ${info.n} · ${info.weeks.toUpperCase()}',
            style: t.labelMedium?.copyWith(letterSpacing: 1.2, color: scheme.secondary),
          ),
          Text(info.name, style: t.headlineSmall),
          Text(info.objective, style: t.bodyLarge),
          const Gap(8),
          Wrap(spacing: 8, runSpacing: 8, children: [Pill(info.days), Pill(info.minutes), Pill(info.rpe)]),
          const Gap(10),
          Bullets(info.focus),
          const Gap(6),
          Text('Started ${fmtDate(d.program.phaseStartedAt)} · week ${programWeek(d, now)} of 12', style: t.bodySmall),
          const Divider(height: 28),
          Text('Ready to progress?', style: t.titleMedium),
          Text('Progress depends on how you feel, not just the calendar.', style: t.bodySmall),
          const Gap(8),
          for (final c in check.criteria)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    c.met ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 20,
                    color: c.met ? Palette.green : scheme.outline,
                  ),
                  const Gap(8),
                  Expanded(child: Text(c.label, style: t.titleSmall)),
                  Text(c.detail, style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          const Gap(8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (info.n < 4)
                FilledButton(
                  onPressed: () async {
                    if (!check.ready) {
                      final ok = await confirm(
                        context,
                        'Move on to Phase ${info.n + 1}?',
                        'Not every sign is there yet. Staying a little longer is completely normal, but you know your body best.',
                        yes: 'Move on',
                      );
                      if (!ok) return;
                    }
                    await cubit.changePhase(info.n + 1, 'advanced');
                  },
                  child: Text('Move to Phase ${info.n + 1}'),
                ),
              OutlinedButton(
                onPressed: () async {
                  final ok = await confirm(
                    context,
                    'Repeat Phase ${info.n}?',
                    'Your phase restarts from today. Your history is kept. Repeating a phase builds a stronger base.',
                    yes: 'Repeat phase',
                  );
                  if (ok) await cubit.changePhase(info.n, 'repeat');
                },
                child: const Text('Repeat this phase'),
              ),
              if (info.n > 1)
                TextButton(
                  onPressed: () async {
                    final ok = await confirm(
                      context,
                      'Go back to Phase ${info.n - 1}?',
                      'Lighter sessions for a while. A perfectly good choice after a break or a tough patch.',
                      yes: 'Go back',
                    );
                    if (ok) await cubit.changePhase(info.n - 1, 'stepBack');
                  },
                  child: Text('Back to Phase ${info.n - 1}'),
                ),
            ],
          ),
          if (info.n == 4 && check.ready) ...[
            const Gap(12),
            const InfoNote(
              'You have built a great base. Next step: try a beginner Muay Thai class with a qualified coach, and keep 1–2 STRONGER strength sessions a week.',
              icon: Icons.sports_mma_outlined,
            ),
          ],
        ],
      ),
    );
  }
}
