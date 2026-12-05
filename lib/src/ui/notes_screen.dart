import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/repo.dart';
import 'notes_field.dart';

/// Every note the account has: standalone notes, task notes and project notes.
/// The editor is the same Markdown/Yjs field used by the task sheet, so a note
/// written here and a note written on the web are the same document.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key, required this.state});

  final AppState state;

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NoteItem {
  _NoteItem({
    required this.entity,
    required this.id,
    required this.title,
    required this.body,
    required this.subtitle,
    this.day,
  });

  final String entity;
  final String id;
  final String title;
  final String body;
  final String subtitle;
  final String? day;
}

class _NotesScreenState extends State<NotesScreen> {
  List<_NoteItem> _items = const [];
  bool _loading = true;

  Repo get _repo => widget.state.repo!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = _repo;
    final notes = await repo.notes();
    final tasks = await repo.tasks();
    final projects = await repo.projects();
    for (final note in notes) {
      if (note.raw.keys.any((key) => key.startsWith('appends.'))) {
        await repo.foldAppends('note', note.id);
      }
    }
    for (final task in tasks) {
      if (task.raw.keys.any((key) => key.startsWith('appends.'))) {
        await repo.foldAppends('task', task.id);
      }
    }
    for (final project in projects) {
      if (project.raw.keys.any((key) => key.startsWith('appends.'))) {
        await repo.foldAppends('project', project.id);
      }
    }
    final refreshedNotes = await repo.notes();
    final refreshedTasks = await repo.tasks();
    final refreshedProjects = await repo.projects();
    final items = <_NoteItem>[
      for (final note in refreshedNotes)
        if (note.description.trim().isNotEmpty || note.notesDoc.isNotEmpty)
          _NoteItem(
            entity: 'note',
            id: note.id,
            title: note.day.isEmpty ? note.title : 'Daily note · ${note.day}',
            body: note.description,
            subtitle: note.day.isEmpty
                ? (note.projectId == null ? 'Note' : 'Project note')
                : 'Daily note',
            day: note.day.isEmpty ? null : note.day,
          ),
      for (final task in refreshedTasks)
        if (task.raw['description']?.toString().trim().isNotEmpty == true ||
            task.raw['notes_doc']?.toString().isNotEmpty == true)
          _NoteItem(
            entity: 'task',
            id: task.id,
            title: task.title,
            body: task.raw['description']?.toString() ?? '',
            subtitle: task.isCompleted ? 'Task note · completed' : 'Task note',
          ),
      for (final project in refreshedProjects)
        if (project.raw['description']?.toString().trim().isNotEmpty == true ||
            project.raw['notes_doc']?.toString().isNotEmpty == true)
          _NoteItem(
            entity: 'project',
            id: project.id,
            title: project.name,
            body: project.raw['description']?.toString() ?? '',
            subtitle: 'Project note',
          ),
    ];
    items.sort((a, b) {
      final day = (b.day ?? '').compareTo(a.day ?? '');
      return day != 0
          ? day
          : a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _open(_NoteItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          state: widget.state,
          entity: item.entity,
          id: item.id,
          title: item.title,
          body: item.body,
        ),
      ),
    );
    await _load();
  }

  Future<void> _newNote({bool daily = false}) async {
    final now = DateTime.now();
    final day = daily
        ? '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}'
        : null;
    final existing = daily
        ? (await _repo.notes()).where((note) => note.day == day).firstOrNull
        : null;
    final note =
        existing ??
        await _repo.createNote(
          title: daily ? 'Daily note · $day' : '',
          day: day,
        );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          state: widget.state,
          entity: 'note',
          id: note.id,
          title: note.title,
          body: note.description,
        ),
      ),
    );
    await _load();
  }

  Future<void> _projectNote() async {
    final projects = await _repo.projects();
    if (!mounted) return;
    final project = await showModalBottomSheet<Project>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final project in projects)
              ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: Text(project.name),
                onTap: () => Navigator.of(context).pop(project),
              ),
          ],
        ),
      ),
    );
    if (project == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          state: widget.state,
          entity: 'project',
          id: project.id,
          title: project.name,
          body: project.raw['description']?.toString() ?? '',
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'project') {
                unawaited(_projectNote());
              } else {
                unawaited(_newNote(daily: value == 'daily'));
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'note', child: Text('New note')),
              PopupMenuItem(value: 'daily', child: Text("Today's daily note")),
              PopupMenuItem(value: 'project', child: Text('Project note…')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => unawaited(_newNote()),
        tooltip: 'New note',
        child: const Icon(Icons.add_rounded),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.sticky_note_2_outlined,
                      size: 48,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text('No notes yet', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Notes from tasks, projects and standalone notes appear here.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = _items[index];
                return Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: Icon(
                      item.entity == 'task'
                          ? Icons.checklist_rounded
                          : item.entity == 'project'
                          ? Icons.folder_outlined
                          : item.day == null
                          ? Icons.sticky_note_2_outlined
                          : Icons.today_outlined,
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      item.body.trim().isEmpty
                          ? item.subtitle
                          : '${item.subtitle} · ${item.body.replaceAll('\n', ' ').trim()}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => unawaited(_open(item)),
                  ),
                );
              },
            ),
    );
  }
}

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    required this.state,
    required this.entity,
    required this.id,
    required this.title,
    required this.body,
  });

  final AppState state;
  final String entity;
  final String id;
  final String title;
  final String body;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _title = TextEditingController(
    text: widget.title,
  );
  late final TextEditingController _body = TextEditingController(
    text: widget.body,
  );
  late String _savedBody = widget.body;
  Timer? _titleTimer;

  Repo get _repo => widget.state.repo!;

  @override
  void dispose() {
    _titleTimer?.cancel();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _titleChanged() {
    _titleTimer?.cancel();
    _titleTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(_saveTitle());
    });
  }

  Future<void> _saveBody() async {
    final text = _body.text;
    if (text == _savedBody) return;
    final row = await _repo.db.entity(widget.entity, widget.id);
    final existing = row?['notes_doc']?.toString();
    await _repo.setNotes(widget.entity, widget.id, text, existingDoc: existing);
    _savedBody = text;
  }

  Future<void> _saveTitle() async {
    if (widget.entity != 'note') return;
    final row = await _repo.note(widget.id);
    if (row != null) await _repo.setNoteTitle(row, _title.text);
  }

  Future<void> _pickMention() async {
    final notes = await _repo.notes();
    final tasks = await _repo.tasks();
    final projects = await _repo.projects();
    if (!mounted) return;
    final picked = await showModalBottomSheet<({String title, String href})>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final note in notes)
              ListTile(
                leading: const Icon(Icons.sticky_note_2_outlined),
                title: Text(note.title),
                subtitle: const Text('Note'),
                onTap: () =>
                    Navigator.of(context)
                        .pop((title: note.title, href: '?note=${note.id}')),
              ),
            for (final task in tasks)
              ListTile(
                leading: const Icon(Icons.checklist_rounded),
                title: Text(task.title),
                subtitle: const Text('Task'),
                onTap: () =>
                    Navigator.of(context)
                        .pop((title: task.title, href: '?task=${task.id}')),
              ),
            for (final project in projects)
              ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: Text(project.name),
                subtitle: const Text('Project'),
                onTap: () => Navigator.of(context)
                    .pop((title: project.name, href: '?project=${project.id}')),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final value = _body.value;
    final selection = value.selection;
    final start = selection.start < 0 ? value.text.length : selection.start;
    final end = selection.end < 0 ? start : selection.end;
    final link = '[${picked.title}](${picked.href})';
    _body.value = TextEditingValue(
      text: value.text.replaceRange(start, end, link),
      selection: TextSelection.collapsed(offset: start + link.length),
    );
    unawaited(_saveBody());
  }

  @override
  Widget build(BuildContext context) {
    final canEditTitle = widget.entity == 'note';
    return Scaffold(
      appBar: AppBar(title: Text(canEditTitle ? 'Note' : widget.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (canEditTitle)
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              style: Theme.of(context).textTheme.headlineSmall,
              decoration: const InputDecoration(
                hintText: 'Title',
                border: InputBorder.none,
              ),
              onTapOutside: (_) => unawaited(_saveTitle()),
              onChanged: (_) => _titleChanged(),
            ),
          const SizedBox(height: 8),
          NotesField(
            controller: _body,
            onSave: _saveBody,
            onLink: _pickMention,
          ),
        ],
      ),
    );
  }
}
