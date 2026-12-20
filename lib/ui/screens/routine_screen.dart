import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/routines.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../logic/planner.dart';
import '../../state/app_cubit.dart';
import '../widgets.dart';
import '../workout/players.dart';

/// Runs a standalone routine: warm-up, cool-down, recovery, mobility,
/// breathing or a Muay Thai practice.
class RoutineScreen extends StatefulWidget {
  const RoutineScreen({super.key, required this.kind, this.focus});
  final String kind;
  final String? focus;

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  final DateTime _start = DateTime.now();

  DayType get _focus => DayType.values.firstWhere((d) => d.name == widget.focus, orElse: () => DayType.full);

  (String, List<PlannedItem>, String?) _resolve(BuildContext context) {
    final d = context.read<AppCubit>().state;
    final planner = Planner(d.profile, swaps: d.swaps);
    switch (widget.kind) {
      case 'warmup-normal' || 'warmup-gentle' || 'warmup-recovery':
        final style = WarmupStyle.values.firstWhere((w) => w.name == widget.kind.split('-').last);
        return ('${style.label}: ${_focus.label}', planner.buildWarmup(_focus, style), null);
      case 'cooldown' || 'cooldown-gentle':
        return (
          'Cool-down: ${_focus.label}',
          planner.buildCooldown(_focus, gentle: widget.kind.endsWith('gentle')),
          'recovery-cd',
        );
    }
    final def = Routines.byKind(widget.kind);
    if (def == null) return ('Routine', const [], null);
    final items = [for (final s in def.slots) ?planner.resolveSlot(s, gentle: def.logAs == 'recovery')];
    return (def.title, items, def.logAs);
  }

  @override
  Widget build(BuildContext context) {
    final (title, items, logAs) = _resolve(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: SafeArea(
        child: RoutinePlayer(
          items: items,
          title: title.split(':').first,
          finishLabel: logAs == null ? 'Done' : 'Save to history',
          onFinish: (results) async {
            final cubit = context.read<AppCubit>();
            final minutes = DateTime.now().difference(_start).inMinutes.clamp(1, 240);
            final done = results.where((r) => r.status == ItemStatus.done).toList();
            if (logAs != null && done.isNotEmpty) {
              final isWorkout = logAs == 'workout';
              await cubit.saveWorkout(
                WorkoutLog(
                  id: newId(),
                  date: dayKey(DateTime.now()),
                  kind: isWorkout ? LogKind.workout : LogKind.recovery,
                  startedAt: _start,
                  durationMin: minutes,
                  phase: cubit.state.program.phase,
                  main: isWorkout || logAs == 'recovery' ? results : const [],
                  cooldown: logAs == 'recovery-cd' ? results : const [],
                  cooldownDone: logAs == 'recovery-cd',
                  notes: title,
                ),
              );
              if (isWorkout) await cubit.practiced(done.map((r) => r.id).where((id) => id.startsWith('mt_')));
              if (context.mounted) toast(context, 'Saved: $title, $minutes min');
            }
            if (context.mounted) context.pop();
          },
        ),
      ),
    );
  }
}
