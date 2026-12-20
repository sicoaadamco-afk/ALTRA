import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../content/program.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../logic/schedule.dart';
import '../state/app_cubit.dart';
import '../state/app_data.dart';
import 'widgets.dart';

Color statusColor(BuildContext context, DayStatus s) {
  final scheme = Theme.of(context).colorScheme;
  return switch (s) {
    DayStatus.done => Palette.green,
    DayStatus.rested => Palette.sage,
    DayStatus.missed => Palette.yellow,
    DayStatus.letGo => scheme.outline,
    DayStatus.today => scheme.secondary,
    DayStatus.planned => scheme.primary,
    DayStatus.restDay || DayStatus.beforeStart => scheme.outlineVariant,
  };
}

IconData statusIcon(DayStatus s) => switch (s) {
  DayStatus.done => Icons.check,
  DayStatus.rested => Icons.spa_outlined,
  DayStatus.missed => Icons.schedule,
  DayStatus.letGo => Icons.remove,
  DayStatus.today => Icons.today,
  DayStatus.planned => Icons.circle_outlined,
  DayStatus.restDay => Icons.bedtime_outlined,
  DayStatus.beforeStart => Icons.remove,
};

/// Seven circles for the current week: done, rest honoured, planned, missed.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.d, required this.now, this.onTap});
  final AppData d;
  final DateTime now;
  final void Function(DayPlan)? onTap;

  @override
  Widget build(BuildContext context) {
    final plan = weekPlan(d, now, now);
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (final p in plan)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap == null ? null : () => onTap!(p),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Text(
                      weekdayShort(p.date.weekday),
                      style: t.labelSmall?.copyWith(
                        fontWeight: p.status == DayStatus.today ? FontWeight.w900 : null,
                        color: p.status == DayStatus.today ? scheme.secondary : scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Tooltip(
                      message: '${p.type.label} · ${p.status.label}',
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.status == DayStatus.done || p.status == DayStatus.rested
                              ? statusColor(context, p.status)
                              : Colors.transparent,
                          border: Border.all(
                            color: statusColor(context, p.status),
                            width: p.status == DayStatus.today ? 2.6 : 1.6,
                          ),
                        ),
                        child: Icon(
                          p.status == DayStatus.done || p.status == DayStatus.rested
                              ? statusIcon(p.status)
                              : DayTypeIcon.of(p.type),
                          size: 18,
                          color: p.status == DayStatus.done || p.status == DayStatus.rested
                              ? Colors.white
                              : (p.type.isStrength ? scheme.onSurface : scheme.outline),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${p.date.day}', style: t.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Missed sessions this week, with no-guilt options.
class MissedCard extends StatelessWidget {
  const MissedCard({super.key, required this.d, required this.missed, required this.now});
  final AppData d;
  final List<DayPlan> missed;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final targets = rescheduleTargets(d, now);
    return Tile(
      color: Palette.yellow.withValues(alpha: 0.10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_repeat, color: Palette.yellow),
              const SizedBox(width: 8),
              Expanded(child: Text('Life happens', style: t.titleMedium)),
            ],
          ),
          const Gap(4),
          const Text(
            'Move a missed workout to a free day, or simply let it go. We never double up the next session to "catch up".',
          ),
          const Gap(10),
          for (final m in missed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${weekdayName(m.date.weekday)}: ${m.type.label}', style: t.titleSmall),
                  if (targets.isNotEmpty)
                    FilledButton.tonal(
                      onPressed: () async {
                        await context.read<AppCubit>().moveWorkout(m.date, targets.first);
                        if (context.mounted) toast(context, 'Moved to ${weekdayName(targets.first.weekday)}.');
                      },
                      child: Text('Move to ${weekdayShort(targets.first.weekday)}'),
                    ),
                  if (targets.length > 1)
                    PopupMenuButton<DateTime>(
                      tooltip: 'Other days',
                      itemBuilder: (_) => [
                        for (final day in targets.skip(1))
                          PopupMenuItem(value: day, child: Text('Move to ${weekdayName(day.weekday)}')),
                      ],
                      onSelected: (day) => context.read<AppCubit>().moveWorkout(m.date, day),
                      child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.more_horiz)),
                    ),
                  TextButton(onPressed: () => context.read<AppCubit>().letGo(m.date), child: const Text('Let it go')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class PhaseReadyCard extends StatelessWidget {
  const PhaseReadyCard({super.key, required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final next = PhaseInfo.of(d.program.phase + 1);
    final t = Theme.of(context).textTheme;
    return Tile(
      color: Palette.green.withValues(alpha: 0.12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_outlined, color: Palette.green),
              const SizedBox(width: 8),
              Expanded(child: Text('You look ready for Phase ${next.n}: ${next.name}', style: t.titleMedium)),
            ],
          ),
          const Gap(4),
          Text('Your sessions feel manageable and you are recovering well. ${next.objective}'),
          const Gap(10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () => context.read<AppCubit>().changePhase(next.n, 'advanced'),
                child: Text('Move to Phase ${next.n}'),
              ),
              OutlinedButton(
                onPressed: () => context.read<AppCubit>().changePhase(d.program.phase, 'repeat'),
                child: const Text('Repeat this phase'),
              ),
              TextButton(onPressed: () => context.read<AppCubit>().snoozeAdvance(7), child: const Text('Not yet')),
            ],
          ),
        ],
      ),
    );
  }
}

/// Four connected phase markers.
class PhaseTrack extends StatelessWidget {
  const PhaseTrack({super.key, required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        for (final p in PhaseInfo.all) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: p.n < current
                        ? scheme.primary
                        : p.n == current
                        ? scheme.secondary
                        : scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  const ['Foundation', 'Strength', 'Conditioning', 'Muay Thai'][p.n - 1],
                  style: t.labelSmall?.copyWith(fontWeight: p.n == current ? FontWeight.w900 : null),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (p.n < 4) const SizedBox(width: 4),
        ],
      ],
    );
  }
}
