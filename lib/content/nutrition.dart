import '../data/models.dart';

enum Timing {
  pre30('30–60 min before'),
  pre1to2('1–2 hours before'),
  pre2to3('2–3 hours before'),
  post('After exercise'),
  anytime('Any time');

  const Timing(this.label);
  final String label;
}

enum MealTag {
  quick('Quick'),
  affordable('Affordable'),
  noCook('No-cook'),
  easy('Easy to prepare'),
  mealPrep('Meal prep (several days)');

  const MealTag(this.label);
  final String label;
}

enum MealKind { snack, meal }

/// What the person wants from the meal planner.
enum PlannerGoal {
  quickSnack('Quick snack'),
  fullMeal('Full meal'),
  affordable('Affordable meal'),
  noCook('No-cook meal'),
  easy('Easy to prepare'),
  mealPrep('Meal prep for several days');

  const PlannerGoal(this.label);
  final String label;
}

class Meal {
  const Meal({
    required this.id,
    required this.name,
    required this.kind,
    required this.timings,
    required this.ingredients,
    required this.serving,
    required this.prepMin,
    required this.steps,
    required this.protein,
    required this.carbs,
    required this.proteinG,
    required this.carbsG,
    required this.kcal,
    this.tags = const {},
    this.allergens = const {},
    this.meat = false,
    this.price = 1,
    this.lactoseSwap,
    this.keywords = const [],
  });

  final String id;
  final String name;
  final MealKind kind;
  final Set<Timing> timings;
  final List<String> ingredients;
  final String serving;
  final int prepMin;
  final List<String> steps;
  final String protein;
  final String carbs;
  final int proteinG, carbsG, kcal;
  final Set<MealTag> tags;
  final Set<Allergen> allergens;

  /// Contains meat or poultry (not suitable for pescatarians).
  final bool meat;

  /// 1 = budget (₱), 2 = moderate (₱₱), 3 = higher (₱₱₱). Rough guide only.
  final int price;

  /// How to make it without lactose, if it contains dairy.
  final String? lactoseSwap;

  /// Extra words for "disliked ingredients" and "what I have" matching.
  final List<String> keywords;

  String get priceLabel => '₱' * price;

  String get searchText => '${name.toLowerCase()} ${ingredients.join(' ').toLowerCase()} ${keywords.join(' ')}';
}

/// Filters meals for the person's diet, allergies, lactose and dislikes.
class MealFilter {
  const MealFilter(this.profile);
  final Profile profile;

  bool fits(Meal m) {
    if (profile.diet == Diet.pescatarian && m.meat) return false;
    final avoidDairy = profile.allergies.contains(Allergen.dairy) || (profile.diet == Diet.pescatarian && !profile.eatsDairy);
    for (final a in m.allergens) {
      if (a == Allergen.dairy) {
        if (avoidDairy) return false;
        continue;
      }
      if (profile.allergies.contains(a)) return false;
    }
    if (profile.lactoseIntolerant && m.allergens.contains(Allergen.dairy) && m.lactoseSwap == null) return false;
    final text = m.searchText;
    for (final d in profile.dislikes) {
      final w = d.trim().toLowerCase();
      if (w.length >= 3 && text.contains(w)) return false;
    }
    if (profile.sensitivities.trim().isNotEmpty) {
      for (final w in profile.sensitivities.toLowerCase().split(RegExp(r'[,;\n]'))) {
        final t = w.trim();
        if (t.length >= 3 && text.contains(t)) return false;
      }
    }
    return true;
  }

  /// Note to show on a meal for this person, if any.
  String? noteFor(Meal m) {
    if (m.allergens.contains(Allergen.dairy) &&
        (profile.lactoseIntolerant || (profile.diet == Diet.pescatarian && !profile.eatsDairy))) {
      return m.lactoseSwap;
    }
    return null;
  }

  List<Meal> forTiming(Timing t) => [
    for (final m in Meals.all)
      if (m.timings.contains(t) && fits(m)) m,
  ];

  /// Meal planner ranking.
  List<Meal> plan({required PlannerGoal goal, Timing? timing, int? maxMinutes, Set<String> have = const {}}) {
    final list = <Meal>[];
    for (final m in Meals.all) {
      if (!fits(m)) continue;
      if (timing != null && !m.timings.contains(timing) && !m.timings.contains(Timing.anytime)) continue;
      if (maxMinutes != null && m.prepMin > maxMinutes && goal != PlannerGoal.mealPrep) continue;
      final ok = switch (goal) {
        PlannerGoal.quickSnack => m.kind == MealKind.snack && m.prepMin <= 10,
        PlannerGoal.fullMeal => m.kind == MealKind.meal,
        PlannerGoal.affordable => m.tags.contains(MealTag.affordable) || m.price == 1,
        PlannerGoal.noCook => m.tags.contains(MealTag.noCook),
        PlannerGoal.easy => m.tags.contains(MealTag.easy) || m.prepMin <= 15,
        PlannerGoal.mealPrep => m.tags.contains(MealTag.mealPrep),
      };
      if (ok) list.add(m);
    }
    final budgetFirst = profile.budget == Budget.tight;
    int score(Meal m) {
      var s = 0;
      for (final h in have) {
        if (m.searchText.contains(h.toLowerCase())) s += 10;
      }
      if (budgetFirst) s -= m.price * 2;
      return s;
    }

    list.sort((a, b) => score(b).compareTo(score(a)));
    return list;
  }
}

/// Everyday ingredients for "What do you have?" in the meal planner.
const pantry = [
  'Eggs',
  'Canned tuna',
  'Sardines',
  'Tofu',
  'Oats',
  'Bananas',
  'Rice',
  'Bread',
  'Pandesal',
  'Kamote',
  'Potatoes',
  'Monggo',
  'Chicken',
  'Bangus',
  'Salmon',
  'Pasta',
  'Peanut butter',
  'Malunggay',
  'Kangkong',
  'Tomatoes',
  'Avocado',
  'Yogurt',
  'Milk',
  'Soy milk',
];

class Meals {
  Meals._();

  static Meal? byId(String id) {
    for (final m in all) {
      if (m.id == id) return m;
    }
    return null;
  }

  static const all = <Meal>[
    // --- Light snacks: 30–60 min before ------------------------------------
    Meal(
      id: 'banana',
      name: 'Banana',
      kind: MealKind.snack,
      timings: {Timing.pre30, Timing.anytime},
      ingredients: ['1 medium banana (lakatan or latundan)'],
      serving: '1 banana',
      prepMin: 0,
      steps: ['Peel and eat. That\'s it.'],
      protein: '—',
      carbs: 'Banana',
      proteinG: 1,
      carbsG: 27,
      kcal: 105,
      tags: {MealTag.quick, MealTag.affordable, MealTag.noCook, MealTag.easy},
    ),
    Meal(
      id: 'saba',
      name: 'Boiled saba banana',
      kind: MealKind.snack,
      timings: {Timing.pre30, Timing.post},
      ingredients: ['2 saba bananas', 'Water'],
      serving: '2 pieces',
      prepMin: 15,
      steps: ['Boil the saba in their skins for 10–15 minutes until soft.', 'Cool slightly, peel and eat.'],
      protein: '—',
      carbs: 'Saba banana',
      proteinG: 2,
      carbsG: 50,
      kcal: 210,
      tags: {MealTag.affordable, MealTag.easy, MealTag.mealPrep},
      keywords: ['banana'],
    ),
    Meal(
      id: 'pb_toast',
      name: 'Toast with peanut butter',
      kind: MealKind.snack,
      timings: {Timing.pre30, Timing.anytime},
      ingredients: ['1 slice bread or 2 pandesal', '1 tbsp peanut butter'],
      serving: '1 slice',
      prepMin: 3,
      steps: ['Toast the bread.', 'Spread a thin layer of peanut butter.'],
      protein: 'Peanut butter',
      carbs: 'Bread',
      proteinG: 7,
      carbsG: 16,
      kcal: 175,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
      allergens: {Allergen.peanut, Allergen.gluten},
    ),
    Meal(
      id: 'honey_toast',
      name: 'Toast with honey',
      kind: MealKind.snack,
      timings: {Timing.pre30},
      ingredients: ['1 slice bread', '1 tsp honey'],
      serving: '1 slice',
      prepMin: 3,
      steps: ['Toast the bread and drizzle with honey.'],
      protein: '—',
      carbs: 'Bread, honey',
      proteinG: 3,
      carbsG: 20,
      kcal: 100,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
      allergens: {Allergen.gluten},
    ),
    Meal(
      id: 'small_oats',
      name: 'Small bowl of oatmeal',
      kind: MealKind.snack,
      timings: {Timing.pre30, Timing.pre1to2},
      ingredients: ['⅓ cup rolled or quick oats', '¾ cup water', 'Pinch of salt', 'Half a banana, sliced'],
      serving: '1 small bowl',
      prepMin: 5,
      steps: ['Cook the oats in water for 2–3 minutes (or microwave 1½ minutes).', 'Top with banana.'],
      protein: 'Oats',
      carbs: 'Oats, banana',
      proteinG: 4,
      carbsG: 32,
      kcal: 160,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
    ),
    Meal(
      id: 'crackers',
      name: 'Crackers',
      kind: MealKind.snack,
      timings: {Timing.pre30},
      ingredients: ['1–2 small packs of plain crackers'],
      serving: '1–2 packs',
      prepMin: 0,
      steps: ['Have with a few sips of water.'],
      protein: '—',
      carbs: 'Crackers',
      proteinG: 3,
      carbsG: 20,
      kcal: 130,
      tags: {MealTag.quick, MealTag.affordable, MealTag.noCook, MealTag.easy},
      allergens: {Allergen.gluten},
    ),
    Meal(
      id: 'fruit_cup',
      name: 'Fresh fruit (mango, papaya or pineapple)',
      kind: MealKind.snack,
      timings: {Timing.pre30, Timing.anytime},
      ingredients: ['1 cup sliced mango, papaya or pineapple'],
      serving: '1 cup',
      prepMin: 5,
      steps: ['Slice and eat.'],
      protein: '—',
      carbs: 'Fruit',
      proteinG: 1,
      carbsG: 24,
      kcal: 100,
      tags: {MealTag.quick, MealTag.affordable, MealTag.noCook, MealTag.easy},
    ),
    Meal(
      id: 'kamote',
      name: 'Boiled kamote (sweet potato)',
      kind: MealKind.snack,
      timings: {Timing.pre30, Timing.pre1to2, Timing.post},
      ingredients: ['1 medium kamote', 'Water'],
      serving: '1 medium',
      prepMin: 20,
      steps: ['Wash and boil for 15–20 minutes until a fork slides in.', 'Cool a little and eat. Boil several for the week.'],
      protein: '—',
      carbs: 'Kamote',
      proteinG: 2,
      carbsG: 27,
      kcal: 115,
      tags: {MealTag.affordable, MealTag.easy, MealTag.mealPrep},
      keywords: ['sweet potato'],
    ),

    // --- Moderate meals: 1–2 hours before -----------------------------------
    Meal(
      id: 'chicken_sandwich',
      name: 'Chicken sandwich',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.post},
      ingredients: [
        '2 slices bread or 1 bun',
        '80 g cooked chicken breast (leftover or boiled)',
        'Lettuce, tomato',
        'A little mayo or mustard',
      ],
      serving: '1 sandwich',
      prepMin: 10,
      steps: ['Shred or slice the chicken.', 'Layer on bread with lettuce and tomato.', 'Add a thin spread and close.'],
      protein: 'Chicken',
      carbs: 'Bread',
      proteinG: 26,
      carbsG: 32,
      kcal: 360,
      tags: {MealTag.quick, MealTag.easy},
      allergens: {Allergen.gluten, Allergen.egg},
      meat: true,
      price: 2,
    ),
    Meal(
      id: 'egg_rice',
      name: 'Egg and rice bowl',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.post},
      ingredients: [
        '1 cup cooked rice',
        '2 eggs',
        'Tomato and a handful of kangkong or malunggay',
        'Pinch of salt, few drops of oil',
      ],
      serving: '1 bowl',
      prepMin: 10,
      steps: ['Scramble or fry the eggs with a little oil.', 'Sauté tomato and greens for 1–2 minutes.', 'Serve over warm rice.'],
      protein: 'Eggs',
      carbs: 'Rice',
      proteinG: 14,
      carbsG: 46,
      kcal: 370,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
      allergens: {Allergen.egg},
      keywords: ['itlog'],
    ),
    Meal(
      id: 'oat_yogurt',
      name: 'Oatmeal with fruit and yogurt',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.post},
      ingredients: ['½ cup oats', '1 cup water or milk', '½ cup plain or Greek yogurt', '1 banana or mango slices'],
      serving: '1 bowl',
      prepMin: 7,
      steps: ['Cook the oats.', 'Top with yogurt and fruit.'],
      protein: 'Yogurt, oats',
      carbs: 'Oats, fruit',
      proteinG: 14,
      carbsG: 55,
      kcal: 340,
      tags: {MealTag.quick, MealTag.easy},
      allergens: {Allergen.dairy},
      price: 2,
      lactoseSwap: 'Use lactose-free yogurt, or soy yogurt / soy milk.',
    ),
    Meal(
      id: 'chicken_wrap',
      name: 'Chicken and vegetable wrap',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.post},
      ingredients: ['1 tortilla wrap', '80 g cooked chicken', 'Cucumber, carrot, lettuce', '1 tbsp yogurt or tomato salsa'],
      serving: '1 wrap',
      prepMin: 10,
      steps: ['Warm the tortilla in a pan.', 'Fill with chicken and vegetables.', 'Add sauce, roll tightly.'],
      protein: 'Chicken',
      carbs: 'Tortilla',
      proteinG: 25,
      carbsG: 34,
      kcal: 370,
      tags: {MealTag.quick, MealTag.easy},
      allergens: {Allergen.gluten},
      meat: true,
      price: 2,
    ),
    Meal(
      id: 'tuna_sandwich',
      name: 'Tuna sandwich',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.post},
      ingredients: [
        '1 small can tuna in water, drained',
        '2 slices bread or 2 pandesal',
        '1 tsp mayo or a squeeze of calamansi',
        'Onion, lettuce',
      ],
      serving: '1 sandwich',
      prepMin: 7,
      steps: ['Mix tuna with mayo or calamansi and chopped onion.', 'Spread on bread with lettuce.'],
      protein: 'Tuna',
      carbs: 'Bread',
      proteinG: 22,
      carbsG: 30,
      kcal: 320,
      tags: {MealTag.quick, MealTag.affordable, MealTag.noCook, MealTag.easy},
      allergens: {Allergen.fish, Allergen.gluten},
      keywords: ['canned tuna'],
    ),
    Meal(
      id: 'egg_sandwich',
      name: 'Egg sandwich',
      kind: MealKind.meal,
      timings: {Timing.pre1to2},
      ingredients: ['2 eggs', '2 slices bread or 2 pandesal', 'Tomato slices'],
      serving: '1 sandwich',
      prepMin: 8,
      steps: ['Boil or scramble the eggs.', 'Fill the bread with eggs and tomato.'],
      protein: 'Eggs',
      carbs: 'Bread',
      proteinG: 15,
      carbsG: 30,
      kcal: 310,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
      allergens: {Allergen.egg, Allergen.gluten},
      keywords: ['pandesal'],
    ),
    Meal(
      id: 'salmon_rice',
      name: 'Salmon rice bowl',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.pre2to3, Timing.post},
      ingredients: [
        '1 cup cooked rice',
        '80–100 g salmon (fresh, frozen or canned)',
        'Cucumber, tomato',
        'Soy sauce or calamansi',
      ],
      serving: '1 bowl',
      prepMin: 15,
      steps: [
        'Pan-fry or bake the salmon 4–5 minutes each side (or flake canned salmon).',
        'Serve over rice with vegetables.',
        'Season lightly.',
      ],
      protein: 'Salmon',
      carbs: 'Rice',
      proteinG: 24,
      carbsG: 46,
      kcal: 460,
      tags: {MealTag.easy},
      allergens: {Allergen.fish, Allergen.soy},
      price: 3,
    ),
    Meal(
      id: 'oat_soymilk',
      name: 'Oatmeal with soy or oat milk and banana',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.post},
      ingredients: ['½ cup oats', '1 cup fortified soy or oat milk', '1 banana', 'Optional: 1 tbsp peanut butter'],
      serving: '1 bowl',
      prepMin: 6,
      steps: ['Cook oats in the milk for 3 minutes, stirring.', 'Top with sliced banana.'],
      protein: 'Soy milk, oats',
      carbs: 'Oats, banana',
      proteinG: 12,
      carbsG: 62,
      kcal: 360,
      tags: {MealTag.quick, MealTag.easy},
      allergens: {Allergen.soy},
      price: 2,
    ),
    Meal(
      id: 'egg_avo_toast',
      name: 'Toast with eggs and avocado',
      kind: MealKind.meal,
      timings: {Timing.pre1to2, Timing.post},
      ingredients: ['2 slices bread', '2 eggs', '¼–½ avocado', 'Salt, pepper, calamansi'],
      serving: '2 slices',
      prepMin: 10,
      steps: ['Toast the bread.', 'Mash avocado with a squeeze of calamansi and spread.', 'Top with fried or boiled eggs.'],
      protein: 'Eggs',
      carbs: 'Bread',
      proteinG: 16,
      carbsG: 30,
      kcal: 390,
      tags: {MealTag.quick, MealTag.easy},
      allergens: {Allergen.egg, Allergen.gluten},
      price: 2,
    ),

    // --- Balanced meals: 2–3 hours before ------------------------------------
    Meal(
      id: 'fish_sinigang',
      name: 'Fish sinigang with rice',
      kind: MealKind.meal,
      timings: {Timing.pre2to3, Timing.post},
      ingredients: [
        '150 g bangus or tilapia',
        'Sinigang base or fresh tamarind',
        'Tomato, onion, radish, kangkong, sitaw',
        '1 cup rice',
      ],
      serving: '1 bowl + rice',
      prepMin: 30,
      steps: [
        'Boil water with tomato and onion.',
        'Add radish and sitaw, then the fish; simmer 8–10 minutes.',
        'Add sinigang base and kangkong at the end.',
        'Serve with rice.',
      ],
      protein: 'Fish',
      carbs: 'Rice',
      proteinG: 26,
      carbsG: 50,
      kcal: 430,
      tags: {MealTag.affordable},
      allergens: {Allergen.fish},
      keywords: ['bangus', 'tilapia', 'kangkong'],
    ),
    Meal(
      id: 'tofu_stirfry',
      name: 'Tofu and vegetable stir-fry with rice',
      kind: MealKind.meal,
      timings: {Timing.pre2to3, Timing.post},
      ingredients: [
        '150 g firm tofu (tokwa)',
        'Pechay, carrots, sayote or any vegetables',
        'Garlic, onion, 1 tbsp soy sauce',
        '1 cup rice',
      ],
      serving: '1 plate',
      prepMin: 20,
      steps: [
        'Cube the tofu and pan-fry until golden.',
        'Sauté garlic, onion and vegetables 3–4 minutes.',
        'Add tofu and soy sauce, toss.',
        'Serve with rice.',
      ],
      protein: 'Tofu',
      carbs: 'Rice',
      proteinG: 18,
      carbsG: 52,
      kcal: 440,
      tags: {MealTag.affordable, MealTag.mealPrep},
      allergens: {Allergen.soy},
      keywords: ['tokwa'],
    ),
    Meal(
      id: 'monggo',
      name: 'Ginisang monggo with rice',
      kind: MealKind.meal,
      timings: {Timing.pre2to3, Timing.post},
      ingredients: [
        '½ cup dried mung beans',
        'Garlic, onion, tomato',
        'Malunggay or ampalaya leaves',
        'Optional: tinapa flakes or dried fish',
        '1 cup rice',
      ],
      serving: '1 bowl + rice',
      prepMin: 45,
      steps: [
        'Boil monggo until soft (about 30 minutes).',
        'Sauté garlic, onion and tomato; add monggo and water.',
        'Simmer and add the leaves at the end.',
        'Makes 3–4 servings to keep for the week.',
      ],
      protein: 'Mung beans (+ fish if added)',
      carbs: 'Rice, mung beans',
      proteinG: 18,
      carbsG: 62,
      kcal: 440,
      tags: {MealTag.affordable, MealTag.mealPrep},
      keywords: ['mung beans', 'malunggay'],
    ),
    Meal(
      id: 'tinola',
      name: 'Chicken tinola with rice',
      kind: MealKind.meal,
      timings: {Timing.pre2to3, Timing.post},
      ingredients: ['150 g chicken', 'Ginger, garlic, onion', 'Green papaya or sayote', 'Malunggay leaves', '1 cup rice'],
      serving: '1 bowl + rice',
      prepMin: 40,
      steps: [
        'Sauté ginger, garlic and onion.',
        'Add chicken and water; simmer 20 minutes.',
        'Add papaya; cook until soft. Add malunggay last.',
      ],
      protein: 'Chicken',
      carbs: 'Rice',
      proteinG: 30,
      carbsG: 48,
      kcal: 450,
      tags: {MealTag.mealPrep},
      meat: true,
      price: 2,
    ),
    Meal(
      id: 'daing_bangus',
      name: 'Daing na bangus with rice and tomatoes',
      kind: MealKind.meal,
      timings: {Timing.pre2to3, Timing.post},
      ingredients: ['1 small marinated bangus (or half a large one)', '1 cup rice', 'Sliced tomatoes and onions'],
      serving: '1 plate',
      prepMin: 20,
      steps: ['Pan-fry the bangus skin-side down until crisp, flip and finish.', 'Serve with rice and fresh tomatoes.'],
      protein: 'Bangus',
      carbs: 'Rice',
      proteinG: 26,
      carbsG: 46,
      kcal: 480,
      tags: {MealTag.easy},
      allergens: {Allergen.fish},
      price: 2,
    ),
    Meal(
      id: 'adobo',
      name: 'Light chicken adobo with rice and vegetables',
      kind: MealKind.meal,
      timings: {Timing.pre2to3, Timing.post},
      ingredients: [
        '150 g chicken (skin removed)',
        'Vinegar, soy sauce, garlic, bay leaf, pepper',
        'Steamed sitaw or pechay',
        '1 cup rice',
      ],
      serving: '1 plate',
      prepMin: 45,
      steps: [
        'Simmer chicken in vinegar, soy sauce, garlic and bay leaf for 30 minutes.',
        'Reduce the sauce.',
        'Serve with rice and steamed vegetables.',
        'Keeps well for 3–4 days in the fridge.',
      ],
      protein: 'Chicken',
      carbs: 'Rice',
      proteinG: 30,
      carbsG: 48,
      kcal: 500,
      tags: {MealTag.mealPrep},
      allergens: {Allergen.soy},
      meat: true,
      price: 2,
    ),

    // --- Recovery: after exercise ------------------------------------------
    Meal(
      id: 'chicken_rice',
      name: 'Chicken and rice',
      kind: MealKind.meal,
      timings: {Timing.post},
      ingredients: ['100 g grilled or boiled chicken', '1 cup rice', 'Cucumber or steamed vegetables'],
      serving: '1 plate',
      prepMin: 25,
      steps: ['Grill, boil or pan-cook the chicken with a little salt and garlic.', 'Serve with rice and vegetables.'],
      protein: 'Chicken',
      carbs: 'Rice',
      proteinG: 31,
      carbsG: 46,
      kcal: 460,
      tags: {MealTag.mealPrep},
      meat: true,
      price: 2,
    ),
    Meal(
      id: 'egg_veg_sandwich',
      name: 'Egg and vegetable sandwich',
      kind: MealKind.meal,
      timings: {Timing.post},
      ingredients: ['2 eggs', '2 slices bread', 'Tomato, cucumber, lettuce'],
      serving: '1 sandwich',
      prepMin: 10,
      steps: ['Boil or scramble the eggs.', 'Build the sandwich with vegetables.'],
      protein: 'Eggs',
      carbs: 'Bread',
      proteinG: 15,
      carbsG: 32,
      kcal: 320,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
      allergens: {Allergen.egg, Allergen.gluten},
    ),
    Meal(
      id: 'yogurt_fruit',
      name: 'Greek yogurt with fruit',
      kind: MealKind.snack,
      timings: {Timing.post, Timing.anytime},
      ingredients: ['¾ cup Greek yogurt', '1 banana or ½ cup mango', 'Optional: 1 tbsp oats or granola'],
      serving: '1 bowl',
      prepMin: 3,
      steps: ['Spoon yogurt into a bowl, top with fruit.'],
      protein: 'Greek yogurt',
      carbs: 'Fruit',
      proteinG: 15,
      carbsG: 30,
      kcal: 220,
      tags: {MealTag.quick, MealTag.noCook, MealTag.easy},
      allergens: {Allergen.dairy},
      price: 2,
      lactoseSwap: 'Use lactose-free or soy yogurt (if tolerated).',
    ),
    Meal(
      id: 'oat_milk_nuts',
      name: 'Oatmeal with milk and nuts',
      kind: MealKind.meal,
      timings: {Timing.post},
      ingredients: ['½ cup oats', '1 cup milk', '1 tbsp peanuts or nuts', 'Banana'],
      serving: '1 bowl',
      prepMin: 6,
      steps: ['Cook oats in milk.', 'Top with nuts and banana.'],
      protein: 'Milk, nuts',
      carbs: 'Oats, banana',
      proteinG: 15,
      carbsG: 60,
      kcal: 420,
      tags: {MealTag.quick, MealTag.easy},
      allergens: {Allergen.dairy, Allergen.treeNut, Allergen.peanut},
      price: 2,
      lactoseSwap: 'Use lactose-free milk or fortified soy milk.',
    ),
    Meal(
      id: 'meat_potato',
      name: 'Lean meat with potatoes and vegetables',
      kind: MealKind.meal,
      timings: {Timing.post, Timing.pre2to3},
      ingredients: ['100 g lean pork or beef', '1 medium potato', 'Carrots, beans or pechay', 'Garlic, onion'],
      serving: '1 plate',
      prepMin: 35,
      steps: [
        'Boil potato cubes until just soft.',
        'Sauté garlic, onion and the meat until cooked.',
        'Add potatoes and vegetables; season.',
      ],
      protein: 'Lean meat',
      carbs: 'Potatoes',
      proteinG: 30,
      carbsG: 35,
      kcal: 450,
      tags: {MealTag.mealPrep},
      meat: true,
      price: 3,
    ),
    Meal(
      id: 'tuna_rice',
      name: 'Tuna rice bowl',
      kind: MealKind.meal,
      timings: {Timing.post, Timing.pre1to2},
      ingredients: ['1 can tuna (flakes in water or sautéed)', '1 cup rice', 'Tomato, onion, cucumber', 'Calamansi'],
      serving: '1 bowl',
      prepMin: 8,
      steps: ['Warm the tuna (or use as is).', 'Serve over rice with chopped vegetables and calamansi.'],
      protein: 'Tuna',
      carbs: 'Rice',
      proteinG: 25,
      carbsG: 46,
      kcal: 400,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
      allergens: {Allergen.fish},
      keywords: ['canned tuna'],
    ),
    Meal(
      id: 'salmon_potato',
      name: 'Salmon with potatoes and vegetables',
      kind: MealKind.meal,
      timings: {Timing.post},
      ingredients: ['100 g salmon', '1 medium potato', 'Broccoli or green beans', 'Olive oil, garlic, salt'],
      serving: '1 plate',
      prepMin: 30,
      steps: [
        'Boil or roast potato cubes.',
        'Pan-sear the salmon 4 minutes each side.',
        'Steam the vegetables. Drizzle with a little olive oil.',
      ],
      protein: 'Salmon',
      carbs: 'Potatoes',
      proteinG: 26,
      carbsG: 34,
      kcal: 480,
      allergens: {Allergen.fish},
      price: 3,
    ),
    Meal(
      id: 'egg_avo_sandwich',
      name: 'Egg and avocado sandwich',
      kind: MealKind.meal,
      timings: {Timing.post},
      ingredients: ['2 eggs', '¼ avocado', '2 slices bread'],
      serving: '1 sandwich',
      prepMin: 10,
      steps: ['Mash avocado onto bread.', 'Add sliced boiled or fried eggs.'],
      protein: 'Eggs',
      carbs: 'Bread',
      proteinG: 15,
      carbsG: 30,
      kcal: 380,
      tags: {MealTag.quick, MealTag.easy},
      allergens: {Allergen.egg, Allergen.gluten},
      price: 2,
    ),
    Meal(
      id: 'tuna_pasta',
      name: 'Tuna pasta',
      kind: MealKind.meal,
      timings: {Timing.post, Timing.pre2to3},
      ingredients: ['80 g dry pasta', '1 can tuna', 'Garlic, tomato or tomato sauce', 'Olive oil'],
      serving: '1 plate',
      prepMin: 20,
      steps: ['Cook pasta.', 'Sauté garlic and tomato, add tuna.', 'Toss with pasta. Make 3 portions for the week.'],
      protein: 'Tuna',
      carbs: 'Pasta',
      proteinG: 28,
      carbsG: 62,
      kcal: 500,
      tags: {MealTag.affordable, MealTag.mealPrep},
      allergens: {Allergen.fish, Allergen.gluten},
    ),
    Meal(
      id: 'sardines_rice',
      name: 'Sardines with rice',
      kind: MealKind.meal,
      timings: {Timing.post, Timing.pre2to3},
      ingredients: ['1 can sardines in tomato sauce', '1 cup rice', 'Onion, garlic, misua or malunggay (optional)'],
      serving: '1 plate',
      prepMin: 10,
      steps: [
        'Sauté garlic and onion, add sardines and a little water.',
        'Optional: add misua or malunggay for 2 minutes.',
        'Serve with rice.',
      ],
      protein: 'Sardines',
      carbs: 'Rice',
      proteinG: 20,
      carbsG: 48,
      kcal: 420,
      tags: {MealTag.quick, MealTag.affordable, MealTag.easy},
      allergens: {Allergen.fish},
      keywords: ['sardinas'],
    ),
    Meal(
      id: 'overnight_oats',
      name: 'Overnight oats with soy milk and chia',
      kind: MealKind.meal,
      timings: {Timing.post, Timing.pre1to2},
      ingredients: ['½ cup oats', '¾ cup fortified soy or oat milk', '1 tbsp chia seeds', 'Banana or mango'],
      serving: '1 jar',
      prepMin: 5,
      steps: ['Mix oats, milk and chia in a jar.', 'Refrigerate overnight.', 'Top with fruit. Make 3 jars at once.'],
      protein: 'Soy milk, chia',
      carbs: 'Oats, fruit',
      proteinG: 14,
      carbsG: 55,
      kcal: 370,
      tags: {MealTag.noCook, MealTag.mealPrep, MealTag.easy},
      allergens: {Allergen.soy},
      price: 2,
    ),
    Meal(
      id: 'egg_lugaw',
      name: 'Lugaw with egg and ginger',
      kind: MealKind.meal,
      timings: {Timing.post, Timing.pre2to3},
      ingredients: ['½ cup rice', 'Ginger, garlic', '1–2 boiled eggs', 'Spring onions, calamansi'],
      serving: '1 bowl',
      prepMin: 35,
      steps: [
        'Sauté ginger and garlic, add rice and 4 cups water.',
        'Simmer, stirring, for 25–30 minutes.',
        'Top with eggs and spring onions. Gentle on low-energy days.',
      ],
      protein: 'Eggs',
      carbs: 'Rice',
      proteinG: 14,
      carbsG: 45,
      kcal: 320,
      tags: {MealTag.affordable, MealTag.mealPrep},
      allergens: {Allergen.egg},
      keywords: ['arroz caldo', 'porridge'],
    ),
    Meal(
      id: 'choco_milk',
      name: 'Chocolate milk and a banana',
      kind: MealKind.snack,
      timings: {Timing.post},
      ingredients: ['1 cup low-fat chocolate milk', '1 banana'],
      serving: '1 glass + 1 banana',
      prepMin: 1,
      steps: ['Pour and enjoy.'],
      protein: 'Milk',
      carbs: 'Milk sugars, banana',
      proteinG: 9,
      carbsG: 55,
      kcal: 290,
      tags: {MealTag.quick, MealTag.noCook, MealTag.easy},
      allergens: {Allergen.dairy},
      lactoseSwap: 'Use lactose-free chocolate milk or chocolate soy milk.',
    ),
    Meal(
      id: 'eggs_saba',
      name: 'Boiled eggs with saba',
      kind: MealKind.snack,
      timings: {Timing.post},
      ingredients: ['2 boiled eggs', '1–2 boiled saba bananas'],
      serving: '2 eggs + 1–2 saba',
      prepMin: 15,
      steps: ['Boil eggs 9–10 minutes and saba 10–15 minutes.', 'Keep a few in the fridge for quick snacks.'],
      protein: 'Eggs',
      carbs: 'Saba',
      proteinG: 14,
      carbsG: 35,
      kcal: 300,
      tags: {MealTag.affordable, MealTag.mealPrep, MealTag.easy},
      allergens: {Allergen.egg},
      keywords: ['banana'],
    ),
    Meal(
      id: 'tokwa_rice',
      name: 'Crispy tokwa with rice and vinegar dip',
      kind: MealKind.meal,
      timings: {Timing.post},
      ingredients: ['150 g firm tofu', '1 cup rice', 'Vinegar, onion, soy sauce for dipping', 'Cucumber'],
      serving: '1 plate',
      prepMin: 15,
      steps: ['Pat tofu dry, cut into squares and pan-fry until crisp.', 'Mix the dip.', 'Serve with rice and cucumber.'],
      protein: 'Tofu',
      carbs: 'Rice',
      proteinG: 17,
      carbsG: 48,
      kcal: 430,
      tags: {MealTag.affordable, MealTag.easy},
      allergens: {Allergen.soy},
      keywords: ['tofu'],
    ),
  ];
}

class NutrientInfo {
  const NutrientInfo(this.name, this.role, this.sources, this.tip, {this.pescatarianTip});
  final String name;
  final String role;
  final List<String> sources;
  final String tip;
  final String? pescatarianTip;
}

class NutritionGuide {
  NutritionGuide._();

  static const nutrients = [
    NutrientInfo(
      'Protein',
      'Repairs and builds muscle after training. Spreading it across your meals works better than one big serving.',
      ['Tuna', 'Eggs', 'Sardines', 'Salmon', 'Tofu', 'Beans and monggo', 'Lentils', 'Chicken', 'Lean meat', 'Yogurt'],
      'A practical target is a palm-sized portion of protein at each meal.',
      pescatarianTip: 'Fish, eggs, tofu and beans cover your needs well. Rotate canned fish with tofu and monggo.',
    ),
    NutrientInfo(
      'Carbohydrates',
      'Your main energy source for exercise. Too few carbs can make workouts feel harder and add to fatigue.',
      ['Oats', 'Rice', 'Bananas and saba', 'Potatoes', 'Bread and pandesal', 'Kamote', 'Fruits'],
      'Have some carbs before training, and again after to refuel.',
    ),
    NutrientInfo('Healthy fats', 'Support hormones, help absorb vitamins A, D, E and K, and keep you full.', [
      'Avocado',
      'Chia seeds',
      'Nuts and peanuts',
      'Olive oil',
      'Fatty fish (sardines, salmon, bangus)',
    ], 'Keep big, greasy meals away from the hours just before training.'),
    NutrientInfo(
      'Calcium',
      'Keeps bones strong, which matters more as you start loading them with exercise.',
      ['Calcium-fortified soy milk', 'Sardines with edible bones', 'Lactose-free milk', 'Calcium-set tofu', 'Malunggay'],
      'Canned sardines with soft bones are one of the cheapest calcium sources.',
      pescatarianTip: 'If you skip dairy, choose fortified soy milk and calcium-set tofu.',
    ),
    NutrientInfo(
      'Iron',
      'Carries oxygen to your muscles. Low iron can cause tiredness, and heavy periods can raise your needs.',
      ['Beans and monggo', 'Lentils', 'Tofu', 'Leafy greens (malunggay, kangkong)', 'Seafood (clams, sardines)', 'Lean meat'],
      'Pair plant iron with vitamin C (calamansi, tomato, mango) to absorb more. Tea and coffee with meals reduce absorption.',
    ),
    NutrientInfo('Omega-3', 'Healthy fats that support heart health and overall recovery.', [
      'Sardines',
      'Salmon',
      'Bangus',
      'Chia seeds',
    ], 'Aim for fatty fish about twice a week.'),
  ];

  static const preWorkout = {
    Timing.pre30: 'Light, easy-to-digest carbohydrates. Keep it small.',
    Timing.pre1to2: 'A moderate meal with carbs and some protein.',
    Timing.pre2to3: 'A balanced meal: carbs, protein and a moderate amount of healthy fat.',
  };

  static const avoidBefore = 'Avoid large, greasy, very spicy or unfamiliar meals right before exercising.';

  static const postWorkout =
      'After training, combine protein (to repair muscle) with carbohydrates (to refuel) and drink some fluids. A normal meal within a few hours works; protein supplements are not needed.';

  static const hydration = [
    'Drink water regularly through the day.',
    'Have a glass of water in the hour or two before exercising.',
    'Take small sips during your workout when you feel like it.',
    'Afterwards, rehydrate according to your thirst, how much you sweated and how long you trained.',
    'Pale-yellow urine is a simple sign you are drinking enough.',
  ];

  static const electrolytes =
      'For short, low-intensity workouts, water is enough; sports drinks are not needed. For longer (over ~60 minutes) or very sweaty sessions, especially in hot, humid weather, you lose sodium too. Then a salty snack with water, coconut water, or an oral rehydration solution can help. Choose low-sugar options.';

  static const disclaimer =
      'Nutrition information here is general education and approximate. Numbers are estimates per serving. For personal dietary advice, especially with endometriosis, allergies or other conditions, talk to a registered nutritionist-dietitian (RND) or your doctor.';

  /// Educational protein range for active adults building strength:
  /// about 1.2–1.6 g per kg of body weight per day.
  static (int, int)? proteinRange(double? weightKg) {
    if (weightKg == null || weightKg <= 0) return null;
    return ((weightKg * 1.2).round(), (weightKg * 1.6).round());
  }
}
