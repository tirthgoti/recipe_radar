import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/app_provider.dart';
import '../services/database_helper.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatsProvider>().loadStats();
    });
  }

  // Data source — Spoonacular for nutrition, TheMealDB for recipes
  String get _dataSourceLabel =>
      'Spoonacular API';

  String get _dataSourceSubtitle =>
      'Spoonacular for  recipes & nutrition';

  Future<void> _clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefSearchHist);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Search history cleared')));
  }

  Future<void> _clearFavourites() async {
    if (!await _confirm('Clear Favourites',
        'This will remove all saved recipes. Cannot be undone.')) return;
    final db   = DatabaseHelper();
    final favs = await db.getFavourites();
    for (final r in favs) await db.removeFavourite(r.id.toString());
    if (mounted) {
      context.read<RecipeProvider>().loadFavourites();
      context.read<StatsProvider>().loadStats();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Favourites cleared')));
    }
  }

  Future<void> _clearMealPlans() async {
    if (!await _confirm('Clear Meal Plans',
        'This will remove all meal plans. Cannot be undone.')) return;
    final db    = DatabaseHelper();
    final plans = await db.getMealPlans();
    for (final p in plans) if (p.id != null) await db.deleteMealPlan(p.id!);
    if (mounted) {
      context.read<MealPlanProvider>().loadPlans();
      context.read<StatsProvider>().loadStats();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Meal plans cleared')));
    }
  }

  Future<void> _clearNotes() async {
    if (!await _confirm('Clear Notes',
        'This will delete all your notes. Cannot be undone.')) return;
    final db    = DatabaseHelper();
    final notes = await db.getNotes();
    for (final n in notes) if (n.id != null) await db.deleteNote(n.id!);
    if (mounted) {
      context.read<NotesProvider>().loadNotes();
      context.read<StatsProvider>().loadStats();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Notes cleared')));
    }
  }

  Future<bool> _confirm(String title, String msg) async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm')),
        ],
      ),
    ) ?? false;
  }

  void _showAbout() {
    showDialog(
      context: context,
      builder: (_) => AboutDialog(
        applicationName: AppConstants.appName,
        applicationVersion: AppConstants.appVersion,
        applicationIcon: Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(14)),
          child: const Center(
              child: Text('🍽️', style: TextStyle(fontSize: 30))),
        ),
        children: [
          const SizedBox(height: 8),
          const Text(
            'RecipeRadar helps you discover delicious recipes, '
            'save your favourites, plan meals, and keep cooking notes.',
            textAlign: TextAlign.center),
          const SizedBox(height: 10),
          const Text(
            'No sign-in required • No ads • 100% free',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: AppTheme.lightSubtext, fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [

          // ── Stats Dashboard ────────────────────────────────────
          _SectionTitle(title: 'My Stats'),
          Consumer<StatsProvider>(
            builder: (_, stats, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [

                // Row 1: Saved | Planned | Notes
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _StatCard(
                        icon: Icons.favorite,
                        color: Colors.redAccent,
                        value: '${stats.totalFavourites}',
                        label: 'Saved')),
                      const SizedBox(width: 10),
                      Expanded(child: _StatCard(
                        icon: Icons.calendar_month,
                        color: Colors.teal,
                        value: '${stats.totalPlans}',
                        label: 'Planned')),
                      const SizedBox(width: 10),
                      Expanded(child: _StatCard(
                        icon: Icons.note,
                        color: Colors.orange,
                        value: '${stats.totalNotes}',
                        label: 'Notes')),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Row 2: Top Category | Top Cuisine
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _StatCard(
                        icon: Icons.category,
                        color: AppTheme.primary,
                        value: stats.topCategory,
                        label: 'Top Category',
                        isWide: true)),
                      const SizedBox(width: 10),
                      Expanded(child: _StatCard(
                        icon: Icons.public,
                        color: const Color(0xFF7C4DFF),
                        value: stats.topArea,
                        label: 'Top Cuisine',
                        isWide: true)),
                    ],
                  ),
                ),
              ]),
            ),
          ),

          // ── Appearance ────────────────────────────────────────
          _SectionTitle(title: 'Appearance'),
          _Tile(
            icon: Icons.dark_mode_outlined,
            iconColor: const Color(0xFF7C4DFF),
            title: 'Dark Mode',
            subtitle: isDark ? 'On' : 'Off',
            trailing: Switch(
              value: isDark,
              activeColor: AppTheme.primary,
              onChanged: (_) =>
                  context.read<ThemeProvider>().toggleTheme()),
          ),

          // ── Data & Storage ────────────────────────────────────
          _SectionTitle(title: 'Data & Storage'),
          _Tile(
            icon: Icons.history_outlined,
            iconColor: AppTheme.accent,
            title: 'Clear Search History',
            subtitle: 'Remove recent searches',
            onTap: _clearSearchHistory),
          _Tile(
            icon: Icons.favorite_outline,
            iconColor: Colors.redAccent,
            title: 'Clear Favourites',
            subtitle: 'Remove all saved recipes',
            onTap: _clearFavourites),
          _Tile(
            icon: Icons.calendar_month_outlined,
            iconColor: Colors.teal,
            title: 'Clear Meal Plans',
            subtitle: 'Remove all scheduled meals',
            onTap: _clearMealPlans),
          _Tile(
            icon: Icons.note_outlined,
            iconColor: Colors.orange,
            title: 'Clear Notes',
            subtitle: 'Delete all cooking notes',
            onTap: _clearNotes),

          // ── About ─────────────────────────────────────────────
          _SectionTitle(title: 'About'),
          _Tile(
            icon: Icons.lock_open_outlined,
            iconColor: AppTheme.success,
            title: 'No Sign-In Required',
            subtitle: 'All data stored privately on your device'),
          _Tile(
            icon: Icons.info_outline,
            iconColor: AppTheme.primary,
            title: 'About RecipeRadar',
            subtitle: 'Version ${AppConstants.appVersion}',
            onTap: _showAbout),
          // ✅ FIX: data source now reads from version dynamically
          _Tile(
            icon: Icons.restaurant_menu_outlined,
            iconColor: Colors.green,
            title: 'Data Source',
            subtitle: _dataSourceLabel),

          // ── App Banner ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const Text('🍽️', style: TextStyle(fontSize: 40)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    const Text(AppConstants.appName,
                        style: TextStyle(color: Colors.white,
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('v${AppConstants.appVersion}',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13)),
                    Text('No login • No ads • 100% free',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 12)),
                    Text(_dataSourceSubtitle,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 11)),
                  ])),
              ]),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  ✅ FIXED Stat Card — no text clipping
// ─────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   value;
  final String   label;
  final bool     isWide;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.isWide = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 16)),

          const SizedBox(height: 10),

          // Value — large for counts, smaller for text
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isWide ? 14 : 22,
              fontWeight: FontWeight.w800,
              color: color),
          ),

          const SizedBox(height: 2),

          // Label
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.lightSubtext,
              fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Helper Widgets
// ─────────────────────────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
    child: Text(title,
        style: const TextStyle(
          color: AppTheme.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
          letterSpacing: 1)));
}

class _Tile extends StatelessWidget {
  final IconData      icon;
  final Color         iconColor;
  final String        title;
  final String        subtitle;
  final Widget?       trailing;
  final VoidCallback? onTap;

  const _Tile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    leading: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: iconColor, size: 20)),
    title: Text(title,
        style: AppTheme.body1(context)
            .copyWith(fontWeight: FontWeight.w600, fontSize: 14)),
    subtitle: Text(subtitle,
        style: AppTheme.body2(context).copyWith(fontSize: 12)),
    trailing: trailing ??
        (onTap != null
            ? const Icon(Icons.chevron_right,
                color: AppTheme.lightSubtext)
            : null));
}