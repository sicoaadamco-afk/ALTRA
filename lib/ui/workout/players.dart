import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../content/movement.dart';
import '../../content/pose.dart';
import '../../content/safety.dart';
import '../../core/theme.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../logic/planner.dart';
import '../screens/exercise_detail_screen.dart';
import '../widgets.dart';

/// A pausable countdown driven by wall-clock time (accurate even if frames drop).
class Countdown {
  Countdown(this.onTick, this.onDone);
  final VoidCallback onTick;
  final VoidCallback onDone;

  double total = 0;
  double _remaining = 0;
  DateTime? _endsAt;
  Timer? _timer;

  bool get running => _endsAt != null;
  double get remaining =>
      _endsAt == null ? _remaining : (_endsAt!.difference(DateTime.now()).inMilliseconds / 1000).clamp(0, 1e9);
  double get progress => total == 0 ? 0 : 1 - remaining / total;

  void start(double seconds) {
    total = seconds;
    _remaining = seconds;
    resume();
  }

  void resume() {
    if (_remaining <= 0) return;
    _endsAt = DateTime.now().add(Duration(milliseconds: (_remaining * 1000).round()));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (remaining <= 0) {
        stop();
        onDone();
      } else {
        onTick();
      }
    });
    onTick();
  }

  void pause() {
    _remaining = remaining;
    _endsAt = null;
    _timer?.cancel();
    onTick();
  }

  void add(double seconds) {
    if (running) {
      _endsAt = _endsAt!.add(Duration(milliseconds: (seconds * 1000).round()));
    } else {
      _remaining += seconds;
    }
    total += seconds;
    onTick();
  }

  void stop() {
    _remaining = 0;
    _endsAt = null;
    _timer?.cancel();
  }

  void dispose() => _timer?.cancel();
}

void showStopSigns(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (c) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pan_tool_outlined, color: Palette.red),
              const Gap(8),
              Text('When to stop', style: Theme.of(c).textTheme.titleLarge),
            ],
          ),
          const Gap(10),
          const Text('Stop exercising if you notice:'),
          const Gap(6),
          const Bullets(Safety.stopSigns, icon: Icons.warning_amber_rounded),
          const Gap(10),
          Text('What to do', style: Theme.of(c).textTheme.titleSmall),
          const Gap(6),
          const Bullets(Safety.stopWhat, numbered: true),
          const Gap(10),
          const InfoNote(Safety.seeDoctor, icon: Icons.medical_services_outlined),
        ],
      ),
    ),
  ),
);

void showMovementInfo(BuildContext context, Movement m) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (c) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.85,
    maxChildSize: 0.95,
    builder: (c, _) => MovementDetail(m: m, embedded: true),
  ),
);

// ---------------------------------------------------------------------------
// Timed routine player: warm-ups, cool-downs, recovery, Muay Thai drills.
// ---------------------------------------------------------------------------

enum _Phase { prep, work, rest, finished }

class RoutinePlayer extends StatefulWidget {
  const RoutinePlayer({
    super.key,
    required this.items,
    required this.title,
    required this.onFinish,
    this.finishLabel = 'Continue',
    this.header,
    this.autoStart = false,
  });

  /// Starts the countdown straight away (used inside the workout flow).
  final bool autoStart;
  final List<PlannedItem> items;
  final String title;
  final String finishLabel;
  final Widget? header;
  final void Function(List<ItemLog> results) onFinish;

  @override
  State<RoutinePlayer> createState() => _RoutinePlayerState();
}

class _RoutinePlayerState extends State<RoutinePlayer> {
  late final Countdown _cd = Countdown(() => setState(() {}), _onDone);
  int _i = 0;
  int _round = 1;
  _Phase _phase = _Phase.prep;
  bool _started = false;
  late final List<ItemStatus?> _status = List.filled(widget.items.length, null);

  PlannedItem get _item => widget.items[_i];
  int get _workSeconds => (_item.dose.seconds ?? 30) * (_item.movement.perSide ? 2 : 1);

  @override
  void initState() {
    super.initState();
    if (widget.autoStart && widget.items.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _begin();
      });
    }
  }

  @override
  void dispose() {
    _cd.dispose();
    super.dispose();
  }

  void _begin() {
    setState(() {
      _started = true;
      _phase = _Phase.prep;
    });
    _cd.start(5);
  }

  void _onDone() {
    setState(() {
      switch (_phase) {
        case _Phase.prep:
          _phase = _Phase.work;
          _cd.start(_workSeconds.toDouble());
        case _Phase.work:
          if (_round < _item.dose.sets) {
            _phase = _Phase.rest;
            _cd.start(_item.dose.rest > 0 ? _item.dose.rest.toDouble() : 15);
          } else {
            _status[_i] ??= ItemStatus.done;
            _next();
          }
        case _Phase.rest:
          _round++;
          _phase = _Phase.work;
          _cd.start(_workSeconds.toDouble());
        case _Phase.finished:
          break;
      }
    });
  }

  void _next() {
    if (_i >= widget.items.length - 1) {
      _cd.stop();
      _phase = _Phase.finished;
      return;
    }
    _i++;
    _round = 1;
    _phase = _Phase.prep;
    _cd.start(5);
  }

  void _mark(ItemStatus s) {
    setState(() {
      _status[_i] = s;
      _next();
    });
  }

  void _finish() {
    widget.onFinish([
      for (var k = 0; k < widget.items.length; k++)
        ItemLog(
          id: widget.items[k].movement.id,
          name: widget.items[k].movement.name,
          status: _status[k] ?? ItemStatus.skipped,
          setsPlanned: widget.items[k].dose.sets,
          setsDone: _status[k] == ItemStatus.done ? widget.items[k].dose.sets : 0,
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (widget.items.isEmpty) {
      return Center(
        child: FilledButton(onPressed: _finish, child: Text(widget.finishLabel)),
      );
    }
    if (_phase == _Phase.finished) {
      final done = _status.where((s) => s == ItemStatus.done).length;
      return PageBody(
        maxWidth: 640,
        children: [
          const Gap(30),
          Icon(Icons.check_circle_outline, size: 64, color: scheme.primary),
          const Gap(10),
          Text('${widget.title} complete', style: t.headlineSmall, textAlign: TextAlign.center),
          Text('$done of ${widget.items.length} movements done', textAlign: TextAlign.center),
          const Gap(20),
          for (var k = 0; k < widget.items.length; k++)
            ListTile(
              dense: true,
              leading: Icon(switch (_status[k]) {
                ItemStatus.done => Icons.check_circle,
                ItemStatus.uncomfortable => Icons.sentiment_dissatisfied_outlined,
                _ => Icons.remove_circle_outline,
              }, color: _status[k] == ItemStatus.done ? Palette.green : scheme.outline),
              title: Text(widget.items[k].movement.name),
              trailing: Text(switch (_status[k]) {
                ItemStatus.done => 'Done',
                ItemStatus.uncomfortable => 'Uncomfortable',
                _ => 'Skipped',
              }),
            ),
          const Gap(16),
          FilledButton(onPressed: _finish, child: Text(widget.finishLabel)),
        ],
      );
    }

    final m = _item.movement;
    final remaining = _cd.remaining;
    final half = _phase == _Phase.work && m.perSide && remaining <= _workSeconds / 2;
    final isBreathing = m.id == 'cd_breathing' || m.id == 'rc_breath';

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 760;
        final demoSize = (wide ? 320.0 : (c.maxWidth - 32).clamp(160.0, 300.0));
        final visual = Column(
          children: [
            if (isBreathing && _phase == _Phase.work)
              BreathingPacer(size: demoSize * 0.8)
            else
              DemoView(m.demo, size: demoSize, playing: _phase == _Phase.work && _cd.running),
          ],
        );
        final controls = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_i + 1} of ${widget.items.length} · ${widget.title}'.toUpperCase(),
              style: t.labelMedium?.copyWith(letterSpacing: 1.1, color: scheme.onSurfaceVariant),
            ),
            Text(m.name, style: t.headlineSmall),
            Text(m.summary, style: t.bodyMedium),
            if (_item.note != null) ...[const Gap(6), Text(_item.note!, style: t.bodySmall)],
            const Gap(16),
            Center(
              child: !_started
                  ? FilledButton.icon(
                      onPressed: _begin,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text('Start ${widget.title.toLowerCase()}'),
                    )
                  : CountdownRing(
                      progress: _cd.progress,
                      label: fmtDuration(remaining.ceil()),
                      caption: switch (_phase) {
                        _Phase.prep => 'Get ready',
                        _Phase.rest => 'Rest',
                        _ when m.perSide => half ? 'Side 2' : 'Side 1',
                        _ when _item.dose.sets > 1 => 'Round $_round of ${_item.dose.sets}',
                        _ => _cd.running ? 'Go gently' : 'Paused',
                      },
                      color: _phase == _Phase.rest || _phase == _Phase.prep ? scheme.primary : scheme.secondary,
                    ),
            ),
            if (half && remaining > _workSeconds / 2 - 3)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Switch sides',
                  textAlign: TextAlign.center,
                  style: t.titleMedium?.copyWith(color: scheme.secondary),
                ),
              ),
            const Gap(12),
            if (_started)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  IconButton.filledTonal(
                    tooltip: _cd.running ? 'Pause' : 'Resume',
                    onPressed: () => _cd.running ? _cd.pause() : _cd.resume(),
                    icon: Icon(_cd.running ? Icons.pause : Icons.play_arrow),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _mark(ItemStatus.done),
                    icon: const Icon(Icons.check),
                    label: const Text('Done'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _mark(ItemStatus.skipped),
                    icon: const Icon(Icons.skip_next),
                    label: const Text('Skip'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _mark(ItemStatus.uncomfortable),
                    icon: const Icon(Icons.sentiment_dissatisfied_outlined),
                    label: const Text('Uncomfortable'),
                  ),
                ],
              ),
            const Gap(8),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => showMovementInfo(context, m),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('How to'),
                ),
                TextButton.icon(
                  onPressed: () => showStopSigns(context),
                  icon: const Icon(Icons.pan_tool_outlined),
                  label: const Text('When to stop'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _cd.stop();
                    for (var k = 0; k < _status.length; k++) {
                      _status[k] ??= ItemStatus.skipped;
                    }
                    _phase = _Phase.finished;
                  }),
                  child: const Text('Finish early'),
                ),
              ],
            ),
            if (m.breathing != null) ...[const Gap(6), InfoNote(m.breathing!, icon: Icons.air)],
            const Gap(10),
            Tile(child: Bullets(m.steps, numbered: true)),
            if (m.mods.isNotEmpty) ...[const Gap(8), Text('Easier option: ${m.mods.first}', style: t.bodySmall)],
          ],
        );
        final upNext = _i < widget.items.length - 1
            ? Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  'Up next: ${widget.items[_i + 1].movement.name} · ${widget.items[_i + 1].doseLabel}',
                  style: t.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              )
            : const SizedBox.shrink();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?widget.header,
                    LinearProgressIndicator(
                      value: (_i + (_phase == _Phase.prep ? 0 : _cd.progress)) / widget.items.length,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const Gap(14),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          visual,
                          const Gap(24),
                          Expanded(child: controls),
                        ],
                      )
                    else ...[
                      Center(child: visual),
                      const Gap(12),
                      controls,
                    ],
                    upNext,
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Main workout player: sets, reps, rest timer, substitutions.
// ---------------------------------------------------------------------------

class MainPlayer extends StatefulWidget {
  const MainPlayer({
    super.key,
    required this.items,
    required this.planner,
    required this.gentle,
    required this.onFinish,
    required this.onSwapForever,
    this.rpeLow = 3,
    this.rpeHigh = 5,
  });

  final List<PlannedItem> items;
  final Planner planner;
  final bool gentle;
  final int rpeLow, rpeHigh;
  final void Function(List<ItemLog> results, bool endedEarly) onFinish;
  final void Function(String from, String to) onSwapForever;

  @override
  State<MainPlayer> createState() => _MainPlayerState();
}

class _MainPlayerState extends State<MainPlayer> {
  late final List<PlannedItem> _items = [...widget.items];
  late final List<ItemStatus?> _status = List.filled(_items.length, null);
  late final List<int> _setsDone = List.filled(_items.length, 0);
  late final List<String> _load = List.filled(_items.length, '');
  late final List<String?> _replaced = List.filled(_items.length, null);
  late final Countdown _cd = Countdown(() => setState(() {}), _onTimer);
  int _i = 0;
  bool _resting = false;
  bool _working = false; // timed set running
  bool _done = false;

  PlannedItem get _item => _items[_i];

  @override
  void dispose() {
    _cd.dispose();
    super.dispose();
  }

  void _onTimer() {
    setState(() {
      if (_working) {
        _working = false;
        _completeSet();
      } else if (_resting) {
        _resting = false;
      }
    });
  }

  void _completeSet() {
    _setsDone[_i]++;
    if (_setsDone[_i] >= _item.dose.sets) {
      _status[_i] ??= ItemStatus.done;
      _advance();
    } else {
      _resting = true;
      _cd.start(_item.dose.rest.toDouble().clamp(10, 300));
    }
  }

  void _advance() {
    _cd.stop();
    _resting = false;
    _working = false;
    if (_i >= _items.length - 1) {
      _done = true;
    } else {
      _i++;
    }
  }

  void _skip(ItemStatus s) => setState(() {
    _status[_i] = s;
    _advance();
  });

  List<ItemLog> _results() => [
    for (var k = 0; k < _items.length; k++)
      ItemLog(
        id: _items[k].movement.id,
        name: _items[k].movement.name,
        status: _status[k] ?? (_setsDone[k] > 0 ? ItemStatus.done : ItemStatus.skipped),
        setsPlanned: _items[k].dose.sets,
        setsDone: _setsDone[k],
        reps: _items[k].dose.seconds != null ? '${_items[k].dose.seconds}s' : _items[k].dose.reps,
        load: _load[k],
        replacedWith: _replaced[k],
      ),
  ];

  Future<void> _replace() async {
    final alts = widget.planner.alternativesFor(_item.movement, gentle: widget.gentle);
    var forever = false;
    final picked = await showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Replace ${_item.movement.name}', style: Theme.of(c).textTheme.titleMedium),
                const Gap(8),
                if (alts.isEmpty) const Text('No suitable alternatives. You can skip this one.'),
                for (final a in alts)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: DemoView(a.demo, size: 48, playing: false),
                    title: Text(a.name),
                    subtitle: Text(a.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.pop(c, a),
                  ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: forever,
                  onChanged: (v) => setSheet(() => forever = v ?? false),
                  title: const Text('Always use my choice instead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked == null) return;
    if (forever) widget.onSwapForever(_item.movement.id, picked.id);
    setState(() {
      _replaced[_i] = picked.id;
      _status[_i] = ItemStatus.replaced;
      _items[_i] = _item.withMovement(picked);
      _setsDone[_i] = 0;
      _cd.stop();
      _resting = false;
      _working = false;
    });
  }

  Future<void> _end() async {
    final ok = await confirm(
      context,
      'End workout?',
      'Everything you did so far is saved. Stopping early is always okay.',
      yes: 'End workout',
    );
    if (ok) widget.onFinish(_results(), true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (_items.isEmpty) {
      return Center(
        child: FilledButton(onPressed: () => widget.onFinish(const [], false), child: const Text('Continue to cool-down')),
      );
    }
    if (_done) {
      return PageBody(
        maxWidth: 640,
        children: [
          const Gap(30),
          const Icon(Icons.emoji_events_outlined, size: 64, color: Palette.terracotta),
          const Gap(10),
          Text('Main workout done', style: t.headlineSmall, textAlign: TextAlign.center),
          Text('Time to cool down. Your muscles will thank you.', textAlign: TextAlign.center, style: t.bodyLarge),
          const Gap(20),
          FilledButton(onPressed: () => widget.onFinish(_results(), false), child: const Text('Start cool-down')),
        ],
      );
    }
    final m = _item.movement;
    final timed = _item.dose.seconds != null;
    final set = (_setsDone[_i] + 1).clamp(1, _item.dose.sets);

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 760;
        final demoSize = (wide ? 320.0 : (c.maxWidth - 32).clamp(160.0, 300.0));
        final visual = DemoView(m.demo, size: demoSize, playing: !_resting);
        final controls = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'EXERCISE ${_i + 1} OF ${_items.length}',
              style: t.labelMedium?.copyWith(letterSpacing: 1.1, color: scheme.onSurfaceVariant),
            ),
            Text(m.name, style: t.headlineSmall),
            const Gap(6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Pill(_item.doseLabel, color: scheme.secondaryContainer),
                if (!timed) Pill('Rest ${_item.dose.rest}s'),
                Pill('Aim for RPE ${widget.rpeLow}–${widget.rpeHigh}'),
              ],
            ),
            if (_item.note != null) ...[const Gap(8), InfoNote(_item.note!, icon: Icons.local_drink_outlined)],
            if (m.mods.isNotEmpty) ...[const Gap(8), Text('Easier: ${m.mods.first}', style: t.bodySmall)],
            const Gap(16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
              child: Column(
                children: [
                  if (_resting) ...[
                    CountdownRing(
                      progress: _cd.progress,
                      label: fmtDuration(_cd.remaining.ceil()),
                      caption: 'Rest',
                      color: scheme.primary,
                    ),
                    const Gap(8),
                    Text('Next: set $set of ${_item.dose.sets}', style: t.titleSmall),
                    const Gap(8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(onPressed: () => _cd.add(15), child: const Text('+15s')),
                        FilledButton(
                          onPressed: () => setState(() {
                            _cd.stop();
                            _resting = false;
                          }),
                          child: const Text('Skip rest'),
                        ),
                      ],
                    ),
                  ] else if (timed) ...[
                    Text('Set $set of ${_item.dose.sets}', style: t.titleMedium),
                    const Gap(8),
                    if (_working)
                      CountdownRing(
                        progress: _cd.progress,
                        label: fmtDuration(_cd.remaining.ceil()),
                        caption: m.perSide ? 'Both sides' : 'Hold steady',
                      )
                    else
                      FilledButton.icon(
                        onPressed: () => setState(() {
                          _working = true;
                          _cd.start((_item.dose.seconds! * (m.perSide ? 2 : 1)).toDouble());
                        }),
                        icon: const Icon(Icons.timer_outlined),
                        label: Text('Start ${_item.dose.seconds}s${m.perSide ? ' each side' : ''}'),
                      ),
                    if (_working)
                      TextButton(
                        onPressed: () => setState(() {
                          _cd.stop();
                          _working = false;
                          _completeSet();
                        }),
                        child: const Text('Done early'),
                      ),
                  ] else ...[
                    Text('Set $set of ${_item.dose.sets}', style: t.titleMedium),
                    Text('${_item.dose.reps} reps${m.perSide ? ' each side' : ''}', style: t.headlineMedium),
                    const Gap(10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(220, 56)),
                      onPressed: () => setState(_completeSet),
                      icon: const Icon(Icons.check),
                      label: const Text('Set done'),
                    ),
                  ],
                  const Gap(6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var s = 0; s < _item.dose.sets; s++)
                        Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(
                            s < _setsDone[_i] ? Icons.circle : Icons.circle_outlined,
                            size: 12,
                            color: scheme.secondary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (m.weightNote != null || m.needs.contains(Equipment.band) || m.id.contains('row'))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TextField(
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Weight or band used (optional)',
                    hintText: 'e.g. 2 kg, light band',
                  ),
                  onChanged: (v) => _load[_i] = v,
                ),
              ),
            const Gap(10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(onPressed: _replace, icon: const Icon(Icons.swap_horiz), label: const Text('Replace')),
                OutlinedButton.icon(
                  onPressed: () => _skip(ItemStatus.skipped),
                  icon: const Icon(Icons.skip_next),
                  label: const Text('Skip'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _skip(ItemStatus.uncomfortable),
                  icon: const Icon(Icons.sentiment_dissatisfied_outlined),
                  label: const Text('Uncomfortable'),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => showMovementInfo(context, m),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('How to'),
                ),
                TextButton.icon(
                  onPressed: () => showStopSigns(context),
                  icon: const Icon(Icons.pan_tool_outlined),
                  label: const Text('When to stop'),
                ),
                TextButton.icon(onPressed: _end, icon: const Icon(Icons.stop_circle_outlined), label: const Text('End workout')),
              ],
            ),
          ],
        );
        final upNext = _i < _items.length - 1
            ? Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Up next: ${_items[_i + 1].movement.name} · ${_items[_i + 1].doseLabel}',
                  textAlign: TextAlign.center,
                  style: t.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                ),
              )
            : const SizedBox.shrink();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LinearProgressIndicator(value: _i / _items.length, minHeight: 6, borderRadius: BorderRadius.circular(4)),
                    const Gap(14),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          visual,
                          const Gap(24),
                          Expanded(child: controls),
                        ],
                      )
                    else ...[
                      Center(child: visual),
                      const Gap(12),
                      controls,
                    ],
                    upNext,
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
