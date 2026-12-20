import 'pose.dart';

/// Named positions and demonstrations used across the libraries.
class P {
  P._();

  // Standing.
  static const stand = Pose();
  static const standFront = Pose(aL: -8, aR: 8, lL: -3, lR: 3);
  static const handsHips = Pose(aL: 18, eL: 100, aR: 22, eR: 100);
  static const handsHipsFront = Pose(aL: -35, eL: 110, aR: 35, eR: -110, lL: -3, lR: 3);

  // Squats.
  static final squatTop = const Pose(d: -5, lL: 3, lR: 5).arms(90, 0);
  static final squatBottom = const Pose(d: -35, lL: 120, kL: -100, lR: 122, kR: -102).arms(118, 0);
  static final quarterSquat = const Pose(d: -15, lL: 55, kL: -55, lR: 57, kR: -57).arms(100, 0);

  // Lying on the back (head left).
  static final supineKnees = const Pose(d: 90, lL: 45, kL: -90, lR: 47, kR: -92).arms(0, 0);
  static final bridgeUp = const Pose(d: 112, lL: -5, kL: -95, lR: -3, kR: -97).arms(-27, 0);
  static const deadBugA = Pose(d: 90, aL: 88, aR: 92, lL: 90, kL: -90, lR: 92, kR: -92);
  static final deadBugB = deadBugA.copyWith(aR: 176, lL: 28, kL: 0);
  static final supineFlat = const Pose(d: 90).arms(0, 0);
  static final legsOnChair = const Pose(d: 90, lL: 90, kL: -90, lR: 92, kR: -92).arms(0, 0);
  static final figureFour = const Pose(d: 90, lL: 45, kL: -90, lR: 75, kR: -118).arms(0, 0);

  // Hands and knees.
  static const quad = Pose(d: -73, aL: 71, aR: 75, lL: 73, kL: -90, lR: 75, kR: -92);
  static final birdDog = quad.copyWith(aR: 158, lL: -22, kL: 0);
  static final plankKnees = const Pose(d: -73, lL: 0, kL: -27, lR: 0, kR: -27).arms(73, 90);

  // Push-ups.
  static final wallPushA = const Pose(d: -22).arms(102, 0);
  static final wallPushB = const Pose(d: -34).arms(9, 135);
  static final inclineA = const Pose(d: -55).arms(55, 0);
  static final inclineB = const Pose(d: -66).arms(-30, 125);
  static final kneePushA = const Pose(d: -58, kL: -42, kR: -42).arms(58, 0);
  static final kneePushB = const Pose(d: -74, kL: -26, kR: -26).arms(-30, 120);

  // Walking.
  static const walkA = Pose(lL: -24, kL: -6, lR: 24, kR: -4, aL: 24, eL: 30, aR: -22, eR: 30);
  static const walkB = Pose(lL: 24, kL: -4, lR: -24, kR: -6, aL: -22, eL: 30, aR: 24, eR: 30);

  // Muay Thai (side view, lead side nearest).
  static const stance = Pose(d: -4, lR: 20, kR: -10, lL: -18, kL: -4, aL: 55, eL: 150, aR: 62, eR: 140);
  static final jab = stance.copyWith(aR: 94, eR: 0, d: -7);
  static final cross = stance.copyWith(aL: 96, eL: 0, d: -12, lL: -22, kL: 0);
  static final knee = stance.copyWith(d: 6, lL: 100, kL: -120, aL: 60, eL: 40, aR: 62, eR: 40);
  static const guardFront = Pose(aL: -20, eL: 180, aR: 20, eR: -180, lL: -10, lR: 10);

  // Seated.
  static final seated = const Pose(lL: 90, kL: -160, lR: 92, kR: -158).arms(20, 70);
  static final seatedReach = const Pose(d: -25, lL: 115, kL: 0, lR: 160, kR: -90).arms(85, 0);
}

class Demos {
  Demos._();

  static final chairSquat = Demo([P.squatTop, P.squatBottom], props: {Prop.boxSeat}, seconds: 3);
  static final squat = Demo([P.squatTop, P.squatBottom], seconds: 2.8);
  static final quarterSquat = Demo([P.squatTop, P.quarterSquat], seconds: 2.2);
  static final bridge = Demo([P.supineKnees, P.bridgeUp], anchor: Anchor.head, props: {Prop.mat}, seconds: 3);
  static final deadBug = Demo([P.deadBugA, P.deadBugB], anchor: Anchor.head, props: {Prop.mat}, seconds: 3.2);
  static final birdDog = Demo([P.quad, P.birdDog], anchor: Anchor.hands, props: {Prop.mat}, seconds: 3.4);
  static final plankKnees = Demo.hold(P.plankKnees, anchor: Anchor.hands, props: {Prop.mat});
  static final sidePlank = Demo.hold(
    const Pose(d: -75, aL: 75, eL: 90, aR: 0, eR: 0, kL: -20, kR: -20),
    view: View.front,
    anchor: Anchor.feet,
    props: {Prop.mat},
  );
  static final wallPush = Demo([P.wallPushA, P.wallPushB], anchor: Anchor.hands, props: {Prop.wall}, seconds: 2.8);
  static final inclinePush = Demo([P.inclineA, P.inclineB], anchor: Anchor.hands, props: {Prop.boxHands}, seconds: 2.8);
  static final kneePush = Demo([P.kneePushA, P.kneePushB], anchor: Anchor.hands, props: {Prop.mat}, seconds: 2.8);
  static final wallAngel = Demo(
    const [Pose(aL: -88, eL: -90, aR: 88, eR: 90, lL: -3, lR: 3), Pose(aL: -160, eL: -20, aR: 160, eR: 20, lL: -3, lR: 3)],
    view: View.front,
    seconds: 3.4,
  );
  static final shoulderCircles = Demo(
    const [
      P.standFront,
      Pose(aL: -16, eL: -12, aR: 16, eR: 12, lL: -3, lR: 3),
      Pose(aL: -10, eL: 8, aR: 10, eR: -8, lL: -3, lR: 3),
    ],
    view: View.front,
    seconds: 2.4,
  );
  static final march = Demo(
    const [
      Pose(aL: 10, eL: 40, aR: -10, eR: 40),
      Pose(lR: 75, kR: -85, aL: 30, eL: 70, aR: -25, eR: 40),
      Pose(aL: -10, eL: 40, aR: 10, eR: 40),
      Pose(lL: 75, kL: -85, aR: 30, eR: 70, aL: -25, eL: 40),
    ],
    anchor: Anchor.pelvis,
    seconds: 2.4,
  );
  static final kneeRaise = Demo(
    [P.handsHips, P.handsHips.copyWith(lR: 90, kR: -90), P.handsHips, P.handsHips.copyWith(lL: 90, kL: -90)],
    anchor: Anchor.pelvis,
    seconds: 3.6,
  );
  static final torsoRotation = Demo(
    const [Pose(aL: 30, eL: 10, aR: 60, eR: 10, lL: -4, lR: 4), Pose(aL: -60, eL: -10, aR: -30, eR: -10, lL: -4, lR: 4)],
    view: View.front,
    seconds: 3,
  );
  static final bandRow = Demo([P.stand.arms(85, 0), P.stand.arms(-35, 120)], props: {Prop.bandFront}, seconds: 2.8);
  static final dbRow = Demo(
    const [
      Pose(d: -75, lL: 80, kL: -10, lR: 80, kR: -10, aL: 75, aR: 77),
      Pose(d: -75, lL: 80, kL: -10, lR: 80, kR: -10, aL: 75, aR: -65, eR: 140),
    ],
    props: {Prop.boxHands},
    seconds: 2.8,
  );
  static final reverseFly = Demo(
    const [Pose(aL: -80, aR: 80, reachL: 0.15, reachR: 0.15, lL: -3, lR: 3), Pose(aL: -86, aR: 86, lL: -3, lR: 3)],
    view: View.front,
    props: {Prop.dumbbells},
    seconds: 3,
  );
  static final pullApart = Demo(
    const [Pose(aL: -90, aR: 90, reachL: 0.3, reachR: 0.3, lL: -3, lR: 3), Pose(aL: -90, aR: 90, lL: -3, lR: 3)],
    view: View.front,
    props: {Prop.bandBetween},
    seconds: 2.8,
  );
  static final chestOpener = Demo(
    const [Pose(aL: -90, aR: 90, reachL: 0.25, reachR: 0.25, lL: -3, lR: 3), Pose(aL: -100, aR: 100, lL: -3, lR: 3)],
    view: View.front,
    seconds: 3.4,
  );
  static final shoulderPress = Demo(
    const [Pose(aL: -85, eL: -95, aR: 85, eR: 95, lL: -3, lR: 3), Pose(aL: -165, eL: 0, aR: 165, eR: 0, lL: -3, lR: 3)],
    view: View.front,
    props: {Prop.dumbbells},
    seconds: 2.8,
  );
  static final lateralRaise = Demo(
    const [Pose(aL: -8, eL: -5, aR: 8, eR: 5, lL: -3, lR: 3), Pose(aL: -82, eL: -8, aR: 82, eR: 8, lL: -3, lR: 3)],
    view: View.front,
    props: {Prop.dumbbells},
    seconds: 2.8,
  );
  static final frontRaise = Demo([P.stand.arms(0, 0), P.stand.arms(85, 0)], props: {Prop.dumbbells}, seconds: 2.8);
  static final curl = Demo([P.stand.arms(2, 0), P.stand.arms(8, 135)], props: {Prop.dumbbells}, seconds: 2.6);
  static final tricepExt = Demo([P.stand.arms(165, 150), P.stand.arms(170, 5)], props: {Prop.dumbbells}, seconds: 2.8);
  static final pallof = Demo([P.stand.arms(20, 120), P.stand.arms(90, 0)], seconds: 3);
  static final lunge = Demo(
    [P.handsHips.copyWith(lR: 22, kR: -4, lL: -22), P.handsHips.copyWith(d: -3, lR: 85, kR: -88, lL: -15, kL: -72)],
    anchor: Anchor.pelvis,
    seconds: 3,
  );
  static final calfRaise = Demo([P.stand.arms(95, 0), P.stand.arms(95, 0).copyWith(lift: 4)], props: {Prop.wall}, seconds: 2.2);
  static final sideLegRaise = Demo(
    [P.handsHipsFront, P.handsHipsFront.copyWith(lR: 32)],
    view: View.front,
    anchor: Anchor.pelvis,
    seconds: 2.8,
  );
  static final walk = Demo([P.walkA, P.walkB], anchor: Anchor.pelvis, seconds: 1.4);
  static final slowWalk = Demo([P.walkA, P.walkB], anchor: Anchor.pelvis, seconds: 2.6);
  static final stepTouch = Demo(
    const [
      Pose(aL: -20, eL: 30, aR: 20, eR: -30, lL: -3, lR: 3, dx: -4),
      Pose(aL: -40, eL: 20, aR: 40, eR: -20, lL: -4, lR: 18, dx: 0),
      Pose(aL: -20, eL: 30, aR: 20, eR: -30, lL: -3, lR: 3, dx: 4),
      Pose(aL: -40, eL: 20, aR: 40, eR: -20, lL: -18, lR: 4, dx: 0),
    ],
    view: View.front,
    anchor: Anchor.pelvis,
    seconds: 2.4,
  );

  // Muay Thai.
  static final stance = Demo.hold(P.stance);
  static final guardFront = Demo.hold(P.guardFront, view: View.front);
  static final stepForwardBack = Demo(
    [P.stance, P.stance.copyWith(lR: 32, kR: -6, dx: 2), P.stance.copyWith(dx: 6), P.stance.copyWith(lL: -30, kL: -2, dx: 4)],
    anchor: Anchor.pelvis,
    seconds: 3.4,
  );
  static final sideStep = Demo(
    [
      P.guardFront.copyWith(dx: -4),
      P.guardFront.copyWith(lR: 20, lL: -4, dx: 0),
      P.guardFront.copyWith(dx: 4),
      P.guardFront.copyWith(lL: -20, lR: 4, dx: 0),
    ],
    view: View.front,
    anchor: Anchor.pelvis,
    seconds: 3.2,
  );
  static final weightShift = Demo(
    [P.stance, P.stance.copyWith(d: -12, dx: 2), P.stance, P.stance.copyWith(d: 4, dx: -2)],
    anchor: Anchor.pelvis,
    seconds: 3.6,
  );
  static final jab = Demo([P.stance, P.jab], seconds: 1.8);
  static final cross = Demo([P.stance, P.cross], seconds: 2);
  static final shadowbox = Demo([P.stance, P.jab, P.stance, P.cross], seconds: 3.2);
  static final combo = Demo([P.stance, P.jab, P.cross, P.stance], seconds: 2.6);
  static final knee = Demo([P.stance, P.knee], seconds: 2.4);
  static final hipOpen = Demo(
    [P.handsHipsFront, P.handsHipsFront.copyWith(lR: 45, kR: -70)],
    view: View.front,
    anchor: Anchor.pelvis,
    seconds: 3.2,
  );
  static final balance = Demo.hold(P.handsHips.copyWith(lR: 70, kR: -80), anchor: Anchor.feet);
  static final coordination = Demo(
    [P.stance, P.jab.copyWith(dx: 3, lR: 30), P.stance.copyWith(dx: 3), P.cross.copyWith(dx: 3), P.stance],
    anchor: Anchor.pelvis,
    seconds: 3.4,
  );
  static final guardHold = Demo.hold(P.stance);

  // Warm-up extras.
  static final armSwing = Demo(const [
    Pose(aL: 70, eL: 10, aR: -40, eR: 10),
    Pose(aL: -40, eL: 10, aR: 70, eR: 10),
  ], seconds: 1.8);
  static final armCircles = Demo(
    const [
      Pose(aL: -80, aR: 80, lL: -3, lR: 3),
      Pose(aL: -95, eL: -15, aR: 95, eR: 15, lL: -3, lR: 3),
      Pose(aL: -100, aR: 100, lL: -3, lR: 3),
      Pose(aL: -90, eL: 15, aR: 90, eR: -15, lL: -3, lR: 3),
    ],
    view: View.front,
    seconds: 1.6,
  );
  static final sideSteps = Demo(
    const [
      Pose(aL: -8, aR: 8, lL: -3, lR: 3, dx: -5),
      Pose(aL: -14, aR: 14, lL: -14, lR: 14, dx: 0),
      Pose(aL: -8, aR: 8, lL: -3, lR: 3, dx: 5),
      Pose(aL: -14, aR: 14, lL: -14, lR: 14, dx: 0),
    ],
    view: View.front,
    anchor: Anchor.pelvis,
    seconds: 3,
  );
  static final ankleCircle = Demo(
    [P.handsHips.copyWith(lR: 25, kR: -5), P.handsHips.copyWith(lR: 20, kR: -18)],
    anchor: Anchor.pelvis,
    seconds: 1.8,
  );
  static final scapSqueeze = Demo([P.stand.arms(0, 90), P.stand.arms(-25, 90)], seconds: 2.4);
  static final wristRoll = Demo([P.stand.arms(90, 0), P.stand.arms(90, 12)], seconds: 1.6);
  static final hipCircles = Demo(
    [P.handsHipsFront.copyWith(d: 5, dx: 2), P.handsHipsFront, P.handsHipsFront.copyWith(d: -5, dx: -2), P.handsHipsFront],
    view: View.front,
    anchor: Anchor.feet,
    seconds: 3.2,
  );
  static final legSwing = Demo(
    [P.stand.arms(95, 0).copyWith(lR: 35, kR: -5), P.stand.arms(95, 0).copyWith(lR: -25, kR: -5)],
    anchor: Anchor.pelvis,
    props: {Prop.wall},
    seconds: 2,
  );
  static final ankleRock = Demo(
    [P.handsHips.copyWith(lR: 25, kR: -10, lL: -12), P.handsHips.copyWith(lR: 40, kR: -50, lL: -14, kL: -10)],
    anchor: Anchor.feet,
    seconds: 2.4,
  );

  // Cool-down & recovery.
  static final shoulderStretch = Demo.hold(const Pose(aR: -88, eR: 0, aL: 35, eL: 85, lL: -3, lR: 3), view: View.front);
  static final chestStretch = Demo.hold(const Pose(d: 3).arms(-40, 0));
  static final upperBackStretch = Demo.hold(const Pose(d: -8, head: 20).arms(95, 0));
  static final tricepStretch = Demo.hold(const Pose(aR: 175, eR: 155, aL: 165, eL: 110));
  static final neck = Demo(
    const [Pose(head: -30, aL: -8, aR: 8, lL: -3, lR: 3), Pose(head: 30, aL: -8, aR: 8, lL: -3, lR: 3)],
    view: View.front,
    seconds: 6,
  );
  static final hamstring = Demo.hold(P.seatedReach, anchor: Anchor.pelvis, props: {Prop.mat});
  static final calfStretch = Demo.hold(
    const Pose(d: -15, lR: 35, kR: -40, lL: -28).arms(100, 0),
    anchor: Anchor.hands,
    props: {Prop.wall},
  );
  static final hipFlexor = Demo.hold(P.handsHips.copyWith(d: 3, lR: 30, kR: -25, lL: -25));
  static final figureFour = Demo.hold(P.figureFour, anchor: Anchor.head, props: {Prop.mat});
  static final breathing = Demo.hold(P.seated, anchor: Anchor.pelvis, props: {Prop.mat});
  static final reachSway = Demo(
    const [
      Pose(aL: -170, aR: 170, lL: -4, lR: 4),
      Pose(d: 8, aL: -170, aR: 170, lL: -4, lR: 4),
      Pose(aL: -170, aR: 170, lL: -4, lR: 4),
      Pose(d: -8, aL: -170, aR: 170, lL: -4, lR: 4),
    ],
    view: View.front,
    seconds: 7,
  );
  static final restOnBack = Demo.hold(P.supineKnees, anchor: Anchor.head, props: {Prop.mat});
  static final legsUp = Demo.hold(P.legsOnChair, anchor: Anchor.head, props: {Prop.mat, Prop.boxShins});
  static final kneeSway = Demo(
    [P.supineKnees, P.supineKnees.copyWith(lL: 58, lR: 60), P.supineKnees, P.supineKnees.copyWith(lL: 36, lR: 38)],
    anchor: Anchor.head,
    props: {Prop.mat},
    seconds: 6,
  );
  static final hipSway = Demo(
    [P.handsHipsFront.copyWith(d: 4, dx: 2), P.handsHipsFront.copyWith(d: -4, dx: -2)],
    view: View.front,
    seconds: 4,
  );
  static final bodyScan = Demo.hold(P.supineFlat, anchor: Anchor.head, props: {Prop.mat});
}
