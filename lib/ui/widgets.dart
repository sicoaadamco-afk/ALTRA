import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';

/// Centres content with a comfortable reading width on large screens.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.maxWidth = 980,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 32),
  });
  final List<Widget> children;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => ListView(
    padding: padding,
    children: [
      Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    ],
  );
}

class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size);
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.subtitle});
  final String text;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: t.titleLarge),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A rounded card with padding.
class Tile extends StatelessWidget {
  const Tile({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.border = true,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsets padding;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color ?? scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: border ? BorderSide(color: scheme.outlineVariant) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.icon, this.textColor});
  final String text;
  final Color? color;
  final Color? textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = color ?? scheme.surfaceContainerHigh;
    final fg = textColor ?? scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

Color modeColor(Mode m) => switch (m) {
  Mode.green => Palette.green,
  Mode.yellow => Palette.yellow,
  Mode.red => Palette.red,
};

IconData modeIcon(Mode m) => switch (m) {
  Mode.green => Icons.check_circle_outline,
  Mode.yellow => Icons.wb_twilight,
  Mode.red => Icons.spa_outlined,
};

class ModeBadge extends StatelessWidget {
  const ModeBadge(this.mode, {super.key, this.large = false});
  final Mode mode;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = modeColor(mode);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 14 : 10, vertical: large ? 8 : 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(modeIcon(mode), size: large ? 20 : 14, color: c),
          const SizedBox(width: 6),
          Text(
            '${mode.label} · ${mode.title}',
            style: (large ? Theme.of(context).textTheme.titleSmall : Theme.of(context).textTheme.labelMedium)?.copyWith(
              color: c,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class DayTypeIcon extends StatelessWidget {
  const DayTypeIcon(this.type, {super.key, this.size = 22});
  final DayType type;
  final double size;

  static IconData of(DayType t) => switch (t) {
    DayType.upper => Icons.fitness_center,
    DayType.lower => Icons.directions_walk,
    DayType.full => Icons.sports_mma_outlined,
    DayType.cardio => Icons.favorite_border,
    DayType.mobility => Icons.self_improvement,
    DayType.walk => Icons.hiking,
    DayType.rest => Icons.bedtime_outlined,
  };

  @override
  Widget build(BuildContext context) => Icon(of(type), size: size);
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.icon, this.hint, this.color});
  final String label;
  final String value;
  final String? hint;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Tile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: color ?? scheme.primary), const SizedBox(width: 6)],
              Expanded(
                child: Text(
                  label,
                  style: t.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: t.headlineSmall?.copyWith(fontFamily: AppTheme.body, fontWeight: FontWeight.w800),
          ),
          if (hint != null) Text(hint!, style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Lays out children in a responsive grid of equal columns.
class Grid extends StatelessWidget {
  const Grid({super.key, required this.children, this.minWidth = 160, this.spacing = 12});
  final List<Widget> children;
  final double minWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = math.max(1, (c.maxWidth + spacing) ~/ (minWidth + spacing));
      final w = (c.maxWidth - spacing * (cols - 1)) / cols;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [for (final ch in children) SizedBox(width: w, child: ch)],
      );
    },
  );
}

class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline, this.color, this.title});
  final String text;
  final String? title;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) Text(title!, style: Theme.of(context).textTheme.titleSmall),
                Text(text, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Bullets extends StatelessWidget {
  const Bullets(this.items, {super.key, this.numbered = false, this.icon});
  final List<String> items;
  final bool numbered;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 26,
                  child: numbered
                      ? CircleAvatar(
                          radius: 10,
                          backgroundColor: scheme.primaryContainer,
                          child: Text('${i + 1}', style: t.labelSmall?.copyWith(fontWeight: FontWeight.w800)),
                        )
                      : Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Icon(icon ?? Icons.circle, size: icon == null ? 7 : 16, color: scheme.primary),
                        ),
                ),
                Expanded(child: Text(items[i], style: t.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Single-choice chips.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({super.key, required this.values, required this.selected, required this.label, required this.onChanged});
  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final v in values) ChoiceChip(label: Text(label(v)), selected: v == selected, onSelected: (_) => onChanged(v)),
    ],
  );
}

/// Multi-choice chips.
class MultiChips<T> extends StatelessWidget {
  const MultiChips({super.key, required this.values, required this.selected, required this.label, required this.onChanged});
  final List<T> values;
  final Set<T> selected;
  final String Function(T) label;
  final ValueChanged<Set<T>> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final v in values)
        FilterChip(
          label: Text(label(v)),
          selected: selected.contains(v),
          onSelected: (on) => onChanged(on ? {...selected, v} : ({...selected}..remove(v))),
        ),
    ],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.text, this.action});
  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 40, color: scheme.primary.withValues(alpha: 0.7)),
          const SizedBox(height: 10),
          Text(title, style: t.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            text,
            style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

/// A countdown ring with the remaining time in the middle.
class CountdownRing extends StatelessWidget {
  const CountdownRing({super.key, required this.progress, required this.label, this.size = 150, this.color, this.caption});
  final double progress;
  final String label;
  final String? caption;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: progress.clamp(0, 1),
              strokeWidth: size * 0.07,
              strokeCap: StrokeCap.round,
              backgroundColor: scheme.surfaceContainerHigh,
              color: color ?? scheme.secondary,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (caption != null) Text(caption!, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ],
      ),
    );
  }
}

/// Expanding circle that paces slow breathing: in for 4, out for 6.
class BreathingPacer extends StatefulWidget {
  const BreathingPacer({super.key, this.size = 150, this.inSeconds = 4, this.outSeconds = 6});
  final double size;
  final int inSeconds, outSeconds;

  @override
  State<BreathingPacer> createState() => _BreathingPacerState();
}

class _BreathingPacerState extends State<BreathingPacer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.inSeconds + widget.outSeconds),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = (widget.inSeconds + widget.outSeconds).toDouble();
    final split = widget.inSeconds / total;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final breathingIn = t < split;
        final phase = breathingIn ? t / split : (t - split) / (1 - split);
        final scale = breathingIn ? Curves.easeInOut.transform(phase) : 1 - Curves.easeInOut.transform(phase);
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Center(
            child: Container(
              width: widget.size * (0.45 + 0.55 * scale),
              height: widget.size * (0.45 + 0.55 * scale),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.primary.withValues(alpha: 0.18 + 0.2 * scale),
              ),
              alignment: Alignment.center,
              child: Text(breathingIn ? 'Breathe in' : 'Breathe out', style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
        );
      },
    );
  }
}

/// Labeled 1..n scale as tappable segments.
class ScalePicker extends StatelessWidget {
  const ScalePicker({
    super.key,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    this.labels,
    this.colorFor,
  });
  final int min, max;
  final int? value;
  final ValueChanged<int> onChanged;
  final Map<int, String>? labels;
  final Color Function(int)? colorFor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var v = min; v <= max; v++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Semantics(
                    button: true,
                    selected: v == value,
                    label: '$v',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onChanged(v),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: v == value ? (colorFor?.call(v) ?? scheme.primary) : scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$v',
                          style: TextStyle(fontWeight: FontWeight.w800, color: v == value ? Colors.white : scheme.onSurface),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (labels != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final l in labels!.values)
                  Text(l, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
      ],
    );
  }
}

Future<bool> confirm(BuildContext context, String title, String body, {String yes = 'Yes', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));

const rpeLabels = {
  1: 'Very easy',
  2: 'Easy',
  3: 'Comfortable',
  4: 'Moderate',
  5: 'Somewhat hard',
  6: 'Hard',
  7: 'Very hard',
  8: 'Very, very hard',
  9: 'Almost max',
  10: 'Max effort',
};
