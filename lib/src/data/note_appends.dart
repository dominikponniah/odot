import 'clock.dart';
import 'db.dart';
import 'rich_notes.dart';

/// Folds every pending `appends.<id>` value of a note into its Yjs document and
/// clears the appended keys in the same write. A device may receive an append
/// from the CLI, MCP or another client; opening or syncing the note must not
/// lose it.
Future<void> foldPendingAppends({
  required OdotDb db,
  required HybridClock clock,
  required String device,
  required String entity,
  required String entityId,
}) async {
  final row = await db.entity(entity, entityId);
  if (row == null) return;
  final appends = <String, String>{
    for (final entry in row.entries)
      if (entry.key.startsWith('appends.') &&
          entry.value is String &&
          (entry.value as String).isNotEmpty)
        entry.key.substring('appends.'.length): entry.value as String,
  };
  if (appends.isEmpty) return;
  var doc = row['notes_doc']?.toString() ?? '';
  final ts = await clock.next();
  if (!doc.startsWith('ydoc:v1:')) {
    final description = row['description']?.toString() ?? '';
    if (description.isEmpty) return;
    try {
      doc = await RichNotes.fold('', description, ts, device);
    } on Object {
      return;
    }
  }
  try {
    for (final entry in appends.entries) {
      final next = await RichNotes.foldAppend(doc, entry.key, entry.value);
      if (next != null) doc = next;
    }
    final deduped = await RichNotes.dedupeAppends(doc);
    if (deduped != null) doc = deduped;
    final description = await RichNotes.project(doc);
    if (description == null) return;
    await db.putFields(
      entity,
      entityId,
      {
        'notes_doc': doc,
        'description': description,
        for (final id in appends.keys) 'appends.$id': '',
      },
      ts,
      device,
    );
  } on Object {
    // A document this build cannot read stays untouched; the next client folds it.
  }
}
