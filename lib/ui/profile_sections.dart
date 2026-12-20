import 'package:material_ui/material_ui.dart';

import '../content/library.dart';
import '../core/util.dart';
import '../data/models.dart';
import 'widgets.dart';

/// Profile editors shared by onboarding and settings.
typedef ProfileChanged = ValueChanged<Profile>;

class _Label extends StatelessWidget {
  const _Label(this.text, {this.hint});
  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: Theme.of(context).textTheme.titleSmall),
        if (hint != null)
          Text(
            hint!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
      ],
    ),
  );
}

class AboutYouSection extends StatelessWidget {
  const AboutYouSection({super.key, required this.profile, required this.onChanged});
  final Profile profile;
  final ProfileChanged onChanged;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Label('What should we call you?', hint: 'Optional'),
        TextFormField(
          initialValue: p.name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Your name'),
          onChanged: (v) => onChanged(p.copyWith(name: v.trim())),
        ),
        const _Label('Age'),
        TextFormField(
          initialValue: p.age?.toString() ?? '',
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'e.g. 28', suffixText: 'years'),
          onChanged: (v) => onChanged(p.copyWith(age: () => int.tryParse(v.trim()))),
        ),
        const _Label('Height and weight', hint: 'Optional. Only used for an educational protein estimate. Never required.'),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                initialValue: p.heightCm?.toStringAsFixed(0) ?? '',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'Height', suffixText: 'cm'),
                onChanged: (v) => onChanged(p.copyWith(heightCm: () => double.tryParse(v.trim()))),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                initialValue: p.weightKg?.toStringAsFixed(0) ?? '',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'Weight', suffixText: 'kg'),
                onChanged: (v) => onChanged(p.copyWith(weightKg: () => double.tryParse(v.trim()))),
              ),
            ),
          ],
        ),
        const _Label('Current activity level'),
        RadioGroup<ActivityLevel>(
          groupValue: p.activity,
          onChanged: (v) => onChanged(p.copyWith(activity: v)),
          child: Column(
            children: [
              for (final a in ActivityLevel.values)
                RadioListTile<ActivityLevel>(
                  value: a,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.label),
                  subtitle: Text(a.hint),
                ),
            ],
          ),
        ),
        const _Label('Exercise experience'),
        ChoiceChips<Experience>(
          values: Experience.values,
          selected: p.experience,
          label: (e) => e.label,
          onChanged: (v) => onChanged(p.copyWith(experience: v)),
        ),
      ],
    );
  }
}

class ScheduleSection extends StatelessWidget {
  const ScheduleSection({super.key, required this.profile, required this.onChanged});
  final Profile profile;
  final ProfileChanged onChanged;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Label(
          'Which days could you work out?',
          hint: 'Pick any. We plan 2–3 strength days and keep rest days between them.',
        ),
        MultiChips<int>(
          values: const [1, 2, 3, 4, 5, 6, 7],
          selected: p.workoutDays,
          label: weekdayShort,
          onChanged: (v) => onChanged(p.copyWith(workoutDays: v)),
        ),
        const _Label('Preferred workout length'),
        ChoiceChips<int>(
          values: const [15, 20, 30, 40],
          selected: p.sessionMinutes,
          label: (m) => '$m min',
          onChanged: (v) => onChanged(p.copyWith(sessionMinutes: v)),
        ),
      ],
    );
  }
}

class EquipmentSection extends StatelessWidget {
  const EquipmentSection({super.key, required this.profile, required this.onChanged});
  final Profile profile;
  final ProfileChanged onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Label('What do you have at home?', hint: 'Every exercise has an equipment-free option. No gym needed.'),
      MultiChips<Equipment>(
        values: Equipment.values,
        selected: profile.equipment,
        label: (e) => e.label,
        onChanged: (v) => onChanged(profile.copyWith(equipment: v)),
      ),
    ],
  );
}

class GoalsSection extends StatelessWidget {
  const GoalsSection({super.key, required this.profile, required this.onChanged});
  final Profile profile;
  final ProfileChanged onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Label('What would you like to work on?', hint: 'Choose as many as you like.'),
      MultiChips<Goal>(
        values: Goal.values,
        selected: profile.goals,
        label: (g) => g.label,
        onChanged: (v) => onChanged(profile.copyWith(goals: v)),
      ),
    ],
  );
}

class FoodSection extends StatelessWidget {
  const FoodSection({super.key, required this.profile, required this.onChanged});
  final Profile profile;
  final ProfileChanged onChanged;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Label('Dietary profile', hint: 'You can switch anytime.'),
        RadioGroup<Diet>(
          groupValue: p.diet,
          onChanged: (v) => onChanged(p.copyWith(diet: v)),
          child: Column(
            children: [
              for (final d in Diet.values)
                RadioListTile<Diet>(value: d, contentPadding: EdgeInsets.zero, title: Text(d.label), subtitle: Text(d.hint)),
            ],
          ),
        ),
        if (p.diet == Diet.pescatarian)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('I eat dairy'),
            subtitle: const Text('Turn off if you avoid milk, yogurt and cheese.'),
            value: p.eatsDairy,
            onChanged: (v) => onChanged(p.copyWith(eatsDairy: v)),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Lactose intolerant'),
          subtitle: const Text('We suggest lactose-free or soy swaps.'),
          value: p.lactoseIntolerant,
          onChanged: (v) => onChanged(p.copyWith(lactoseIntolerant: v)),
        ),
        const _Label('Food allergies'),
        MultiChips<Allergen>(
          values: Allergen.values,
          selected: p.allergies,
          label: (a) => a.label,
          onChanged: (v) => onChanged(p.copyWith(allergies: v)),
        ),
        const _Label('Food sensitivities', hint: 'Foods that don\'t sit well. Separate with commas.'),
        TextFormField(
          initialValue: p.sensitivities,
          decoration: const InputDecoration(hintText: 'e.g. spicy food, beans'),
          onChanged: (v) => onChanged(p.copyWith(sensitivities: v)),
        ),
        const _Label('Disliked ingredients', hint: 'Meals with these are hidden. Separate with commas.'),
        TextFormField(
          initialValue: p.dislikes.join(', '),
          decoration: const InputDecoration(hintText: 'e.g. ampalaya, avocado'),
          onChanged: (v) => onChanged(
            p.copyWith(
              dislikes: [
                for (final s in v.split(','))
                  if (s.trim().isNotEmpty) s.trim(),
              ],
            ),
          ),
        ),
        const _Label('Food budget'),
        ChoiceChips<Budget>(
          values: Budget.values,
          selected: p.budget,
          label: (b) => b.label,
          onChanged: (v) => onChanged(p.copyWith(budget: v)),
        ),
      ],
    );
  }
}

class LimitsSection extends StatelessWidget {
  const LimitsSection({super.key, required this.profile, required this.onChanged, this.showExercises = false});
  final Profile profile;
  final ProfileChanged onChanged;
  final bool showExercises;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final strength = [
      for (final m in Library.all)
        if (m.sets > 1 || m.reps != '10') m,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Label(
          'Anything you\'d like to avoid?',
          hint: 'Exercises with these positions are swapped for comfortable alternatives.',
        ),
        MultiChips<Avoid>(
          values: Avoid.values,
          selected: p.avoid,
          label: (a) => a.label,
          onChanged: (v) => onChanged(p.copyWith(avoid: v)),
        ),
        const _Label('Other limitations or notes', hint: 'For your own reference, e.g. an old injury.'),
        TextFormField(
          initialValue: p.limitationsNote,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Optional'),
          onChanged: (v) => onChanged(p.copyWith(limitationsNote: v)),
        ),
        if (showExercises) ...[
          const _Label('Specific exercises to never suggest'),
          MultiChips<String>(
            values: [for (final m in strength) m.id],
            selected: p.avoidExercises,
            label: (id) => Library.get(id).name,
            onChanged: (v) => onChanged(p.copyWith(avoidExercises: v)),
          ),
        ],
      ],
    );
  }
}
