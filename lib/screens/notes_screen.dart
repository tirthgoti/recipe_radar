import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../providers/app_provider.dart';
import '../models/recipe_model.dart';
import '../utils/app_theme.dart';


class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotesProvider>().loadNotes();
    });
  }

  // ── Edit Note Dialog ──────────────────────────────────────────
  void _showEditDialog(RecipeNote note) {
    final ctrl = TextEditingController(text: note.note);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Note'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(note.recipeName,
                style: AppTheme.body1(context).copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 5,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Edit your note...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              final updated = note.copyWith(note: ctrl.text.trim());
              await context.read<NotesProvider>().updateNote(updated);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('📝 Note updated!')));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Delete Note ───────────────────────────────────────────────
  void _deleteNote(RecipeNote note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && note.id != null) {
      await context.read<NotesProvider>().deleteNote(note.id!);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🗑️ Note deleted')));
    }
  }

  // ── View Full Note ────────────────────────────────────────────
  void _showNoteDetail(RecipeNote note) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (_, ctrl) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.lightDivider,
                    borderRadius: BorderRadius.circular(2)),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: note.recipeThumbnail,
                      width: 56, height: 56, fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 56, height: 56,
                        color: AppTheme.primary.withOpacity(0.1),
                        child: const Icon(Icons.restaurant, color: AppTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(note.recipeName,
                          style: AppTheme.headline3(context),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text(_formatDate(note.createdAt), style: AppTheme.body2(context)),
                    ]),
                  ),
                  IconButton(
                    onPressed: () { Navigator.pop(ctx); _showEditDialog(note); },
                    icon: const Icon(Icons.edit_outlined, color: AppTheme.primary),
                  ),
                ]),
              ),
              const Divider(height: 1),
              // Note content
              Expanded(
                child: SingleChildScrollView(
                  controller: ctrl,
                  padding: const EdgeInsets.all(20),
                  child: Text(note.note,
                      style: AppTheme.body1(context).copyWith(height: 1.7)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('MMM d, yyyy · h:mm a').format(dt);
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Notes'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search notes...',
                prefixIcon: Icon(Icons.search, color: AppTheme.primary),
              ),
            ),
          ),
        ),
      ),
      body: Consumer<NotesProvider>(
        builder: (context, provider, _) {
          final notes = provider.notes.where((n) =>
            _search.isEmpty ||
            n.recipeName.toLowerCase().contains(_search) ||
            n.note.toLowerCase().contains(_search)
          ).toList();

          if (provider.notes.isEmpty) return _EmptyNotes();

          if (notes.isEmpty) {
            return Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('🔍', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text('No notes match "$_search"', style: AppTheme.body1(context)),
              ]),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            itemBuilder: (_, i) => _NoteCard(
              note:     notes[i],
              onTap:    () => _showNoteDetail(notes[i]),
              onEdit:   () => _showEditDialog(notes[i]),
              onDelete: () => _deleteNote(notes[i]),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Note Card
// ─────────────────────────────────────────────────────────────
class _NoteCard extends StatelessWidget {
  final RecipeNote   note;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NoteCard({
    required this.note, required this.onTap,
    required this.onEdit, required this.onDelete,
  });

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('MMM d, yyyy').format(dt);
    } catch (_) { return iso; }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppTheme.softShadow()],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CachedNetworkImage(
              imageUrl: note.recipeThumbnail,
              width: 60, height: 60, fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(
                width: 60, height: 60,
                color: AppTheme.primary.withOpacity(0.1),
                child: const Icon(Icons.restaurant, color: AppTheme.primary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note.recipeName,
                    style: AppTheme.headline3(context).copyWith(fontSize: 14),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(note.note,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: AppTheme.body2(context).copyWith(height: 1.4)),
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.access_time, size: 11, color: AppTheme.lightSubtext),
                  const SizedBox(width: 4),
                  Text(_formatDate(note.createdAt),
                      style: const TextStyle(fontSize: 11, color: AppTheme.lightSubtext)),
                ]),
              ],
            ),
          ),
          // Actions
          Column(children: [
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 17, color: AppTheme.primary),
              padding: EdgeInsets.zero, visualDensity: VisualDensity.compact,
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 17, color: AppTheme.error),
              padding: EdgeInsets.zero, visualDensity: VisualDensity.compact,
            ),
          ]),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Empty State
// ─────────────────────────────────────────────────────────────
class _EmptyNotes extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('📝', style: TextStyle(fontSize: 72)),
        const SizedBox(height: 20),
        Text('No Notes Yet', style: AppTheme.headline2(context)),
        const SizedBox(height: 8),
        Text('Open any recipe and tap "Note"\nto save your cooking thoughts',
            style: AppTheme.body2(context), textAlign: TextAlign.center),
      ]),
    );
  }
}