import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/nutrition.dart';
import '../../content/program.dart';
import '../../content/safety.dart';
import '../../core/theme.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../logic/planner.dart';
import '../../logic/progress.dart';
import '../../logic/readiness.dart';
import '../../logic/schedule.dart';
import '../../logic/today.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../screens/fuel_screen.dart';
import '../session_preview.dart';
import '../widgets.dart';
import 'players.dart';

enum _Step { checkin, result, fuel, hydrate, warmup, main, cooldown, postFuel, complete, summary, recovery }

const _stepNames = {
  _Step.checkin: 'Readiness check',
  _Step.result: 'Today\'s plan',
  _Step.fuel: 'Pre-workout fuel',
  _Step.hydrate: 'Hydrate',
  _Step.warmup: 'Warm-up',
  _Step.main: 'Main workout',
  _Step.cooldown: 'Cool-down',
  _Step.postFuel: 'Refuel',
  _Step.complete: 'How did it go?',
  _Step.summary: 'Saved',
  _Step.recovery: 'Recovery',
};

/// START TODAY'S WORKOUT: readiness → fuel → hydrate → warm-up → train →
/// cool-down → refuel → log → progress.
class WorkoutFlow extends StatefulWidget {
  const WorkoutFlow({super.key, this.type, this.checkInOnly = false});
  final DayType? type;
  final bool checkInOnly;

  @override
  State<WorkoutFlow> createState() => _WorkoutFlowState();
}

class _WorkoutFlowState extends State<WorkoutFlow> {
  late final AppCubit _cubit = context.read<AppCubit>();
  final DateTime _today = DateTime.now();
  _Step _step = _Step.checkin;

  // Check-in.
  int _energy = 3;
  int _pain = 0;
  Fatigue _fatigue = Fatigue.low;
  bool _flare = false;
  bool _ready = true;
  Readiness? _readiness;

  // Choices.
  late DayType _type = widget.type ?? typeOn(_cubit.state, _today);
  Mode _mode = Mode.green;
  late Intensity _intensity = defaultIntensity(_cubit.state.profile);
  WarmupStyle? _warmupStyle;
  bool? _ateBefore;
  Session? _session;

  // Results.
  DateTime? _startedAt;
  List<ItemLog> _warmup = const [];
  List<ItemLog> _main = const [];
  List<ItemLog> _cooldown = const [];
  bool _warmupDone = false;
  bool _cooldownDone = false;
  bool _endedEarly = false;
  int _water = 0;
  final List<String> _foodNames = [];

  // Completion form.
  int? _rpe;
  int? _energyAfter;
  int _soreness = 0;
  int _discomfort = 0;
  final _symptoms = TextEditingController();
  final _notes = TextEditingController();
  final _food = TextEditingController();
  int _minutes = 0;
  WorkoutLog? _saved;
  List<String> _newMilestones = const [];

  @override
  void initState() {
    super.initState();
    final existing = _cubit.state.readinessOn(_today);
    if (existing != null) {
      _energy = existing.energy;
      _pain = existing.pain;
      _fatigue = existing.fatigue;
      _flare = existing.flare;
      _ready = existing.ready;
    }
  }

  @override
  void dispose() {
    _symptoms.dispose();
    _notes.dispose();
    _food.dispose();
    super.dispose();
  }

  AppData get _d => _cubit.state;
  bool get _gentle => _mode == Mode.yellow || _pain >= 3;

  Session _buildSession() => sessionFor(
    _d,
    _today,
    type: _type,
    mode: _mode,
    intensity: _intensity,
    warmupStyle: _warmupStyle,
    pelvicDiscomfort: _pain >= 3,
  );

  Future<void> _submitCheckIn() async {
    final r = evaluateReadiness(energy: _energy, pain: _pain, fatigue: _fatigue, flare: _flare, ready: _ready);
    final existing = _d.readinessOn(_today);
    final readiness = Readiness(
      id: existing?.id ?? newId(),
      at: DateTime.now(),
      energy: _energy,
      pain: _pain,
      fatigue: _fatigue,
      flare: _flare,
      ready: _ready,
      mode: r.mode,
    );
    await _cubit.saveReadiness(readiness);
    setState(() {
      _readiness = readiness;
      _mode = r.mode;
      _intensity = intensitiesFor(_mode).contains(_intensity)
          ? _intensity
          : (intensitiesFor(_mode).isEmpty ? Intensity.low : intensitiesFor(_mode).first);
      _warmupStyle = warmupFor(_mode);
      _step = _Step.result;
    });
  }

  Future<void> _chooseMode(Mode m) async {
    final r = _readiness;
    if (r != null) await _cubit.saveReadiness(r.withChosen(m));
    setState(() {
      _mode = m;
      _warmupStyle = warmupFor(m);
      final allowed = intensitiesFor(m);
      if (allowed.isNotEmpty && !allowed.contains(_intensity)) _intensity = allowed.first;
    });
  }

  void _go(_Step s) => setState(() => _step = s);

  Future<void> _logWater(int ml, DrinkContext ctx) async {
    await _cubit.addDrink(DrinkLog(id: newId(), at: DateTime.now(), ml: ml, context: ctx));
    setState(() => _water += ml);
    if (mounted) toast(context, '+${fmtMl(ml)} logged');
  }

  Future<void> _save({LogKind kind = LogKind.workout}) async {
    final before = milestones(_d).where((m) => m.achieved).map((m) => m.title).toSet();
    final log = WorkoutLog(
      id: newId(),
      date: dayKey(_today),
      kind: kind,
      startedAt: _startedAt ?? DateTime.now(),
      durationMin: _minutes,
      dayType: kind == LogKind.workout ? _type : null,
      phase: _d.program.phase,
      mode: _mode,
      intensity: _intensity,
      warmup: _warmup,
      main: _main,
      cooldown: _cooldown,
      warmupDone: _warmupDone,
      cooldownDone: _cooldownDone,
      rpe: _rpe,
      energyAfter: _energyAfter,
      soreness: _soreness,
      discomfort: _discomfort,
      symptoms: _symptoms.text.trim(),
      food: [..._foodNames, if (_food.text.trim().isNotEmpty) _food.text.trim()].join(', '),
      waterMl: _water,
      ateBefore: _ateBefore,
      notes: _notes.text.trim(),
      endedEarly: _endedEarly,
    );
    await _cubit.saveWorkout(log);
    final mt = [
      for (final i in _main)
        if (i.id.startsWith('mt_') && (i.status == ItemStatus.done || i.status == ItemStatus.replaced)) i.id,
    ];
    if (mt.isNotEmpty) await _cubit.practiced(mt);
    final after = milestones(_cubit.state).where((m) => m.achieved).map((m) => m.title).toSet();
    setState(() {
      _saved = log;
      _newMilestones = after.difference(before).toList();
      _step = _Step.summary;
    });
  }

  int get _elapsedMinutes => _startedAt == null ? 0 : DateTime.now().difference(_startedAt!).inMinutes.clamp(1, 240);

  @override
  Widget build(BuildContext context) {
    final steps = [
      _Step.checkin,
      _Step.result,
      _Step.fuel,
      _Step.hydrate,
      _Step.warmup,
      _Step.main,
      _Step.cooldown,
      _Step.postFuel,
      _Step.complete,
    ];
    final idx = steps.indexOf(_step);
    return PopScope(
      canPop: _step == _Step.checkin || _step == _Step.result || _step == _Step.summary,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await confirm(
          context,
          'Leave this workout?',
          'Your check-in is saved. This session will not be logged.',
          yes: 'Leave',
        );
        if (ok && context.mounted) context.go('/');
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_stepNames[_step]!),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: () async {
              if (_step == _Step.checkin || _step == _Step.result || _step == _Step.summary) {
                context.go('/');
                return;
              }
              final ok = await confirm(
                context,
                'Leave this workout?',
                'Your check-in is saved. This session will not be logged.',
                yes: 'Leave',
              );
              if (ok && context.mounted) context.go('/');
            },
          ),
          actions: [
            IconButton(
              tooltip: 'When to stop',
              onPressed: () => showStopSigns(context),
              icon: const Icon(Icons.pan_tool_outlined),
            ),
          ],
          bottom: idx >= 0 && !widget.checkInOnly
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(22),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        for (var k = 0; k < steps.length; k++)
                          Expanded(
                            child: Container(
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: k <= idx
                                    ? Theme.of(context).colorScheme.secondary
                                    : Theme.of(context).colorScheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                )
              : null,
        ),
        body: SafeArea(child: _body(context)),
      ),
    );
  }

  Widget _body(BuildContext context) => switch (_step) {
    _Step.checkin => _checkIn(context),
    _Step.result => _result(context),
    _Step.fuel => _fuel(context),
    _Step.hydrate => _hydrate(context),
    _Step.warmup => RoutinePlayer(
      key: const ValueKey('warmup'),
      autoStart: true,
      items: _session!.warmup,
      title: 'Warm-up',
      finishLabel: 'Start main workout',
      header: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(child: Text(_session!.warmupStyle.label, style: Theme.of(context).textTheme.titleSmall)),
            TextButton(
              onPressed: () => setState(() {
                _warmupDone = false;
                _step = _Step.main;
              }),
              child: const Text('Skip warm-up'),
            ),
          ],
        ),
      ),
      onFinish: (r) => setState(() {
        _warmup = r;
        _warmupDone = r.where((i) => i.status == ItemStatus.done).length >= (r.length / 2).ceil();
        _step = _Step.main;
      }),
    ),
    _Step.main => MainPlayer(
      items: _session!.main,
      planner: Planner(_d.profile, swaps: _d.swaps),
      gentle: _gentle,
      rpeLow: _session!.rpeLow,
      rpeHigh: _session!.rpeHigh,
      onSwapForever: (from, to) => _cubit.setSwap(from, to),
      onFinish: (r, early) => setState(() {
        _main = r;
        _endedEarly = early;
        _step = _Step.cooldown; // Cool-down stays offered (skippable) even after ending early.
        if (early) _minutes = _elapsedMinutes;
      }),
    ),
    _Step.cooldown => RoutinePlayer(
      key: const ValueKey('cooldown'),
      autoStart: true,
      items: _session!.cooldown,
      title: 'Cool-down',
      finishLabel: 'Continue',
      header: Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: () => setState(() {
            _cooldownDone = false;
            _minutes = _elapsedMinutes;
            _step = _Step.postFuel;
          }),
          child: const Text('Skip cool-down'),
        ),
      ),
      onFinish: (r) => setState(() {
        _cooldown = r;
        _cooldownDone = r.where((i) => i.status == ItemStatus.done).length >= (r.length / 2).ceil();
        _minutes = _elapsedMinutes;
        _step = _Step.postFuel;
      }),
    ),
    _Step.postFuel => _postFuel(context),
    _Step.complete => _complete(context),
    _Step.summary => _summary(context),
    _Step.recovery => RoutinePlayer(
      key: const ValueKey('recovery'),
      items: _session!.main,
      title: 'Recovery',
      finishLabel: 'Save',
      onFinish: (r) async {
        _main = r;
        _minutes = _elapsedMinutes;
        await _save(kind: LogKind.recovery);
      },
    ),
  };

  // --- Step 1: readiness -----------------------------------------------------

  Widget _checkIn(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final discreet = _d.settings.discreet;
    return PageBody(
      maxWidth: 640,
      children: [
        Text('How are you today?', style: t.headlineSmall),
        Text('30 seconds. Your answers shape today\'s session. There are no wrong answers.', style: t.bodyMedium),
        const Gap(20),
        Text('1. Energy level', style: t.titleSmall),
        const Gap(8),
        ScalePicker(
          min: 1,
          max: 5,
          value: _energy,
          onChanged: (v) => setState(() => _energy = v),
          labels: const {1: 'Very low', 5: 'Great'},
          colorFor: (v) => v <= 2 ? Palette.yellow : Palette.green,
        ),
        const Gap(20),
        Text(discreet ? '2. Current pain or discomfort' : '2. Pelvic discomfort or pain right now', style: t.titleSmall),
        const Gap(8),
        ScalePicker(
          min: 0,
          max: 10,
          value: _pain,
          onChanged: (v) => setState(() => _pain = v),
          labels: const {0: 'None', 10: 'Worst'},
          colorFor: (v) => v >= 6 ? Palette.red : (v >= 3 ? Palette.yellow : Palette.green),
        ),
        const Gap(20),
        Text('3. Fatigue', style: t.titleSmall),
        const Gap(8),
        SegmentedButton<Fatigue>(
          segments: [for (final f in Fatigue.values) ButtonSegment(value: f, label: Text(f.label))],
          selected: {_fatigue},
          onSelectionChanged: (s) => setState(() => _fatigue = s.first),
        ),
        const Gap(20),
        Text(
          discreet ? '4. Are you having a symptom flare-up?' : '4. Are you having an endometriosis flare-up?',
          style: t.titleSmall,
        ),
        const Gap(8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('No')),
            ButtonSegment(value: true, label: Text('Yes')),
          ],
          selected: {_flare},
          onSelectionChanged: (s) => setState(() => _flare = s.first),
        ),
        const Gap(20),
        Text('5. Do you feel physically ready to exercise?', style: t.titleSmall),
        const Gap(8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Yes')),
            ButtonSegment(value: false, label: Text('Not really')),
          ],
          selected: {_ready},
          onSelectionChanged: (s) => setState(() => _ready = s.first),
        ),
        const Gap(24),
        FilledButton(onPressed: _submitCheckIn, child: const Text('See my recommendation')),
        const Gap(12),
        Text(Safety.cycleNote, style: t.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }

  // --- Step 1b: result and choices ---------------------------------------

  Widget _result(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = evaluateReadiness(energy: _energy, pain: _pain, fatigue: _fatigue, flare: _flare, ready: _ready);
    final recommended = r.mode;
    final session = _buildSession();
    final options = Mode.values.where((m) => m.index >= recommended.index).toList();
    final intensities = intensitiesFor(_mode);
    return PageBody(
      maxWidth: 720,
      children: [
        Center(child: ModeBadge(recommended, large: true)),
        const Gap(12),
        Text(
          switch (recommended) {
            Mode.green => 'You\'re good to train',
            Mode.yellow => 'A gentle day is best',
            Mode.red => 'Today is a recovery day',
          },
          style: t.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const Gap(6),
        Text(modeAdvice(recommended), textAlign: TextAlign.center, style: t.bodyLarge),
        const Gap(12),
        Tile(child: Bullets(r.reasons)),
        if (recommended == Mode.red || _pain >= 6) ...[
          const Gap(10),
          const InfoNote(
            'Never exercise through significant pelvic pain. If your symptoms are severe, new or changing, please contact your doctor.',
            icon: Icons.medical_services_outlined,
            color: Palette.red,
          ),
        ],
        if (widget.checkInOnly) ...[
          const Gap(20),
          FilledButton(onPressed: () => context.go('/'), child: const Text('Done')),
          if (recommended != Mode.red)
            TextButton(onPressed: () => setState(() => _step = _Step.fuel), child: const Text('Start a workout now')),
        ] else if (_mode == Mode.red) ...[
          const SectionTitle('What would feel best?'),
          _choice(
            icon: Icons.bedtime_outlined,
            title: 'Rest today',
            text: 'Log a rest day. Rest is part of training and still counts as progress.',
            onTap: () async {
              await _cubit.logRest(_today, notes: 'Recovery day (red check-in)');
              if (context.mounted) {
                toast(context, 'Rest day saved. Be kind to yourself today.');
                context.go('/');
              }
            },
          ),
          _choice(
            icon: Icons.air,
            title: 'Gentle recovery routine',
            text: 'Comfortable breathing and very gentle movement. Every part is optional.',
            onTap: () => setState(() {
              _session = _buildSession();
              _startedAt = DateTime.now();
              _step = _Step.recovery;
            }),
          ),
          if (recommended != Mode.red)
            TextButton(
              onPressed: () => _chooseMode(recommended),
              child: Text('Go back to ${recommended.label.toLowerCase()} mode'),
            ),
        ] else ...[
          const SectionTitle('Training mode', subtitle: 'You can always choose a gentler option'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in options)
                ChoiceChip(
                  avatar: Icon(modeIcon(m), size: 18, color: modeColor(m)),
                  label: Text('${m.label}: ${m.title}'),
                  selected: _mode == m,
                  onSelected: (_) => _chooseMode(m),
                ),
            ],
          ),
          const SectionTitle('Session'),
          DropdownButtonFormField<DayType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Workout'),
            items: [
              for (final dt in DayType.values.where((x) => x != DayType.rest)) DropdownMenuItem(value: dt, child: Text(dt.label)),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          if (_type.isStrength || _type == DayType.cardio) ...[
            const Gap(12),
            Text('Intensity', style: t.titleSmall),
            const Gap(6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in Intensity.values)
                  ChoiceChip(
                    label: Text('${i.label} · ${i.range}'),
                    selected: _intensity == i,
                    onSelected: intensities.contains(i) ? (_) => setState(() => _intensity = i) : null,
                  ),
              ],
            ),
          ],
          const Gap(12),
          Text('Warm-up', style: t.titleSmall),
          const Gap(6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in WarmupStyle.values)
                ChoiceChip(
                  label: Text(w.label),
                  selected: (_warmupStyle ?? warmupFor(_mode)) == w,
                  onSelected: _mode == Mode.yellow && w == WarmupStyle.normal ? null : (_) => setState(() => _warmupStyle = w),
                ),
            ],
          ),
          const SectionTitle('Preview'),
          SessionPreview(session: session),
          const Gap(12),
          FilledButton(
            onPressed: () => setState(() {
              _session = _buildSession();
              _step = _Step.fuel;
            }),
            child: const Text('Continue'),
          ),
        ],
      ],
    );
  }

  Widget _choice({required IconData icon, required String title, required String text, required VoidCallback onTap}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Tile(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
          const Gap(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                Text(text),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );

  // --- Step 2: pre-workout nutrition ---------------------------------------

  Timing _window = Timing.pre30;

  Widget _fuel(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final filter = MealFilter(_d.profile);
    final meals = filter.forTiming(_window);
    _session ??= _buildSession();
    return PageBody(
      maxWidth: 760,
      children: [
        Text('Have you eaten in the last 2–3 hours?', style: t.titleLarge),
        const Gap(8),
        SegmentedButton<bool>(
          emptySelectionAllowed: true,
          segments: const [
            ButtonSegment(value: true, label: Text('Yes, I have')),
            ButtonSegment(value: false, label: Text('Not yet')),
          ],
          selected: {?_ateBefore},
          onSelectionChanged: (s) => setState(() => _ateBefore = s.isEmpty ? null : s.first),
        ),
        const Gap(14),
        if (_ateBefore == true)
          const InfoNote(
            'Great, you are fuelled. If you feel hungry, a banana or a few crackers 15–30 minutes before is plenty.',
            icon: Icons.check_circle_outline,
          )
        else ...[
          if (_ateBefore == false)
            const InfoNote(
              'Exercising on an empty stomach can make low energy worse. A small, easy snack now (like a banana) helps, then start in 15–30 minutes.',
              icon: Icons.lightbulb_outline,
            ),
          const Gap(12),
          Text('How long until you exercise?', style: t.titleSmall),
          const Gap(6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in [Timing.pre30, Timing.pre1to2, Timing.pre2to3])
                ChoiceChip(label: Text(w.label), selected: _window == w, onSelected: (_) => setState(() => _window = w)),
            ],
          ),
          const Gap(8),
          Text(NutritionGuide.preWorkout[_window]!, style: t.bodyMedium),
          const Gap(10),
          Grid(
            minWidth: 260,
            children: [
              for (final m in meals.take(4))
                MealMiniCard(
                  meal: m,
                  filter: filter,
                  label: _window.label,
                  onLog: () async {
                    await _cubit.addFood(FoodLog(id: newId(), at: DateTime.now(), name: m.name, mealId: m.id, timing: 'pre'));
                    setState(() {
                      _foodNames.add(m.name);
                      _ateBefore = true;
                    });
                    if (context.mounted) toast(context, '${m.name} logged');
                  },
                ),
            ],
          ),
          const Gap(8),
          Text(NutritionGuide.avoidBefore, style: t.bodySmall),
        ],
        const Gap(20),
        FilledButton(onPressed: () => _go(_Step.hydrate), child: const Text('Continue')),
        if (_window != Timing.pre30 && _ateBefore != true)
          TextButton(onPressed: () => context.go('/'), child: const Text('I\'ll eat first and come back later')),
      ],
    );
  }

  // --- Step 3: hydration ----------------------------------------------------

  Widget _hydrate(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final long = (_session?.estimateMinutes ?? 0) >= 45;
    return PageBody(
      maxWidth: 640,
      children: [
        const Center(child: Icon(Icons.water_drop, size: 56, color: Palette.sage)),
        const Gap(8),
        Text('Have some water before you start', style: t.headlineSmall, textAlign: TextAlign.center),
        const Gap(8),
        const Tile(
          child: Bullets([
            'A few sips to a glass of water now.',
            'Keep your bottle nearby and take small sips between exercises.',
            'Afterwards, drink according to your thirst and how much you sweated.',
          ]),
        ),
        if (long) ...[const Gap(10), const InfoNote(NutritionGuide.electrolytes, icon: Icons.bolt_outlined)],
        const Gap(14),
        Text('Log what you drink', style: t.titleSmall),
        const Gap(6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final ml in [150, 250, 350])
              OutlinedButton.icon(
                onPressed: () => _logWater(ml, DrinkContext.pre),
                icon: const Icon(Icons.add),
                label: Text('${fmtMl(ml)} water'),
              ),
          ],
        ),
        if (_water > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Logged this session: ${fmtMl(_water)}')),
        const Gap(24),
        FilledButton.icon(
          onPressed: () => setState(() {
            _startedAt ??= DateTime.now();
            _session = _buildSession();
            _step = _Step.warmup;
          }),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Start warm-up'),
        ),
      ],
    );
  }

  // --- Step 7: post-workout nutrition ------------------------------------

  Widget _postFuel(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final filter = MealFilter(_d.profile);
    final meals = filter.forTiming(Timing.post);
    final quick = meals.where((m) => m.prepMin <= 15).toList();
    return PageBody(
      maxWidth: 760,
      children: [
        Text('Refuel and rehydrate', style: t.headlineSmall),
        const Gap(6),
        const Text(NutritionGuide.postWorkout),
        const Gap(14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final ml in [250, 350, 500])
              OutlinedButton.icon(
                onPressed: () => _logWater(ml, DrinkContext.post),
                icon: const Icon(Icons.water_drop_outlined),
                label: Text('+${fmtMl(ml)}'),
              ),
          ],
        ),
        const SectionTitle('Recovery meal ideas', subtitle: 'Protein + carbs + fluids'),
        Grid(
          minWidth: 260,
          children: [
            for (final m in [...quick.take(3), ...meals.where((m) => !quick.contains(m)).take(3)])
              MealMiniCard(
                meal: m,
                filter: filter,
                label: '${m.prepMin} min',
                onLog: () async {
                  await _cubit.addFood(FoodLog(id: newId(), at: DateTime.now(), name: m.name, mealId: m.id, timing: 'post'));
                  setState(() => _foodNames.add(m.name));
                  if (context.mounted) toast(context, '${m.name} logged');
                },
              ),
          ],
        ),
        const Gap(20),
        FilledButton(
          onPressed: () => setState(() {
            if (_minutes == 0) _minutes = _elapsedMinutes;
            _step = _Step.complete;
          }),
          child: const Text('Continue'),
        ),
      ],
    );
  }

  // --- Step 8: completion -----------------------------------------------

  Widget _complete(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final discreet = _d.settings.discreet;
    return PageBody(
      maxWidth: 640,
      children: [
        Text('Log your workout', style: t.headlineSmall),
        const Gap(16),
        Text('Workout duration', style: t.titleSmall),
        Row(
          children: [
            IconButton.outlined(
              onPressed: () => setState(() => _minutes = (_minutes - 1).clamp(1, 300)),
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Text('$_minutes min', textAlign: TextAlign.center, style: t.headlineSmall),
            ),
            IconButton.outlined(
              onPressed: () => setState(() => _minutes = (_minutes + 1).clamp(1, 300)),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const Gap(18),
        Text('How hard did it feel? (RPE)', style: t.titleSmall),
        const Gap(6),
        ScalePicker(
          min: 1,
          max: 10,
          value: _rpe,
          onChanged: (v) => setState(() => _rpe = v),
          labels: const {1: 'Very easy', 5: 'Moderate', 10: 'Max'},
          colorFor: (v) => v >= 8 ? Palette.red : (v >= 6 ? Palette.yellow : Palette.green),
        ),
        if (_rpe != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(rpeLabels[_rpe]!, textAlign: TextAlign.center),
          ),
        const Gap(18),
        Text('Energy after exercising', style: t.titleSmall),
        const Gap(6),
        ScalePicker(
          min: 1,
          max: 5,
          value: _energyAfter,
          onChanged: (v) => setState(() => _energyAfter = v),
          labels: const {1: 'Drained', 5: 'Energised'},
        ),
        const Gap(18),
        Text('Muscle soreness', style: t.titleSmall),
        const Gap(6),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('None')),
            ButtonSegment(value: 1, label: Text('Mild')),
            ButtonSegment(value: 2, label: Text('Moderate')),
            ButtonSegment(value: 3, label: Text('High')),
          ],
          selected: {_soreness},
          onSelectionChanged: (s) => setState(() => _soreness = s.first),
        ),
        const Gap(18),
        Text(discreet ? 'Discomfort or symptoms (0–10)' : 'Pelvic discomfort or other symptoms (0–10)', style: t.titleSmall),
        const Gap(6),
        ScalePicker(
          min: 0,
          max: 10,
          value: _discomfort,
          onChanged: (v) => setState(() => _discomfort = v),
          colorFor: (v) => v >= 6 ? Palette.red : (v >= 3 ? Palette.yellow : Palette.green),
        ),
        const Gap(8),
        TextField(
          controller: _symptoms,
          decoration: const InputDecoration(labelText: 'Symptoms (optional)'),
        ),
        if (_discomfort >= 6) ...[
          const Gap(8),
          const InfoNote(
            'Your discomfort is high. Rest, and contact your doctor if it is severe, unusual or does not settle. Your next sessions will be eased.',
            icon: Icons.medical_services_outlined,
            color: Palette.red,
          ),
        ],
        const Gap(18),
        Text('Food consumed', style: t.titleSmall),
        if (_foodNames.isNotEmpty) Text('Logged: ${_foodNames.join(', ')}', style: t.bodySmall),
        const Gap(6),
        TextField(
          controller: _food,
          decoration: const InputDecoration(hintText: 'e.g. banana before, tuna rice after'),
        ),
        const Gap(18),
        Text('Water during and after', style: t.titleSmall),
        Row(
          children: [
            Expanded(child: Text(fmtMl(_water), style: t.titleLarge)),
            for (final ml in [150, 250])
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: OutlinedButton(onPressed: () => _logWater(ml, DrinkContext.during), child: Text('+$ml ml')),
              ),
          ],
        ),
        const Gap(18),
        TextField(
          controller: _notes,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Notes (optional)', hintText: 'How did it feel? What went well?'),
        ),
        const Gap(24),
        FilledButton(onPressed: () => _save(), child: const Text('Save workout')),
      ],
    );
  }

  // --- Step 9: progress update ----------------------------------------------

  Widget _summary(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final log = _saved!;
    final d = _cubit.state;
    final now = DateTime.now();
    final week = weekStats(d, now, now);
    final check = phaseCheck(d, now);
    final ease = easeReason(d, now);
    final recovery = log.kind != LogKind.workout;
    return PageBody(
      maxWidth: 640,
      children: [
        const Gap(16),
        Icon(recovery ? Icons.spa_outlined : Icons.celebration_outlined, size: 64, color: scheme.secondary),
        const Gap(8),
        Text(recovery ? 'Recovery logged' : 'Workout saved', style: t.headlineMedium, textAlign: TextAlign.center),
        Text(
          recovery ? 'Taking care of your body is part of getting stronger.' : 'Stronger every week. Smarter every workout.',
          style: t.titleMedium?.copyWith(fontFamily: 'Lora', fontStyle: FontStyle.italic),
          textAlign: TextAlign.center,
        ),
        const Gap(20),
        Grid(
          minWidth: 150,
          children: [
            StatTile(label: 'This session', value: '${log.durationMin} min', icon: Icons.timer_outlined),
            if (!recovery)
              StatTile(label: 'Exercises done', value: '${log.exercisesDone} / ${log.main.length}', icon: Icons.fitness_center),
            StatTile(
              label: 'This week',
              value: '${week.minutes} min',
              hint: '${week.workouts} workouts',
              icon: Icons.calendar_today_outlined,
            ),
            StatTile(
              label: 'Next phase',
              value: '${check.metCount} / ${check.criteria.length}',
              hint: 'readiness signs',
              icon: Icons.flag_outlined,
            ),
          ],
        ),
        if (_newMilestones.isNotEmpty) ...[
          const SectionTitle('New milestone'),
          for (final m in _newMilestones)
            ListTile(
              leading: const Icon(Icons.emoji_events, color: Palette.terracotta),
              title: Text(m),
            ),
        ],
        if (ease != null) ...[const Gap(12), InfoNote(ease, icon: Icons.tune, color: Palette.yellow)],
        if (!recovery && (log.rpe ?? 0) <= 3 && check.metCount >= 3) ...[
          const Gap(12),
          InfoNote(
            'That felt easy. Next time you could try ${Intensity.challenge.label} or add a little resistance.',
            icon: Icons.trending_up,
          ),
        ],
        const Gap(24),
        FilledButton(onPressed: () => context.go('/'), child: const Text('Back to dashboard')),
        TextButton(onPressed: () => context.go('/progress'), child: const Text('See my progress')),
        const Gap(8),
        Text('Phase ${d.program.phase}: ${PhaseInfo.of(d.program.phase).name}', textAlign: TextAlign.center, style: t.bodySmall),
      ],
    );
  }
}
