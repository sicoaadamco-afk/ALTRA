import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/library.dart';
import '../../core/theme.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../logic/progress.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../export.dart';
import '../widgets.dart';
import 'dashboard_screen.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 5,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Progress Tracker'),
        bottom: const TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Overview'),
            Tab(text: 'Fitness tests'),
            Tab(text: 'Weekly'),
            Tab(text: 'History'),
            Tab(text: 'Notes'),
          ],
        ),
      ),
      body: BlocBuilder<AppCubit, AppData>(
        builder: (context, d) => TabBarView(
          children: [
            _Overview(d: d),
            _Tests(d: d),
            _Weekly(d: d),
            _History(d: d),
            _Notes(d: d),
          ],
        ),
      ),
    ),
  );
}

TextStyle? _axis(BuildContext c) => Theme.of(c).textTheme.labelSmall?.copyWith(color: Theme.of(c).colorScheme.onSurfaceVariant);

FlGridData _grid(BuildContext c, double interval) => FlGridData(
  drawVerticalLine: false,
  horizontalInterval: interval,
  getDrawingHorizontalLine: (_) => FlLine(color: Theme.of(c).colorScheme.outlineVariant, strokeWidth: 1),
);

class _Legend extends StatelessWidget {
  const _Legend(this.items);
  final List<(Color, String)> items;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 4,
    children: [
      for (final (c, l) in items)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(width: 6),
            Text(l, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
    ],
  );
}

// ---------------------------------------------------------------------------

class _Overview extends StatelessWidget {
  const _Overview({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final training = d.trainingLogs;
    final total = d.workouts.fold(0, (a, w) => a + w.durationMin);
    final rest = d.workouts.where((w) => !w.isTraining).length;
    final weeks = [for (var i = 7; i >= 0; i--) weekStats(d, now.subtract(Duration(days: 7 * i)), now)];
    final mt = muayThaiFundamentals;
    final mtDone = mt.where((m) => (d.skills[m.id]?.level ?? 0) >= 2).length;
    final mtPractising = mt.where((m) => (d.skills[m.id]?.level ?? 0) == 1).length;
    final warm = training.where((w) => w.warmupDone).length;
    final cool = training.where((w) => w.cooldownDone).length;

    if (d.workouts.isEmpty && d.readiness.isEmpty) {
      return const PageBody(
        children: [
          EmptyState(
            icon: Icons.insights,
            title: 'Your progress will appear here',
            text: 'Complete your first workout or check-in. Strength, stamina and consistency charts build up as you go.',
          ),
        ],
      );
    }

    return PageBody(
      children: [
        Grid(
          minWidth: 150,
          children: [
            StatTile(label: 'Workouts', value: '${training.length}', icon: Icons.fitness_center),
            StatTile(label: 'Active minutes', value: fmtMinutes(total), icon: Icons.timer_outlined),
            StatTile(label: 'Recovery days', value: '$rest', hint: 'They count too', icon: Icons.spa_outlined),
            StatTile(label: 'Current phase', value: '${d.program.phase} of 4', icon: Icons.flag_outlined),
          ],
        ),
        const SectionTitle('Consistency', subtitle: 'Minutes per week, last 8 weeks'),
        Tile(
          child: SizedBox(
            height: 200,
            child: Builder(
              builder: (context) {
                final maxY = math.max(60, weeks.map((w) => w.minutes).fold(0, math.max)) * 1.2;
                return BarChart(
                  BarChartData(
                    maxY: maxY.toDouble(),
                    gridData: _grid(context, maxY / 4),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          interval: maxY / 4,
                          getTitlesWidget: (v, _) => Text('${v.round()}', style: _axis(context)),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) => Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              v.toInt() == 7 ? 'Now' : '${weeks[v.toInt()].start.day}/${weeks[v.toInt()].start.month}',
                              style: _axis(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (g, _, r, _) => BarTooltipItem(
                          '${r.toY.round()} min\n${weeks[g.x].workouts} workouts',
                          const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < weeks.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: weeks[i].minutes.toDouble(),
                              width: 18,
                              color: i == 7 ? scheme.secondary : Palette.sage,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SectionTitle('Readiness', subtitle: 'How your check-ins went each week'),
        Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 170,
                child: _ModeChart(d: d, weeks: weeks),
              ),
              const Gap(8),
              const _Legend([(Palette.green, 'Green'), (Palette.yellow, 'Yellow'), (Palette.red, 'Red / recovery')]),
            ],
          ),
        ),
        const SectionTitle('Energy and effort', subtitle: 'Energy before (check-in) and after workouts, and RPE'),
        Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 200, child: _EnergyChart(d: d)),
              const Gap(8),
              _Legend([
                (Palette.sage, 'Energy before (1–5)'),
                (scheme.secondary, 'Energy after (1–5)'),
                (const Color(0xFF8A7C6B), 'RPE ÷ 2'),
              ]),
            ],
          ),
        ),
        const SectionTitle('Muay Thai fundamentals'),
        Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$mtDone comfortable · $mtPractising practising · ${mt.length - mtDone - mtPractising} new',
                style: t.titleSmall,
              ),
              const Gap(8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  children: [
                    if (mtDone > 0)
                      Expanded(
                        flex: mtDone,
                        child: Container(height: 14, color: Palette.green),
                      ),
                    if (mtPractising > 0)
                      Expanded(
                        flex: mtPractising,
                        child: Container(height: 14, color: Palette.yellow),
                      ),
                    if (mt.length - mtDone - mtPractising > 0)
                      Expanded(
                        flex: mt.length - mtDone - mtPractising,
                        child: Container(height: 14, color: scheme.surfaceContainerHigh),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Warm-up and cool-down habit'),
        Grid(
          minWidth: 150,
          children: [
            StatTile(
              label: 'Warm-ups completed',
              value: training.isEmpty ? '–' : '${(warm * 100 / training.length).round()}%',
              hint: '$warm of ${training.length} workouts',
              icon: Icons.directions_run,
            ),
            StatTile(
              label: 'Cool-downs completed',
              value: training.isEmpty ? '–' : '${(cool * 100 / training.length).round()}%',
              hint: '$cool of ${training.length} workouts',
              icon: Icons.air,
            ),
          ],
        ),
        const SectionTitle('This month'),
        Tile(
          child: _MonthGrid(d: d, month: DateTime(now.year, now.month)),
        ),
        SectionTitle('Milestones', subtitle: '${milestones(d).where((m) => m.achieved).length} reached'),
        MilestoneRow(milestones: milestones(d)),
        const Gap(12),
        Text(
          'Progress here is about strength, stamina, movement and consistency. Body weight is never a measure of success in STRONGER.',
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ModeChart extends StatelessWidget {
  const _ModeChart({required this.d, required this.weeks});
  final AppData d;
  final List<WeekStats> weeks;

  @override
  Widget build(BuildContext context) {
    final counts = [
      for (final w in weeks)
        [
          for (final m in Mode.values)
            d.readiness
                .where((r) => !r.at.isBefore(w.start) && r.at.isBefore(w.start.add(const Duration(days: 7))) && r.effective == m)
                .length,
        ],
    ];
    final maxY = math.max(3, counts.map((c) => c.fold(0, (a, b) => a + b)).fold(0, math.max)).toDouble() + 1;
    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: _grid(context, 1),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (v, _) => Text('${v.toInt()}', style: _axis(context)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) => Text(
                v.toInt() == 7 ? 'Now' : '${weeks[v.toInt()].start.day}/${weeks[v.toInt()].start.month}',
                style: _axis(context),
              ),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < counts.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: counts[i].fold(0, (a, b) => a + b).toDouble(),
                  width: 18,
                  borderRadius: BorderRadius.circular(4),
                  color: Colors.transparent,
                  rodStackItems: [
                    BarChartRodStackItem(0, counts[i][0].toDouble(), Palette.green),
                    BarChartRodStackItem(counts[i][0].toDouble(), (counts[i][0] + counts[i][1]).toDouble(), Palette.yellow),
                    BarChartRodStackItem(
                      (counts[i][0] + counts[i][1]).toDouble(),
                      counts[i].fold(0, (a, b) => a + b).toDouble(),
                      Palette.red,
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _EnergyChart extends StatelessWidget {
  const _EnergyChart({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final now = dateOnly(DateTime.now());
    final start = now.subtract(const Duration(days: 29));
    double x(DateTime t) => daysBetween(start, t).toDouble();
    final before = [
      for (final r in d.readiness.reversed)
        if (!r.at.isBefore(start)) FlSpot(x(r.at), r.energy.toDouble()),
    ];
    final after = [
      for (final w in d.workouts.reversed)
        if (!w.day.isBefore(start) && w.energyAfter != null) FlSpot(x(w.day), w.energyAfter!.toDouble()),
    ];
    final rpe = [
      for (final w in d.workouts.reversed)
        if (!w.day.isBefore(start) && w.rpe != null) FlSpot(x(w.day), w.rpe! / 2),
    ];
    if (before.isEmpty && after.isEmpty) {
      return const Center(child: Text('Check in and log workouts to see your energy trend.'));
    }
    LineChartBarData line(List<FlSpot> s, Color c, {bool dashed = false}) => LineChartBarData(
      spots: s,
      color: c,
      barWidth: 2.5,
      isCurved: true,
      curveSmoothness: 0.2,
      preventCurveOverShooting: true,
      dashArray: dashed ? [5, 4] : null,
      dotData: FlDotData(getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: 3, color: c, strokeWidth: 0)),
    );
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: 29,
        minY: 0,
        maxY: 5.5,
        gridData: _grid(context, 1),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (v, _) => Text('${v.toInt()}', style: _axis(context)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 7,
              getTitlesWidget: (v, _) {
                final day = start.add(Duration(days: v.toInt()));
                return Text('${day.day}/${day.month}', style: _axis(context));
              },
            ),
          ),
        ),
        lineBarsData: [
          if (before.isNotEmpty) line(before, Palette.sage),
          if (after.isNotEmpty) line(after, Theme.of(context).colorScheme.secondary),
          if (rpe.isNotEmpty) line(rpe, const Color(0xFF8A7C6B), dashed: true),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.d, required this.month});
  final AppData d;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final cells = <Widget>[
      for (final w in const ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Center(child: Text(w, style: t.labelSmall)),
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var day = 1; day <= days; day++)
        Builder(
          builder: (context) {
            final date = DateTime(month.year, month.month, day);
            final logs = d.logsOn(date);
            final trained = logs.any((l) => l.isTraining);
            final rested = logs.isNotEmpty && !trained;
            final r = d.readinessOn(date);
            return Tooltip(
              message: [
                fmtShort(date),
                if (trained) '${logs.fold(0, (a, l) => a + l.durationMin)} min',
                if (rested) 'Recovery',
                if (r != null) '${r.effective.label} check-in',
              ].join(' · '),
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: trained ? Palette.sage : (rested ? Palette.sage.withValues(alpha: 0.3) : scheme.surfaceContainerLow),
                  borderRadius: BorderRadius.circular(8),
                  border: r == null ? null : Border(bottom: BorderSide(color: modeColor(r.effective), width: 3)),
                ),
                alignment: Alignment.center,
                child: Text('$day', style: t.labelMedium?.copyWith(color: trained ? Colors.white : null)),
              ),
            );
          },
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.25,
          children: cells,
        ),
        const Gap(8),
        _Legend([(Palette.sage, 'Workout'), (Palette.sage.withValues(alpha: 0.3), 'Recovery day')]),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Fitness tests (functional improvements)
// ---------------------------------------------------------------------------

class _Tests extends StatelessWidget {
  const _Tests({required this.d});
  final AppData d;

  static const _icons = {
    Metric.pushups: Icons.trending_up,
    Metric.resistance: Icons.fitness_center,
    Metric.guardHold: Icons.shield_outlined,
    Metric.shadowbox: Icons.sports_mma_outlined,
    Metric.walking: Icons.hiking,
    Metric.balance: Icons.accessibility_new,
    Metric.mobility: Icons.self_improvement,
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PageBody(
      children: [
        const InfoNote(
          'Every 2–3 weeks, test what your body can do. These show real strength and stamina gains, no scale needed.',
          icon: Icons.insights,
        ),
        const Gap(12),
        Grid(
          minWidth: 300,
          children: [
            for (final m in Metric.values)
              Builder(
                builder: (context) {
                  final entries = d.benchmarks.where((b) => b.metric == m).toList();
                  final first = entries.isEmpty ? null : entries.first;
                  final last = entries.isEmpty ? null : entries.last;
                  final change = first == null || last == null || entries.length < 2 ? null : last.value - first.value;
                  return Tile(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(_icons[m], color: Theme.of(context).colorScheme.primary),
                            const Gap(8),
                            Expanded(child: Text(m.label, style: t.titleSmall)),
                            IconButton.filledTonal(
                              tooltip: 'Add result',
                              onPressed: () => _add(context, m),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        Text(m.hint, style: t.bodySmall),
                        const Gap(8),
                        if (last == null)
                          Text('No results yet', style: t.bodyMedium)
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _fmt(last.value),
                                style: t.headlineSmall?.copyWith(fontFamily: AppTheme.body, fontWeight: FontWeight.w800),
                              ),
                              const Gap(4),
                              Text(m.unit, style: t.labelLarge),
                              const Spacer(),
                              if (change != null)
                                Pill(
                                  '${change >= 0 ? '+' : ''}${_fmt(change)} ${m.unit} since start',
                                  color: (change >= 0 ? Palette.green : Palette.yellow).withValues(alpha: 0.2),
                                ),
                            ],
                          ),
                        if (entries.length >= 2) ...[const Gap(8), SizedBox(height: 90, child: _Spark(entries: entries))],
                        if (entries.isNotEmpty)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text('${entries.length} result${entries.length == 1 ? '' : 's'}', style: t.labelLarge),
                            children: [
                              for (final b in entries.reversed)
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${_fmt(b.value)} ${m.unit}'),
                                  subtitle: Text([fmtDate(parseDay(b.date)), if (b.note.isNotEmpty) b.note].join(' · ')),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    onPressed: () => context.read<AppCubit>().deleteBenchmark(b.id),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ],
    );
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  Future<void> _add(BuildContext context, Metric m) async {
    final value = TextEditingController();
    final note = TextEditingController();
    final cubit = context.read<AppCubit>();
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(m.label),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(m.hint),
            const Gap(10),
            TextField(
              controller: value,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Result', suffixText: m.unit),
            ),
            const Gap(8),
            TextField(
              controller: note,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                hintText: m == Metric.pushups
                    ? 'e.g. incline on kitchen counter'
                    : (m == Metric.resistance ? 'e.g. green band' : null),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final v = double.tryParse(value.text.trim().replaceAll(',', '.'));
              if (v == null || v < 0) return;
              await cubit.saveBenchmark(
                Benchmark(id: newId(), date: dayKey(DateTime.now()), metric: m, value: v, note: note.text.trim()),
              );
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _Spark extends StatelessWidget {
  const _Spark({required this.entries});
  final List<Benchmark> entries;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final values = entries.map((e) => e.value).toList();
    final minY = values.reduce(math.min);
    final maxY = values.reduce(math.max);
    final pad = math.max(1.0, (maxY - minY) * 0.2);
    return LineChart(
      LineChartData(
        minY: math.max(0, minY - pad),
        maxY: maxY + pad,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${_Tests._fmt(s.y)} · ${fmtDate(parseDay(entries[s.x.toInt()].date))}',
                  const TextStyle(fontWeight: FontWeight.w700),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < entries.length; i++) FlSpot(i.toDouble(), entries[i].value)],
            color: scheme.secondary,
            barWidth: 3,
            isCurved: true,
            preventCurveOverShooting: true,
            belowBarData: BarAreaData(show: true, color: scheme.secondary.withValues(alpha: 0.12)),
            dotData: FlDotData(
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: 3.5, color: scheme.secondary, strokeWidth: 0),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Weekly summaries
// ---------------------------------------------------------------------------

class _Weekly extends StatelessWidget {
  const _Weekly({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t = Theme.of(context).textTheme;
    final discreet = d.settings.discreet;
    final weeks = [for (var i = 0; i < 8; i++) weekStats(d, now.subtract(Duration(days: 7 * i)), now)];
    return PageBody(
      children: [
        for (final w in weeks)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Tile(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(w.start == weekStart(now) ? 'This week' : 'Week of ${fmtDate(w.start)}', style: t.titleMedium),
                  const Gap(8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill('${w.workouts} workouts', icon: Icons.fitness_center),
                      Pill('${w.minutes} min', icon: Icons.timer_outlined),
                      Pill('${w.recoveryDays} recovery days', icon: Icons.spa_outlined),
                      Pill('${w.warmups} warm-ups · ${w.cooldowns} cool-downs', icon: Icons.air),
                      if (w.ml > 0) Pill('${fmtMl(w.ml)} fluids on ${w.hydrationDays} days', icon: Icons.water_drop_outlined),
                      if (w.avgEnergy > 0) Pill('Avg energy ${w.avgEnergy.toStringAsFixed(1)}/5', icon: Icons.bolt_outlined),
                    ],
                  ),
                  Builder(
                    builder: (context) {
                      final checks = [
                        for (final r in d.readiness)
                          if (!r.at.isBefore(w.start) && r.at.isBefore(w.start.add(const Duration(days: 7)))) r,
                      ];
                      if (checks.isEmpty) return const SizedBox.shrink();
                      final pain = avg(checks.map((r) => r.pain));
                      final flares = checks.where((r) => r.flare).length;
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          [
                            '${checks.length} check-ins',
                            '${checks.where((r) => r.effective == Mode.green).length} green',
                            '${checks.where((r) => r.effective == Mode.yellow).length} yellow',
                            '${checks.where((r) => r.effective == Mode.red).length} recovery',
                            if (!discreet) 'avg discomfort ${pain.toStringAsFixed(1)}/10',
                            if (!discreet && flares > 0) '$flares flare-up day${flares == 1 ? '' : 's'}',
                          ].join(' · '),
                          style: t.bodySmall,
                        ),
                      );
                    },
                  ),
                  if (w.workouts == 0 && w.recoveryDays == 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('A quiet week. That\'s okay: you can pick up gently anytime.', style: t.bodySmall),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// History
// ---------------------------------------------------------------------------

class _History extends StatelessWidget {
  const _History({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final discreet = d.settings.discreet;
    return PageBody(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => exportCsv(context, d),
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Export CSV'),
            ),
            OutlinedButton.icon(
              onPressed: () => exportJson(context),
              icon: const Icon(Icons.download_outlined),
              label: const Text('Full backup'),
            ),
          ],
        ),
        const Gap(12),
        if (d.workouts.isEmpty)
          const EmptyState(
            icon: Icons.history,
            title: 'No history yet',
            text: 'Your workouts and recovery days will appear here.',
          )
        else
          for (final w in d.workouts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tile(
                padding: EdgeInsets.zero,
                child: ExpansionTile(
                  shape: const Border(),
                  leading: Icon(
                    w.isTraining ? Icons.fitness_center : Icons.spa_outlined,
                    color: w.isTraining ? Theme.of(context).colorScheme.secondary : Palette.sage,
                  ),
                  title: Text(w.dayType?.label ?? (w.notes.isNotEmpty ? w.notes : w.kind.label)),
                  subtitle: Text(
                    [
                      fmtShort(w.day),
                      w.kind.label,
                      if (w.durationMin > 0) '${w.durationMin} min',
                      if (w.rpe != null) 'RPE ${w.rpe}',
                      if (w.endedEarly) 'ended early',
                    ].join(' · '),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill('Phase ${w.phase}'),
                        if (w.kind == LogKind.workout) Pill(w.intensity.label),
                        if (!discreet) ModeBadge(w.mode),
                        if (w.warmupDone) const Pill('Warm-up ✓'),
                        if (w.cooldownDone) const Pill('Cool-down ✓'),
                        if (w.energyAfter != null && !discreet) Pill('Energy after ${w.energyAfter}/5'),
                        if (w.soreness != null)
                          Pill('Soreness ${const ['none', 'mild', 'moderate', 'high'][w.soreness!.clamp(0, 3)]}'),
                        if (w.waterMl > 0) Pill('${fmtMl(w.waterMl)} water'),
                      ],
                    ),
                    if (w.main.isNotEmpty) ...[
                      const Gap(8),
                      for (final i in w.main)
                        Text(
                          '• ${i.replacedWith != null ? Library.byId(i.replacedWith!)?.name ?? i.name : i.name}: '
                          '${switch (i.status) {
                            ItemStatus.done => '${i.setsDone}/${i.setsPlanned} sets ${i.reps}',
                            ItemStatus.replaced => 'replaced · ${i.setsDone} sets',
                            ItemStatus.uncomfortable => 'uncomfortable, skipped',
                            ItemStatus.skipped => 'skipped',
                          }}${i.load.isNotEmpty ? ' · ${i.load}' : ''}',
                          style: t.bodySmall,
                        ),
                    ],
                    if (!discreet && (w.discomfort ?? 0) > 0)
                      Text('Discomfort ${w.discomfort}/10 ${w.symptoms}', style: t.bodySmall),
                    if (w.food.isNotEmpty) Text('Food: ${w.food}', style: t.bodySmall),
                    if (w.notes.isNotEmpty && w.dayType != null) Text('Notes: ${w.notes}', style: t.bodySmall),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () async {
                          if (await confirm(
                            context,
                            'Delete this entry?',
                            'This cannot be undone.',
                            yes: 'Delete',
                            danger: true,
                          )) {
                            if (context.mounted) await context.read<AppCubit>().deleteWorkout(w.id);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Notes
// ---------------------------------------------------------------------------

class _Notes extends StatelessWidget {
  const _Notes({required this.d});
  final AppData d;

  static const tags = ['General', 'Body', 'Energy', 'Muay Thai', 'Food', 'Wins'];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PageBody(
      children: [
        FilledButton.icon(
          onPressed: () => _edit(context, null),
          icon: const Icon(Icons.edit_note),
          label: const Text('New note'),
        ),
        const Gap(12),
        if (d.notes.isEmpty)
          const EmptyState(
            icon: Icons.sticky_note_2_outlined,
            title: 'Your training journal',
            text: 'Write down wins, how your body felt, questions for your doctor or coach.',
          )
        else
          for (final n in d.notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tile(
                onTap: () => _edit(context, n),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Pill(n.tag),
                        const Gap(8),
                        Text(fmtShort(n.at), style: t.labelMedium),
                      ],
                    ),
                    const Gap(6),
                    Text(n.text),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, Note? note) async {
    final text = TextEditingController(text: note?.text ?? '');
    var tag = note?.tag ?? 'General';
    final cubit = context.read<AppCubit>();
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(note == null ? 'New note' : 'Edit note'),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final x in tags) ChoiceChip(label: Text(x), selected: tag == x, onSelected: (_) => setD(() => tag = x)),
                  ],
                ),
                const Gap(10),
                TextField(
                  controller: text,
                  autofocus: true,
                  maxLines: 6,
                  decoration: const InputDecoration(hintText: 'Write anything…'),
                ),
              ],
            ),
          ),
          actions: [
            if (note != null)
              TextButton(
                onPressed: () async {
                  await cubit.deleteNote(note.id);
                  if (c.mounted) Navigator.pop(c);
                },
                child: const Text('Delete'),
              ),
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (text.text.trim().isEmpty) return;
                await cubit.saveNote(
                  Note(id: note?.id ?? newId(), at: note?.at ?? DateTime.now(), text: text.text.trim(), tag: tag),
                );
                if (c.mounted) Navigator.pop(c);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
