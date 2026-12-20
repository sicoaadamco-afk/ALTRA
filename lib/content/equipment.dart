class GearInfo {
  const GearInfo(this.name, this.why, this.substitute, this.tip, {this.price});
  final String name;
  final String why;
  final String substitute;
  final String tip;
  final String? price;
}

/// Home equipment guide. Prices are rough Philippine ranges and change often.
class EquipmentGuide {
  EquipmentGuide._();

  static const gear = [
    GearInfo(
      'Exercise mat',
      'Cushions knees, hips and back for floor exercises and stretches.',
      'A folded blanket, thick towel or yoga mat. Carpet works too.',
      'Choose 6–10 mm thick for comfort on hard floors.',
      price: 'about ₱300–800',
    ),
    GearInfo(
      'Resistance bands',
      'Adds resistance to rows, pull-aparts, curls and presses. Light, cheap and travel-friendly. Bands are especially good for back training at home.',
      'Towel isometric pulls; backpack rows; water-bottle rows.',
      'Start with a light or extra-light band. A set of 3–5 colours lets you progress.',
      price: 'about ₱250–700 per set',
    ),
    GearInfo(
      'Light dumbbells',
      'For presses, raises, curls and rows once bodyweight feels comfortable.',
      'Filled water bottles (500 ml ≈ 0.5 kg, 1.5 L ≈ 1.5 kg), a backpack with books, rice bags.',
      'Begin with 1–2 kg. Adjustable or a pair of 2 kg and 3 kg covers most beginners for months.',
      price: 'about ₱300–1,200 a pair',
    ),
    GearInfo(
      'Sturdy chair',
      'For chair squats, incline push-ups, supported rows and balance support.',
      'A bench, a low wall, or a kitchen counter for incline push-ups.',
      'Push it against a wall so it cannot slide.',
    ),
    GearInfo(
      'Water bottle',
      'Small sips during your workout, and an easy weight.',
      'Any cup or tumbler.',
      'Keep it within reach during every session.',
    ),
    GearInfo(
      'Comfortable clothes and shoes',
      'Freedom to move and support for your feet.',
      'Barefoot on a mat is fine for most floor work.',
      'A supportive sports bra helps during cardio and shadowboxing.',
    ),
  ];

  static const whenToAddResistance = [
    'You can do 2 sets of the top rep number (for example 12) with good form and it feels like RPE 4 or less.',
    'You finish a set and feel you could easily do 4–5 more reps.',
    'You have done the exercise comfortably for at least 2 weeks.',
  ];

  static const howToChoose = [
    'Pick a resistance where the last 2–3 reps feel like effort, but your form stays clean.',
    'If you cannot finish 8 reps with control, it is too heavy. Go lighter.',
    'Add resistance in small steps: the next band colour, or +0.5–1 kg.',
    'Increase one thing at a time: reps first, then sets, then resistance.',
    'Upper-body pushing and shoulder exercises usually need lighter weights than rows.',
  ];

  static const gymNote =
      'You do not need a gym membership. Everything in STRONGER can be done at home with a mat and a few household items. '
      'When you start Muay Thai classes, the gym usually lends gloves and pads for beginners. Ask before buying.';
}
