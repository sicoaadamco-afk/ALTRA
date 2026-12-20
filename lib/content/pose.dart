import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A body position for the animated demonstrations, described by joint
/// angles (degrees) so limbs keep their length while animating.
///
/// Angles are screen rotations measured from "pointing straight down",
/// positive toward +x. [d] is the direction from neck to pelvis
/// (0 = standing, 90 = lying on the back with the head on the left,
/// -90 = face down with the head on the right). Limb angles are relative to
/// that body axis: arms and thighs 0 = along the body, +90 = toward the front
/// (the figure faces right in side view). Elbows and knees are relative to
/// the upper segment.
class Pose {
  const Pose({
    this.d = 0,
    this.aL = -4,
    this.eL = 0,
    this.aR = 4,
    this.eR = 0,
    this.lL = 0,
    this.kL = 0,
    this.lR = 0,
    this.kR = 0,
    this.reachL = 1,
    this.reachR = 1,
    this.dx = 0,
    this.lift = 0,
    this.head = 0,
  });

  final double d, aL, eL, aR, eR, lL, kL, lR, kR;

  /// Arm length factor, for arms pointing toward the viewer (front view).
  final double reachL, reachR;

  /// Horizontal shift after placement (steps), and heel lift (calf raises).
  final double dx, lift;

  /// Head tilt, degrees (neck mobility).
  final double head;

  Pose copyWith({
    double? d,
    double? aL,
    double? eL,
    double? aR,
    double? eR,
    double? lL,
    double? kL,
    double? lR,
    double? kR,
    double? reachL,
    double? reachR,
    double? dx,
    double? lift,
    double? head,
  }) => Pose(
    d: d ?? this.d,
    aL: aL ?? this.aL,
    eL: eL ?? this.eL,
    aR: aR ?? this.aR,
    eR: eR ?? this.eR,
    lL: lL ?? this.lL,
    kL: kL ?? this.kL,
    lR: lR ?? this.lR,
    kR: kR ?? this.kR,
    reachL: reachL ?? this.reachL,
    reachR: reachR ?? this.reachR,
    dx: dx ?? this.dx,
    lift: lift ?? this.lift,
    head: head ?? this.head,
  );

  /// Both arms set the same (side view).
  Pose arms(double a, double e) => copyWith(aL: a - 3, eL: e, aR: a + 3, eR: e);

  static Pose lerp(Pose a, Pose b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return Pose(
      d: l(a.d, b.d),
      aL: l(a.aL, b.aL),
      eL: l(a.eL, b.eL),
      aR: l(a.aR, b.aR),
      eR: l(a.eR, b.eR),
      lL: l(a.lL, b.lL),
      kL: l(a.kL, b.kL),
      lR: l(a.lR, b.lR),
      kR: l(a.kR, b.kR),
      reachL: l(a.reachL, b.reachL),
      reachR: l(a.reachR, b.reachR),
      dx: l(a.dx, b.dx),
      lift: l(a.lift, b.lift),
      head: l(a.head, b.head),
    );
  }
}

enum View { side, front }

enum Anchor { feet, hands, pelvis, head }

enum Prop { wall, boxHands, boxSeat, boxShins, dumbbells, bandFront, bandBetween, bandFeet, mat }

/// An animated demonstration: a loop through [frames].
class Demo {
  const Demo(this.frames, {this.view = View.side, this.anchor = Anchor.feet, this.props = const {}, this.seconds = 2.4});

  final List<Pose> frames;
  final View view;
  final Anchor anchor;
  final Set<Prop> props;

  /// Seconds for one full loop.
  final double seconds;

  /// A held position that gently "breathes".
  factory Demo.hold(Pose p, {View view = View.side, Anchor anchor = Anchor.feet, Set<Prop> props = const {}}) => Demo(
    [p, p.copyWith(d: p.d + 1.5, lift: p.lift)],
    view: view,
    anchor: anchor,
    props: props,
    seconds: 4,
  );
}

// ---------------------------------------------------------------------------
// Geometry
// ---------------------------------------------------------------------------

const _torso = 27.0, _upper = 13.0, _fore = 12.0, _thigh = 17.0, _shin = 17.0;
const _headR = 6.0, _neckToHead = 9.0, _floor = 92.0;

Offset _dir(double deg) {
  final r = deg * math.pi / 180;
  return Offset(math.sin(r), math.cos(r));
}

class _Body {
  _Body(this.p);
  final Map<String, Offset> p;
  double shinL = 0, shinR = 0;

  _Body shift(Offset o) {
    final b = _Body({for (final e in p.entries) e.key: e.value + o});
    b.shinL = shinL;
    b.shinR = shinR;
    return b;
  }
}

_Body _solve(Pose s, View view) {
  const pelvis = Offset(0, 0);
  final up = _dir(s.d + 180);
  final neck = pelvis + up * _torso;
  final lateral = _dir(s.d + 90);
  final front = view == View.front;
  final shL = front ? neck - lateral * 7 : neck;
  final shR = front ? neck + lateral * 7 : neck;
  final hipL = front ? pelvis - lateral * 4.5 : pelvis;
  final hipR = front ? pelvis + lateral * 4.5 : pelvis;
  final head = neck + _dir(s.d + 180 + s.head) * _neckToHead;

  final uL = s.d + s.aL, fL = uL + s.eL;
  final uR = s.d + s.aR, fR = uR + s.eR;
  final elL = shL + _dir(uL) * _upper * s.reachL;
  final hL = elL + _dir(fL) * _fore * s.reachL;
  final elR = shR + _dir(uR) * _upper * s.reachR;
  final hR = elR + _dir(fR) * _fore * s.reachR;

  final tL = s.d + s.lL, sL = tL + s.kL;
  final tR = s.d + s.lR, sR = tR + s.kR;
  final knL = hipL + _dir(tL) * _thigh;
  final ftL = knL + _dir(sL) * _shin;
  final knR = hipR + _dir(tR) * _thigh;
  final ftR = knR + _dir(sR) * _shin;

  return _Body({
      'pelvis': pelvis,
      'neck': neck,
      'head': head,
      'shL': shL,
      'shR': shR,
      'hipL': hipL,
      'hipR': hipR,
      'elL': elL,
      'hL': hL,
      'elR': elR,
      'hR': hR,
      'knL': knL,
      'ftL': ftL,
      'knR': knR,
      'ftR': ftR,
    })
    ..shinL = sL
    ..shinR = sR;
}

double _lowest(_Body b) {
  var maxY = b.p['head']!.dy + _headR;
  for (final k in ['pelvis', 'neck', 'knL', 'knR', 'ftL', 'ftR', 'hL', 'hR', 'elL', 'elR']) {
    maxY = math.max(maxY, b.p[k]!.dy + 1.6);
  }
  return maxY;
}

Offset _anchorPoint(_Body b, Anchor a) => switch (a) {
  Anchor.feet => (b.p['ftL']! + b.p['ftR']!) / 2,
  Anchor.hands => (b.p['hL']! + b.p['hR']!) / 2,
  Anchor.pelvis => b.p['pelvis']!,
  Anchor.head => b.p['head']!,
};

/// Places bodies in the 100×100 box: grounded on the floor, horizontally
/// fixed by the demo's anchor so the figure does not slide.
class _Layout {
  _Layout(this.demo) {
    final first = _solve(demo.frames.first, demo.view);
    var minX = double.infinity, maxX = -double.infinity;
    for (final o in first.p.values) {
      minX = math.min(minX, o.dx);
      maxX = math.max(maxX, o.dx);
    }
    final centerShift = 50 - (minX + maxX) / 2;
    anchorX = _anchorPoint(first, demo.anchor).dx + centerShift;
    // Props that stay put are measured on fixed frames.
    final a = place(demo.frames.first);
    final last = place(demo.frames.length > 1 ? demo.frames[1] : demo.frames.first);
    final hands = [a.p['hL']!, a.p['hR']!];
    wallX = hands.map((h) => h.dx).reduce(math.max) + 2.2;
    handBox = Rect.fromLTRB(
      hands.map((h) => h.dx).reduce(math.min) - 8,
      hands.map((h) => h.dy).reduce(math.max) + 1.5,
      hands.map((h) => h.dx).reduce(math.max) + 6,
      _floor,
    );
    final seat = last.p['pelvis']!;
    seatBox = Rect.fromLTRB(seat.dx - 14, seat.dy + 3, seat.dx + 4, _floor);
    final shin = Offset((last.p['ftL']!.dx + last.p['knL']!.dx) / 2, math.max(last.p['ftL']!.dy, last.p['ftR']!.dy));
    shinBox = Rect.fromLTRB(shin.dx - 12, shin.dy + 2.5, shin.dx + 14, _floor);
    bandAnchor = Offset(math.max(a.p['hL']!.dx, a.p['hR']!.dx) + 22, a.p['hR']!.dy);
  }

  final Demo demo;
  late final double anchorX;
  late final double wallX;
  late final Rect handBox, seatBox, shinBox;
  late final Offset bandAnchor;

  _Body place(Pose pose) {
    final b = _solve(pose, demo.view);
    final dy = _floor - _lowest(b) - pose.lift;
    final dx = anchorX - _anchorPoint(b, demo.anchor).dx + pose.dx;
    return b.shift(Offset(dx, dy));
  }
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

/// Looping animated stick-figure demonstration.
class DemoView extends StatefulWidget {
  const DemoView(this.demo, {super.key, this.size = 160, this.playing = true, this.background});

  final Demo demo;
  final double size;
  final bool playing;
  final Color? background;

  @override
  State<DemoView> createState() => _DemoViewState();
}

class _DemoViewState extends State<DemoView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.demo.seconds * 1000).round()),
  );
  late _Layout _layout = _Layout(widget.demo);

  @override
  void initState() {
    super.initState();
    if (widget.playing && widget.demo.frames.length > 1) _c.repeat();
  }

  @override
  void didUpdateWidget(DemoView old) {
    super.didUpdateWidget(old);
    if (old.demo != widget.demo) {
      _layout = _Layout(widget.demo);
      _c.duration = Duration(milliseconds: (widget.demo.seconds * 1000).round());
    }
    final animate = widget.playing && widget.demo.frames.length > 1;
    if (animate && !_c.isAnimating) _c.repeat();
    if (!animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduce = MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: 'Animated demonstration',
      image: true,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.background ?? scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(widget.size * 0.12),
        ),
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _DemoPainter(
                layout: _layout,
                pose: reduce ? widget.demo.frames.first : _poseAt(_c.value),
                ink: scheme.onSurface,
                far: scheme.onSurface.withValues(alpha: 0.42),
                accent: Theme.of(context).brightness == Brightness.dark ? const Color(0xFFDB9576) : const Color(0xFFC0714F),
                prop: scheme.primary.withValues(alpha: 0.55),
                floor: scheme.outline.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Pose _poseAt(double t) {
    final frames = widget.demo.frames;
    if (frames.length == 1) return frames.first;
    final n = frames.length;
    final pos = t * n;
    final i = pos.floor() % n;
    final local = pos - pos.floor();
    // Hold briefly at each key frame, ease between.
    final eased = Curves.easeInOut.transform(((local - 0.15) / 0.7).clamp(0.0, 1.0));
    return Pose.lerp(frames[i], frames[(i + 1) % n], eased);
  }
}

class _DemoPainter extends CustomPainter {
  _DemoPainter({
    required this.layout,
    required this.pose,
    required this.ink,
    required this.far,
    required this.accent,
    required this.prop,
    required this.floor,
  });

  final _Layout layout;
  final Pose pose;
  final Color ink, far, accent, prop, floor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s, s);
    final demo = layout.demo;
    final b = layout.place(pose);
    final p = b.p;

    Paint line(Color c, double w) => Paint()
      ..color = c
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final propFill = Paint()..color = prop.withValues(alpha: 0.25);
    final propLine = line(prop, 1.4);

    // Floor / mat.
    if (demo.props.contains(Prop.mat)) {
      final r = RRect.fromRectAndRadius(const Rect.fromLTRB(8, _floor, 92, _floor + 3), const Radius.circular(1.5));
      canvas.drawRRect(r, Paint()..color = accent.withValues(alpha: 0.28));
    }
    canvas.drawLine(const Offset(4, _floor + 0.2), const Offset(96, _floor + 0.2), line(floor, 1));

    if (demo.props.contains(Prop.wall)) {
      final x = layout.wallX;
      canvas.drawRect(Rect.fromLTRB(x, 6, x + 4, _floor), propFill);
      canvas.drawLine(Offset(x, 6), Offset(x, _floor), propLine);
    }
    for (final (prop, rect) in [
      (Prop.boxHands, layout.handBox),
      (Prop.boxSeat, layout.seatBox),
      (Prop.boxShins, layout.shinBox),
    ]) {
      if (!demo.props.contains(prop)) continue;
      final r = RRect.fromRectAndRadius(rect, const Radius.circular(2));
      canvas.drawRRect(r, propFill);
      canvas.drawRRect(r, propLine);
    }

    final band = line(accent, 1.1);
    if (demo.props.contains(Prop.bandFront)) {
      canvas.drawLine(p['hR']!, layout.bandAnchor, band);
      canvas.drawLine(p['hL']!, layout.bandAnchor, band);
      canvas.drawCircle(layout.bandAnchor, 1.6, Paint()..color = accent);
    }
    if (demo.props.contains(Prop.bandBetween)) canvas.drawLine(p['hL']!, p['hR']!, band);
    if (demo.props.contains(Prop.bandFeet)) {
      canvas.drawLine(p['hR']!, p['ftR']!, band);
      canvas.drawLine(p['hL']!, p['ftL']!, band);
    }

    final front = demo.view == View.front;
    final farInk = front ? ink : far;
    const w = 3.4;

    void limb(String a, String b2, String c, Color color) {
      final path = Path()
        ..moveTo(p[a]!.dx, p[a]!.dy)
        ..lineTo(p[b2]!.dx, p[b2]!.dy)
        ..lineTo(p[c]!.dx, p[c]!.dy);
      canvas.drawPath(path, line(color, w));
    }

    void foot(String ankle, double shinAngle, Color color, {required bool right}) {
      final a = p[ankle]!;
      Offset toe;
      if (front) {
        toe = a + Offset(right ? 3 : -3, 0);
      } else if (pose.lift > 0.3 && a.dy > _floor - pose.lift - 1) {
        toe = Offset(a.dx + math.sqrt(math.max(0, 25 - pose.lift * pose.lift)), _floor);
      } else {
        toe = a + _dir(shinAngle + 90) * 5;
      }
      canvas.drawLine(a, toe, line(color, w * 0.8));
    }

    // Far side first.
    limb('hipL', 'knL', 'ftL', farInk);
    foot('ftL', b.shinL, farInk, right: false);
    limb('shL', 'elL', 'hL', farInk);

    // Torso, shoulders and hips.
    canvas.drawLine(p['neck']!, p['pelvis']!, line(ink, w + 0.6));
    if (front) {
      canvas.drawLine(p['shL']!, p['shR']!, line(ink, w));
      canvas.drawLine(p['hipL']!, p['hipR']!, line(ink, w));
    }
    canvas.drawCircle(p['head']!, _headR, Paint()..color = ink);

    limb('hipR', 'knR', 'ftR', ink);
    foot('ftR', b.shinR, ink, right: true);
    limb('shR', 'elR', 'hR', ink);

    if (demo.props.contains(Prop.dumbbells)) {
      for (final (h, e, c) in [('hL', 'elL', farInk), ('hR', 'elR', accent)]) {
        final dir = p[h]! - p[e]!;
        final len = dir.distance == 0 ? 1.0 : dir.distance;
        final n = Offset(-dir.dy / len, dir.dx / len) * 3.2;
        canvas.drawLine(p[h]! - n, p[h]! + n, line(c, 2.6));
      }
    }
  }

  @override
  bool shouldRepaint(_DemoPainter old) => true;
}
