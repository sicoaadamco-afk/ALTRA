import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/program.dart';
import '../../content/safety.dart';
import '../../core/util.dart';
import '../../data/models.dart';
import '../../state/app_cubit.dart';
import '../profile_sections.dart';
import '../widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late Profile _p = context.read<AppCubit>().state.profile;
  int _step = 0;
  static const _titles = [
    'Welcome',
    'Your safety comes first',
    'About you',
    'Your goals',
    'Your week',
    'Equipment',
    'Food preferences',
    'Comfort and limits',
    'Your starting plan',
  ];

  bool get _canNext => switch (_step) {
    1 => _p.disclaimerAccepted,
    4 => _p.workoutDays.isNotEmpty,
    _ => true,
  };

  void _set(Profile p) => setState(() => _p = p);

  Future<void> _finish() async {
    await context.read<AppCubit>().completeOnboarding(_p, WeekTemplate.fromAvailability(_p.workoutDays));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final last = _step == _titles.length - 1;
    return Scaffold(
      appBar: AppBar(
        leading: _step == 0 ? null : IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _step--)),
        title: Text(_titles[_step]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: (_step + 1) / _titles.length, minHeight: 4),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageBody(
                maxWidth: 640,
                children: [KeyedSubtree(key: ValueKey(_step), child: _body(t))],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: !_canNext ? null : (last ? _finish : () => setState(() => _step++)),
                      child: Text(switch (_step) {
                        0 => 'Let\'s begin',
                        1 => 'I understand',
                        _ when last => 'Start my journey',
                        _ => 'Continue',
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(TextTheme t) {
    final scheme = Theme.of(context).colorScheme;
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Gap(12),
            Text(
              'STRONGER',
              style: t.displaySmall?.copyWith(fontFamily: 'NunitoSans', fontWeight: FontWeight.w900, letterSpacing: 6),
            ),
            Text(
              'Stronger every week. Smarter every workout. No need to rush the process.',
              style: t.titleMedium?.copyWith(fontFamily: 'Lora', fontStyle: FontStyle.italic, color: scheme.secondary),
            ),
            const Gap(20),
            Text(
              'Your personal beginner coach for building real strength, stamina and confidence, and for getting ready to learn Muay Thai.',
              style: t.bodyLarge,
            ),
            const Gap(20),
            const _Journey(),
            const Gap(20),
            for (final (icon, text) in [
              (Icons.trending_up, 'Build strength without rushing.'),
              (Icons.repeat, 'Consistency over intensity.'),
              (Icons.spa_outlined, 'Recovery is part of training.'),
              (Icons.bolt_outlined, 'The goal is to become stronger, not exhausted.'),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, color: scheme.primary),
                title: Text(text),
              ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const InfoNote(Safety.disclaimer, title: Safety.disclaimerTitle, icon: Icons.health_and_safety_outlined),
            const Gap(12),
            const InfoNote(Safety.endoNote, icon: Icons.favorite_border),
            const Gap(12),
            const InfoNote(Safety.cycleNote, icon: Icons.event_note_outlined),
            const Gap(16),
            Text('Stop exercising and rest if you notice:', style: t.titleSmall),
            const Gap(6),
            Bullets(Safety.stopSigns.take(5).toList()),
            const Gap(8),
            CheckboxListTile(
              value: _p.disclaimerAccepted,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I understand STRONGER is educational and not medical advice.'),
              onChanged: (v) => _set(_p.copyWith(disclaimerAccepted: v ?? false)),
            ),
          ],
        );
      case 2:
        return AboutYouSection(profile: _p, onChanged: _set);
      case 3:
        return GoalsSection(profile: _p, onChanged: _set);
      case 4:
        return ScheduleSection(profile: _p, onChanged: _set);
      case 5:
        return EquipmentSection(profile: _p, onChanged: _set);
      case 6:
        return FoodSection(profile: _p, onChanged: _set);
      case 7:
        return LimitsSection(profile: _p, onChanged: _set);
      default:
        final week = WeekTemplate.fromAvailability(_p.workoutDays);
        final p1 = PhaseInfo.of(1);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Phase 1 · ${p1.name}', style: t.titleLarge),
            Text(p1.objective, style: t.bodyLarge),
            const Gap(8),
            Wrap(spacing: 8, runSpacing: 8, children: [Pill(p1.days), Pill(p1.minutes), Pill(p1.rpe)]),
            const Gap(16),
            Text('Your week', style: t.titleMedium),
            const Gap(8),
            for (var d = 1; d <= 7; d++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Tile(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  color: week.on(d).isStrength ? scheme.primaryContainer.withValues(alpha: 0.6) : null,
                  child: Row(
                    children: [
                      SizedBox(width: 46, child: Text(weekdayShort(d), style: t.titleSmall)),
                      DayTypeIcon(week.on(d), size: 20),
                      const Gap(10),
                      Expanded(child: Text(week.on(d).label)),
                      Text(week.on(d).kind, style: t.labelSmall),
                    ],
                  ),
                ),
              ),
            const Gap(8),
            const InfoNote(
              'You can rearrange days anytime in My Workout Plan. Before every workout, a 30-second check-in adjusts the session to how you feel today.',
            ),
          ],
        );
    }
  }
}

/// PREPARE → FUEL → HYDRATE → WARM UP → TRAIN → COOL DOWN → RECOVER → TRACK.
class _Journey extends StatelessWidget {
  const _Journey();

  static const steps = [
    (Icons.fact_check_outlined, 'Prepare'),
    (Icons.restaurant_outlined, 'Fuel'),
    (Icons.water_drop_outlined, 'Hydrate'),
    (Icons.directions_run, 'Warm up'),
    (Icons.fitness_center, 'Train'),
    (Icons.air, 'Cool down'),
    (Icons.spa_outlined, 'Recover'),
    (Icons.insights, 'Track'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 4,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: i == 4 ? scheme.secondary : scheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(steps[i].$1, size: 16, color: i == 4 ? scheme.onSecondary : scheme.onPrimaryContainer),
                const SizedBox(width: 4),
                Text(
                  steps[i].$2,
                  style: TextStyle(fontWeight: FontWeight.w700, color: i == 4 ? scheme.onSecondary : scheme.onPrimaryContainer),
                ),
              ],
            ),
          ),
          if (i < steps.length - 1) Icon(Icons.chevron_right, size: 16, color: scheme.outline),
        ],
      ],
    );
  }
}
