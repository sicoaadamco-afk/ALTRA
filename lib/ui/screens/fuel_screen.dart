import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/nutrition.dart';
import '../../core/theme.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../widgets.dart';

class FuelScreen extends StatelessWidget {
  const FuelScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Fuel & Hydrate'),
        bottom: const TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Today'),
            Tab(text: 'Before & after'),
            Tab(text: 'Meal planner'),
            Tab(text: 'Learn'),
          ],
        ),
      ),
      body: BlocBuilder<AppCubit, AppData>(
        builder: (context, d) => TabBarView(
          children: [
            _TodayTab(d: d),
            _TimingTab(d: d),
            _PlannerTab(d: d),
            _LearnTab(d: d),
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Shared pieces
// ---------------------------------------------------------------------------

class QuickDrinkButtons extends StatelessWidget {
  const QuickDrinkButtons({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AppCubit>();
    final cup = cubit.state.settings.cupMl;
    Future<void> add(int ml) async {
      await cubit.addDrink(DrinkLog(id: newId(), at: DateTime.now(), ml: ml));
      if (context.mounted) toast(context, '+${fmtMl(ml)} water');
    }

    if (compact) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(40, 36), padding: const EdgeInsets.symmetric(horizontal: 10)),
          onPressed: () => add(cup),
          icon: const Icon(Icons.add, size: 18),
          label: Text('${fmtMl(cup)} water'),
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final ml in {cup, 250, 500}.toList()..sort())
          OutlinedButton.icon(onPressed: () => add(ml), icon: const Icon(Icons.add), label: Text(fmtMl(ml))),
      ],
    );
  }
}

class MealMiniCard extends StatelessWidget {
  const MealMiniCard({super.key, required this.meal, required this.filter, this.label, this.onLog});
  final Meal meal;
  final MealFilter filter;
  final String? label;
  final VoidCallback? onLog;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final note = filter.noteFor(meal);
    return Tile(
      padding: const EdgeInsets.all(14),
      onTap: () => showMeal(context, meal, filter: filter, onLog: onLog),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (label != null) Pill(label!, color: scheme.secondaryContainer),
              const Spacer(),
              Text(meal.priceLabel, style: t.labelLarge?.copyWith(color: scheme.primary)),
            ],
          ),
          const Gap(8),
          Text(meal.name, style: t.titleSmall),
          const Gap(4),
          Text(
            '~${meal.proteinG} g protein · ~${meal.carbsG} g carbs · ${meal.prepMin == 0 ? 'no prep' : '${meal.prepMin} min'}',
            style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (note != null) ...[const Gap(4), Text(note, style: t.bodySmall?.copyWith(color: scheme.secondary))],
          if (onLog != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(onPressed: onLog, icon: const Icon(Icons.add, size: 18), label: const Text('I had this')),
            ),
        ],
      ),
    );
  }
}

Future<void> showMeal(BuildContext context, Meal m, {required MealFilter filter, VoidCallback? onLog}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) {
        final t = Theme.of(c).textTheme;
        final note = filter.noteFor(m);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          builder: (c, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text(m.name, style: t.headlineSmall),
              const Gap(6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tm in m.timings) Pill(tm.label),
                  for (final tag in m.tags) Pill(tag.label, color: Theme.of(c).colorScheme.primaryContainer),
                  Pill('Cost ${m.priceLabel}'),
                ],
              ),
              const Gap(14),
              Grid(
                minWidth: 120,
                spacing: 8,
                children: [
                  StatTile(label: 'Protein', value: '~${m.proteinG} g', hint: m.protein),
                  StatTile(label: 'Carbs', value: '~${m.carbsG} g', hint: m.carbs),
                  StatTile(label: 'Energy', value: '~${m.kcal}', hint: 'kcal (estimate)'),
                  StatTile(label: 'Prep time', value: m.prepMin == 0 ? 'None' : '${m.prepMin} min', hint: m.serving),
                ],
              ),
              if (note != null) ...[const Gap(10), InfoNote(note, icon: Icons.swap_horiz)],
              const SectionTitle('Ingredients'),
              Bullets(m.ingredients),
              const SectionTitle('How to make it'),
              Bullets(m.steps, numbered: true),
              const Gap(12),
              Text('Serving: ${m.serving}. Nutrition values are rough estimates.', style: t.bodySmall),
              if (onLog != null) ...[
                const Gap(16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(c);
                    onLog();
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Log this meal'),
                ),
              ],
            ],
          ),
        );
      },
    );

// ---------------------------------------------------------------------------
// Today: hydration + food log
// ---------------------------------------------------------------------------

class _TodayTab extends StatefulWidget {
  const _TodayTab({required this.d});
  final AppData d;

  @override
  State<_TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<_TodayTab> {
  Drink _drink = Drink.water;
  DrinkContext _ctx = DrinkContext.general;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final t = Theme.of(context).textTheme;
    final now = DateTime.now();
    final today = d.drinksOn(now);
    final ml = d.mlOn(now);
    final goal = d.settings.waterGoalMl;
    final cubit = context.read<AppCubit>();
    final foods = d.foodOn(now);
    return PageBody(
      children: [
        Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.water_drop, color: Palette.sage, size: 36),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Today', style: t.labelLarge),
                        Text(
                          fmtMl(ml),
                          style: t.displaySmall?.copyWith(fontFamily: AppTheme.body, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          goal == null
                              ? 'No fixed target: drink regularly and by thirst.'
                              : 'Your personal target: ${fmtMl(goal)}',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (goal != null) ...[
                const Gap(10),
                LinearProgressIndicator(value: (ml / goal).clamp(0, 1), minHeight: 10, borderRadius: BorderRadius.circular(6)),
              ],
              const Gap(14),
              ChoiceChips<Drink>(
                values: Drink.values,
                selected: _drink,
                label: (x) => x.label,
                onChanged: (v) => setState(() => _drink = v),
              ),
              const Gap(8),
              ChoiceChips<DrinkContext>(
                values: DrinkContext.values,
                selected: _ctx,
                label: (x) => x.label,
                onChanged: (v) => setState(() => _ctx = v),
              ),
              const Gap(12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final amount in [150, 250, 350, 500])
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        await cubit.addDrink(DrinkLog(id: newId(), at: DateTime.now(), ml: amount, drink: _drink, context: _ctx));
                        if (context.mounted) toast(context, '+${fmtMl(amount)} ${_drink.label.toLowerCase()}');
                      },
                      icon: const Icon(Icons.add),
                      label: Text(fmtMl(amount)),
                    ),
                ],
              ),
              if (today.isNotEmpty) ...[
                const Divider(height: 28),
                for (final x in today)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(x.drink == Drink.water ? Icons.water_drop_outlined : Icons.local_drink_outlined),
                    title: Text('${fmtMl(x.ml)} ${x.drink.label.toLowerCase()}'),
                    subtitle: Text('${fmtTime(x.at)} · ${x.context.label}'),
                    trailing: IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => cubit.deleteDrink(x.id),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SectionTitle('Last 7 days'),
        Tile(
          child: SizedBox(height: 180, child: _HydrationChart(d: d)),
        ),
        const SectionTitle('Hydration guide'),
        const Tile(child: Bullets(NutritionGuide.hydration, icon: Icons.water_drop_outlined)),
        const Gap(10),
        const InfoNote(NutritionGuide.electrolytes, title: 'What about electrolytes?', icon: Icons.bolt_outlined),
        const Gap(10),
        Text('Set hydration reminders and an optional personal target in Settings.', style: t.bodySmall),
        SectionTitle(
          'Food log',
          subtitle: 'What you ate today',
          trailing: FilledButton.tonalIcon(
            onPressed: () => _addFood(context),
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
        ),
        if (foods.isEmpty)
          const EmptyState(
            icon: Icons.restaurant_outlined,
            title: 'Nothing logged yet',
            text: 'Log meals here or from any meal card.',
          )
        else
          Tile(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final f in foods)
                  ListTile(
                    leading: const Icon(Icons.restaurant_outlined),
                    title: Text(f.name),
                    subtitle: Text('${fmtTime(f.at)} · ${_timingLabel(f.timing)}${f.notes.isEmpty ? '' : ' · ${f.notes}'}'),
                    trailing: IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => cubit.deleteFood(f.id)),
                  ),
              ],
            ),
          ),
        const SectionTitle('Recent days'),
        for (var i = 1; i <= 6; i++)
          Builder(
            builder: (context) {
              final day = now.subtract(Duration(days: i));
              final items = d.foodOn(day);
              final water = d.mlOn(day);
              if (items.isEmpty && water == 0) return const SizedBox.shrink();
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(fmtShort(day)),
                subtitle: Text([if (water > 0) '${fmtMl(water)} fluids', ...items.map((f) => f.name)].join(' · ')),
              );
            },
          ),
      ],
    );
  }

  String _timingLabel(String t) => switch (t) {
    'pre' => 'Before workout',
    'post' => 'After workout',
    'snack' => 'Snack',
    _ => 'Meal',
  };

  Future<void> _addFood(BuildContext context) async {
    final name = TextEditingController();
    final notes = TextEditingController();
    var timing = 'meal';
    final cubit = context.read<AppCubit>();
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: const Text('Log food'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'What did you eat?'),
                ),
                const Gap(10),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final (v, l) in [
                      ('meal', 'Meal'),
                      ('snack', 'Snack'),
                      ('pre', 'Before workout'),
                      ('post', 'After workout'),
                    ])
                      ChoiceChip(label: Text(l), selected: timing == v, onSelected: (_) => setD(() => timing = v)),
                  ],
                ),
                const Gap(10),
                TextField(
                  controller: notes,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty) return;
                await cubit.addFood(
                  FoodLog(id: newId(), at: DateTime.now(), name: name.text.trim(), timing: timing, notes: notes.text.trim()),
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

class _HydrationChart extends StatelessWidget {
  const _HydrationChart({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    final values = [for (final day in days) d.mlOn(day).toDouble()];
    final maxY = [...values, (d.settings.waterGoalMl ?? 0).toDouble(), 1000.0].reduce((a, b) => a > b ? a : b) * 1.15;
    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: d.settings.waterGoalMl == null
            ? null
            : ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: d.settings.waterGoalMl!.toDouble(),
                    color: scheme.secondary,
                    strokeWidth: 1.5,
                    dashArray: [6, 4],
                  ),
                ],
              ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: maxY / 4,
              getTitlesWidget: (v, m) => Text(fmtMl(v.round() ~/ 50 * 50), style: Theme.of(context).textTheme.labelSmall),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, m) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(weekdayShort(days[v.toInt()].weekday), style: Theme.of(context).textTheme.labelSmall),
              ),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (g, _, r, _) => BarTooltipItem(fmtMl(r.toY), const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
        barGroups: [
          for (var i = 0; i < 7; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  width: 18,
                  color: i == 6 ? scheme.secondary : Palette.sage,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Before & after
// ---------------------------------------------------------------------------

class _TimingTab extends StatelessWidget {
  const _TimingTab({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final filter = MealFilter(d.profile);
    final cubit = context.read<AppCubit>();
    VoidCallback log(Meal m, String timing) => () async {
      await cubit.addFood(FoodLog(id: newId(), at: DateTime.now(), name: m.name, mealId: m.id, timing: timing));
      if (context.mounted) toast(context, '${m.name} logged');
    };

    Widget section(Timing tm, String title, String text) {
      final meals = filter.forTiming(tm);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title, subtitle: text),
          if (meals.isEmpty)
            const Text('No meals match your preferences for this window. Try adjusting your food settings.')
          else
            Grid(
              minWidth: 260,
              children: [
                for (final m in meals) MealMiniCard(meal: m, filter: filter, onLog: log(m, tm == Timing.post ? 'post' : 'pre')),
              ],
            ),
        ],
      );
    }

    return PageBody(
      children: [
        InfoNote(
          'Showing ${d.profile.diet.label.toLowerCase()} options${d.profile.allergies.isEmpty ? '' : ', without ${d.profile.allergies.map((a) => a.label.toLowerCase()).join(', ')}'}${d.profile.lactoseIntolerant ? ', with lactose-free swaps' : ''}. Change this in Settings.',
          icon: Icons.restaurant_menu,
        ),
        section(Timing.pre30, '30–60 minutes before', NutritionGuide.preWorkout[Timing.pre30]!),
        section(Timing.pre1to2, '1–2 hours before', NutritionGuide.preWorkout[Timing.pre1to2]!),
        section(Timing.pre2to3, '2–3 hours before', NutritionGuide.preWorkout[Timing.pre2to3]!),
        const Gap(8),
        const InfoNote(NutritionGuide.avoidBefore, icon: Icons.do_not_disturb_on_outlined),
        section(Timing.post, 'After exercise', NutritionGuide.postWorkout),
        const Gap(8),
        const InfoNote(
          'Protein supplements are not needed. Everyday foods like eggs, fish, tofu and beans are enough.',
          icon: Icons.check,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Meal planner
// ---------------------------------------------------------------------------

class _PlannerTab extends StatefulWidget {
  const _PlannerTab({required this.d});
  final AppData d;

  @override
  State<_PlannerTab> createState() => _PlannerTabState();
}

class _PlannerTabState extends State<_PlannerTab> {
  PlannerGoal _goal = PlannerGoal.fullMeal;
  Timing? _timing;
  int? _maxMin;
  final Set<String> _have = {};

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final filter = MealFilter(widget.d.profile);
    final results = filter.plan(goal: _goal, timing: _timing, maxMinutes: _maxMin, have: _have);
    final cubit = context.read<AppCubit>();
    return PageBody(
      children: [
        Text('What do you need?', style: t.titleMedium),
        const Gap(8),
        ChoiceChips<PlannerGoal>(
          values: PlannerGoal.values,
          selected: _goal,
          label: (g) => g.label,
          onChanged: (v) => setState(() => _goal = v),
        ),
        const Gap(14),
        Text('For which workout moment?', style: t.titleMedium),
        const Gap(8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Any time / rest day'),
              selected: _timing == null,
              onSelected: (_) => setState(() => _timing = null),
            ),
            for (final tm in [Timing.pre30, Timing.pre1to2, Timing.pre2to3, Timing.post])
              ChoiceChip(label: Text(tm.label), selected: _timing == tm, onSelected: (_) => setState(() => _timing = tm)),
          ],
        ),
        const Gap(14),
        Text('Time to prepare', style: t.titleMedium),
        const Gap(8),
        Wrap(
          spacing: 8,
          children: [
            for (final (v, l) in [(null, 'Any'), (5, '5 min'), (15, '15 min'), (30, '30 min')])
              ChoiceChip(label: Text(l), selected: _maxMin == v, onSelected: (_) => setState(() => _maxMin = v)),
          ],
        ),
        const Gap(14),
        Text('What do you have? (optional)', style: t.titleMedium),
        const Gap(8),
        MultiChips<String>(
          values: pantry,
          selected: _have,
          label: (s) => s,
          onChanged: (v) => setState(
            () => _have
              ..clear()
              ..addAll(v),
          ),
        ),
        SectionTitle('${results.length} ideas', subtitle: 'Affordable picks from Philippine markets and groceries'),
        if (results.isEmpty)
          const EmptyState(icon: Icons.search_off, title: 'No matches', text: 'Try a different option or a longer prep time.')
        else
          Grid(
            minWidth: 260,
            children: [
              for (final m in results)
                MealMiniCard(
                  meal: m,
                  filter: filter,
                  label: _goal == PlannerGoal.mealPrep
                      ? 'Make 3–4 servings'
                      : m.kind == MealKind.snack
                      ? 'Snack'
                      : 'Meal',
                  onLog: () async {
                    await cubit.addFood(FoodLog(id: newId(), at: DateTime.now(), name: m.name, mealId: m.id));
                    if (context.mounted) toast(context, '${m.name} logged');
                  },
                ),
            ],
          ),
        const Gap(12),
        Text(NutritionGuide.disclaimer, style: t.bodySmall),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Learn
// ---------------------------------------------------------------------------

class _LearnTab extends StatelessWidget {
  const _LearnTab({required this.d});
  final AppData d;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final range = NutritionGuide.proteinRange(d.profile.weightKg);
    final pesc = d.profile.diet == Diet.pescatarian;
    return PageBody(
      children: [
        Tile(
          color: scheme.primaryContainer.withValues(alpha: 0.5),
          border: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Eat to train, not to restrict', style: t.titleLarge),
              const Gap(6),
              const Text(
                'STRONGER is about energy, muscle and recovery, not weight loss. There is no calorie deficit here. Regular meals with protein, carbs, colourful vegetables and water support your training.',
              ),
            ],
          ),
        ),
        const SectionTitle('Your plate, simply'),
        Tile(
          child: Row(
            children: [
              SizedBox(
                width: 130,
                height: 130,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 22,
                    sections: [
                      PieChartSectionData(
                        value: 40,
                        color: Palette.sage,
                        radius: 40,
                        title: 'Veg',
                        titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                      ),
                      PieChartSectionData(
                        value: 30,
                        color: Palette.terracotta,
                        radius: 40,
                        title: 'Protein',
                        titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10),
                      ),
                      PieChartSectionData(
                        value: 30,
                        color: const Color(0xFF8A7C6B),
                        radius: 40,
                        title: 'Carbs',
                        titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              const Gap(16),
              const Expanded(
                child: Bullets([
                  'Half the plate: vegetables and fruit',
                  'A palm of protein: fish, eggs, tofu, beans or meat',
                  'A fist of carbs: rice, kamote, oats, bread',
                  'A thumb of healthy fat, and water',
                ]),
              ),
            ],
          ),
        ),
        const SectionTitle('Protein estimate', subtitle: 'Optional and educational'),
        Tile(
          child: range == null
              ? const Text(
                  'Add your weight in Settings for an educational estimate, or simply aim for a palm-sized portion of protein at each meal (about 20–30 g).',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${range.$1}–${range.$2} g protein a day', style: t.headlineSmall),
                    const Gap(4),
                    Text(
                      'A common range for active adults building strength is about 1.2–1.6 g per kg of body weight. Spread over 3–4 meals, that is roughly ${(range.$1 / 4).round()}–${(range.$2 / 3).round()} g per meal.',
                    ),
                    const Gap(6),
                    Text('This is an estimate, not a prescription. Your needs may differ.', style: t.bodySmall),
                  ],
                ),
        ),
        const SectionTitle('Key nutrients'),
        Grid(
          minWidth: 300,
          children: [
            for (final n in NutritionGuide.nutrients)
              Tile(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.name, style: t.titleMedium),
                    const Gap(4),
                    Text(n.role),
                    const Gap(8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final s in n.sources)
                          if (!(pesc && (s == 'Chicken' || s == 'Lean meat')))
                            Pill(s, color: scheme.secondaryContainer.withValues(alpha: 0.7)),
                      ],
                    ),
                    const Gap(8),
                    Text(n.tip, style: t.bodySmall),
                    if (pesc && n.pescatarianTip != null) ...[
                      const Gap(4),
                      Text(n.pescatarianTip!, style: t.bodySmall?.copyWith(color: scheme.primary)),
                    ],
                  ],
                ),
              ),
          ],
        ),
        const Gap(14),
        const InfoNote(NutritionGuide.disclaimer, icon: Icons.medical_information_outlined),
      ],
    );
  }
}
