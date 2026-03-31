import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/recipe_model.dart';
import '../utils/app_constants.dart';

// ─────────────────────────────────────────────────────────────
//  Exceptions
// ─────────────────────────────────────────────────────────────
class ApiException implements Exception {
  final String message;
  final int?   statusCode;
  const ApiException(this.message, {this.statusCode});
  @override String toString() => 'ApiException: $message (code: $statusCode)';
}

class NetworkException implements Exception {
  final String message;
  const NetworkException(this.message);
  @override String toString() => 'NetworkException: $message';
}

class QuotaException implements Exception {
  @override String toString() =>
      'QuotaException: Daily Spoonacular limit reached (150 points/day free tier)';
}

// ─────────────────────────────────────────────────────────────
//  API Service V2  — 100% Spoonacular
// ─────────────────────────────────────────────────────────────
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final http.Client     _client  = http.Client();
  static const Duration _timeout = Duration(seconds: 15);

  String get _key => AppConstants.spoonacularKey;

  // ── Core GET ─────────────────────────────────────────────────
  Future<Map<String, dynamic>> _get(String url) async {
    try {
      final response = await _client
          .get(Uri.parse(url))
          .timeout(_timeout);

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      if (response.statusCode == 402) throw QuotaException();
      if (response.statusCode == 401) {
        throw const ApiException(
            'Invalid API key. Check your Spoonacular key in app_constants.dart.',
            statusCode: 401);
      }
      throw ApiException('Server error ${response.statusCode}',
          statusCode: response.statusCode);
    } on SocketException {
      throw const NetworkException(
          'No internet connection. Please check your network.');
    } on HttpException {
      throw const NetworkException('Failed to reach the server.');
    } on FormatException {
      throw const ApiException('Invalid response format from server.');
    }
  }

  // ── Build URL helper ──────────────────────────────────────────
  String _url(String base, Map<String, String> params) {
    final p = Map<String, String>.from(params);
    p['apiKey'] = _key;
    p['addRecipeInformation'] = 'false';
    final query = p.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$base?$query';
  }

  // ── Parse results list from complexSearch ────────────────────
  List<RecipeCard> _parseCards(Map<String, dynamic> data) {
    final results = data['results'] as List? ?? [];
    return results.map((r) => RecipeCard.fromJson(r)).toList();
  }

  // ═══════════════════════════════════════════════════════════
  //  1. SEARCH BY NAME
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> searchByName(String query,
      {int number = 12}) async {
    final data = await _get(_url(AppConstants.spoonSearch, {
      'query':  query,
      'number': '$number',
      'addRecipeInformation': 'true',
      'fillIngredients': 'false',
    }));
    return _parseCards(data);
  }

  // ═══════════════════════════════════════════════════════════
  //  2. SEARCH BY INGREDIENT
  //     Returns recipes that CONTAIN the ingredient
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> searchByIngredient(String ingredient,
      {int number = 12}) async {
    final data = await _get(_url(AppConstants.spoonSearch, {
      'includeIngredients': ingredient,
      'number':             '$number',
      'addRecipeInformation': 'true',
      'sort':               'max-used-ingredients',
    }));
    return _parseCards(data);
  }

  // ═══════════════════════════════════════════════════════════
  //  3. FILTER BY DIET  (vegetarian, vegan, ketogenic …)
  //     This is the CORRECT way to get truly vegetarian recipes
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> searchByDiet(String diet,
      {int number = 12}) async {
    final data = await _get(_url(AppConstants.spoonSearch, {
      'diet':   diet,
      'number': '$number',
      'addRecipeInformation': 'true',
      'sort':   'popularity',
    }));
    return _parseCards(data);
  }

  // ═══════════════════════════════════════════════════════════
  //  4. FILTER BY CUISINE  (Indian, Italian, Mexican …)
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> searchByCuisine(String cuisine,
      {int number = 12}) async {
    final data = await _get(_url(AppConstants.spoonSearch, {
      'cuisine': cuisine,
      'number':  '$number',
      'addRecipeInformation': 'true',
      'sort':    'popularity',
    }));
    return _parseCards(data);
  }

  // ═══════════════════════════════════════════════════════════
  //  5. FILTER BY MEAL TYPE  (breakfast, dessert, soup …)
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> searchByType(String type,
      {int number = 12}) async {
    final data = await _get(_url(AppConstants.spoonSearch, {
      'type':   type,
      'number': '$number',
      'addRecipeInformation': 'true',
      'sort':   'popularity',
    }));
    return _parseCards(data);
  }

  // ═══════════════════════════════════════════════════════════
  //  6. COMBINED SEARCH (diet + cuisine + name together)
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> combinedSearch({
    String? query,
    String? diet,
    String? cuisine,
    String? type,
    int     number = 12,
  }) async {
    final params = <String, String>{
      'number': '$number',
      'addRecipeInformation': 'true',
      'sort': 'popularity',
    };
    if (query   != null && query.isNotEmpty)   params['query']   = query;
    if (diet    != null && diet.isNotEmpty)    params['diet']    = diet;
    if (cuisine != null && cuisine.isNotEmpty) params['cuisine'] = cuisine;
    if (type    != null && type.isNotEmpty)    params['type']    = type;

    final data = await _get(_url(AppConstants.spoonSearch, params));
    return _parseCards(data);
  }

  // ═══════════════════════════════════════════════════════════
  //  7. GET FULL RECIPE BY ID
  //     Includes: nutrition, instructions, ingredients, diets
  //     Cost: 1 point
  // ═══════════════════════════════════════════════════════════
  Future<Recipe?> getRecipeById(int id) async {
    final url =
        '${AppConstants.spoonInfo}/$id/information'
        '?includeNutrition=true'
        '&apiKey=$_key';
    try {
      final data = await _get(url);
      return Recipe.fromSpoonacular(data);
    } catch (_) {
      return null;
    }
  }

  // Also accepts string id for compatibility with RecipeCard
  Future<Recipe?> getRecipeByIdStr(String id) =>
      getRecipeById(int.tryParse(id) ?? 0);

  // ═══════════════════════════════════════════════════════════
  //  8. RANDOM RECIPES
  //     Cost: 1 point per recipe
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> getRandomRecipes(
      {int number = 6, String? tags}) async {
    final params = <String, String>{
      'number': '$number',
      'apiKey': _key,
    };
    if (tags != null) params['tags'] = tags;

    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final data = await _get('${AppConstants.spoonRandom}?$query');

    final recipes = data['recipes'] as List? ?? [];
    return recipes.map((r) => RecipeCard.fromJson(r)).toList();
  }

  // ═══════════════════════════════════════════════════════════
  //  9. POPULAR RECIPES  (sort by popularity)
  // ═══════════════════════════════════════════════════════════
  Future<List<RecipeCard>> getPopularRecipes({int number = 10}) async {
    final data = await _get(_url(AppConstants.spoonSearch, {
      'sort':   'popularity',
      'number': '$number',
      'addRecipeInformation': 'true',
    }));
    return _parseCards(data);
  }

  void dispose() => _client.close();
}

// ─────────────────────────────────────────────────────────────
//  Cook Time Formatter  (Spoonacular gives readyInMinutes)
// ─────────────────────────────────────────────────────────────
class CookTimeEstimator {
  static String formatTime(int minutes) {
    if (minutes <= 0) return '';
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  // Keep for compatibility — not used in V2 since we have real data
  static int estimateMinutes(String instructions) => 30;
}