import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/app_provider.dart';
import '../models/recipe_model.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';
import '../widgets/shimmer_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _ctrl  = TextEditingController();
  final FocusNode             _focus = FocusNode();
  List<String> _history              = [];
  late TabController _tabController;
  String? _selectedDiet;
  String? _selectedCuisine;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        context.read<RecipeProvider>().clearSearch();
        _ctrl.clear();
        setState(() { _selectedDiet = null; _selectedCuisine = null; });
      }
    });
    _loadHistory();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _tabController.dispose(); _ctrl.dispose(); _focus.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() =>
        _history = prefs.getStringList(AppConstants.prefSearchHist) ?? []);
  }

  Future<void> _saveHistory(String q) async {
    if (q.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    _history.remove(q);
    _history.insert(0, q);
    if (_history.length > 8) _history = _history.take(8).toList();
    await prefs.setStringList(AppConstants.prefSearchHist, _history);
    setState(() {});
  }

  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefSearchHist);
    setState(() => _history = []);
  }

  void _searchByName(String q) {
    if (q.trim().isEmpty) return;
    _saveHistory(q.trim());
    context.read<RecipeProvider>().searchRecipes(q.trim());
    _focus.unfocus();
  }

  void _searchByIngredient(String q) {
    if (q.trim().isEmpty) return;
    _saveHistory(q.trim());
    context.read<RecipeProvider>().searchByIngredient(q.trim());
    _focus.unfocus();
  }

  void _goToDetail(RecipeCard card) {
    Navigator.of(context).pushNamed(AppConstants.routeDetail, arguments: card);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.lightSubtext,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.search, size: 18),         text: 'Name'),
            Tab(icon: Icon(Icons.egg_outlined, size: 18),   text: 'Ingredient'),
            Tab(icon: Icon(Icons.eco_outlined, size: 18),   text: 'Diet'),
            Tab(icon: Icon(Icons.public_outlined, size: 18),text: 'Cuisine'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: By Name
          _TextSearchTab(
            ctrl: _ctrl, focus: _focus,
            hint: 'Search by dish name (e.g. Pasta, Biryani, Tacos)...',
            onSearch: _searchByName,
            history: _history, onHistory: (q) { _ctrl.text = q; _searchByName(q); },
            onClearHist: _clearHistory,
            suggestions: const ['Pasta','Pizza','Burger','Curry','Salad',
                'Soup','Sushi','Tacos','Biryani','Cake'],
            onGoToDetail: _goToDetail),

          // Tab 2: By Ingredient
          _TextSearchTab(
            ctrl: _ctrl, focus: _focus,
            hint: 'Search by ingredient (e.g. garlic, tomato, egg)...',
            onSearch: _searchByIngredient,
            history: _history, onHistory: (q) { _ctrl.text = q; _searchByIngredient(q); },
            onClearHist: _clearHistory,
            suggestions: const ['Garlic','Tomato','Chicken','Egg','Rice',
                'Cheese','Onion','Potato','Butter','Lemon'],
            onGoToDetail: _goToDetail),

          // Tab 3: By Diet
          _FilterTab(
            title: 'Filter by Diet',
            filters: AppConstants.dietFilters,
            selected: _selectedDiet,
            onSelect: (v) {
              setState(() => _selectedDiet = v);
              context.read<RecipeProvider>().searchByDiet(v);
            },
            onGoToDetail: _goToDetail),

          // Tab 4: By Cuisine
          _FilterTab(
            title: 'Filter by Cuisine',
            filters: AppConstants.cuisineFilters,
            selected: _selectedCuisine,
            onSelect: (v) {
              setState(() => _selectedCuisine = v);
              context.read<RecipeProvider>().searchByCuisine(v);
            },
            onGoToDetail: _goToDetail),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Text Search Tab  (Name / Ingredient)
// ─────────────────────────────────────────────────────────────
class _TextSearchTab extends StatelessWidget {
  final TextEditingController ctrl;
  final FocusNode             focus;
  final String                hint;
  final void Function(String) onSearch;
  final List<String>          history;
  final void Function(String) onHistory;
  final VoidCallback          onClearHist;
  final List<String>          suggestions;
  final void Function(RecipeCard) onGoToDetail;

  const _TextSearchTab({
    required this.ctrl, required this.focus, required this.hint,
    required this.onSearch, required this.history, required this.onHistory,
    required this.onClearHist, required this.suggestions,
    required this.onGoToDetail});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(padding: const EdgeInsets.all(16),
        child: TextField(
          controller: ctrl, focusNode: focus,
          textInputAction: TextInputAction.search,
          onSubmitted: onSearch,
          onChanged: (v) {
            if (v.isEmpty)
              context.read<RecipeProvider>().clearSearch();
          },
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.search, color: AppTheme.primary),
            suffixIcon: ValueListenableBuilder(
              valueListenable: ctrl,
              builder: (_, val, __) =>
                  (val as TextEditingValue).text.isNotEmpty
                      ? IconButton(icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            ctrl.clear();
                            context.read<RecipeProvider>().clearSearch();
                          })
                      : const SizedBox.shrink())))),
      Expanded(child: Consumer<RecipeProvider>(
        builder: (context, provider, _) {
          if (provider.loadingSearch) {
            return const Padding(padding: EdgeInsets.all(16), child: ShimmerGrid());
          }
          if (provider.searchResults.isNotEmpty) {
            return _ResultsGrid(results: provider.searchResults,
                label: provider.lastSearchLabel, onTap: onGoToDetail);
          }
          if (ctrl.text.isNotEmpty && !provider.loadingSearch) {
            return _EmptyResult(query: ctrl.text);
          }
          return _SearchHome(history: history, suggestions: suggestions,
              onHistory: onHistory, onClear: onClearHist, onSuggestion: onSearch);
        })),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────
//  Filter Tab  (Diet / Cuisine)
// ─────────────────────────────────────────────────────────────
class _FilterTab extends StatelessWidget {
  final String title;
  final List<Map<String, String>> filters;
  final String? selected;
  final void Function(String) onSelect;
  final void Function(RecipeCard) onGoToDetail;

  const _FilterTab({required this.title, required this.filters,
      required this.selected, required this.onSelect,
      required this.onGoToDetail});

  @override
  Widget build(BuildContext context) {
    return Consumer<RecipeProvider>(builder: (context, provider, _) {
      if (provider.loadingSearch) {
        return const Padding(padding: EdgeInsets.all(16), child: ShimmerGrid());
      }
      return Column(children: [
        if (provider.searchResults.isNotEmpty)
          _FilterChipsRow(filters: filters, selected: selected,
              onSelect: onSelect)
        else
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Text(title, style: AppTheme.headline3(context))),
            GridView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, childAspectRatio: 2.6,
                crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: filters.length,
              itemBuilder: (_, i) {
                final f = filters[i];
                final isActive = selected == f['value'];
                return GestureDetector(
                  onTap: () => onSelect(f['value']!),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: isActive ? AppTheme.primary
                          : AppTheme.primary.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isActive
                          ? AppTheme.primary
                          : AppTheme.primary.withOpacity(0.2))),
                    child: Center(child: Text(f['label']!,
                      style: TextStyle(
                        color: isActive ? Colors.white : AppTheme.primary,
                        fontWeight: FontWeight.w700, fontSize: 13)))));
              }),
          ]),

        Expanded(child: provider.searchResults.isNotEmpty
            ? _ResultsGrid(results: provider.searchResults,
                label: provider.lastSearchLabel, onTap: onGoToDetail)
            : const SizedBox.shrink()),
      ]);
    });
  }
}

class _FilterChipsRow extends StatelessWidget {
  final List<Map<String, String>> filters;
  final String? selected;
  final void Function(String) onSelect;
  const _FilterChipsRow({required this.filters, required this.selected,
      required this.onSelect});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: filters.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final f = filters[i];
        final isActive = selected == f['value'];
        return GestureDetector(
          onTap: () => onSelect(f['value']!),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: isActive ? AppTheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isActive
                  ? AppTheme.primary : AppTheme.lightDivider)),
            child: Text(f['label']!, style: TextStyle(
              color: isActive ? Colors.white : AppTheme.lightSubtext,
              fontWeight: FontWeight.w600, fontSize: 12))));
      }));
}

// ─────────────────────────────────────────────────────────────
//  Results Grid
// ─────────────────────────────────────────────────────────────
class _ResultsGrid extends StatelessWidget {
  final List<RecipeCard>          results;
  final String                    label;
  final void Function(RecipeCard) onTap;
  const _ResultsGrid({required this.results, required this.label,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: RichText(text: TextSpan(
          style: AppTheme.body1(context),
          children: [
            TextSpan(text: '${results.length} results  '),
            TextSpan(text: label, style: const TextStyle(
                color: AppTheme.primary, fontWeight: FontWeight.w700)),
          ]))),
      Expanded(child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, childAspectRatio: 0.78,
          crossAxisSpacing: 12, mainAxisSpacing: 12),
        itemCount: results.length,
        itemBuilder: (_, i) {
          final card = results[i];
          return _SearchCard(card: card, onTap: () => onTap(card));
        })),
    ]);
  }
}

class _SearchCard extends StatelessWidget {
  final RecipeCard card; final VoidCallback onTap;
  const _SearchCard({required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
            boxShadow: [AppTheme.softShadow()]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(children: [
            Positioned.fill(child: CachedNetworkImage(
              imageUrl: card.image, fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(
                color: AppTheme.lightDivider,
                child: const Icon(Icons.restaurant, size: 40,
                    color: AppTheme.lightSubtext)))),
            Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(
                colors: [Colors.transparent, Colors.black.withOpacity(0.75)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
            Positioned(bottom: 0, left: 0, right: 0,
              child: Padding(padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Text(card.title, maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white,
                          fontSize: 13, fontWeight: FontWeight.w700,
                          height: 1.3)),
                  if (card.readyInMinutes != null) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.timer_outlined,
                          color: Colors.white70, size: 11),
                      const SizedBox(width: 3),
                      Text('${card.readyInMinutes} min',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ]),
                  ],
                ]))),
          ]))));
  }
}

// ─────────────────────────────────────────────────────────────
//  Empty Result + Search Home
// ─────────────────────────────────────────────────────────────
class _EmptyResult extends StatelessWidget {
  final String query;
  const _EmptyResult({required this.query});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('🍽️', style: TextStyle(fontSize: 64)),
      const SizedBox(height: 16),
      Text('No results for "$query"', style: AppTheme.headline3(context),
          textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Text('Try a different spelling or switch tabs',
          style: AppTheme.body2(context), textAlign: TextAlign.center),
    ]));
}

class _SearchHome extends StatelessWidget {
  final List<String>          history;
  final List<String>          suggestions;
  final void Function(String) onHistory;
  final VoidCallback          onClear;
  final void Function(String) onSuggestion;
  const _SearchHome({required this.history, required this.suggestions,
      required this.onHistory, required this.onClear,
      required this.onSuggestion});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (history.isNotEmpty) ...[
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Recent', style: AppTheme.headline3(context)),
          TextButton(onPressed: onClear,
            child: const Text('Clear',
                style: TextStyle(color: AppTheme.primary))),
        ]),
        ...history.map((q) => ListTile(contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.history, color: AppTheme.lightSubtext),
          title: Text(q, style: AppTheme.body1(context)),
          trailing: const Icon(Icons.north_west, size: 14,
              color: AppTheme.lightSubtext),
          onTap: () => onHistory(q), dense: true)),
        const Divider(height: 28),
      ],
      Text('Popular', style: AppTheme.headline3(context)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8,
        children: suggestions.map((s) => GestureDetector(
          onTap: () => onSuggestion(s),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.primary.withOpacity(0.2))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.search, color: AppTheme.primary, size: 13),
              const SizedBox(width: 6),
              Text(s, style: const TextStyle(color: AppTheme.primary,
                  fontWeight: FontWeight.w600, fontSize: 13)),
            ])))).toList()),
    ]));
}