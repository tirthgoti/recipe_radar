import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/recipe_model.dart';
import '../utils/app_constants.dart';

class DatabaseHelper {
  // ── Singleton ─────────────────────────────────────────────────
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  // ── Init ──────────────────────────────────────────────────────
  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path   = join(dbPath, AppConstants.dbName);

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Favourites table
    await db.execute('''
      CREATE TABLE ${AppConstants.tableFavourites} (
        id               TEXT PRIMARY KEY,
        name             TEXT NOT NULL,
        category         TEXT,
        area             TEXT,
        instructions     TEXT,
        thumbnail        TEXT,
        youtube_url      TEXT,
        tags             TEXT
      )
    ''');

    // Meal plans table
    await db.execute('''
      CREATE TABLE ${AppConstants.tableMealPlans} (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id        TEXT NOT NULL,
        recipe_name      TEXT NOT NULL,
        recipe_thumbnail TEXT,
        date             TEXT NOT NULL,
        time             TEXT NOT NULL,
        note             TEXT
      )
    ''');

    // Notes table
    await db.execute('''
      CREATE TABLE ${AppConstants.tableNotes} (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id        TEXT NOT NULL,
        recipe_name      TEXT NOT NULL,
        recipe_thumbnail TEXT,
        note             TEXT NOT NULL,
        created_at       TEXT NOT NULL
      )
    ''');
  }

  // ════════════════════════════════════════════════════════════
  //  FAVOURITES CRUD
  // ════════════════════════════════════════════════════════════

  // CREATE
  Future<void> addFavourite(Recipe recipe) async {
    final db = await database;
    await db.insert(
      AppConstants.tableFavourites,
      recipe.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // READ ALL
  Future<List<Recipe>> getFavourites() async {
    final db   = await database;
    final maps = await db.query(AppConstants.tableFavourites);
    return maps.map((m) => Recipe.fromMap(m)).toList();
  }

  // READ ONE — check if a recipe is already saved
  Future<bool> isFavourite(String id) async {
    final db  = await database;
    final res = await db.query(
      AppConstants.tableFavourites,
      where: 'id = ?', whereArgs: [id],
    );
    return res.isNotEmpty;
  }

  // DELETE
  Future<void> removeFavourite(String id) async {
    final db = await database;
    await db.delete(
      AppConstants.tableFavourites,
      where: 'id = ?', whereArgs: [id],
    );
  }

  // ════════════════════════════════════════════════════════════
  //  MEAL PLANS CRUD
  // ════════════════════════════════════════════════════════════

  // CREATE
  Future<int> addMealPlan(MealPlan plan) async {
    final db = await database;
    return db.insert(AppConstants.tableMealPlans, plan.toMap());
  }

  // READ ALL
  Future<List<MealPlan>> getMealPlans() async {
    final db   = await database;
    final maps = await db.query(
      AppConstants.tableMealPlans,
      orderBy: 'date ASC, time ASC',
    );
    return maps.map((m) => MealPlan.fromMap(m)).toList();
  }

  // READ BY DATE
  Future<List<MealPlan>> getMealPlansByDate(String date) async {
    final db   = await database;
    final maps = await db.query(
      AppConstants.tableMealPlans,
      where: 'date = ?', whereArgs: [date],
      orderBy: 'time ASC',
    );
    return maps.map((m) => MealPlan.fromMap(m)).toList();
  }

  // UPDATE
  Future<void> updateMealPlan(MealPlan plan) async {
    final db = await database;
    await db.update(
      AppConstants.tableMealPlans,
      plan.toMap(),
      where: 'id = ?', whereArgs: [plan.id],
    );
  }

  // DELETE
  Future<void> deleteMealPlan(int id) async {
    final db = await database;
    await db.delete(
      AppConstants.tableMealPlans,
      where: 'id = ?', whereArgs: [id],
    );
  }

  // ════════════════════════════════════════════════════════════
  //  NOTES CRUD
  // ════════════════════════════════════════════════════════════

  // CREATE
  Future<int> addNote(RecipeNote note) async {
    final db = await database;
    return db.insert(AppConstants.tableNotes, note.toMap());
  }

  // READ ALL
  Future<List<RecipeNote>> getNotes() async {
    final db   = await database;
    final maps = await db.query(
      AppConstants.tableNotes,
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => RecipeNote.fromMap(m)).toList();
  }

  // READ BY RECIPE
  Future<List<RecipeNote>> getNotesByRecipe(String recipeId) async {
    final db   = await database;
    final maps = await db.query(
      AppConstants.tableNotes,
      where: 'recipe_id = ?', whereArgs: [recipeId],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => RecipeNote.fromMap(m)).toList();
  }

  // UPDATE
  Future<void> updateNote(RecipeNote note) async {
    final db = await database;
    await db.update(
      AppConstants.tableNotes,
      note.toMap(),
      where: 'id = ?', whereArgs: [note.id],
    );
  }

  // DELETE
  Future<void> deleteNote(int id) async {
    final db = await database;
    await db.delete(
      AppConstants.tableNotes,
      where: 'id = ?', whereArgs: [id],
    );
  }

  // ── Close DB ──────────────────────────────────────────────────
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
