import 'package:flutter_test/flutter_test.dart';
import 'package:odot/src/api/api_client.dart';
import 'package:odot/src/api/cookie_jar.dart';
import 'package:odot/src/data/clock.dart';
import 'package:odot/src/data/db.dart';
import 'package:odot/src/data/repo.dart';
import 'package:odot/src/data/rich_notes.dart';
import 'package:odot/src/data/sync_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('folds Markdown into a readable Yjs document', () async {
    final doc = await RichNotes.fold(
      '',
      '# Heading\n\nA paragraph with **bold**.\n\n- [x] done\n- [ ] open',
      1000,
      'test-device',
    );
    expect(doc, startsWith('ydoc:v1:'));
    final projected = await RichNotes.project(doc);
    expect(projected, contains('# Heading'));
    expect(projected, contains('**bold**'));
    expect(projected, contains('[x] done'));
    expect(projected, contains('[ ] open'));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('checklist boxes survive subsequent document folds', () async {
    final first = await RichNotes.fold(
      '',
      '- [ ] first\n- [x] second\n- plain',
      1000,
      'test-device',
    );
    final firstText = await RichNotes.project(first);
    expect(firstText, contains('- [ ] first'));
    expect(firstText, contains('- [x] second'));
    expect(await RichNotes.checkedType(first), 'boolean');
    final second = await RichNotes.fold(first, firstText!, 2000, 'test-device');
    final secondText = await RichNotes.project(second);
    expect(secondText, firstText);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('the Markdown projection is stable across repeated folds', () async {
    const markdown =
        '# Heading\n\nA **bold** and *italic* paragraph with '
        '[a link](https://example.com).\n\n> quoted\n\n```dart\nvoid main() {}\n```\n\n'
        '- [ ] first\n- [x] second';
    final first = await RichNotes.fold('', markdown, 1000, 'device');
    final firstText = await RichNotes.project(first);
    final second = await RichNotes.fold(first, firstText!, 2000, 'device');
    expect(await RichNotes.project(second), firstText);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('merge reports whether the other document added state', () async {
    final a = await RichNotes.fold('', 'First body', 1000, 'device-a');
    final b = await RichNotes.fold('', 'Second body', 2000, 'device-b');
    final unchanged = await RichNotes.mergeInfo(a, a);
    expect(unchanged.changed, isFalse);
    final merged = await RichNotes.mergeInfo(a, b);
    expect(merged.changed, isTrue);
    expect(merged.doc, startsWith('ydoc:v1:'));
    expect(await RichNotes.project(merged.doc), contains('Second body'));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('Repo writes notes_doc and its description in one batch', () async {
    final db = await OdotDb.open(path: inMemoryDatabasePath);
    final clock = await HybridClock.load(db);
    final engine = SyncEngine(
      db: db,
      client: ApiClient(
        baseUrl: Uri.parse('https://test.invalid'),
        jar: CookieJar(),
      ),
      clock: clock,
    );
    await engine.open();
    final repo = Repo(db: db, clock: clock, engine: engine);
    final task = await repo.createTask('Rich note');
    await repo.setTaskNotes(task, '# Heading\n\nBody');
    final row = (await db.entity('task', task.id))!;
    expect(row['notes_doc'], startsWith('ydoc:v1:'));
    expect(row['description'], contains('# Heading'));
    final ops = await db.pendingOps();
    expect(
      ops.map((op) => op['field']),
      containsAll(['notes_doc', 'description']),
    );
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('standalone and project notes use the same document path', () async {
    final db = await OdotDb.open(path: inMemoryDatabasePath);
    final clock = await HybridClock.load(db);
    final engine = SyncEngine(
      db: db,
      client: ApiClient(
        baseUrl: Uri.parse('https://test.invalid'),
        jar: CookieJar(),
      ),
      clock: clock,
    );
    await engine.open();
    final repo = Repo(db: db, clock: clock, engine: engine);
    final note = await repo.createNote(title: 'Standalone');
    await repo.setNoteBody(note, '# Note\n\n- [ ] one');
    final noteRow = (await db.entity('note', note.id))!;
    expect(noteRow['notes_doc'], startsWith('ydoc:v1:'));
    expect(noteRow['description'], contains('[ ] one'));

    final project = await repo.createProject('Project');
    await repo.setProjectNotes(project, '# Project note');
    final projectRow = (await db.entity('project', project.id))!;
    expect(projectRow['notes_doc'], startsWith('ydoc:v1:'));
    expect(projectRow['description'], contains('Project note'));
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('pending appends are folded and cleared', () async {
    final db = await OdotDb.open(path: inMemoryDatabasePath);
    final clock = await HybridClock.load(db);
    final engine = SyncEngine(
      db: db,
      client: ApiClient(
        baseUrl: Uri.parse('https://test.invalid'),
        jar: CookieJar(),
      ),
      clock: clock,
    );
    await engine.open();
    final repo = Repo(db: db, clock: clock, engine: engine);
    final task = await repo.createTask('Append note');
    await repo.setTaskNotes(task, 'Original');
    final doc = (await db.entity('task', task.id))!['notes_doc'];
    await db.putField('task', task.id, 'appends.a1', 'Appended text', 2, 'x');
    expect(doc, startsWith('ydoc:v1:'));
    await repo.foldAppends('task', task.id);
    final row = (await db.entity('task', task.id))!;
    expect(row['description'], contains('Original'));
    expect(row['description'], contains('Appended text'));
    expect(row['appends.a1'], '');
    await db.close();
  }, timeout: const Timeout(Duration(minutes: 2)));
}
