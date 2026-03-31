import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/app_provider.dart';
import '../models/recipe_model.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';
import '../widgets/shimmer_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecipeProvider>().loadHomeData();
    });
  }

  @override
  void dispose() { _tabController.dispose(); super.dispose(); }

  void _goToDetail(BuildContext context, RecipeCard card) {
    Navigator.of(context).pushNamed(AppConstants.routeDetail, arguments: card);
  }

  void _goToSearch(BuildContext context) {
    Navigator.of(context).pushNamed(AppConstants.routeSearch);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [_buildAppBar(context)],
        body: TabBarView(
          controller: _tabController,
          children: [
            _PopularTab(onTap: (c) => _goToDetail(context, c)),
            _RandomTab(onTap: (c) => _goToDetail(context, c)),
            _QuickFiltersTab(onTap: (c) => _goToDetail(context, c)),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 175,
      floating: false,
      pinned: true,
      snap: false,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: _buildHeader(context),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.primary,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.label,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.lightSubtext,
            labelStyle: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 14),
            tabs: const [
              Tab(text: 'Popular'),
              Tab(text: 'Random'),
              Tab(text: 'Quick Filter'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 58, 20, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primary.withOpacity(0.08), Colors.transparent],
          begin: Alignment.topCenter, end: Alignment.bottomCenter)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hello, Chef! 👋', style: AppTheme.body2(context)),
              const SizedBox(height: 2),
              Text('What are we cooking?',
                  style: AppTheme.headline2(context)),
            ]),
            GestureDetector(
              onTap: () => _goToSearch(context),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.search,
                    color: AppTheme.primary, size: 22))),
          ]),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => _goToSearch(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkCard
                  : AppTheme.lightDivider.withOpacity(0.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primary.withOpacity(0.15))),
            child: Row(children: [
              const Icon(Icons.search, color: AppTheme.lightSubtext, size: 20),
              const SizedBox(width: 10),
              Text('Search recipes, ingredients, diets...',
                  style: AppTheme.body2(context).copyWith(fontSize: 14)),
            ]))),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Tab 1 — Popular
// ─────────────────────────────────────────────────────────────
class _PopularTab extends StatelessWidget {
  final void Function(RecipeCard) onTap;
  const _PopularTab({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Consumer<RecipeProvider>(builder: (context, provider, _) {
      if (provider.error != null && provider.popular.isEmpty) {
        return _ErrorView(message: provider.error!,
            onRetry: () => provider.loadHomeData());
      }
      return RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: () => provider.loadHomeData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Featured card
            if (provider.loadingPopular)
              const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: ShimmerCard(height: 200))
            else if (provider.popular.isNotEmpty)
              _FeaturedCard(card: provider.popular.first,
                  onTap: () => onTap(provider.popular.first)),

            // Grid
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text('🔥 Popular Recipes',
                  style: AppTheme.headline3(context))),

            if (provider.loadingPopular)
              const ShimmerGrid()
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, childAspectRatio: 0.78,
                    crossAxisSpacing: 12, mainAxisSpacing: 12),
                  itemCount: provider.popular.length > 1
                      ? provider.popular.length - 1 : 0,
                  itemBuilder: (_, i) {
                    final card = provider.popular[i + 1];
                    return _RecipeCardWidget(card: card,
                        onTap: () => onTap(card));
                  })),
            const SizedBox(height: 24),
          ]),
        ),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────
//  Tab 2 — Random
// ─────────────────────────────────────────────────────────────
class _RandomTab extends StatelessWidget {
  final void Function(RecipeCard) onTap;
  const _RandomTab({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Consumer<RecipeProvider>(builder: (context, provider, _) {
      if (provider.loadingRandom) return const ShimmerGrid();
      if (provider.random.isEmpty) {
        return Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('No recipes', style: TextStyle(fontSize: 16)),
          const SizedBox(height: 12),
          ElevatedButton.icon(onPressed: () => provider.loadHomeData(),
            icon: const Icon(Icons.refresh), label: const Text('Refresh')),
        ]));
      }
      return RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: () => provider.loadHomeData(),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(children: [
              const Icon(Icons.casino_outlined,
                  color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Text('Feeling Lucky? 🎲',
                  style: AppTheme.body1(context)
                      .copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton.icon(
                onPressed: () => provider.loadHomeData(),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Shuffle'),
                style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primary)),
            ])),
          Expanded(child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, childAspectRatio: 0.78,
              crossAxisSpacing: 12, mainAxisSpacing: 12),
            itemCount: provider.random.length,
            itemBuilder: (_, i) {
              final card = provider.random[i];
              return _RecipeCardWidget(card: card, onTap: () => onTap(card));
            })),
        ]),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────
//  Tab 3 — Quick Filters (Diet + Cuisine)
// ─────────────────────────────────────────────────────────────
class _QuickFiltersTab extends StatefulWidget {
  final void Function(RecipeCard) onTap;
  const _QuickFiltersTab({required this.onTap});
  @override State<_QuickFiltersTab> createState() => _QuickFiltersTabState();
}

class _QuickFiltersTabState extends State<_QuickFiltersTab> {
  String _mode     = 'diet';    // 'diet' | 'cuisine' | 'type'
  String? _selected;

  void _select(String value) {
    setState(() => _selected = value);
    final provider = context.read<RecipeProvider>();
    if (_mode == 'diet')    provider.searchByDiet(value);
    if (_mode == 'cuisine') provider.searchByCuisine(value);
    if (_mode == 'type')    provider.searchByType(value);
  }

  List<Map<String, String>> get _currentFilters {
    if (_mode == 'diet')    return AppConstants.dietFilters;
    if (_mode == 'cuisine') return AppConstants.cuisineFilters;
    return AppConstants.mealTypeFilters;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RecipeProvider>(builder: (context, provider, _) {
      return Column(children: [
        // Mode switcher
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(children: [
            _ModeBtn(label: '🥗 Diet',    active: _mode == 'diet',
                onTap: () => setState(() { _mode = 'diet'; _selected = null;
                  provider.clearSearch(); })),
            const SizedBox(width: 8),
            _ModeBtn(label: '🌍 Cuisine', active: _mode == 'cuisine',
                onTap: () => setState(() { _mode = 'cuisine'; _selected = null;
                  provider.clearSearch(); })),
            const SizedBox(width: 8),
            _ModeBtn(label: '🍽️ Type',    active: _mode == 'type',
                onTap: () => setState(() { _mode = 'type'; _selected = null;
                  provider.clearSearch(); })),
          ])),

        // Filter chips
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _currentFilters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final f        = _currentFilters[i];
              final isActive = _selected == f['value'];
              return GestureDetector(
                onTap: () => _select(f['value']!),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppTheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isActive
                        ? AppTheme.primary : AppTheme.lightDivider)),
                  child: Text(f['label']!,
                    style: TextStyle(
                      color: isActive
                          ? Colors.white : AppTheme.lightSubtext,
                      fontWeight: FontWeight.w600, fontSize: 13))));
            })),

        const SizedBox(height: 8),

        // Results
        Expanded(child: provider.loadingSearch
            ? const Padding(padding: EdgeInsets.all(16), child: ShimmerGrid())
            : provider.searchResults.isEmpty
                ? _FilterHome(mode: _mode)
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, childAspectRatio: 0.78,
                      crossAxisSpacing: 12, mainAxisSpacing: 12),
                    itemCount: provider.searchResults.length,
                    itemBuilder: (_, i) {
                      final card = provider.searchResults[i];
                      return _RecipeCardWidget(
                          card: card, onTap: () => widget.onTap(card));
                    })),
      ]);
    });
  }
}

class _FilterHome extends StatelessWidget {
  final String mode;
  const _FilterHome({required this.mode});
  @override
  Widget build(BuildContext context) {
    final hint = mode == 'diet'
        ? 'Select a diet above\n(e.g. Vegetarian, Vegan, Keto)'
        : mode == 'cuisine'
            ? 'Select a cuisine above\n(e.g. Indian, Italian, Chinese)'
            : 'Select a meal type above\n(e.g. Breakfast, Dessert, Soup)';
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('🔍', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 12),
        Text(hint, style: AppTheme.body2(context), textAlign: TextAlign.center),
      ]));
  }
}

class _ModeBtn extends StatelessWidget {
  final String label; final bool active; final VoidCallback onTap;
  const _ModeBtn({required this.label, required this.active,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: active ? AppTheme.primary : AppTheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: TextStyle(
        color: active ? Colors.white : AppTheme.primary,
        fontWeight: FontWeight.w700, fontSize: 12))));
}

// ─────────────────────────────────────────────────────────────
//  Featured Card (first popular recipe)
// ─────────────────────────────────────────────────────────────
class _FeaturedCard extends StatelessWidget {
  final RecipeCard card;
  final VoidCallback onTap;
  const _FeaturedCard({required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [AppTheme.coloredShadow()]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(children: [
              Positioned.fill(child: CachedNetworkImage(
                imageUrl: card.image, fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(
                  color: AppTheme.primary.withOpacity(0.2),
                  child: const Icon(Icons.restaurant, size: 60,
                      color: AppTheme.primary)))),
              Positioned.fill(child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(
                  colors: [Colors.transparent,
                    Colors.black.withOpacity(0.85)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter)))),
              Positioned(top: 14, left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(20)),
                  child: const Row(children: [
                    Icon(Icons.star, color: Colors.white, size: 12),
                    SizedBox(width: 4),
                    Text('Featured', style: TextStyle(color: Colors.white,
                        fontSize: 11, fontWeight: FontWeight.w700)),
                  ]))),
              Positioned(bottom: 16, left: 16, right: 16,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(card.title, style: const TextStyle(color: Colors.white,
                      fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  if (card.readyInMinutes != null)
                    Row(children: [
                      const Icon(Icons.timer_outlined,
                          color: Colors.white70, size: 13),
                      const SizedBox(width: 4),
                      Text('${card.readyInMinutes} min',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ]),
                ])),
            ]),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Recipe Grid Card  (uses Spoonacular RecipeCard)
// ─────────────────────────────────────────────────────────────
class _RecipeCardWidget extends StatefulWidget {
  final RecipeCard card;
  final VoidCallback onTap;
  const _RecipeCardWidget({required this.card, required this.onTap});
  @override State<_RecipeCardWidget> createState() => _RecipeCardWidgetState();
}

class _RecipeCardWidgetState extends State<_RecipeCardWidget> {
  bool _isFav = false;

  @override
  void initState() {
    super.initState();
    context.read<RecipeProvider>()
        .isFavourite(widget.card.id.toString())
        .then((v) { if (mounted) setState(() => _isFav = v); });
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppTheme.softShadow()]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(children: [
            Positioned.fill(child: CachedNetworkImage(
              imageUrl: card.image, fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                  color: AppTheme.lightDivider),
              errorWidget: (_, __, ___) => Container(
                color: AppTheme.lightDivider,
                child: const Icon(Icons.restaurant, size: 40,
                    color: AppTheme.lightSubtext)))),
            Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(
                colors: [Colors.transparent,
                  Colors.black.withOpacity(0.75)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter)))),
            // Favourite btn
            Positioned(top: 6, right: 6,
              child: GestureDetector(
                onTap: () async {
                  // Need full recipe to save — fetch it
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text(
                        'Open recipe to save to favourites')));
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    shape: BoxShape.circle),
                  child: Icon(
                    _isFav ? Icons.favorite : Icons.favorite_border,
                    color: _isFav ? Colors.red : Colors.white,
                    size: 16)))),
            // Title + time
            Positioned(bottom: 0, left: 0, right: 0,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                ])))
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Error View
// ─────────────────────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final String message; final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.wifi_off_rounded, size: 64,
            color: AppTheme.lightSubtext),
        const SizedBox(height: 16),
        Text('Something went wrong', style: AppTheme.headline3(context),
            textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(message, style: AppTheme.body2(context),
            textAlign: TextAlign.center),
        const SizedBox(height: 24),
        ElevatedButton.icon(onPressed: onRetry,
          icon: const Icon(Icons.refresh), label: const Text('Try Again')),
      ])));
}