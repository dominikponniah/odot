# Work log

## 2026-12-02 18:15 — Reorder Done today and widget sections

**Goal:** Put Done today last in Inbox and the widget; in the widget put Today above Overdue and keep Pinned first.

**Decisions:**
- Widget order is now Pinned, Today, Overdue, Tomorrow, This week, Later, Anytime, Done today.
- Inbox order is Pinned, Today, Upcoming, Anytime, Someday, Done today.
- Deadline grouping also puts Done today last; the previous helper had it first.
- Updated the native `SECTION_ORDER` as well as the Dart snapshot builder, because the widget's pending-tap overlay uses it.

**Workflow:** Change both section orders, update the ordering tests/docs, run analyze and the full suite, then push and build through GitHub.

**Trajectory:**
- [x] Reorder widget sections and native overlay order
- [x] Reorder Inbox sections, including deadline grouping
- [x] Update tests and widget docs
- [x] Analyze and run the full test suite
- [x] Push and run GitHub build

**Validation:** `dart analyze lib test` clean; `flutter test --exclude-tags integration` passed 704 tests (1 skipped).

**Release:** commit `9edc46f`; CI `46884609876` succeeded. The first release run
`46885423978` failed on a transient Gradle Maven resolution (`commons-codec`,
`javawriter`, `jsr305` missing); rerunning the failed job succeeded. Tag `v1.5.10`
published with universal/per-ABI APKs and the AAB:
https://github.com/driftywinds/OTDA/releases/tag/v1.5.10

---

## 2026-12-02 17:05 — OpenTodo 1.13 parity slice and v2 encryption plumbing

**Goal:** Add complete Loop/next-action scope to the roadmap, implement deadline
grouping and quick filters, add read plumbing for OpenTodo's `enc:v2:` ciphertexts,
then build through GitHub rather than locally.

**Decisions:**
- Quick filters follow OpenTodo's exact contract: one synced `user_prefs.quick_filters`
  string; comma-separated ids; `-` hides an entry; missing ids append shown; unknown
  ids are preserved on write. Rejected a device-only order because the upstream value
  is account-synced.
- The active quick filter and deadline grouping are per-device presentation state,
  stored under `ui.*` meta. The *layout* is synced; the active choice is not.
- Deadline grouping uses `Task.deadline`, not `due`, and is offered in Inbox, Today
  and project lists. Upcoming keeps its existing day grouping.
- `enc:v2:` lands as read-only plumbing: parse the 8-byte timestamp, require it to
  equal the operation timestamp, use the v2 AAD, and keep writing `enc:v1:`. Rejected
  switching writes before OpenTodo does.
- Build/release is a GitHub workflow run, not a local Gradle build, per the user's
  clarification.
- Added the project skill `.dsh/skills/work-log/SKILL.md`; this file is the live
  record it maintains.

**Workflow:**
- Read OpenTodo 1.13 schema and the web quick-filter/format code.
- Implement pure list-option helpers, wire the view-options sheet, add tests.
- Add v2 crypto helpers and tests from OpenTodo's vectors, then document.
- Add the full Loop/next-action roadmap milestone.
- Run analyze and the test suite, push, then run the GitHub workflow/release.

**Trajectory:**
- [x] Locate OpenTodo 1.13 API and quick-filter contract
- [x] Add work-log skill and this entry
- [x] Roadmap: full Loop/next-action milestone
- [x] Implement deadline grouping
- [x] Implement quick filters and layout editor
- [x] Implement `enc:v2:` read plumbing and docs
- [x] Analyze, test, push, run GitHub build
- [ ] GitHub CI/release result and test APK

**Observed:**
- Upstream quick-filter contract is `user_prefs.quick_filters`: ids in order,
  comma-separated, `-` hides, missing ids append shown, unknown ids kept on write.
- `enc:v2` uses `stamp(8, big-endian) || nonce(12) || sealed+tag`, with AAD
  `"opentodo/e2ee/v2\0" + entity + "\0" + entityId + "\0" + field + "\0" + stamp`.
- OpenTodo's own apps still write v1; OTDA therefore reads v2 but keeps writing v1.
- While extracting DSH documentation, `README.md` and `index.js` were accidentally
  written into the repo root. Restored README from HEAD and removed index.js before
  any commit; no user content lost.

**Validation:** `dart analyze lib test` clean; `flutter test --exclude-tags integration`
passed 704 tests (1 skipped). GitHub CI run `46875144369` succeeded; release
workflow `46876152166` succeeded.

**Release:** commits `5a3f4f0` (views), `30b69e9` (E2EE v2), `6ae8e3f` (docs/skill).
Pushed to `main`/`master`; tag `v1.5.9` published at
https://github.com/driftywinds/OTDA/releases/tag/v1.5.9 with universal, per-ABI
APKs and the AAB.

**Result:** Deadline grouping and duration quick filters are usable; the custom
quick-filter query step remains open. `enc:v2` is read-safe and documented, but
writes deliberately stay v1. The full Open Loops/Next milestone is in the roadmap,
not implemented.
