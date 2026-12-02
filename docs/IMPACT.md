# OpenTodo impact on OTDA

One running compatibility record, kept up to date after each OpenTodo release.
**Do not create a new `opentodo-x.y-impact.md`; add a new entry here.**

Last checked: **2 December 2026** against OpenTodo **v1.13.3**.

## Current status

- **OTDA target:** OpenTodo **v1.13.3** (`/api/v1`).
- **Supported servers:** OpenTodo **v1.5.0 through v1.13.x**.
- **OTDA build:** current release works without a compatibility change.
- **Server migrations:** OpenTodo's `0077` and `0078` are additive and handled by
  the server on start; OTDA has no migration to run.

The OpenTodo 1.x promise still holds: routes, task fields and error codes are
added, not removed or changed. OTDA keeps its field-level local replica and
tolerates fields it does not display.

## Version history

### 1.13.3 — 2 December 2026

First published 1.13 release; 1.13.0, 1.13.1 and 1.13.2 were tagged but never
published.

- Server: migration `0078` adds indexes for fast Trash purging.
- API: adds `Project.no_next_action`, `/api/v1/settings/push/apple-relay`, and
  `/api/v1/import/jobs/{id}/items`; the `/api/v1/push/apple` registration routes
  arrived in 1.12.
- No task, sync or encryption shape changes.
- UI: tighter frame, quick filters, group by deadline, Today completed-tasks
  option, habit cards, Loop explanations, time-entry Statistics, Locations map,
  Inbox widget and richer native widget rows.

**Effect on OTDA:** drop-in. `no_next_action` is preserved but unused. No app
change required. Grouping by deadline, quick filters and the Loop view remain
feature gaps. See [Roadmap](../ROADMAP.md).

### 1.12.0 — 29 November 2026

Mostly fixes:

- calendar Day/Week views on computers;
- Android opening its offline copy when the server is unreachable;
- moving tasks to the Inbox;
- **Done on a repeating notification** now completes the occurrence actually
  due and leaves an occurrence already completed elsewhere alone;
- iPhone widget completion, readable encrypted exports and comment restoration;
- new `enc:v2:` ciphertext format that upstream apps can read;
- API groundwork for iPhone push under `/api/v1/push/apple`;
- migration `0077` adds the iPhone push registration table; it only adds.

**Effect on OTDA:** no compatibility change. OTDA's notification action already
keys completion by the reminder's day, so the upstream wrong-occurrence fix does
not require a matching change. The new `enc:v2:` format is the exception — see
below.

### 1.11.0 — 28 November 2026

The phone web UI was redesigned, the old phone screens and their switch were
removed, and **Habits** became complete: week board, past-day check-ins, tiny
versions, skip days, targets/amounts, day notes, streaks and a year heatmap.

**Effect on OTDA:** no API change; phone UI is upstream web UI and does not
affect OTDA. Habits remains a native OTDA feature gap. v1.10.2 and v1.10.3 were
web-only touch fixes.

### 1.10.x — 26–27 November 2026

Phone layouts for calendars, boards, timeline, Inbox processing, Updates,
Habits, Notes, Routines and Statistics; touch-readable tooltips; timeline
buttons. 1.10.0 was never published; 1.10.1 carried it.

**Effect on OTDA:** no API change; no app change. Server-served phone screens do
not affect OTDA's Flutter UI.

### 1.8 / 1.9 — 26 November 2026

1.8 was prepared but never published; its changes shipped in 1.9.0.

- 1.8's dashed-range quick-add rule was ported to OTDA.
- 1.9 added `complete_subtasks = keep`, assignment-aware views,
  `today_assignees`, workspace feature switches, series occurrence records and
  the series-date guard.
- OTDA implemented the 1.9 client behaviours: kept subtasks, assignment filtering,
  workspace Calendar/Reviews switches and refusing to move a series onto a
  recorded date.

**Effect on OTDA:** no API break; client work was implemented in OTDA v1.4.7.
Remaining 1.9-era polish: assignee rows, an **Assigned to me** view, workspace
feature administration and workspace custom-field UI.

### 1.6 / 1.7 — 24 November 2026

OpenAPI description, health-check and first-run changes, admin token scopes and
MCP guidance, and assignment/status push subscriptions. There were no changes to
the task, project, sync or encryption shapes OTDA uses.

**Effect on OTDA:** no migration, no code change; unknown additive fields stay
opaque in the replica.

## Compatibility notes

### API surface OTDA relies on

The v1.5-era `/api/v1` routes OTDA calls remain present through v1.13.3. Unknown
fields are preserved in `Task.raw`, `Project.raw` and the other decoded maps, so
an upstream-only field does not require a client migration.

### Encryption: `enc:v1:` and `enc:v2:`

OTDA currently writes and reads **`enc:v1:`** only. OpenTodo 1.12 introduced
**`enc:v2:`**, which binds a ciphertext to its operation timestamp:

```text
enc:v2: + b64url(stamp(8) || nonce(12) || AES-256-GCM(...) || tag(16))
AAD = "opentodo/e2ee/v2\0" + entity + "\0" + entityId + "\0" + field + "\0" + stamp
```

The current OpenTodo apps still write v1, so there is no immediate break. A v2
value written through REST, MCP or `ot` would display as `[Cannot decrypt]` in
OTDA. Reading v2 without writing it is tracked in the roadmap.

### Notification completion

OTDA's reminder action stores the occurrence day in the notification payload and
calls `completeOccurrence(task, day)` after checking that the day's record is
still open. It does not need the upstream 1.12 notification fix.

## Remaining feature gaps

These are product gaps, not compatibility breaks:

- **Habits** — no Habits screen, habit cards, check-in states, skips, targets,
  day notes, streaks or habit reminder form.
- **Time entries** — the synced data is accepted by the replica but there is no
  time-entry UI or Statistics view.
- **Locations map** — no map surface.
- **Group by deadline** — unknown grouping from an upstream view is not rendered
  as a deadline group.
- **Quick filters** — the synced filter order is not exposed.
- **Loop / next-action view** — no Loop home or Next view.
- **Upstream Inbox widget and iPhone push** — OTDA has its own widget and no
  iPhone push relay.

## Maintenance rule

When OpenTodo releases again:

1. Add a dated section at the top of **this file**.
2. State the API diff, migrations, and whether OTDA needs a compatibility change.
3. Update the target in this file and in `README.md`.
4. Update the feature-gap list and `ROADMAP.md` if the release changes a gap.
5. Delete no history; superseded details stay in this file.
