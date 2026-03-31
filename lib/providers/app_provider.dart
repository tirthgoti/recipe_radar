import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe_model.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';
import '../utils/app_constants.dart';

// ─────────────────────────────────────────────────────────────
//  Theme Provider
// ─────────────────────────────────────────────────────────────
class ThemeProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  ThemeProvider() { _loadTheme(); }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(AppConstants.prefDarkMode) ?? false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefDarkMode, _isDarkMode);
    notifyListeners();
  }
}

// ─────────────────────────────────────────────────────────────
//  Recipe Provider
// ─────────────────────────────────────────────────────────────
class RecipeProvider extends ChangeNotifier {
  final ApiService     _api = ApiService();
  final DatabaseHelper _db  = DatabaseHelper();

  // ── State ─────────────────────────────────────────────────────
  List<RecipeCard> _popular       = [];
  List<RecipeCard> _random        = [];
  List<RecipeCard> _searchResults = [];
  List<Recipe>     _favourites    = [];

  bool _loadingPopular = false;
  bool _loadingRandom  = false;
  bool _loadingSearch  = false;

  String? _error;
  String  _lastSearchLabel = '';

  // ── Getters ───────────────────────────────────────────────────
  List<RecipeCard> get popular       => _popular;
  List<RecipeCard> get random        => _random;
  List<RecipeCard> get searchResults => _searchResults;
  List<Recipe>     get favourites    => _favourites;

  bool get loadingPopular => _loadingPopular;
  bool get loadingRandom  => _loadingRandom;
  bool get loadingSearch  => _loadingSearch;

  String? get error           => _error;
  String  get lastSearchLabel => _lastSearchLabel;

  // ── Home Data ─────────────────────────────────────────────────
  Future<void> loadHomeData() async {
    await Future.wait([_loadPopular(), _loadRandom()]);
  }

  Future<void> _loadPopular() async {
    _loadingPopular = true; _error = null; notifyListeners();
    try { _popular = await _api.getPopularRecipes(); }
    catch (e) { _error = _friendlyError(e); }
    finally { _loadingPopular = false; notifyListeners(); }
  }

  Future<void> _loadRandom() async {
    _loadingRandom = true; notifyListeners();
    try { _random = await _api.getRandomRecipes(number: 6); }
    catch (e) { _error = _friendlyError(e); }
    finally { _loadingRandom = false; notifyListeners(); }
  }

  // ── Search by NAME ────────────────────────────────────────────
  Future<void> searchRecipes(String query) async {
    if (query.trim().isEmpty) { _searchResults = []; notifyListeners(); return; }
    _loadingSearch = true; _error = null;
    _lastSearchLabel = 'Results for "$query"';
    notifyListeners();
    try { _searchResults = await _api.searchByName(query.trim()); }
    catch (e) { _error = _friendlyError(e); _searchResults = []; }
    finally { _loadingSearch = false; notifyListeners(); }
  }

  // ── Search by INGREDIENT ──────────────────────────────────────
  Future<void> searchByIngredient(String ingredient) async {
    if (ingredient.trim().isEmpty) { _searchResults = []; notifyListeners(); return; }
    _loadingSearch = true; _error = null;
    _lastSearchLabel = 'Recipes with "${ingredient.trim()}"';
    notifyListeners();
    try { _searchResults = await _api.searchByIngredient(ingredient.trim()); }
    catch (e) { _error = _friendlyError(e); _searchResults = []; }
    finally { _loadingSearch = false; notifyListeners(); }
  }

  // ── Search by DIET ────────────────────────────────────────────
  Future<void> searchByDiet(String diet) async {
    _loadingSearch = true; _error = null;
    _lastSearchLabel = '$diet Recipes';
    notifyListeners();
    try { _searchResults = await _api.searchByDiet(diet); }
    catch (e) { _error = _friendlyError(e); _searchResults = []; }
    finally { _loadingSearch = false; notifyListeners(); }
  }

  // ── Search by CUISINE ─────────────────────────────────────────
  Future<void> searchByCuisine(String cuisine) async {
    _loadingSearch = true; _error = null;
    _lastSearchLabel = '$cuisine Cuisine';
    notifyListeners();
    try { _searchResults = await _api.searchByCuisine(cuisine); }
    catch (e) { _error = _friendlyError(e); _searchResults = []; }
    finally { _loadingSearch = false; notifyListeners(); }
  }

  // ── Search by MEAL TYPE ───────────────────────────────────────
  Future<void> searchByType(String type) async {
    _loadingSearch = true; _error = null;
    _lastSearchLabel = '$type Recipes';
    notifyListeners();
    try { _searchResults = await _api.searchByType(type); }
    catch (e) { _error = _friendlyError(e); _searchResults = []; }
    finally { _loadingSearch = false; notifyListeners(); }
  }

  void clearSearch() { _searchResults = []; _lastSearchLabel = ''; notifyListeners(); }

  // ── Favourites ────────────────────────────────────────────────
  Future<void> loadFavourites() async {
    _favourites = await _db.getFavourites(); notifyListeners();
  }

  Future<bool> isFavourite(String id) => _db.isFavourite(id);

  Future<void> toggleFavourite(Recipe recipe) async {
    final already = await _db.isFavourite(recipe.idStr);
    if (already) {
      await _db.removeFavourite(recipe.idStr);
      _favourites.removeWhere((r) => r.idStr == recipe.idStr);
    } else {
      await _db.addFavourite(recipe);
      _favourites.add(recipe);
    }
    notifyListeners();
  }

  // ── Error helper ──────────────────────────────────────────────
  String _friendlyError(Object e) {
    if (e is QuotaException) {
      return 'Daily API limit reached (150 calls/day on free tier). Try again tomorrow.';
    }
    if (e is NetworkException) return e.message;
    if (e is ApiException)     return e.message;
    return 'Something went wrong. Please try again.';
  }
}

// ─────────────────────────────────────────────────────────────
//  Meal Plan Provider  (unchanged logic, same DB)
// ─────────────────────────────────────────────────────────────
class MealPlanProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  List<MealPlan> _plans = [];
  List<MealPlan> get plans => _plans;

  Future<void> loadPlans() async {
    _plans = await _db.getMealPlans(); notifyListeners();
  }

  Future<List<MealPlan>> getPlansByDate(String date) =>
      _db.getMealPlansByDate(date);

  Future<void> addPlan(MealPlan plan) async {
    await _db.addMealPlan(plan); await loadPlans();
  }

  Future<void> updatePlan(MealPlan plan) async {
    await _db.updateMealPlan(plan); await loadPlans();
  }

  Future<void> deletePlan(int id) async {
    await _db.deleteMealPlan(id); await loadPlans();
  }
}

// ─────────────────────────────────────────────────────────────
//  Notes Provider  (unchanged)
// ─────────────────────────────────────────────────────────────
class NotesProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  List<RecipeNote> _notes = [];
  List<RecipeNote> get notes => _notes;

  Future<void> loadNotes() async {
    _notes = await _db.getNotes(); notifyListeners();
  }

  Future<List<RecipeNote>> getNotesByRecipe(String id) =>
      _db.getNotesByRecipe(id);

  Future<void> addNote(RecipeNote note) async {
    await _db.addNote(note); await loadNotes();
  }

  Future<void> updateNote(RecipeNote note) async {
    await _db.updateNote(note); await loadNotes();
  }

  Future<void> deleteNote(int id) async {
    await _db.deleteNote(id); await loadNotes();
  }
}

// ─────────────────────────────────────────────────────────────
//  Stats Provider
// ─────────────────────────────────────────────────────────────
class StatsProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  int    _totalFavourites = 0;
  int    _totalPlans      = 0;
  int    _totalNotes      = 0;
  String _topCategory     = '—';
  String _topCuisine      = '—';

  int    get totalFavourites => _totalFavourites;
  int    get totalPlans      => _totalPlans;
  int    get totalNotes      => _totalNotes;
  String get topCategory     => _topCategory;
  String get topArea         => _topCuisine;

  Future<void> loadStats() async {
    final favs  = await _db.getFavourites();
    final plans = await _db.getMealPlans();
    final notes = await _db.getNotes();

    _totalFavourites = favs.length;
    _totalPlans      = plans.length;
    _totalNotes      = notes.length;

    if (favs.isNotEmpty) {
      final catCount = <String, int>{};
      final areaCount = <String, int>{};
      for (final r in favs) {
        final cat  = r.category;
        final area = r.area;
        if (cat.isNotEmpty)  catCount[cat]   = (catCount[cat]   ?? 0) + 1;
        if (area.isNotEmpty) areaCount[area]  = (areaCount[area] ?? 0) + 1;
      }
      if (catCount.isNotEmpty) {
        _topCategory = catCount.entries
            .reduce((a, b) => a.value >= b.value ? a : b).key;
      }
      if (areaCount.isNotEmpty) {
        _topCuisine = areaCount.entries
            .reduce((a, b) => a.value >= b.value ? a : b).key;
      }
    }
    notifyListeners();
  }
}