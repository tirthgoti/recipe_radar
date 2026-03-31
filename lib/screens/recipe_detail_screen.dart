import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../models/recipe_model.dart';
import '../providers/app_provider.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';

class RecipeDetailScreen extends StatefulWidget {
  // In V2 we receive a RecipeCard (from list) and fetch full data
  final RecipeCard card;
  const RecipeDetailScreen({super.key, required this.card});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen>
    with SingleTickerProviderStateMixin {

  Recipe? _fullRecipe;
  bool    _loading  = true;
  bool    _isFav    = false;
  int     _activeTab = 0; // 0=Ingredients 1=Instructions 2=Nutrition

  late AnimationController _fabAnim;
  late Animation<double>   _fabScale;
  final ApiService _api = ApiService();

  @override
  void initState() {
    super.initState();
    _fabAnim  = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _fabScale = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _fabAnim, curve: Curves.elasticOut));
    _loadRecipe();
    _checkFav();
  }

  @override
  void dispose() { _fabAnim.dispose(); super.dispose(); }

  Future<void> _loadRecipe() async {
    try {
      // Single call — gets recipe + nutrition + instructions all at once
      final full = await _api.getRecipeById(widget.card.id);
      if (mounted) {
        setState(() { _fullRecipe = full; _loading = false; });
        _fabAnim.forward();
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkFav() async {
    final v = await context.read<RecipeProvider>()
        .isFavourite(widget.card.id.toString());
    if (mounted) setState(() => _isFav = v);
  }

  Future<void> _toggleFav() async {
    if (_fullRecipe == null) return;
    await context.read<RecipeProvider>().toggleFavourite(_fullRecipe!);
    if (mounted) setState(() => _isFav = !_isFav);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(_isFav ? '❤️ Added to Favourites' : '💔 Removed'),
      duration: AppConstants.snackDuration));
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url.trim());
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      try { await launchUrl(uri, mode: LaunchMode.inAppBrowserView); }
      catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open: $url')));
      }
    }
  }

  void _showPlannerSheet() {
    if (_fullRecipe == null) return;
    final recipe   = _fullRecipe!;
    DateTime date  = DateTime.now();
    TimeOfDay time = TimeOfDay.now();
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context, isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => _Sheet(children: [
          Text('Add to Meal Planner', style: AppTheme.headline3(context)),
          const SizedBox(height: 4),
          Text(recipe.title, style: AppTheme.body2(context)),
          const SizedBox(height: 20),
          _SheetRow(icon: Icons.calendar_today_outlined, label: 'Date',
            value: DateFormat('EEE, MMM d yyyy').format(date),
            onTap: () async {
              final p = await showDatePicker(
                context: context, initialDate: date,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
                builder: (c, child) => Theme(data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(
                      primary: AppTheme.primary)), child: child!));
              if (p != null) setS(() => date = p);
            }),
          const SizedBox(height: 10),
          _SheetRow(icon: Icons.access_time_outlined, label: 'Time',
            value: time.format(context),
            onTap: () async {
              final p = await showTimePicker(
                context: context, initialTime: time,
                builder: (c, child) => Theme(data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(
                      primary: AppTheme.primary)), child: child!));
              if (p != null) setS(() => time = p);
            }),
          const SizedBox(height: 14),
          TextField(controller: noteCtrl, maxLines: 2,
            decoration: const InputDecoration(hintText: 'Add a note (optional)...',
              prefixIcon: Icon(Icons.note_outlined))),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Save to Planner'),
              onPressed: () async {
                await context.read<MealPlanProvider>().addPlan(MealPlan(
                  recipeId:        recipe.idStr,
                  recipeName:      recipe.title,
                  recipeThumbnail: recipe.image,
                  date: DateFormat('yyyy-MM-dd').format(date),
                  time: time.format(context),
                  note: noteCtrl.text.trim().isEmpty
                      ? null : noteCtrl.text.trim()));
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('📅 Added to Meal Planner!')));
              })),
        ])));
  }

  void _showNoteDialog() {
    if (_fullRecipe == null) return;
    final recipe   = _fullRecipe!;
    final noteCtrl = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Add Note'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(recipe.title, style: AppTheme.body2(context)),
        const SizedBox(height: 12),
        TextField(controller: noteCtrl, maxLines: 4, autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Write your cooking notes here...')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            if (noteCtrl.text.trim().isEmpty) return;
            await context.read<NotesProvider>().addNote(RecipeNote(
              recipeId:        recipe.idStr,
              recipeName:      recipe.title,
              recipeThumbnail: recipe.image,
              note:            noteCtrl.text.trim(),
              createdAt:       DateTime.now().toIso8601String()));
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('📝 Note saved!')));
          },
          child: const Text('Save')),
      ]));
  }

  void _showShoppingList() {
    if (_fullRecipe == null) return;
    final ings    = _fullRecipe!.ingredients;
    final checked = <int>{};
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) =>
        DraggableScrollableSheet(
          initialChildSize: 0.65, maxChildSize: 0.92, minChildSize: 0.4,
          builder: (_, ctrl) => Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28))),
            child: Column(children: [
              Center(child: Container(margin: const EdgeInsets.only(top: 12),
                width: 40, height: 4,
                decoration: BoxDecoration(color: AppTheme.lightDivider,
                    borderRadius: BorderRadius.circular(2)))),
              Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(children: [
                  const Icon(Icons.shopping_cart_outlined,
                      color: AppTheme.primary),
                  const SizedBox(width: 10),
                  Text('Shopping List', style: AppTheme.headline3(context)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setS(() {
                      checked.length == ings.length
                          ? checked.clear()
                          : checked.addAll(
                              List.generate(ings.length, (i) => i));
                    }),
                    child: Text(checked.length == ings.length
                        ? 'Uncheck all' : 'Check all',
                      style: const TextStyle(color: AppTheme.primary))),
                ])),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  Expanded(child: LinearProgressIndicator(
                    value: ings.isEmpty ? 0 : checked.length / ings.length,
                    backgroundColor: AppTheme.lightDivider,
                    color: AppTheme.success,
                    borderRadius: BorderRadius.circular(4), minHeight: 6)),
                  const SizedBox(width: 10),
                  Text('${checked.length}/${ings.length}',
                    style: const TextStyle(color: AppTheme.success,
                        fontWeight: FontWeight.w700, fontSize: 12)),
                ])),
              const SizedBox(height: 8),
              Expanded(child: ListView.builder(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: ings.length,
                itemBuilder: (_, i) {
                  final ing = ings[i];
                  final done = checked.contains(i);
                  return GestureDetector(
                    onTap: () => setS(() =>
                        done ? checked.remove(i) : checked.add(i)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: done ? AppTheme.success.withOpacity(0.08)
                            : Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: done
                            ? AppTheme.success.withOpacity(0.4)
                            : AppTheme.lightDivider)),
                      child: Row(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 22, height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done ? AppTheme.success : Colors.transparent,
                            border: Border.all(color: done
                                ? AppTheme.success : AppTheme.lightDivider,
                                width: 2)),
                          child: done ? const Icon(Icons.check,
                              color: Colors.white, size: 13) : null),
                        const SizedBox(width: 12),
                        Expanded(child: Text(ing.name, style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14,
                          decoration: done ? TextDecoration.lineThrough : null,
                          color: done ? AppTheme.lightSubtext : null))),
                        Text(ing.measure, style: TextStyle(
                          color: done ? AppTheme.lightSubtext : AppTheme.primary,
                          fontWeight: FontWeight.w600, fontSize: 13)),
                      ])));
                })),
            ])))));
  }

  @override
  Widget build(BuildContext context) {
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final recipe    = _fullRecipe;
    final cookTime  = recipe?.readyInMinutes ?? widget.card.readyInMinutes ?? 0;
    final hasNutrition = recipe?.nutrition != null &&
        !(recipe!.nutrition!.isEmpty);

    return Scaffold(
      body: CustomScrollView(slivers: [

        // ── Hero App Bar ─────────────────────────────────────────
        SliverAppBar(
          expandedHeight: 300, pinned: true,
          backgroundColor: isDark ? AppTheme.darkSurface : Colors.white,
          leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.35),
                  shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back,
                  color: Colors.white, size: 20))),
          actions: [
            GestureDetector(
              onTap: recipe != null ? _toggleFav : null,
              child: Container(margin: const EdgeInsets.all(8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.35), shape: BoxShape.circle),
                child: Icon(_isFav ? Icons.favorite : Icons.favorite_border,
                  color: _isFav ? Colors.red : Colors.white, size: 20))),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(children: [
              Positioned.fill(child: CachedNetworkImage(
                imageUrl: widget.card.image, fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: AppTheme.primary.withOpacity(0.15),
                  child: const Center(child: CircularProgressIndicator())),
                errorWidget: (_, __, ___) => Container(
                  color: AppTheme.primary.withOpacity(0.15),
                  child: const Icon(Icons.restaurant, size: 80,
                      color: AppTheme.primary)))),
              Positioned.fill(child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black.withOpacity(0.72)],
                  begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
              Positioned(bottom: 20, left: 20, right: 20,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.card.title, style: const TextStyle(
                    color: Colors.white, fontSize: 22,
                    fontWeight: FontWeight.w800, height: 1.2)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    if (recipe?.cuisines.isNotEmpty ?? false)
                      _InfoChip(icon: Icons.public_outlined,
                          label: recipe!.cuisines.first),
                    if (recipe?.dishTypes.isNotEmpty ?? false)
                      _InfoChip(icon: Icons.category_outlined,
                          label: recipe!.dishTypes.first),
                    if (cookTime > 0)
                      _InfoChip(icon: Icons.timer_outlined,
                          label: CookTimeEstimator.formatTime(cookTime)),
                    if (hasNutrition)
                      _InfoChip(icon: Icons.local_fire_department_outlined,
                          label: '${recipe!.nutrition!.calories.toStringAsFixed(0)} kcal'),
                    // Diet badges
                    if (recipe?.vegetarian ?? false)
                      _InfoChip(icon: Icons.eco_outlined, label: 'Vegetarian'),
                    if (recipe?.vegan ?? false)
                      _InfoChip(icon: Icons.eco, label: 'Vegan'),
                    if (recipe?.glutenFree ?? false)
                      _InfoChip(icon: Icons.do_not_disturb_alt_outlined,
                          label: 'Gluten Free'),
                  ]),
                ])),
            ])),
        ),

        // ── Body ─────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: _loading
              ? const Padding(padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator(
                      color: AppTheme.primary)))
              : recipe == null
                  ? const Padding(padding: EdgeInsets.all(32),
                      child: Center(child: Text('Failed to load recipe.')))
                  : Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                    // Action buttons
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                      child: Wrap(spacing: 10, runSpacing: 10, children: [
                        _ActionBtn(icon: Icons.calendar_month_outlined,
                            label: 'Plan Meal', onTap: _showPlannerSheet),
                        _ActionBtn(icon: Icons.note_add_outlined,
                            label: 'Add Note', onTap: _showNoteDialog),
                        _ActionBtn(icon: Icons.shopping_cart_outlined,
                            label: 'Shopping List', onTap: _showShoppingList),
                        if (recipe.sourceUrl != null)
                          _ActionBtn(icon: Icons.open_in_browser_outlined,
                            label: 'Full Recipe',
                            onTap: () => _openUrl(recipe.sourceUrl!)),
                      ])),

                    // Summary
                    if (recipe.cleanSummary.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: AppTheme.primary.withOpacity(0.15))),
                          child: Text(
                            recipe.cleanSummary.length > 250
                                ? '${recipe.cleanSummary.substring(0, 250)}...'
                                : recipe.cleanSummary,
                            style: AppTheme.body2(context)
                                .copyWith(height: 1.5)))),

                    // Health score
                    if (recipe.healthScore > 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        child: Row(children: [
                          const Icon(Icons.favorite_outline,
                              color: AppTheme.success, size: 16),
                          const SizedBox(width: 6),
                          Text('Health Score: ',
                              style: AppTheme.body2(context)),
                          Text('${recipe.healthScore.toStringAsFixed(0)}/100',
                              style: const TextStyle(color: AppTheme.success,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(width: 10),
                          Expanded(child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: recipe.healthScore / 100,
                              color: AppTheme.success,
                              backgroundColor:
                                  AppTheme.success.withOpacity(0.15),
                              minHeight: 6))),
                        ])),

                    // Tab selector
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: [
                          _TabBtn(
                            label: 'Ingredients (${recipe.ingredients.length})',
                            isActive: _activeTab == 0,
                            onTap: () => setState(() => _activeTab = 0)),
                          const SizedBox(width: 10),
                          _TabBtn(label: 'Instructions (${recipe.steps.length})',
                            isActive: _activeTab == 1,
                            onTap: () => setState(() => _activeTab = 1)),
                          const SizedBox(width: 10),
                          _TabBtn(label: 'Nutrition',
                            isActive: _activeTab == 2,
                            onTap: () => setState(() => _activeTab = 2)),
                        ]))),

                    const SizedBox(height: 16),

                    // Tab content
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: _activeTab == 0
                          ? _IngredientsView(key: const ValueKey('ing'),
                              ingredients: recipe.ingredients)
                          : _activeTab == 1
                              ? _InstructionsView(key: const ValueKey('ins'),
                                  steps: recipe.steps,
                                  fallback: recipe.instructions)
                              : _NutritionView(key: const ValueKey('nut'),
                                  nutrition: recipe.nutrition)),

                    const SizedBox(height: 40),
                  ])),
      ]),
      floatingActionButton: !_loading && recipe != null
          ? ScaleTransition(scale: _fabScale,
              child: FloatingActionButton.extended(
                onPressed: _showPlannerSheet,
                backgroundColor: AppTheme.primary,
                icon: const Icon(Icons.calendar_month, color: Colors.white),
                label: const Text('Plan Meal',
                    style: TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w600))))
          : null,
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Ingredients View
// ─────────────────────────────────────────────────────────────
class _IngredientsView extends StatefulWidget {
  final List<Ingredient> ingredients;
  const _IngredientsView({super.key, required this.ingredients});
  @override State<_IngredientsView> createState() => _IngredientsViewState();
}

class _IngredientsViewState extends State<_IngredientsView> {
  final Set<int> _checked = {};

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: LinearProgressIndicator(
            value: widget.ingredients.isEmpty
                ? 0 : _checked.length / widget.ingredients.length,
            backgroundColor: AppTheme.lightDivider,
            color: AppTheme.success,
            borderRadius: BorderRadius.circular(4), minHeight: 6)),
          const SizedBox(width: 12),
          Text('${_checked.length}/${widget.ingredients.length}',
            style: const TextStyle(fontSize: 12,
                fontWeight: FontWeight.w600, color: AppTheme.success)),
        ]),
        const SizedBox(height: 14),
        ...widget.ingredients.asMap().entries.map((e) {
          final i = e.key; final ing = e.value;
          final done = _checked.contains(i);
          return GestureDetector(
            onTap: () => setState(() =>
                done ? _checked.remove(i) : _checked.add(i)),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: done ? AppTheme.success.withOpacity(0.08)
                    : Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: done
                    ? AppTheme.success.withOpacity(0.4)
                    : AppTheme.lightDivider)),
              child: Row(children: [
                // Spoonacular ingredient image
                if (ing.thumbnailUrl.isNotEmpty)
                  ClipRRect(borderRadius: BorderRadius.circular(8),
                    child: Image.network(ing.thumbnailUrl,
                      width: 38, height: 38, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 38, height: 38,
                        color: AppTheme.primary.withOpacity(0.1),
                        child: const Icon(Icons.egg_outlined,
                            color: AppTheme.primary, size: 20))))
                else
                  Container(width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.egg_outlined,
                        color: AppTheme.primary, size: 20)),
                const SizedBox(width: 12),
                Expanded(child: Text(ing.name, style: TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 14,
                  decoration: done ? TextDecoration.lineThrough : null,
                  color: done ? AppTheme.lightSubtext : null))),
                Text(ing.measure, style: TextStyle(
                  color: done ? AppTheme.lightSubtext : AppTheme.primary,
                  fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? AppTheme.success : Colors.transparent,
                    border: Border.all(color: done
                        ? AppTheme.success : AppTheme.lightDivider, width: 2)),
                  child: done ? const Icon(Icons.check,
                      color: Colors.white, size: 13) : null),
              ])));
        }),
      ]));
  }
}

// ─────────────────────────────────────────────────────────────
//  Instructions View — uses Spoonacular structured steps
// ─────────────────────────────────────────────────────────────
class _InstructionsView extends StatelessWidget {
  final List<InstructionStep> steps;
  final String fallback;
  const _InstructionsView({super.key, required this.steps,
      required this.fallback});

  @override
  Widget build(BuildContext context) {
    // Use structured steps if available, else split fallback text
    final displaySteps = steps.isNotEmpty
        ? steps.map((s) => s.step).toList()
        : fallback.split('\n')
            .map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

    if (displaySteps.isEmpty) {
      return Padding(padding: const EdgeInsets.all(24),
        child: Center(child: Text('No instructions available.',
            style: AppTheme.body2(context))));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: displaySteps.asMap().entries.map((e) {
        final i = e.key; final step = e.value;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 32, height: 32,
              decoration: BoxDecoration(color: AppTheme.primary,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(
                  color: AppTheme.primary.withOpacity(0.35),
                  blurRadius: 8, offset: const Offset(0, 3))]),
              child: Center(child: Text('${i+1}', style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800,
                fontSize: 12)))),
            const SizedBox(width: 14),
            Expanded(child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
                    blurRadius: 6, offset: const Offset(0, 2))]),
              child: Text(step,
                  style: AppTheme.body1(context).copyWith(height: 1.55)))),
          ]));
      }).toList()));
  }
}

// ─────────────────────────────────────────────────────────────
//  Nutrition View — data comes directly from /information call
// ─────────────────────────────────────────────────────────────
class _NutritionView extends StatelessWidget {
  final Nutrition? nutrition;
  const _NutritionView({super.key, this.nutrition});

  @override
  Widget build(BuildContext context) {
    if (nutrition == null || nutrition!.isEmpty) {
      return Padding(padding: const EdgeInsets.all(32),
        child: Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('📊', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text('Nutrition unavailable', style: AppTheme.headline3(context)),
          const SizedBox(height: 8),
          Text('This recipe does not have nutrition data.',
              style: AppTheme.body2(context), textAlign: TextAlign.center),
        ])));
    }

    final n = nutrition!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Source badge
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.green.withOpacity(0.3))),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.verified_outlined, color: Colors.green, size: 13),
              SizedBox(width: 5),
              Text('Powered by Spoonacular',
                style: TextStyle(color: Colors.green,
                    fontSize: 11, fontWeight: FontWeight.w600)),
            ])),
          const Spacer(),
          Text('Per serving', style: AppTheme.body2(context)
              .copyWith(fontSize: 11)),
        ]),

        const SizedBox(height: 16),

        // Calories card
        Container(
          width: double.infinity, padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.primary,
              AppTheme.primaryDark], begin: Alignment.topLeft,
              end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            const Icon(Icons.local_fire_department,
                color: Colors.white, size: 36),
            const SizedBox(width: 16),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.calories.toStringAsFixed(0),
                style: const TextStyle(color: Colors.white,
                    fontSize: 36, fontWeight: FontWeight.w900)),
              const Text('Calories (kcal)',
                style: TextStyle(color: Colors.white70, fontSize: 14)),
            ]),
            const Spacer(),
            SizedBox(width: 56, height: 56,
              child: CircularProgressIndicator(
                value: n.calPercent, strokeWidth: 6,
                backgroundColor: Colors.white24, color: Colors.white)),
          ])),

        const SizedBox(height: 16),

        // Macro grid
        GridView.count(crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.7,
          children: [
            _MacroCard(label: 'Protein',
                value: '${n.protein.toStringAsFixed(1)}g',
                percent: n.protPercent, color: const Color(0xFF2196F3),
                icon: Icons.fitness_center_outlined),
            _MacroCard(label: 'Carbs',
                value: '${n.carbs.toStringAsFixed(1)}g',
                percent: n.carbPercent, color: const Color(0xFFFF9800),
                icon: Icons.grain_outlined),
            _MacroCard(label: 'Fat',
                value: '${n.fat.toStringAsFixed(1)}g',
                percent: n.fatPercent, color: const Color(0xFFE91E63),
                icon: Icons.opacity_outlined),
            _MacroCard(label: 'Fiber',
                value: '${n.fiber.toStringAsFixed(1)}g',
                percent: n.fiberPercent, color: const Color(0xFF4CAF50),
                icon: Icons.eco_outlined),
          ]),

        const SizedBox(height: 16),

        // Macro breakdown bar chart
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [AppTheme.softShadow()]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Macro Breakdown',
                style: AppTheme.headline3(context).copyWith(fontSize: 14)),
              const SizedBox(height: 14),
              _MacroBar(label: 'Protein', value: n.protein,
                  total: n.protein + n.fat + n.carbs,
                  color: const Color(0xFF2196F3)),
              const SizedBox(height: 10),
              _MacroBar(label: 'Carbs', value: n.carbs,
                  total: n.protein + n.fat + n.carbs,
                  color: const Color(0xFFFF9800)),
              const SizedBox(height: 10),
              _MacroBar(label: 'Fat', value: n.fat,
                  total: n.protein + n.fat + n.carbs,
                  color: const Color(0xFFE91E63)),
              if (n.sodium > 0) ...[
                const SizedBox(height: 10),
                _MacroBar(label: 'Sodium',
                    value: n.sodium / 1000,
                    total: 2.3,
                    color: const Color(0xFF9C27B0)),
              ],
            ])),

        Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(
            '* Values are estimates per serving and may vary.',
            style: AppTheme.body2(context).copyWith(fontSize: 10),
            textAlign: TextAlign.center)),
      ]));
  }
}

// ─────────────────────────────────────────────────────────────
//  Helper Widgets (shared)
// ─────────────────────────────────────────────────────────────
class _MacroCard extends StatelessWidget {
  final String label, value; final double percent;
  final Color color; final IconData icon;
  const _MacroCard({required this.label, required this.value,
      required this.percent, required this.color, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: color.withOpacity(0.07),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withOpacity(0.2))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Row(children: [Icon(icon, color: color, size: 16),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: color,
            fontSize: 12, fontWeight: FontWeight.w600))]),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(color: color,
            fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        ClipRRect(borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: percent,
            backgroundColor: color.withOpacity(0.15),
            color: color, minHeight: 4)),
      ]),
    ]));
}

class _MacroBar extends StatelessWidget {
  final String label; final double value, total; final Color color;
  const _MacroBar({required this.label, required this.value,
      required this.total, required this.color});
  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    return Row(children: [
      SizedBox(width: 60, child: Text(label, style: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600))),
      Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(value: pct,
          backgroundColor: color.withOpacity(0.12),
          color: color, minHeight: 10))),
      const SizedBox(width: 10),
      SizedBox(width: 44, child: Text('${value.toStringAsFixed(1)}g',
        textAlign: TextAlign.right,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
            color: color))),
    ]);
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon; final String label;
  const _InfoChip({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: Colors.white70, size: 12), const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: Colors.white,
          fontSize: 11, fontWeight: FontWeight.w500)),
    ]));
}

class _ActionBtn extends StatelessWidget {
  final IconData icon; final String label;
  final VoidCallback onTap; final Color? color;
  const _ActionBtn({required this.icon, required this.label,
      required this.onTap, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.primary;
    return GestureDetector(onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: c.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.withOpacity(0.3))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: c, size: 18), const SizedBox(width: 6),
          Text(label, style: TextStyle(color: c,
              fontWeight: FontWeight.w600, fontSize: 13)),
        ])));
  }
}

class _TabBtn extends StatelessWidget {
  final String label; final bool isActive; final VoidCallback onTap;
  const _TabBtn({required this.label, required this.isActive,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap,
    child: AnimatedContainer(duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isActive
            ? AppTheme.primary : AppTheme.lightDivider)),
      child: Text(label, style: TextStyle(
        color: isActive ? Colors.white : AppTheme.lightSubtext,
        fontWeight: FontWeight.w600, fontSize: 13))));
}

class _SheetRow extends StatelessWidget {
  final IconData icon; final String label, value; final VoidCallback onTap;
  const _SheetRow({required this.icon, required this.label,
      required this.value, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primary.withOpacity(0.2))),
      child: Row(children: [
        Icon(icon, color: AppTheme.primary, size: 20),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600,
            color: AppTheme.lightSubtext, fontSize: 13)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700,
            color: AppTheme.primary, fontSize: 14)),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right, color: AppTheme.primary, size: 18),
      ])));
}

class _Sheet extends StatelessWidget {
  final List<Widget> children;
  const _Sheet({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.only(left: 24, right: 24, top: 24,
      bottom: MediaQuery.of(context).viewInsets.bottom + 24),
    decoration: BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
    child: Column(mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start, children: [
      Center(child: Container(width: 40, height: 4,
        decoration: BoxDecoration(color: AppTheme.lightDivider,
            borderRadius: BorderRadius.circular(2)))),
      const SizedBox(height: 16),
      ...children,
    ]));
}