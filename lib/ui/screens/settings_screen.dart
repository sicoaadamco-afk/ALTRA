import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../content/safety.dart';
import '../../core/platform/platform.dart';
import '../../core/util.dart';
import '../../data/cloud_sync.dart';
import '../../data/models.dart';
import '../../state/app_cubit.dart';
import '../../state/app_data.dart';
import '../export.dart';
import '../profile_sections.dart';
import '../widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<AppCubit, AppData>(
        builder: (context, d) {
          final cubit = context.read<AppCubit>();
          final p = d.profile;
          final s = d.settings;
          void saveP(Profile next) => cubit.saveProfile(next);
          void saveS(AppSettings next) => cubit.saveSettings(next);
          return PageBody(
            maxWidth: 760,
            children: [
              const SectionTitle('You', subtitle: 'Change anything, anytime. Your plan updates straight away.'),
              _Group(
                children: [
                  _Expand(
                    icon: Icons.person_outline,
                    title: 'About you',
                    child: AboutYouSection(profile: p, onChanged: saveP),
                  ),
                  _Expand(
                    icon: Icons.flag_outlined,
                    title: 'Goals',
                    child: GoalsSection(profile: p, onChanged: saveP),
                  ),
                  _Expand(
                    icon: Icons.event_available_outlined,
                    title: 'Workout days and length',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ScheduleSection(profile: p, onChanged: saveP),
                        const Gap(12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await confirm(
                              context,
                              'Rebuild weekly rhythm?',
                              'Your week will be laid out again from the days you picked. Logged workouts stay as they are.',
                              yes: 'Rebuild',
                            );
                            if (ok) {
                              await cubit.setWeek(WeekTemplate.fromAvailability(p.workoutDays));
                              if (context.mounted) toast(context, 'Weekly rhythm rebuilt.');
                            }
                          },
                          icon: const Icon(Icons.autorenew),
                          label: const Text('Rebuild my week from these days'),
                        ),
                        TextButton(
                          onPressed: () => context.go('/plan'),
                          child: const Text('Fine-tune each day in My Workout Plan'),
                        ),
                      ],
                    ),
                  ),
                  _Expand(
                    icon: Icons.fitness_center_outlined,
                    title: 'Equipment',
                    child: EquipmentSection(profile: p, onChanged: saveP),
                  ),
                  _Expand(
                    icon: Icons.restaurant_outlined,
                    title: 'Food preferences',
                    child: FoodSection(profile: p, onChanged: saveP),
                  ),
                  _Expand(
                    icon: Icons.do_not_touch_outlined,
                    title: 'Movements to avoid',
                    child: LimitsSection(profile: p, onChanged: saveP),
                  ),
                ],
              ),
              const Gap(20),
              const SectionTitle('Reminders', subtitle: 'Gentle nudges, never guilt. They appear while ALTRA is open in a tab.'),
              _Group(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.fitness_center),
                    title: const Text('Workout reminder'),
                    subtitle: Text(
                      s.workoutReminder
                          ? 'On workout days at ${fmtTime(DateTime(2000, 1, 1, s.workoutHour, s.workoutMinute))}'
                          : 'Off',
                    ),
                    value: s.workoutReminder,
                    onChanged: (v) async {
                      if (v) await _askNotifications(context);
                      saveS(s.copyWith(workoutReminder: v));
                    },
                  ),
                  if (s.workoutReminder)
                    ListTile(
                      leading: const SizedBox(width: 24),
                      title: const Text('Reminder time'),
                      trailing: OutlinedButton(
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(hour: s.workoutHour, minute: s.workoutMinute),
                          );
                          if (t != null) saveS(s.copyWith(workoutHour: t.hour, workoutMinute: t.minute));
                        },
                        child: Text(fmtTime(DateTime(2000, 1, 1, s.workoutHour, s.workoutMinute))),
                      ),
                    ),
                  SwitchListTile(
                    secondary: const Icon(Icons.water_drop_outlined),
                    title: const Text('Water reminders'),
                    subtitle: Text(
                      s.hydrationReminders
                          ? 'Every ${fmtMinutes(s.hydrationEveryMin)}, ${s.reminderFromHour}:00 to ${s.reminderToHour}:00, if you have not logged a drink'
                          : 'Off',
                    ),
                    value: s.hydrationReminders,
                    onChanged: (v) async {
                      if (v) await _askNotifications(context);
                      saveS(s.copyWith(hydrationReminders: v));
                    },
                  ),
                  if (s.hydrationReminders) ...[
                    ListTile(
                      leading: const SizedBox(width: 24),
                      title: const Text('How often'),
                      trailing: DropdownButton<int>(
                        value: s.hydrationEveryMin,
                        underline: const SizedBox(),
                        items: [
                          for (final m in const [45, 60, 90, 120, 180]) DropdownMenuItem(value: m, child: Text(fmtMinutes(m))),
                        ],
                        onChanged: (v) => saveS(s.copyWith(hydrationEveryMin: v)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Between ${s.reminderFromHour}:00 and ${s.reminderToHour}:00'),
                          RangeSlider(
                            values: RangeValues(s.reminderFromHour.toDouble(), s.reminderToHour.toDouble()),
                            min: 5,
                            max: 23,
                            divisions: 18,
                            labels: RangeLabels('${s.reminderFromHour}:00', '${s.reminderToHour}:00'),
                            onChanged: (r) {
                              if (r.end - r.start < 1) return;
                              saveS(s.copyWith(reminderFromHour: r.start.round(), reminderToHour: r.end.round()));
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (PlatformHelper.notificationsSupported)
                    ListTile(
                      leading: const Icon(Icons.notifications_outlined),
                      title: const Text('Browser notifications'),
                      subtitle: Text(switch (PlatformHelper.notificationPermission) {
                        'granted' => 'Allowed. Reminders also show as notifications.',
                        'denied' => 'Blocked in your browser settings. Reminders show inside the app only.',
                        _ => 'Not yet allowed. Reminders show inside the app only.',
                      }),
                      trailing: PlatformHelper.notificationPermission == 'default'
                          ? TextButton(onPressed: () => _askNotifications(context), child: const Text('Allow'))
                          : null,
                    ),
                ],
              ),
              const Gap(20),
              const SectionTitle('Hydration'),
              _Group(
                children: [
                  ListTile(
                    leading: const Icon(Icons.local_drink_outlined),
                    title: const Text('My usual glass or bottle'),
                    subtitle: const Text('Used by the quick-add buttons'),
                    trailing: DropdownButton<int>(
                      value: const [200, 250, 350, 500, 750, 1000].contains(s.cupMl) ? s.cupMl : 250,
                      underline: const SizedBox(),
                      items: [
                        for (final m in const [200, 250, 350, 500, 750, 1000]) DropdownMenuItem(value: m, child: Text(fmtMl(m))),
                      ],
                      onChanged: (v) => saveS(s.copyWith(cupMl: v)),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.track_changes_outlined),
                    title: const Text('Personal daily target (optional)'),
                    subtitle: const Text('Needs differ from person to person, so ALTRA never sets one for you.'),
                    trailing: DropdownButton<int?>(
                      value: s.waterGoalMl,
                      underline: const SizedBox(),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('None')),
                        for (final m in {1500, 2000, 2500, 3000, ?s.waterGoalMl}.toList()..sort())
                          DropdownMenuItem<int?>(value: m, child: Text(fmtMl(m))),
                      ],
                      onChanged: (v) => saveS(s.copyWith(waterGoalMl: () => v)),
                    ),
                  ),
                ],
              ),
              const Gap(20),
              const SectionTitle(
                'Privacy',
                subtitle: 'Your health details are yours. Everything is stored on this device unless you sign in to sync.',
              ),
              _Group(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.visibility_off_outlined),
                    title: const Text('Discreet wording'),
                    subtitle: const Text(
                      'Uses neutral words like "symptoms" instead of naming endometriosis or pelvic pain on screen.',
                    ),
                    value: s.discreet,
                    onChanged: (v) => saveS(s.copyWith(discreet: v)),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.cloud_off_outlined),
                    title: const Text('Sync health details'),
                    subtitle: const Text(
                      'When off, readiness check-ins, pain and symptom notes stay on this device even when you are signed in.',
                    ),
                    value: s.syncHealth,
                    onChanged: (v) => saveS(s.copyWith(syncHealth: v)),
                  ),
                  ListTile(
                    leading: Icon(Icons.healing_outlined, color: Theme.of(context).colorScheme.error),
                    title: const Text('Delete health details'),
                    subtitle: const Text('Removes readiness check-ins and symptom notes. Workouts, water and meals stay.'),
                    onTap: () async {
                      final ok = await confirm(
                        context,
                        'Delete health details?',
                        'Readiness check-ins, pain scores and symptom notes will be deleted from this device and your synced copy. This cannot be undone.',
                        yes: 'Delete',
                        danger: true,
                      );
                      if (ok) {
                        await cubit.clearHealthData();
                        if (context.mounted) toast(context, 'Health details deleted.');
                      }
                    },
                  ),
                ],
              ),
              const Gap(20),
              const SectionTitle('Account and sync'),
              const _AccountCard(),
              const Gap(20),
              const SectionTitle('Your data'),
              _Group(
                children: [
                  ListTile(
                    leading: const Icon(Icons.download_outlined),
                    title: const Text('Download full backup (JSON)'),
                    subtitle: const Text('Profile, plan, workouts, water, meals, notes and fitness tests'),
                    onTap: () => exportJson(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.table_chart_outlined),
                    title: const Text('Export history for spreadsheets (CSV)'),
                    onTap: () => exportCsv(context, d),
                  ),
                  ListTile(
                    leading: const Icon(Icons.upload_file_outlined),
                    title: const Text('Restore from a backup'),
                    subtitle: const Text('Replaces what is on this device with the backup'),
                    onTap: () async {
                      final ok = await confirm(
                        context,
                        'Restore a backup?',
                        'Everything currently in ALTRA will be replaced by the backup file you choose.',
                        yes: 'Choose file',
                      );
                      if (ok && context.mounted) await importJson(context);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.replay),
                    title: const Text('Start the 12-week program again'),
                    subtitle: Text('You are in Phase ${d.program.phase}. History is kept.'),
                    onTap: () async {
                      final ok = await confirm(
                        context,
                        'Start again from Phase 1?',
                        'Returning to the foundation is never a step back. Your history and fitness tests stay.',
                        yes: 'Start again',
                      );
                      if (ok) await cubit.restartProgram();
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
                    title: Text('Erase everything on this device', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    onTap: () async {
                      final ok = await confirm(
                        context,
                        'Erase everything?',
                        'All ALTRA data on this device will be deleted and you will start from onboarding. Download a backup first if you might want it.',
                        yes: 'Erase',
                        danger: true,
                      );
                      if (ok) {
                        await cubit.resetAll();
                        if (context.mounted) context.go('/onboarding');
                      }
                    },
                  ),
                ],
              ),
              const Gap(20),
              const SectionTitle('Appearance'),
              _Group(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Dark mode'),
                    value: s.dark,
                    onChanged: (v) => saveS(s.copyWith(dark: v)),
                  ),
                ],
              ),
              const Gap(20),
              const SectionTitle('About and safety'),
              InfoNote(Safety.disclaimer, title: Safety.disclaimerTitle, icon: Icons.health_and_safety_outlined),
              const Gap(12),
              InfoNote(Safety.coach, icon: Icons.sports_mma_outlined),
              const Gap(12),
              Tile(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Stop and rest if you notice', style: Theme.of(context).textTheme.titleSmall),
                    const Gap(8),
                    const Bullets(Safety.stopSigns),
                  ],
                ),
              ),
              const Gap(24),
              Center(
                child: Text(
                  'ALTRA\nStronger every week. Smarter every workout.\nNo need to rush the process.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static Future<void> _askNotifications(BuildContext context) async {
    if (!PlatformHelper.notificationsSupported) return;
    if (PlatformHelper.notificationPermission != 'default') return;
    await PlatformHelper.requestNotifications();
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Tile(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(children: children),
  );
}

class _Expand extends StatelessWidget {
  const _Expand({required this.icon, required this.title, required this.child});
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: Icon(icon),
    title: Text(title),
    shape: const Border(),
    collapsedShape: const Border(),
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    children: [child],
  );
}

class _AccountCard extends StatefulWidget {
  const _AccountCard();

  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _create = false;
  bool _show = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(CloudSync sync) async {
    final address = _email.text.trim();
    final password = _password.text;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      setState(() => _message = 'Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _message = 'Passwords need at least 6 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_create) {
        final signedIn = await sync.signUp(address, password);
        if (!signedIn && mounted) {
          setState(() {
            _create = false;
            _message =
                'Account created. Check your inbox and confirm your email, then come back here and sign in with your password.';
          });
        }
      } else {
        await sync.signIn(address, password);
      }
      _password.clear();
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      setState(
        () => _message = m.contains('invalid login')
            ? 'That email and password don\'t match. New here? Choose "Create account".'
            : m.contains('not confirmed')
            ? 'Please confirm your email first: open the link we sent, then sign in here.'
            : m.contains('already registered')
            ? 'This email already has an account. Sign in instead.'
            : e.message,
      );
    } catch (e) {
      setState(() => _message = 'Could not reach the sync service. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sync = context.read<CloudSync>();
    if (!CloudSync.configured || !sync.available) {
      return const InfoNote(
        'Your data is saved in this browser on this device. It stays when you close the tab, but clearing site data '
        'or switching devices starts fresh, so download a backup now and then.',
        icon: Icons.phone_android_outlined,
        title: 'Saved on this device',
      );
    }
    return ValueListenableBuilder<String?>(
      valueListenable: sync.email,
      builder: (context, email, _) {
        if (email == null) {
          return Tile(
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Use ALTRA on your phone, tablet and computer', style: Theme.of(context).textTheme.titleSmall),
                  const Gap(4),
                  const Text(
                    'Sign in to keep a private copy in the cloud. You can use the same account as 30 Before 30. '
                    'Without signing in, everything stays on this device only.',
                  ),
                  const Gap(12),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Sign in')),
                      ButtonSegment(value: true, label: Text('Create account')),
                    ],
                    selected: {_create},
                    onSelectionChanged: (v) => setState(() {
                      _create = v.first;
                      _message = null;
                    }),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                  ),
                  const Gap(12),
                  TextField(
                    controller: _password,
                    obscureText: !_show,
                    autofillHints: [_create ? AutofillHints.newPassword : AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: 'Password',
                      helperText: _create ? 'At least 6 characters' : null,
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _show ? 'Hide password' : 'Show password',
                        icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () => setState(() => _show = !_show),
                      ),
                    ),
                    onSubmitted: (_) => _submit(sync),
                  ),
                  const Gap(12),
                  FilledButton(
                    onPressed: _busy ? null : () => _submit(sync),
                    child: Text(
                      _busy
                          ? 'Please wait…'
                          : _create
                          ? 'Create account'
                          : 'Sign in',
                    ),
                  ),
                  if (_message != null) ...[const Gap(8), Text(_message!)],
                ],
              ),
            ),
          );
        }
        return Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.cloud_done_outlined),
                  const Gap(12),
                  Expanded(child: Text('Signed in as $email', style: Theme.of(context).textTheme.titleSmall)),
                ],
              ),
              const Gap(8),
              ValueListenableBuilder<DateTime?>(
                valueListenable: sync.lastSynced,
                builder: (_, t, _) => ValueListenableBuilder<String>(
                  valueListenable: sync.status,
                  builder: (_, st, _) => Text(
                    st.isNotEmpty
                        ? st
                        : t == null
                        ? 'Not synced yet'
                        : 'Last synced ${fmtTime(t)}',
                  ),
                ),
              ),
              const Gap(12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(onPressed: sync.syncNow, icon: const Icon(Icons.sync), label: const Text('Sync now')),
                  TextButton(onPressed: sync.signOut, child: const Text('Sign out')),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
