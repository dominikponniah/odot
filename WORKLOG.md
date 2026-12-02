# Work log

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
passed 704 tests (1 skipped).

**Release:** not started.
