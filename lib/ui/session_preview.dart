import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../content/movement.dart';
import '../content/pose.dart';
import '../core/util.dart';
import '../logic/planner.dart';
import 'widgets.dart';

/// A compact row for one movement with a small animated demo.
class MovementRow extends StatelessWidget {
  const MovementRow({super.key, required this.movement, this.subtitle, this.trailing, this.onTap, this.animate = false});
  final Movement movement;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap ?? () => context.push('/exercise/${movement.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            DemoView(movement.demo, size: 56, playing: animate),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movement.name, style: t.titleSmall),
                  Text(
                    subtitle ?? movement.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class SessionPreview extends StatelessWidget {
  const SessionPreview({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget block(String title, List<PlannedItem> items, int seconds) {
      if (items.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Tile(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: t.titleSmall)),
                  Text('~${(seconds / 60).ceil()} min', style: t.labelMedium),
                ],
              ),
              const Gap(4),
              for (final i in items)
                MovementRow(
                  movement: i.movement,
                  subtitle: [
                    i.doseLabel,
                    if (i.dose.seconds == null && i.dose.rest > 0) 'rest ${i.dose.rest}s',
                    if (i.swappedFrom != null) 'swapped for comfort/equipment',
                  ].join(' · '),
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Pill('About ${session.estimateMinutes} min', icon: Icons.timer_outlined),
            Pill('RPE ${session.rpeLow}–${session.rpeHigh}', icon: Icons.speed),
            if (!session.recoveryOnly) Pill(session.intensity.label, icon: Icons.tune),
          ],
        ),
        const Gap(12),
        for (final n in session.notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InfoNote(n, icon: Icons.tune),
          ),
        block(
          session.recoveryOnly ? 'Recovery routine' : 'Warm-up · ${session.warmupStyle.label}',
          session.warmup,
          session.warmupSeconds,
        ),
        block(session.recoveryOnly ? 'Gentle options' : 'Main workout', session.main, session.mainSeconds),
        block('Cool-down', session.cooldown, session.cooldownSeconds),
        if (session.main.isEmpty && !session.recoveryOnly) Text('Rest day. ${fmtShort(DateTime.now())}', style: t.bodyMedium),
      ],
    );
  }
}
