import 'package:flutter/material.dart';
import '../data/note_repository.dart';
import '../models/note.dart';

class EntriesPage extends StatefulWidget {
  const EntriesPage({super.key});

  @override
  State<EntriesPage> createState() => EntriesPageState();
}

class EntriesPageState extends State<EntriesPage> {
  final TextEditingController _searchController = TextEditingController();
  final NoteRepository _repo = NoteRepository();
  List<Note> _notes = [];
  List<Note> _allNotes = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _searchController.addListener(_performSearch);
  }

  Future<void> _loadNotes() async {
    final notes = await _repo.getAll();
    if (!mounted) return;
    setState(() {
      _allNotes = notes;
      _notes = notes;
      _loading = false;
    });
  }

  /// Called from parent when data may have changed.
  Future<void> refresh() => _loadNotes();

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    _searchQuery = query;
    if (query.isEmpty) {
      setState(() => _notes = _allNotes);
    } else {
      final results = await _repo.search(query);
      setState(() => _notes = results);
    }
  }

  Future<void> _deleteNote(String id) async {
    await _repo.delete(id);
    if (_searchQuery.isEmpty) {
      setState(() {
        _allNotes.removeWhere((n) => n.id == id);
        _notes.removeWhere((n) => n.id == id);
      });
    } else {
      _allNotes.removeWhere((n) => n.id == id);
      setState(() => _notes.removeWhere((n) => n.id == id));
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays == 1) return '昨天';

    return '${dt.month}/${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('记录'),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '搜索……',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch();
                        },
                      )
                    : null,
                filled: true,
                fillColor:
                    cs.surfaceContainerHighest.withAlpha(60),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                isDense: true,
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Text(
                  _searchQuery.isNotEmpty
                      ? '搜索: ${_notes.length}/${_allNotes.length}'
                      : '${_notes.length} 条记录',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: cs.outlineVariant),

          Expanded(
            child: _notes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                            _searchQuery.isNotEmpty
                                ? Icons.search_off
                                : Icons.edit_note,
                            size: 48,
                            color: cs.onSurfaceVariant.withAlpha(80)),
                        const SizedBox(height: 12),
                        Text(
                          _searchQuery.isNotEmpty
                              ? '没有匹配的记录'
                              : '还没有记录',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant.withAlpha(150),
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 80),
                    itemCount: _notes.length,
                    itemBuilder: (context, index) {
                      final note = _notes[index];
                      return Dismissible(
                        key: Key(note.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: cs.error,
                          child: Icon(Icons.delete_outline,
                              color: cs.onError),
                        ),
                        onDismissed: (_) => _deleteNote(note.id),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 4),
                          title: Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              note.rawText,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          subtitle: Text(
                            _formatTime(note.createdAt),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.close,
                                size: 18,
                                color: cs.onSurfaceVariant),
                            onPressed: () => _deleteNote(note.id),
                          ),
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
