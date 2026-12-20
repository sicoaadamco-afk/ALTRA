import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/util.dart';
import '../data/models.dart';
import '../logic/schedule.dart';
import '../state/app_cubit.dart';
import 'platform/platform.dart';

/// Gentle reminders while STRONGER is open in a browser tab. A website
/// cannot wake a closed browser, so these are in-app (plus a browser
/// notification when the tab is in the background and permission is given).
class Reminders {
  Reminders(this.cubit, this.messenger);

  final AppCubit cubit;
  final GlobalKey<ScaffoldMessengerState> messenger;
  final DateTime _started = DateTime.now();
  Timer? _timer;
  DateTime? _lastHydration;
  String? _workoutDay;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => tick(DateTime.now()));
  }

  void stop() => _timer?.cancel();

  void tick(DateTime now) {
    final d = cubit.state;
    final s = d.settings;
    if (!d.profile.onboarded) return;

    if (s.hydrationReminders && now.hour >= s.reminderFromHour && now.hour < s.reminderToHour) {
      final lastDrink = d.drinks.isEmpty ? null : d.drinks.first.at;
      var last = _started;
      for (final t in [lastDrink, _lastHydration]) {
        if (t != null && t.isAfter(last)) last = t;
      }
      if (now.difference(last).inMinutes >= s.hydrationEveryMin) {
        _lastHydration = now;
        _show('Water break', 'A few sips of water keeps your energy up.');
      }
    }

    final today = dayKey(now);
    if (s.workoutReminder && _workoutDay != today) {
      final at = DateTime(now.year, now.month, now.day, s.workoutHour, s.workoutMinute);
      final type = typeOn(d, now);
      final done = d.logsOn(now).isNotEmpty;
      final red = d.readinessOn(now)?.effective == Mode.red;
      if (!now.isBefore(at) && now.difference(at).inHours < 3 && type.isStrength && !done && !red) {
        _workoutDay = today;
        _show('Today: ${type.label}', 'Check in first and choose what feels right. Rest is always an option.');
      }
    }
  }

  void _show(String title, String body) {
    messenger.currentState?.showSnackBar(SnackBar(content: Text('$title. $body'), duration: const Duration(seconds: 6)));
    PlatformHelper.notify(title, body);
  }
}
