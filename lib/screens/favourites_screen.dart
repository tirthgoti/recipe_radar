import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/app_provider.dart';
import '../models/recipe_model.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecipeProvider>().loadFavourites();
    });
  }

  void _goToDetail(Recipe recipe) {
    Navigator.of(context).pushNamed(AppConstants.routeDetail, arguments: recipe);
  }

  Future<void> _removeFavourite(Recipe recipe) async {
    await context.read<RecipeProvider>().toggleFavourite(recipe);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('💔 Removed from Favourites'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppTheme.primaryLight,
          onPressed: () =>
              context.read<RecipeProvider>().toggleFavourite(recipe),
        ),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Favourites')),
      body: Consumer<RecipeProvider>(
        builder: (context, provider, _) {
          final all = provider.favourites;

          if (all.isEmpty) return const _EmptyFavourites();

          // Build category list for filter chips
          final categories = [
            'All',
            ...{...all.map((r) => r.category).where((c) => c.isNotEmpty)},
          ];

          final filtered = _filter == 'All'
              ? all
              : all.where((r) => r.category == _filter).toList();

          return Column(
            children: [
              // ── Category filter chips ──────────────────────────
              SizedBox(
                height: 50,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  itemCount: categories.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final cat      = categories[i];
                    final isActive = cat == _filter;
                    return GestureDetector(
                      onTap: () => setState(() => _filter = cat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppTheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isActive
                                ? AppTheme.primary
                                : AppTheme.lightDivider,
                          ),
                        ),
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: isActive
                                ? Colors.white
                                : AppTheme.lightSubtext,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // ── Count label ────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(children: [
                  Text(
                    '${filtered.length} recipe${filtered.length == 1 ? '' : 's'}',
                    style: AppTheme.body2(context),
                  ),
                ]),
              ),

              // ── Swipeable list ─────────────────────────────────
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final recipe = filtered[i];
                    return _FavouriteListTile(
                      recipe:   recipe,
                      onTap:    () => _goToDetail(recipe),
                      onDelete: () => _removeFavourite(recipe),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Swipe-to-delete List Tile
// ─────────────────────────────────────────────────────────────
class _FavouriteListTile extends StatelessWidget {
  final Recipe       recipe;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _FavouriteListTile({
    required this.recipe,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(recipe.idStr),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline,
            color: Colors.white, size: 26),
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [AppTheme.softShadow()],
          ),
          child: Row(children: [
            // Thumbnail
            Hero(
              tag: 'recipe_${recipe.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: recipe.thumbnail,
                  width: 80, height: 80, fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    width: 80, height: 80,
                    color: AppTheme.primary.withOpacity(0.1),
                    child: const Icon(Icons.restaurant,
                        color: AppTheme.primary)),
                  errorWidget: (_, __, ___) => Container(
                    width: 80, height: 80,
                    color: AppTheme.primary.withOpacity(0.1),
                    child: const Icon(Icons.restaurant,
                        color: AppTheme.primary)),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.headline3(context)
                        .copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Row(children: [
                    if (recipe.category.isNotEmpty)
                      _MiniChip(
                          label: recipe.category,
                          icon: Icons.category_outlined),
                    if (recipe.area.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      _MiniChip(
                          label: recipe.area,
                          icon: Icons.place_outlined),
                    ],
                  ]),
                ],
              ),
            ),

            const Icon(Icons.chevron_right,
                color: AppTheme.lightSubtext),
          ]),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String   label;
  final IconData icon;
  const _MiniChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: AppTheme.lightSubtext),
      const SizedBox(width: 4),
      Text(label,
          style: const TextStyle(
              fontSize: 11,
              color: AppTheme.lightSubtext,
              fontWeight: FontWeight.w500)),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────
//  Empty State — FIXED: uses NavigationBar switching, not pop()
// ─────────────────────────────────────────────────────────────
class _EmptyFavourites extends StatelessWidget {
  const _EmptyFavourites();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🤍', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 20),
            Text('No Favourites Yet',
                style: AppTheme.headline2(context)),
            const SizedBox(height: 8),
            Text(
              'Tap the ❤️ on any recipe to save it here',
              style: AppTheme.body2(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              // ✅ FIX: push to Home route instead of pop()
              // This correctly navigates within the app shell
              onPressed: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil(
                AppConstants.routeHome,
                (route) => false,
              ),
              icon: const Icon(Icons.explore_outlined),
              label: const Text('Explore Recipes'),
            ),
          ],
        ),
      ),
    );
  }
}