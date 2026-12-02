# OpenTodo 1.13: what changes for OTDA

Checked on 2 December 2026 against the published
[v1.13.3 release](https://github.com/OpenTodoApp/OpenTodo/releases/tag/v1.13.3),
the v1.11.0…v1.13.3 comparison and both OpenAPI documents. The 1.13.0, 1.13.1
and 1.13.2 tags were never published; 1.13.3 is the first 1.13 release.

## Short version

**No immediate server migration, re-login or OTDA code change is required.**

The task and sync shape OTDA uses is unchanged. The server adds a project flag,
several unrelated admin/push routes and additive migrations; OTDA tolerates all
of them.

**OTDA supports OpenTodo v1.5.0 through v1.13.x. v1.13.3 is the current target.**

## What changed upstream

### 1.12.0

Mostly fixes and phone work:

- the calendar's Day and Week views on computers;
- Android opening its offline copy instead of a black screen when the server is
  unreachable;
- moving a task to the Inbox;
- **Done on a repeating task's notification** now completes the occurrence that
  is actually due and leaves an occurrence already completed elsewhere alone;
- iPhone Today widget completion, readable encrypted exports, restoring your own
  comments, and a new `enc:v2:` ciphertext format that devices can read.

Upgrade note: migration `0077` adds a table for iPhone push registrations; it
only adds.

### 1.13.3

A UI and Loop release:

- tighter page frames and sidebar toggle;
- compact quick-filter menu with synced order;
- **group by deadline** in lists and saved views;
- task rows aligned with group headers;
- Today can show all tasks completed today; habits appear as cards;
- project **Needs a next action** (new `no_next_action` field);
- Loop home/next explanations;
- Statistics links every number to its tasks and adds time entries;
- Locations gets a map;
- an Inbox widget and richer widget rows in the upstream native apps;
- Trash purge performance, calendar-sync stability and weak-connection startup
  fixes.

Upgrade note: migration `0078` adds two indexes for Trash purging; it only adds.
The two new synced fields are the project's `no_next_action` and the order of a
list's quick filters.

## API and schema

Between v1.11.0 and v1.13.3 the OpenAPI document gains:

- `/api/v1/push/apple` and its registration/schedule/status routes;
- `/api/v1/settings/push/apple-relay` and its URL route;
- `/api/v1/import/jobs/{id}/items`;
- a new additive project field, `no_next_action`.

There are no removed paths and no changed methods. Task, workspace and sync
schemas keep their existing fields. The OpenAPI document now marks fields the
server always sends as required and types maps more precisely; that helps
generated clients but does not change what OTDA receives.

The two migrations (`0077` and `0078`) run automatically at server start and only
add storage. No operator variable is required.

## Effect on OTDA

### Unchanged

- sync, offline edits, the replica and conflict resolution;
- quick add, reminders and the widget;
- encryption envelopes OTDA currently writes (`enc:v1:`);
- auth, workspaces, sharing and attachments;
- the 1.9/1.10/1.11 compatibility fixes.

### Ignored additive data

- `Project.no_next_action` is preserved in `Project.raw` but OTDA has no Loop
  health surface, so it has no visible effect.
- The quick-filter order is a synced preference OTDA does not expose.
- The push-relay and import-job routes are unused by OTDA.

### Feature gaps, not breakage

OTDA still has no native surface for:

- Habits (the complete 1.11 feature);
- time entries and Statistics' time view;
- the Locations map;
- grouping by deadline;
- quick filters;
- the Loop / next-action view;
- the upstream Inbox widget and iPhone push.

These are product gaps. A server update does not break existing OTDA screens.

### The one forward-looking risk: `enc:v2:`

OTDA's crypto code understands only `enc:v1:` values. OpenTodo 1.12 introduced
`enc:v2:`, which binds a ciphertext to its operation timestamp. The current
OpenTodo apps still write v1, so **there is no immediate break**, but a v2 value
written through REST, MCP or `ot` would appear in OTDA as `[Cannot decrypt]`.

Supporting v2 is not needed for a 1.13.3 update today, but it should be added
before OpenTodo switches its apps from writing v1 to v2.

### Notification completion

The upstream 1.12 fix is about its own notification actions. OTDA's action path
already carries the reminder's day and completes that occurrence through
`completeOccurrence`, so it does not have the same "complete the wrong
occurrence" behaviour. No change is required for compatibility.

## Bottom line

A 1.13.3 server is a drop-in target for current OTDA. No new build is required
for compatibility.

The only engineering follow-ups worth scheduling are future `enc:v2` read support
and, separately, native Habits/time-entry/Locations surfaces if you want feature
parity.
