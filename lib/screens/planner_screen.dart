import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../models/recipe_model.dart';
import '../utils/app_theme.dart';


class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MealPlanProvider>().loadPlans();
    });
  }

  String get _selectedDateStr => DateFormat('yyyy-MM-dd').format(_selectedDate);

  // ── Week strip dates ──────────────────────────────────────────
  List<DateTime> get _weekDays {
    final today = DateTime.now();
    return List.generate(14, (i) => today.add(Duration(days: i - 3)));
  }

  // ── Edit Plan Dialog ──────────────────────────────────────────
  void _showEditDialog(MealPlan plan) {
    TimeOfDay selTime = TimeOfDay(
      hour:   int.tryParse(plan.time.split(':')[0]) ?? 12,
      minute: int.tryParse(plan.time.split(':')[1].split(' ')[0]) ?? 0,
    );
    final noteCtrl = TextEditingController(text: plan.note ?? '');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Edit Meal Plan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(plan.recipeName, style: AppTheme.body1(context)
                  .copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              // Time picker
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.access_time, color: AppTheme.primary),
                title: Text('Time: ${selTime.format(context)}',
                    style: AppTheme.body1(context)),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context, initialTime: selTime,
                    builder: (c, child) => Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(primary: AppTheme.primary)),
                      child: child!),
                  );
                  if (picked != null) setDlgState(() => selTime = picked);
                },
              ),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'Update note...'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updated = plan.copyWith(
                  time: selTime.format(context),
                  note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                );
                await context.read<MealPlanProvider>().updatePlan(updated);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ Meal plan updated!')));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Delete Plan ───────────────────────────────────────────────
  void _deletePlan(MealPlan plan) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove Meal Plan'),
        content: Text('Remove "${plan.recipeName}" from your planner?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm == true && plan.id != null) {
      await context.read<MealPlanProvider>().deletePlan(plan.id!);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🗑️ Meal plan removed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal Planner'),
        actions: [
          IconButton(
            icon: const Icon(Icons.today_outlined),
            tooltip: 'Go to today',
            onPressed: () => setState(() => _selectedDate = DateTime.now()),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Month Title ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              Text(DateFormat('MMMM yyyy').format(_selectedDate),
                  style: AppTheme.headline3(context)),
            ]),
          ),

          // ── Week Date Strip ────────────────────────────────
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _weekDays.length,
              itemBuilder: (_, i) {
                final day      = _weekDays[i];
                final isToday  = DateFormat('yyyy-MM-dd').format(day) ==
                                 DateFormat('yyyy-MM-dd').format(DateTime.now());
                final isSelected = DateFormat('yyyy-MM-dd').format(day) ==
                                   _selectedDateStr;
                return GestureDetector(
                  onTap: () => setState(() => _selectedDate = day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 52, margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primary
                           : isToday    ? AppTheme.primary.withOpacity(0.1)
                           : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: isToday && !isSelected
                          ? Border.all(color: AppTheme.primary, width: 1.5)
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(DateFormat('EEE').format(day),
                          style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white
                                 : AppTheme.lightSubtext),
                        ),
                        const SizedBox(height: 4),
                        Text(DateFormat('d').format(day),
                          style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white
                                 : isToday    ? AppTheme.primary
                                 : null),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 1),

          // ── Meals for selected day ─────────────────────────
          Expanded(
            child: Consumer<MealPlanProvider>(
              builder: (context, provider, _) {
                final plans = provider.plans
                    .where((p) => p.date == _selectedDateStr)
                    .toList();

                if (plans.isEmpty) {
                  return _EmptyDay(date: _selectedDate);
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: plans.length,
                  itemBuilder: (_, i) => _MealPlanCard(
                    plan:     plans[i],
                    onEdit:   () => _showEditDialog(plans[i]),
                    onDelete: () => _deletePlan(plans[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Meal Plan Card
// ─────────────────────────────────────────────────────────────
class _MealPlanCard extends StatelessWidget {
  final MealPlan     plan;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MealPlanCard({required this.plan, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [AppTheme.softShadow()],
      ),
      child: Row(children: [
        // Time column
        Column(children: [
          Container(
            width: 54,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: [
              const Icon(Icons.access_time, color: AppTheme.primary, size: 16),
              const SizedBox(height: 4),
              Text(plan.time,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
        const SizedBox(width: 14),

        // Thumbnail
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CachedNetworkImage(
            imageUrl: plan.recipeThumbnail,
            width: 64, height: 64, fit: BoxFit.cover,
            errorWidget: (_, __, ___) => Container(
              width: 64, height: 64,
              color: AppTheme.primary.withOpacity(0.1),
              child: const Icon(Icons.restaurant, color: AppTheme.primary),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(plan.recipeName,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: AppTheme.headline3(context).copyWith(fontSize: 14)),
              if (plan.note != null && plan.note!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(plan.note!,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: AppTheme.body2(context).copyWith(fontSize: 12)),
              ],
            ],
          ),
        ),

        // Actions
        Column(children: [
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.primary),
            padding: EdgeInsets.zero, visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.error),
            padding: EdgeInsets.zero, visualDensity: VisualDensity.compact,
          ),
        ]),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Empty Day
// ─────────────────────────────────────────────────────────────
class _EmptyDay extends StatelessWidget {
  final DateTime date;
  const _EmptyDay({required this.date});

  @override
  Widget build(BuildContext context) {
    final isToday = DateFormat('yyyy-MM-dd').format(date) ==
                    DateFormat('yyyy-MM-dd').format(DateTime.now());
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📅', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          Text(isToday ? 'Nothing planned today' : 'No meals on this day',
              style: AppTheme.headline3(context)),
          const SizedBox(height: 8),
          Text('Open a recipe and tap "Plan Meal" to add it here',
              style: AppTheme.body2(context), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}