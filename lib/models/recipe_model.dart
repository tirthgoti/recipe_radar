// ─────────────────────────────────────────────────────────────
//  Nutrition Model  (from Spoonacular /information endpoint)
// ─────────────────────────────────────────────────────────────
class Nutrition {
  final double calories;
  final double protein;
  final double fat;
  final double carbs;
  final double fiber;
  final double sugar;
  final double sodium;

  const Nutrition({
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.fiber,
    required this.sugar,
    required this.sodium,
  });

  // Parse from Spoonacular nutrition.nutrients array
  factory Nutrition.fromSpoonacular(Map<String, dynamic> json) {
    final nutrients = (json['nutrients'] as List?) ?? [];

    double _find(String name) {
      try {
        final item = nutrients.firstWhere(
          (n) => (n['name'] as String).toLowerCase() == name.toLowerCase(),
          orElse: () => null,
        );
        if (item == null) return 0.0;
        final v = item['amount'];
        return v is num ? v.toDouble() : 0.0;
      } catch (_) {
        return 0.0;
      }
    }

    return Nutrition(
      calories: _find('Calories'),
      protein:  _find('Protein'),
      fat:      _find('Fat'),
      carbs:    _find('Carbohydrates'),
      fiber:    _find('Fiber'),
      sugar:    _find('Sugar'),
      sodium:   _find('Sodium'),
    );
  }

  // Progress bar helpers (% of daily recommended)
  double get calPercent  => (calories / 2000).clamp(0.0, 1.0);
  double get protPercent => (protein  / 50).clamp(0.0, 1.0);
  double get fatPercent  => (fat      / 65).clamp(0.0, 1.0);
  double get carbPercent => (carbs    / 300).clamp(0.0, 1.0);
  double get fiberPercent=> (fiber    / 25).clamp(0.0, 1.0);

  bool get isEmpty =>
      calories == 0 && protein == 0 && fat == 0 && carbs == 0;
}

// ─────────────────────────────────────────────────────────────
//  Ingredient Model  (Spoonacular extendedIngredients)
// ─────────────────────────────────────────────────────────────
class Ingredient {
  final int    id;
  final String name;
  final String measure;    // e.g. "2 tablespoons"
  final String? image;     // Spoonacular ingredient image filename

  const Ingredient({
    required this.id,
    required this.name,
    required this.measure,
    this.image,
  });

  factory Ingredient.fromSpoonacular(Map<String, dynamic> json) {
    final unit   = json['measures']?['metric'];
    final amount = unit?['amount'];
    final unitName = unit?['unitShort'] ?? json['unit'] ?? '';
    final amountStr = amount is num
        ? (amount % 1 == 0
            ? amount.toInt().toString()
            : amount.toStringAsFixed(1))
        : '';

    return Ingredient(
      id:      json['id']   ?? 0,
      name:    json['name'] ?? '',
      measure: '$amountStr $unitName'.trim(),
      image:   json['image'],
    );
  }

  String get thumbnailUrl => image != null
      ? 'https://spoonacular.com/cdn/ingredients_100x100/$image'
      : '';
}

// ─────────────────────────────────────────────────────────────
//  Instruction Step Model  (Spoonacular analyzedInstructions)
// ─────────────────────────────────────────────────────────────
class InstructionStep {
  final int    number;
  final String step;

  const InstructionStep({required this.number, required this.step});

  factory InstructionStep.fromJson(Map<String, dynamic> json) =>
      InstructionStep(
        number: json['number'] ?? 0,
        step:   json['step']   ?? '',
      );
}

// ─────────────────────────────────────────────────────────────
//  Recipe Card Model  (from complexSearch — partial data)
// ─────────────────────────────────────────────────────────────
class RecipeCard {
  final int    id;
  final String title;
  final String image;
  final int?   readyInMinutes;
  final int?   servings;

  const RecipeCard({
    required this.id,
    required this.title,
    required this.image,
    this.readyInMinutes,
    this.servings,
  });

  factory RecipeCard.fromJson(Map<String, dynamic> json) => RecipeCard(
    id:             json['id']             ?? 0,
    title:          json['title']          ?? '',
    image:          json['image']          ?? '',
    readyInMinutes: json['readyInMinutes'],
    servings:       json['servings'],
  );
}

// ─────────────────────────────────────────────────────────────
//  Full Recipe Model  (from /recipes/{id}/information)
// ─────────────────────────────────────────────────────────────
class Recipe {
  final int               id;
  final String            title;
  final String            image;
  final String            summary;          // HTML summary
  final String            instructions;     // Plain text fallback
  final List<InstructionStep> steps;        // Structured steps
  final List<Ingredient>  ingredients;
  final Nutrition?        nutrition;
  final int               readyInMinutes;
  final int               servings;
  final bool              vegetarian;
  final bool              vegan;
  final bool              glutenFree;
  final bool              dairyFree;
  final List<String>      cuisines;
  final List<String>      dishTypes;
  final List<String>      diets;
  final double            healthScore;
  final String?           sourceUrl;
  final String?           creditsText;

  const Recipe({
    required this.id,
    required this.title,
    required this.image,
    required this.summary,
    required this.instructions,
    required this.steps,
    required this.ingredients,
    this.nutrition,
    required this.readyInMinutes,
    required this.servings,
    required this.vegetarian,
    required this.vegan,
    required this.glutenFree,
    required this.dairyFree,
    required this.cuisines,
    required this.dishTypes,
    required this.diets,
    required this.healthScore,
    this.sourceUrl,
    this.creditsText,
  });

  // ── From Spoonacular /information JSON ────────────────────────
  factory Recipe.fromSpoonacular(Map<String, dynamic> json) {
    // Parse structured steps from analyzedInstructions
    final steps = <InstructionStep>[];
    final analyzed = json['analyzedInstructions'] as List?;
    if (analyzed != null && analyzed.isNotEmpty) {
      final stepsJson = analyzed.first['steps'] as List? ?? [];
      for (final s in stepsJson) {
        steps.add(InstructionStep.fromJson(s));
      }
    }

    // Parse ingredients
    final extIngredients = json['extendedIngredients'] as List? ?? [];
    final ingredients = extIngredients
        .map((i) => Ingredient.fromSpoonacular(i))
        .toList();

    // Parse nutrition
    Nutrition? nutrition;
    if (json['nutrition'] != null) {
      nutrition = Nutrition.fromSpoonacular(json['nutrition']);
    }

    // Helper to safely cast list
    List<String> _strList(dynamic raw) =>
        raw is List ? raw.map((e) => e.toString()).toList() : [];

    return Recipe(
      id:             json['id']             ?? 0,
      title:          json['title']          ?? '',
      image:          json['image']          ?? '',
      summary:        json['summary']        ?? '',
      instructions:   json['instructions']   ?? '',
      steps:          steps,
      ingredients:    ingredients,
      nutrition:      nutrition,
      readyInMinutes: json['readyInMinutes'] ?? 0,
      servings:       json['servings']       ?? 0,
      vegetarian:     json['vegetarian']     ?? false,
      vegan:          json['vegan']          ?? false,
      glutenFree:     json['glutenFree']     ?? false,
      dairyFree:      json['dairyFree']      ?? false,
      cuisines:       _strList(json['cuisines']),
      dishTypes:      _strList(json['dishTypes']),
      diets:          _strList(json['diets']),
      healthScore:    (json['healthScore'] ?? 0).toDouble(),
      sourceUrl:      json['sourceUrl'],
      creditsText:    json['creditsText'],
    );
  }

  // ── To / From SQLite  (store minimal data for favourites) ─────
  Map<String, dynamic> toMap() => {
    'id':           id,
    'name':         title,
    'category':     dishTypes.isNotEmpty ? dishTypes.first : '',
    'area':         cuisines.isNotEmpty  ? cuisines.first  : '',
    'instructions': instructions,
    'thumbnail':    image,
    'youtube_url':  null,
    'tags':         diets.join(','),
  };

  factory Recipe.fromMap(Map<String, dynamic> map) => Recipe(
    id:             int.tryParse(map['id'].toString()) ?? 0,
    title:          map['name']         ?? '',
    image:          map['thumbnail']    ?? '',
    summary:        '',
    instructions:   map['instructions'] ?? '',
    steps:          [],
    ingredients:    [],
    nutrition:      null,
    readyInMinutes: 0,
    servings:       0,
    vegetarian:     false,
    vegan:          false,
    glutenFree:     false,
    dairyFree:      false,
    cuisines:       map['area'] != null && map['area'] != ''
                        ? [map['area']] : [],
    dishTypes:      map['category'] != null && map['category'] != ''
                        ? [map['category']] : [],
    diets:          map['tags'] != null && map['tags'] != ''
                        ? map['tags'].split(',') : [],
    healthScore:    0,
  );

  // ── Getters ───────────────────────────────────────────────────
  String get name      => title;
  String get thumbnail => image;
  String get area      => cuisines.isNotEmpty ? cuisines.first : '';
  String get category  => dishTypes.isNotEmpty ? dishTypes.first : '';
  String get idStr     => id.toString();

  // Diet badge labels
  List<String> get dietBadges {
    final badges = <String>[];
    if (vegetarian) badges.add('Vegetarian');
    if (vegan)      badges.add('Vegan');
    if (glutenFree) badges.add('Gluten Free');
    if (dairyFree)  badges.add('Dairy Free');
    return badges;
  }

  // Strip HTML tags from summary
  String get cleanSummary => summary
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .trim();
}

// ─────────────────────────────────────────────────────────────
//  MealCategory shim  (so CategoryScreen still works)
//  In V2 categories are diet/cuisine strings, not objects
// ─────────────────────────────────────────────────────────────
class MealCategory {
  final String id;
  final String name;
  final String thumbnail;
  final String description;
  final String filterType; // 'diet' | 'cuisine' | 'type'

  const MealCategory({
    required this.id,
    required this.name,
    required this.thumbnail,
    required this.description,
    this.filterType = 'cuisine',
  });
}

// ─────────────────────────────────────────────────────────────
//  MealPlan Model  (unchanged from V1)
// ─────────────────────────────────────────────────────────────
class MealPlan {
  final int?   id;
  final String recipeId;
  final String recipeName;
  final String recipeThumbnail;
  final String date;
  final String time;
  final String? note;

  const MealPlan({
    this.id,
    required this.recipeId,
    required this.recipeName,
    required this.recipeThumbnail,
    required this.date,
    required this.time,
    this.note,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'recipe_id':        recipeId,
    'recipe_name':      recipeName,
    'recipe_thumbnail': recipeThumbnail,
    'date':             date,
    'time':             time,
    'note':             note,
  };

  factory MealPlan.fromMap(Map<String, dynamic> map) => MealPlan(
    id:              map['id'],
    recipeId:        map['recipe_id']        ?? '',
    recipeName:      map['recipe_name']       ?? '',
    recipeThumbnail: map['recipe_thumbnail']  ?? '',
    date:            map['date']              ?? '',
    time:            map['time']              ?? '',
    note:            map['note'],
  );

  MealPlan copyWith({
    int? id, String? recipeId, String? recipeName,
    String? recipeThumbnail, String? date, String? time, String? note,
  }) => MealPlan(
    id:              id              ?? this.id,
    recipeId:        recipeId        ?? this.recipeId,
    recipeName:      recipeName      ?? this.recipeName,
    recipeThumbnail: recipeThumbnail ?? this.recipeThumbnail,
    date:            date            ?? this.date,
    time:            time            ?? this.time,
    note:            note            ?? this.note,
  );
}

// ─────────────────────────────────────────────────────────────
//  RecipeNote Model  (unchanged from V1)
// ─────────────────────────────────────────────────────────────
class RecipeNote {
  final int?   id;
  final String recipeId;
  final String recipeName;
  final String recipeThumbnail;
  final String note;
  final String createdAt;

  const RecipeNote({
    this.id,
    required this.recipeId,
    required this.recipeName,
    required this.recipeThumbnail,
    required this.note,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'recipe_id':        recipeId,
    'recipe_name':      recipeName,
    'recipe_thumbnail': recipeThumbnail,
    'note':             note,
    'created_at':       createdAt,
  };

  factory RecipeNote.fromMap(Map<String, dynamic> map) => RecipeNote(
    id:              map['id'],
    recipeId:        map['recipe_id']        ?? '',
    recipeName:      map['recipe_name']       ?? '',
    recipeThumbnail: map['recipe_thumbnail']  ?? '',
    note:            map['note']              ?? '',
    createdAt:       map['created_at']        ?? '',
  );

  RecipeNote copyWith({
    int? id, String? recipeId, String? recipeName,
    String? recipeThumbnail, String? note, String? createdAt,
  }) => RecipeNote(
    id:              id              ?? this.id,
    recipeId:        recipeId        ?? this.recipeId,
    recipeName:      recipeName      ?? this.recipeName,
    recipeThumbnail: recipeThumbnail ?? this.recipeThumbnail,
    note:            note            ?? this.note,
    createdAt:       createdAt       ?? this.createdAt,
  );
}