---
name: release-notes
description: >
  Write accurate, user-facing GitHub release notes after every Odot release.
  Use whenever a v* tag or Release workflow completes, when release notes look
  like auto-generated commit lists, or when asked to update/rewrite a release.
  Reads the commits and work log, edits the GitHub release body, verifies the
  assets, and records the result in WORKLOG.md.
user-invocable: true
---

# Release notes

Every tagged Odot release gets notes that describe **what changed for the person
using the app**, not a raw commit list.

## When to use

After a `v*` tag's Release workflow finishes. Also use it when a release body is
still just `**Full Changelog**`, a commit list, or a stale description.

Do this **before telling the user the release is done**.

## 1. Collect the real changes

Find the tag and the previous release tag:

```powershell
git fetch --tags
git describe --tags --abbrev=0 <tag>^    # previous tag
git log --oneline <previous>..<tag>
git diff --stat <previous>..<tag>
```

Read the commit bodies and the relevant `WORKLOG.md` entries; they carry the
reasoning and the decisions. Group changes into the current release, not just the
last commit:
- **Added** — new visible features or settings.
- **Changed** — behaviour or appearance changes.
- **Fixed** — defects a user could notice.
- **Notes** — migration, package id, data, or testing caveats.

Skip internal-only work (CI refactors, typos, test-only changes) unless it changes
how the app is installed, updated, secured or used. Never claim a feature that is
not in this tag.

## 2. Write the body

Use a short heading and plain language:

```md
## Odot 1.6.3

### Widget
- Completion rings now use the task's priority colour: P1 red, P2 amber, P3 blue, P4 neutral grey.
- Completed dots use the same priority colour.
- The dark widget surface is darker.

### Notes
- Existing widgets refresh on the next app launch.
- Package id remains `com.dw.otda`.

**Full Changelog**: https://github.com/driftywinds/odot/compare/v1.6.2...v1.6.3
```

Rules:
- Mention user-visible outcomes, not file names or class names.
- Include the package-id note only when identity or install behaviour matters.
- Mark clearly what needs a refresh/restart if it is not immediate.
- Keep the existing `prerelease` flag and assets; do not publish or unpublish by
  accident.
- Include the full-changelog link using the actual previous tag and this tag.

## 3. Update GitHub

Get the release id first; the tag endpoint is reliable for reading but a PATCH to
`/releases/tags/<tag>` can return 404. Update by id:

```powershell
$lines = "protocol=https`nhost=github.com`n`n" | git credential fill 2>$null
$token = ($lines | Where-Object { $_ -like 'password=*' } | Select-Object -First 1) -replace '^password=',''
$headers = @{
  Authorization = "Bearer $token"
  Accept = 'application/vnd.github+json'
  'User-Agent' = 'Odot-agent'
  'Content-Type' = 'application/json'
}
$rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/driftywinds/odot/releases/tags/v1.6.3' -Headers $headers
$payload = @{ body = $notes } | ConvertTo-Json -Depth 3
Invoke-RestMethod -Method Patch `
  -Uri "https://api.github.com/repos/driftywinds/odot/releases/$($rel.id)" `
  -Headers $headers -Body $payload
```

Never print or persist the token. `gh release edit <tag> --notes-file <file>` is an
equivalent route when `gh` is authenticated.

## 4. Verify

- GET the release by id and confirm the body is the new text.
- Confirm the title is `Odot vX.Y.Z` and the expected APK/AAB assets are present.
- Confirm `prerelease` is unchanged.
- Open the release URL; it is the user-facing deliverable.

## 5. Record it

Add a short `WORKLOG.md` entry or amend the matching release entry with:
- tag and release URL;
- one-line summary of the notes;
- any change that was deliberately omitted;
- validation that the body was verified.

## Boundaries

- This skill edits release notes only; it does not build, tag or upload assets.
- Do not rewrite old release notes unless the user asks; history should stay
  accurate for the app version it describes.
- If the release is still building, wait for the assets. The notes can be prepared
  but not published as final.
