import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/nutrition.dart';
import '../../content/program.dart';
import '../../content/safety.dart';
import '../../core/theme.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../logic/progress.dart';
import '../../logic/schedule.dart';
import '../../logic/today.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../plan_widgets.dart';
import '../widgets.dart';
import 'fuel_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppCubit, AppData>(
      builder: (context, d) {
        final now = DateTime.now();
        final t = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;
        final hour = now.hour;
        final greet = hour < 12 ? 'Good morning' : (hour < 18 ? 'Good afternoon' : 'Good evening');
        final name = d.profile.name.isEmpty ? '' : ', ${d.profile.name}';
        final week = weekStats(d, now, now);
        final total = d.workouts.fold(0, (a, w) => a + w.durationMin);
        final rec = recoveryStatus(d, now);
        final check = phaseCheck(d, now);
        final snoozed = d.program.snoozeAdvanceUntil?.isAfter(now) ?? false;
        final missed = missedThisWeek(d, now);
        final ease = easeReason(d, now);
        final mt = muayThaiFundamentals;
        final mtDone = mt.where((m) => (d.skills[m.id]?.level ?? 0) >= 2).length;
        final ml = d.mlOn(now);
        final ms = milestones(d);
        final achieved = ms.where((m) => m.achieved).toList();
        final filter = MealFilter(d.profile);
        final pre = filter.forTiming(Timing.pre30);
        final post = filter.forTiming(Timing.post);
        final seed = now.day;

        return Scaffold(
          body: SafeArea(
            child: PageBody(
              children: [
                const Gap(8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fmtShort(now).toUpperCase(),
                            style: t.labelMedium?.copyWith(letterSpacing: 1.4, color: scheme.onSurfaceVariant),
                          ),
                          Text('$greet$name', style: t.headlineMedium),
                        ],
                      ),
                    ),
                    Pill('Week ${programWeek(d, now).clamp(1, 99)} · Phase ${d.program.phase}', icon: Icons.flag_outlined),
                  ],
                ),
                const Gap(16),
                _TodayHero(d: d, now: now),
                if (ease != null) ...[const Gap(12), InfoNote(ease, icon: Icons.tune, color: Palette.yellow)],
                if (missed.isNotEmpty) ...[const Gap(12), MissedCard(d: d, missed: missed, now: now)],
                if (check.ready && !snoozed && d.program.phase < 4) ...[const Gap(12), PhaseReadyCard(d: d)],
                const SectionTitle('This week'),
                WeekStrip(d: d, now: now),
                const Gap(12),
                Grid(
                  minWidth: 150,
                  children: [
                    StatTile(
                      label: 'Workouts this week',
                      value: '${week.workouts}',
                      hint: 'of ${week.planned} planned · ${week.recoveryDays} recovery',
                      icon: Icons.fitness_center,
                    ),
                    StatTile(
                      label: 'Minutes this week',
                      value: '${week.minutes}',
                      hint: 'All time: ${fmtMinutes(total)}',
                      icon: Icons.timer_outlined,
                    ),
                    StatTile(
                      label: 'Recovery status',
                      value: rec.label,
                      hint: rec.detail,
                      icon: Icons.spa_outlined,
                      color: switch (rec) {
                        RecoveryStatus.fresh => Palette.green,
                        RecoveryStatus.settling => Palette.yellow,
                        RecoveryStatus.rest => Palette.red,
                        RecoveryStatus.unknown => null,
                      },
                    ),
                    StatTile(
                      label: 'Muay Thai basics',
                      value: '$mtDone / ${mt.length}',
                      hint: 'fundamentals feel comfortable',
                      icon: Icons.sports_mma_outlined,
                    ),
                    StatTile(
                      label: 'Warm-ups / cool-downs',
                      value: '${week.warmups} / ${week.cooldowns}',
                      hint: 'completed this week',
                      icon: Icons.air,
                    ),
                    Tile(
                      onTap: () => context.go('/fuel'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.water_drop_outlined, size: 18, color: scheme.primary),
                              const SizedBox(width: 6),
                              Text('Hydration today', style: t.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                            ],
                          ),
                          const Gap(8),
                          Text(
                            fmtMl(ml),
                            style: t.headlineSmall?.copyWith(fontFamily: AppTheme.body, fontWeight: FontWeight.w800),
                          ),
                          if (d.settings.waterGoalMl != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: LinearProgressIndicator(
                                value: (ml / d.settings.waterGoalMl!).clamp(0, 1),
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          const Gap(6),
                          QuickDrinkButtons(compact: true),
                        ],
                      ),
                    ),
                  ],
                ),
                const SectionTitle('Fuel for today', subtitle: 'Ideas that match your food preferences'),
                Grid(
                  minWidth: 260,
                  children: [
                    if (pre.isNotEmpty) MealMiniCard(meal: pre[seed % pre.length], label: 'Before training', filter: filter),
                    if (post.isNotEmpty) MealMiniCard(meal: post[seed % post.length], label: 'After training', filter: filter),
                  ],
                ),
                SectionTitle(
                  'Milestones',
                  subtitle: '${achieved.length} of ${ms.length} reached. Rest days count too.',
                  trailing: TextButton(onPressed: () => context.go('/progress'), child: const Text('Progress')),
                ),
                MilestoneRow(milestones: ms),
                const Gap(18),
                _PhaseSummary(d: d),
                const Gap(18),
                Text(
                  Safety.short,
                  style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TodayHero extends StatelessWidget {
  const _TodayHero({required this.d, required this.now});
  final AppData d;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final type = typeOn(d, now);
    final readiness = d.readinessOn(now);
    final logs = d.logsOn(now);
    final done = logs.any((l) => l.isTraining);
    final rested = logs.isNotEmpty && !done;
    final session = sessionFor(d, now);
    const fg = Colors.white;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: dark ? [const Color(0xFF8E4F36), const Color(0xFF3B3835)] : [Palette.terracotta, Palette.charcoal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(DayTypeIcon.of(type), size: 22, color: fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'TODAY · ${type.kind.toUpperCase()}',
                  style: t.labelMedium?.copyWith(color: fg.withValues(alpha: 0.85), letterSpacing: 1.3),
                ),
              ),
              if (readiness != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(modeIcon(readiness.effective), size: 14, color: modeColor(readiness.effective)),
                      const SizedBox(width: 4),
                      Text(
                        readiness.effective.label,
                        style: t.labelMedium?.copyWith(color: modeColor(readiness.effective), fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const Gap(10),
          Text(
            done
                ? 'Workout done. Well done!'
                : rested
                ? 'Recovery day logged'
                : session.title,
            style: t.headlineSmall?.copyWith(color: fg),
          ),
          const Gap(4),
          Text(
            done || rested
                ? 'Rest and refuel. Tomorrow\'s plan is ready when you are.'
                : type == DayType.rest
                ? 'A planned rest day. Rest is part of training, or choose gentle movement if you feel like it.'
                : '${session.main.length} exercises · about ${session.estimateMinutes} min incl. warm-up & cool-down · RPE ${session.rpeLow}–${session.rpeHigh}',
            style: t.bodyMedium?.copyWith(color: fg.withValues(alpha: 0.9)),
          ),
          const Gap(18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Palette.charcoal,
                  minimumSize: const Size(220, 56),
                  textStyle: t.titleMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 0.6),
                ),
                onPressed: () => context.push('/workout'),
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: Text(done ? 'START ANOTHER SESSION' : 'START TODAY\'S WORKOUT'),
              ),
              if (readiness == null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: fg,
                    side: BorderSide(color: fg.withValues(alpha: 0.6)),
                  ),
                  onPressed: () => context.push('/workout?checkin=1'),
                  icon: const Icon(Icons.favorite_border),
                  label: const Text('Just check in'),
                ),
              if (!done && !rested)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: fg,
                    side: BorderSide(color: fg.withValues(alpha: 0.6)),
                  ),
                  onPressed: () async {
                    await context.read<AppCubit>().logRest(now, notes: 'Rest day');
                    if (context.mounted) toast(context, 'Rest day logged. Recovery counts as progress.');
                  },
                  icon: const Icon(Icons.bedtime_outlined),
                  label: const Text('Rest today'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhaseSummary extends StatelessWidget {
  const _PhaseSummary({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final info = PhaseInfo.of(d.program.phase);
    final check = phaseCheck(d, DateTime.now());
    final t = Theme.of(context).textTheme;
    return Tile(
      onTap: () => context.go('/plan'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Phase ${info.n} · ${info.name}', style: t.titleMedium)),
              Text(info.weeks, style: t.labelMedium),
            ],
          ),
          const Gap(4),
          Text(info.objective),
          const Gap(12),
          PhaseTrack(current: d.program.phase),
          const Gap(12),
          Text('Readiness for the next phase: ${check.metCount} of ${check.criteria.length} signs', style: t.labelLarge),
          const Gap(6),
          LinearProgressIndicator(
            value: check.metCount / check.criteria.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      ),
    );
  }
}

class MilestoneRow extends StatelessWidget {
  const MilestoneRow({super.key, required this.milestones});
  final List<Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sorted = [...milestones.where((m) => m.achieved), ...milestones.where((m) => !m.achieved)];
    return SizedBox(
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: sorted.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final m = sorted[i];
          return Tooltip(
            message: m.detail,
            child: Container(
              width: 112,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: m.achieved ? scheme.secondaryContainer : scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Icon(m.icon, color: m.achieved ? scheme.secondary : scheme.outline, size: 30),
                  const Gap(6),
                  Text(
                    m.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w700, color: m.achieved ? null : scheme.onSurfaceVariant),
                  ),
                  if (!m.achieved) Text('Not yet', style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
