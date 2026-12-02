---
name: work-log
description: >
  Keep a durable, human-readable work log for every implementation task. Use
  whenever the task changes code, docs, data, configuration or a release, and
  whenever the user asks what was decided, how the work is going, or why a
  choice was made. Maintains WORKLOG.md at the repository root, newest entry
  first, with goal, decisions, workflow, trajectory and validation.
user-invocable: true
---

# Work log

Every implementation task gets an entry in **`WORKLOG.md` at the repository root**.
The file is the user's tracking surface: it must make the goal, the decisions and
the current state clear without reading the whole conversation.

## At the start

1. Open `WORKLOG.md`; create it if missing.
2. Prepend one entry:

```md
## <YYYY-MM-DD HH:MM> — <short task title>

**Goal:** one or two sentences.

**Decisions:**
- Decision, with the reason and the alternative rejected.

**Workflow:**
- What will be inspected, changed, tested and released.

**Trajectory:**
- [ ] step
- [ ] step

**Validation:** not run yet.

**Release:** not started.
```

Keep the newest entry first. Do not rewrite older entries except to tick their
trajectory or correct a factual error; history must stay legible.

## While working

Update the entry at meaningful milestones, not on every command:

- after the initial code/API investigation;
- before a design choice with user-visible consequences;
- after each complete feature slice;
- when a test fails or a build exposes a limitation;
- immediately before pushing.

Tick trajectory items. Add short **Observed** lines for unexpected facts, for
example an API field name, a platform limit or a test that is deliberately skipped.
Record commit ids and build/run ids when they exist.

## Decisions to record

Record the reason, not just the result. Include:

- what was chosen and what was rejected;
- compatibility constraints (server version, API shape, Android/iOS behavior);
- data migration or security consequences;
- anything deliberately deferred and where it is tracked (usually `ROADMAP.md`).

Do not record credentials, tokens, personal data or secrets. Do not paste whole
logs; link the file or job id and summarize the failure.

## At the end

Finish the entry with:

```md
**Result:** what shipped or what remains.
**Validation:** analyze/tests/build and their outcome.
**Release:** commit id, push target, workflow run or "none".
```

If work is incomplete, leave open trajectory items and say exactly what is pending.
Never claim a build, test or release succeeded without the matching result.

## Boundaries

- This skill documents work; it does not replace `ROADMAP.md`, `IMPACT.md` or
  commit messages.
- A trivial one-line question that changes nothing needs no entry.
- If the user asks to stop logging, stop for that session.
