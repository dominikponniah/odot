# Notes map

Where notes exist in Odot, how a note travels from a screen to the Yjs document
and back, and where each concern lives in the code. Current as of **v1.8.2**.

## 1. What counts as a note

OpenTodo has one mergeable document field, `notes_doc`, shared by three entities.
`description` is always its Markdown projection.

| Surface | Entity | Document field | Projection | Extra fields |
|---|---|---|---|---|
| Notes inside a task | `task` | `task.notes_doc` | `task.description` | `note_mentions` (server-managed) |
| Notes inside a project | `project` | `project.notes_doc` | `project.description` | — |
| Standalone note | `note` | `note.notes_doc` | `note.description` | `note.title`, labels, project |
| Daily note | `note` with `day` | `note.notes_doc` | `note.description` | `note.title`, `note.day`, `note.template` |
| Text appended to a task/note | `appends.<id>` | folded into `notes_doc` | rewritten `description` | cleared after folding |

Comments are **not** `notes_doc`. OpenTodo stores comments as a Markdown `body`
string, so they are out of scope for the Yjs document path.

## 2. Flow

```mermaid
flowchart TB
  subgraph UI["UI surfaces"]
    TS["Task sheet\nNotes card"]
    NS["Drawer → Notes\nNotesScreen"]
    NE["NoteEditorScreen"]
    PICK["New note / Today's daily note /\nProject note…"]
  end

  NF["NotesField\nMarkdown editor + preview + link picker"]
  REPO["Repo.setNotes\nentity = task / project / note"]
  AP["note_appends.dart\nfold appends.<id>"]
  RICH["RichNotes\nfold · project · merge · foldAppend"]
  JS["assets/yjs/odot_notes.js + yjs.bundle.js\nQuickJS (Android/desktop) / JavaScriptCore (Apple)"]
  DB[("SQLite\nfields + outbox")]
  SYNC["SyncEngine\npull merge + projection + append fold"]
  API["OpenTodo /api/v1"]

  TS --> NF
  NS --> NE
  PICK --> NE
  NE --> NF
  NF --> REPO
  REPO --> AP
  REPO --> RICH
  AP --> RICH
  RICH --> JS
  JS --> DOC["notes_doc\nydoc:v1:<base64>"]
  REPO --> DB
  DB --> SYNC
  SYNC <--> API
  SYNC --> RICH
  SYNC --> AP
```

## 3. UI applicability

Notes surface where the work is; the sidebar is a library, not the only door.

```text
Add button (bottom right)         home/speed_dial.dart  SpeedDialFab
 └─ fans out New task / New note. New note follows Settings → Lists →
     New note button: today's daily note (the same one all day) or a new
     blank note each press  (notes_screen.dart startNewNote)
Today
 └─ DailyNoteCard (today)            notes_screen.dart  DailyNoteCard
     (hide it: Settings → Appearance → Daily note card)
Calendar
 └─ DailyNoteCard (selected day)     notes_screen.dart  DailyNoteCard
Project view
 ├─ Tasks | Notes switch             home_screen.dart   SegmentedButton
 └─ Notes tab → ProjectNotesPanel    notes_screen.dart  ProjectNotesPanel
     ├─ Overview (project.notes_doc) → NoteEditorScreen(entity: project)
     ├─ notes filed under the project → NoteEditorScreen(entity: note)
     └─ New note FAB (files into the project)
Task row
 └─ note mark when description is non-empty   home_screen.dart  _TaskRow.hasNotes
Task sheet
 └─ Notes card                       task_sheet.dart
Drawer → Notes  (library)            notes_screen.dart  NotesScreen
 ├─ search (title, body, project)
 ├─ chips: Notes · Daily · Projects · Tasks
 ├─ + menu: New note / Today's note / Note in project…
 └─ swipe a standalone note to delete (with Undo)
NoteEditorScreen
 ├─ title (standalone notes only)
 ├─ project chip + "Move to project…" + Delete
 ├─ NotesField (focus-aware, serialised autosave, Preview/Edit)
 ├─ NotesToolbar docked above the keyboard (line-aware list/heading/quote,
 │   bold/italic/code toggles, indent/outdent, searchable link picker)
 └─ blank untitled notes are dropped on exit
```

Shared entry points (one implementation each): `openNoteEditor`,
`openDailyNote`, `openNewNote`, `pickNoteProject`, `notePreview`,
`dailyNoteLabel`, `noteDayKey` in `lib/src/ui/notes_screen.dart`.

## 4. Exact code map

### Document engine

| Concern | File | Key symbols |
|---|---|---|
| Yjs document operations | [`assets/yjs/odot_notes.js`](../assets/yjs/odot_notes.js) | `fold` :317, `foldAppend` :338, `dedupeAppends` :358, `mergeInfo` :414, `projectResult` :428 |
| Bundled Yjs/lib0 | [`assets/yjs/yjs.bundle.js`](../assets/yjs/yjs.bundle.js) | esbuild IIFE, `Y` global |
| Dart bridge and runtime | [`lib/src/data/rich_notes.dart`](../lib/src/data/rich_notes.dart) | `RichNotes.fold`, `project`, `foldAppend`, `dedupeAppends`, `mergeInfo`, `checkedType` |
| License notices | [`assets/yjs/NOTICE.md`](../assets/yjs/NOTICE.md) | Yjs + lib0 MIT |

### Data and sync

| Concern | File | Key symbols |
|---|---|---|
| Generic note writes | [`lib/src/data/repo.dart`](../lib/src/data/repo.dart) | `setNotes` :304, `setTaskNotes` :349, `setProjectNotes` :352, `setNoteBody` :355 |
| Note reads/creation/title | same | `notes` :358, `createNote` :369, `setNoteTitle` :397 |
| Append folding | [`lib/src/data/note_appends.dart`](../lib/src/data/note_appends.dart) | `foldPendingAppends` :9 |
| Pull merge + projection | [`lib/src/data/sync_engine.dart`](../lib/src/data/sync_engine.dart) | merge before apply :345, project after apply :402, append fold :425 |
| Local replica/outbox | [`lib/src/data/db.dart`](../lib/src/data/db.dart) | `applyOps` :182, `outboxSealer` :424, `putFields` :437, `setLocalValue` :502 |
| Note model | [`lib/src/data/models.dart`](../lib/src/data/models.dart) | `Note` :83, `notesDoc` :95, `appends` :105 |
| E2EE content map | [`lib/src/e2ee/fields.dart`](../lib/src/e2ee/fields.dart) | task :9, project :18, note :32, appends :54 |
| Outbox encryption | [`lib/src/app_state.dart`](../lib/src/app_state.dart) | `_sealOutbox`; installed in `_openReplica` |

### UI

| Concern | File | Key symbols |
|---|---|---|
| Reusable Markdown/Yjs field | [`lib/src/ui/notes_field.dart`](../lib/src/ui/notes_field.dart) | `NotesField` :14, list formatter :231, preview renderer :369 |
| Task Notes card | [`lib/src/ui/task_sheet.dart`](../lib/src/ui/task_sheet.dart) | controller :49, `_saveNotes` :251, card :1509 |
| Notes list + editor | [`lib/src/ui/notes_screen.dart`](../lib/src/ui/notes_screen.dart) | `NotesScreen` :13, `_load` :52, `_newNote` :137, `_projectNote` :166, `NoteEditorScreen` :298, `_pickMention` :360 |
| Drawer entry | [`lib/src/ui/home_screen.dart`](../lib/src/ui/home_screen.dart) | Notes row :2676 |
| Sync cadence | [`lib/src/sync_controller.dart`](../lib/src/sync_controller.dart), [`lib/src/ui/settings_screen.dart`](../lib/src/ui/settings_screen.dart), [`lib/src/app_state.dart`](../lib/src/app_state.dart) | interval, Settings row, `setSyncInterval` |

### Tests and docs

| Concern | File |
|---|---|
| Yjs fold/project/merge/checklist/appends | [`test/rich_notes_test.dart`](../test/rich_notes_test.dart) |
| Notes field preview | [`test/notes_field_test.dart`](../test/notes_field_test.dart) |
| Markdown list continuation | [`test/notes_list_formatter_test.dart`](../test/notes_list_formatter_test.dart) |
| Upstream compatibility notes | [`docs/IMPACT.md`](IMPACT.md) |
| OpenTodo MCP skill | [`.dsh/skills/opentodo-mcp/SKILL.md`](../.dsh/skills/opentodo-mcp/SKILL.md) |

## 5. Read and write path in detail

### Write (a person edits a note)

```text
NotesField / TaskSheet
  → Repo.setNotes(entity, id, text)
      → foldPendingAppends(entity, id)          # appends first
      → RichNotes.fold(existingDoc, text, ts, device)
          → QuickJS: parse Markdown, create body, delete older bodies
      → RichNotes.project(folded)               # description projection
      → db.putFields({description, notes_doc})  # one transaction
          → outboxSealer seals content fields    # outbox ciphertext
          → local fields stay plaintext
```

`existingDoc` starting with `enc:` is never replaced; only `description` is
written, so a locked/encrypted replica cannot be damaged by a plaintext body.

### Pull (a server page arrives)

```text
SyncEngine pulls page
  → for each task/project/note notes_doc:
      RichNotes.mergeInfo(local, incoming)
      if changed: queue merged notes_doc + description
  → db.applyOps(page)
  → project merged notes_doc into local description
  → for each appends.<id>:
      foldPendingAppends(...)
```

### Append

```text
appends.<id> op
  → foldPendingAppends
      → RichNotes.foldAppend(doc, id, text)
      → RichNotes.dedupeAppends(doc)
      → write notes_doc + description + appends.<id> = "" in one batch
```

## 6. Feature status

| Feature | Status | Where |
|---|---|---|
| Task notes read/write/merge | Done | task sheet + Repo + SyncEngine |
| Project notes read/write/merge | Done | project Notes tab + `project.notes_doc` |
| Standalone notes | Done | Notes screen, title, body |
| Daily notes | Partial | Today + Calendar cards, library filter; no template, no project setting |
| Note appends | Done (data), no dedicated UI | `note_appends.dart`, sync engine |
| Note mention insertion | Done | `_pickMention` |
| Note mention click-through | Done | tap `?note=` / `?project=` / `?task=` in a note opened from the Notes screen; task-sheet notes only style them |
| Rewrite old mention labels after rename | Not done | needs upstream Yjs mention operation |
| Unlinked mentions / backlinks | Not done | — |
| Note search over standalone/project notes | Done (Notes screen) | search box; home search still tasks only |
| Note delete/undo/move to project | Done | `Repo.deleteNote`, `setNoteProject`; no Trash-screen listing yet |
| Note labels/favourites | Not done | — |
| Tables in rich document | Partial | preview renders Markdown table; Yjs bridge writes tables as paragraph text |
| Images in rich document | Not done | no attachment/image node mapping |
| Comments as notes | Not applicable | comments are a separate Markdown `body` |
| E2EE for all note content | Done | `e2ee/fields.dart`, outbox sealer |

## 7. Common changes and where to start

| Want to change | Start here |
|---|---|
| Note editor appearance / toolbar | `lib/src/ui/notes_field.dart` (`NotesField`, `NotesToolbar`, `MarkdownEdit`) |
| Notes list sections, filters, search | `lib/src/ui/notes_screen.dart` |
| Add a note entry point (task/project menu) | `lib/src/ui/home_screen.dart`, `task_sheet.dart` |
| Change note write semantics | `Repo.setNotes`, `RichNotes.fold/project` |
| Change pull merge | `SyncEngine` notes loop |
| Change append behavior | `note_appends.dart`, `odot_notes.js` |
| Change E2EE fields | `lib/src/e2ee/fields.dart` |
| Add a note test | `test/rich_notes_test.dart` |

## 8. Known gaps

1. **Mention labels are not rewritten** when a target title changes. Insertion and
   preservation work; renaming needs the upstream Yjs mention operation.
2. **Daily notes are light**: reachable for today and any Calendar day; no
   template and no “project for daily notes” setting.
3. **No backlinks**; home search does not include notes.
4. **Tables/images** are not structured Yjs nodes in the Odot bridge; tables can
   be rendered from Markdown in preview but are not written as table nodes.
5. **Project appends** are folded defensively if an `appends.<id>` field exists,
   but OpenTodo’s append family is task/note; project appends arrive as direct
   document edits.
