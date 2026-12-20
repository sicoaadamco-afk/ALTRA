import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/platform/platform.dart';
import '../core/util.dart';
import '../state/app_cubit.dart';
import '../state/app_data.dart';
import 'widgets.dart';

String _csvCell(Object? v) {
  final s = v?.toString() ?? '';
  return s.contains(RegExp('[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
}

String _csv(List<List<Object?>> rows) => rows.map((r) => r.map(_csvCell).join(',')).join('\n');

/// Workout history as a spreadsheet-friendly CSV file.
void exportCsv(BuildContext context, AppData d) {
  final rows = <List<Object?>>[
    [
      'date',
      'kind',
      'session',
      'phase',
      'mode',
      'intensity',
      'minutes',
      'rpe',
      'energy_after',
      'soreness',
      'discomfort',
      'symptoms',
      'warmup_done',
      'cooldown_done',
      'exercises_done',
      'exercises_skipped',
      'ate_before',
      'food',
      'water_ml',
      'ended_early',
      'notes',
    ],
    for (final w in d.workouts.reversed)
      [
        w.date,
        w.kind.name,
        w.dayType?.label ?? '',
        w.phase,
        w.mode.name,
        w.intensity.name,
        w.durationMin,
        w.rpe ?? '',
        w.energyAfter ?? '',
        w.soreness ?? '',
        w.discomfort ?? '',
        w.symptoms,
        w.warmupDone,
        w.cooldownDone,
        w.main.where((i) => i.status.name == 'done').length,
        w.main.where((i) => i.status.name != 'done').length,
        w.ateBefore ?? '',
        w.food,
        w.waterMl,
        w.endedEarly,
        w.notes,
      ],
  ];
  final water = <List<Object?>>[
    ['time', 'drink', 'context', 'ml'],
    for (final x in d.drinks.reversed) [x.at.toIso8601String(), x.drink.name, x.context.name, x.ml],
  ];
  final stamp = dayKey(DateTime.now());
  final ok =
      PlatformHelper.download('stronger-workouts-$stamp.csv', _csv(rows), 'text/csv') &&
      PlatformHelper.download('stronger-hydration-$stamp.csv', _csv(water), 'text/csv');
  toast(context, ok ? 'Downloaded workouts and hydration CSV files.' : 'Downloads only work in the web app.');
}

/// Everything (profile, plan, logs, notes) as one JSON backup.
void exportJson(BuildContext context) {
  final text = const JsonEncoder.withIndent('  ').convert(context.read<AppCubit>().exportAll());
  final ok = PlatformHelper.download('stronger-backup-${dayKey(DateTime.now())}.json', text, 'application/json');
  toast(context, ok ? 'Backup downloaded.' : 'Downloads only work in the web app.');
}

/// Restores a JSON backup made by [exportJson], replacing current data.
Future<void> importJson(BuildContext context) async {
  final cubit = context.read<AppCubit>();
  final text = await PlatformHelper.pickTextFile();
  if (text == null || !context.mounted) return;
  try {
    await cubit.importAll(jsonDecode(text) as Map<String, Object?>);
    if (context.mounted) toast(context, 'Backup restored.');
  } catch (e) {
    if (context.mounted) toast(context, 'That file could not be read as a STRONGER backup.');
  }
}
