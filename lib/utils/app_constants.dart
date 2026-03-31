class AppConstants {
  // ── App Info ──────────────────────────────────────────────────
  static const String appName    = 'RecipeRadar';
  static const String appVersion = '2.0.0';

  // ─────────────────────────────────────────────────────────────
  //  Spoonacular API  — ALL data comes from here in V2
  //  Free tier: 150 points/day
  //  Get key → https://spoonacular.com/food-api → Start for Free
  //  Replace the value below with your actual API key 👇
  // ─────────────────────────────────────────────────────────────
  static const String spoonacularKey  = 'YOUR_API_KEY_HERE';
  static const String spoonacularBase = 'https://api.spoonacular.com';

  // Search & list
  static const String spoonSearch  = '$spoonacularBase/recipes/complexSearch';
  static const String spoonRandom  = '$spoonacularBase/recipes/random';

  // Single recipe full info (includes nutrition + instructions)
  // Usage: $spoonInfo/{id}/information?includeNutrition=true
  static const String spoonInfo    = '$spoonacularBase/recipes';

  // ─────────────────────────────────────────────────────────────
  //  Supported diet filters  (Spoonacular diet= param)
  // ─────────────────────────────────────────────────────────────
  static const List<Map<String, String>> dietFilters = [
    {'label': '🥗 Vegetarian',    'value': 'vegetarian'},
    {'label': '🌱 Vegan',         'value': 'vegan'},
    {'label': '🥩 Paleo',         'value': 'paleo'},
    {'label': '🐟 Pescetarian',   'value': 'pescetarian'},
    {'label': '🥦 Ketogenic',     'value': 'ketogenic'},
    {'label': '🍞 Gluten Free',   'value': 'gluten free'},
    {'label': '🥛 Lacto-Veg',     'value': 'lacto vegetarian'},
    {'label': '🥚 Ovo-Veg',       'value': 'ovo vegetarian'},
    {'label': '💪 Whole30',       'value': 'whole30'},
    {'label': '🫀 Primal',        'value': 'primal'},
  ];

  // ─────────────────────────────────────────────────────────────
  //  Supported cuisine filters  (Spoonacular cuisine= param)
  // ─────────────────────────────────────────────────────────────
  static const List<Map<String, String>> cuisineFilters = [
    {'label': '🇮🇳 Indian',      'value': 'Indian'},
    {'label': '🇮🇹 Italian',     'value': 'Italian'},
    {'label': '🇲🇽 Mexican',     'value': 'Mexican'},
    {'label': '🇨🇳 Chinese',     'value': 'Chinese'},
    {'label': '🇯🇵 Japanese',    'value': 'Japanese'},
    {'label': '🇫🇷 French',      'value': 'French'},
    {'label': '🇬🇷 Greek',       'value': 'Greek'},
    {'label': '🇹🇷 Turkish',     'value': 'Turkish'},
    {'label': '🇹🇭 Thai',        'value': 'Thai'},
    {'label': '🇺🇸 American',    'value': 'American'},
    {'label': '🇪🇸 Spanish',     'value': 'Spanish'},
    {'label': '🇲🇦 Moroccan',    'value': 'Moroccan'},
    {'label': '🇰🇷 Korean',      'value': 'Korean'},
    {'label': '🇬🇧 British',     'value': 'British'},
    {'label': '🌍 African',      'value': 'African'},
    {'label': '🇻🇳 Vietnamese',  'value': 'Vietnamese'},
  ];

  // ─────────────────────────────────────────────────────────────
  //  Meal type filters  (Spoonacular type= param)
  // ─────────────────────────────────────────────────────────────
  static const List<Map<String, String>> mealTypeFilters = [
    {'label': '🥞 Breakfast',    'value': 'breakfast'},
    {'label': '🥗 Salad',        'value': 'salad'},
    {'label': '🍲 Main Course',  'value': 'main course'},
    {'label': '🍮 Dessert',      'value': 'dessert'},
    {'label': '🍹 Appetizer',    'value': 'appetizer'},
    {'label': '🥣 Soup',         'value': 'soup'},
    {'label': '🥙 Side Dish',    'value': 'side dish'},
    {'label': '🍱 Snack',        'value': 'snack'},
    {'label': '🥂 Beverage',     'value': 'beverage'},
    {'label': '🍰 Fingerfood',   'value': 'fingerfood'},
  ];

  // ─────────────────────────────────────────────────────────────
  //  SQLite
  // ─────────────────────────────────────────────────────────────
  static const String dbName          = 'recipe_radar_v2.db';
  static const int    dbVersion       = 1;
  static const String tableFavourites = 'favourites';
  static const String tableMealPlans  = 'meal_plans';
  static const String tableNotes      = 'notes';

  // ─────────────────────────────────────────────────────────────
  //  SharedPrefs Keys
  // ─────────────────────────────────────────────────────────────
  static const String prefDarkMode   = 'dark_mode';
  static const String prefOnboarded  = 'onboarded';
  static const String prefSearchHist = 'search_history';

  // ─────────────────────────────────────────────────────────────
  //  Routes
  // ─────────────────────────────────────────────────────────────
  static const String routeSplash     = '/';
  static const String routeHome       = '/home';
  static const String routeDetail     = '/detail';
  static const String routeSearch     = '/search';
  static const String routeFavourites = '/favourites';
  static const String routePlanner    = '/planner';
  static const String routeNotes      = '/notes';
  static const String routeSettings   = '/settings';
  static const String routeCategory   = '/category';

  // ─────────────────────────────────────────────────────────────
  //  Misc
  // ─────────────────────────────────────────────────────────────
  static const int      shimmerCount  = 6;
  static const Duration animDuration  = Duration(milliseconds: 400);
  static const Duration snackDuration = Duration(seconds: 2);
}