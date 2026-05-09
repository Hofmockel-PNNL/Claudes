---
name: update-changelog
description: Prepend entries for the current branch's commits to changelog.md's [Unreleased] section, grouped by Keep a Changelog subsection. Run as the last step before /create-pr. Idempotent — safe to re-run; already-logged commits are skipped.
allowed-tools: "Read Edit Bash(git log *) Bash(git rev-parse *) Bash(git branch *) Bash(git remote *) Bash(git diff*) Bash(git add *) Bash(git commit *) Bash(git status)"
---

Prepend a `docs(changelog):` entry for this branch to `changelog.md` before an MR is opened. Groups commits into [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) subsections by conventional-commit type.

## Steps

1. **Confirm on a feature branch**: `git rev-parse --abbrev-ref HEAD`. If on `main`, stop — changelog updates happen on the feature branch.

2. **Resolve base**: try the tracked upstream, falling back to `origin/main`:
   ```
   base=$(git rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null || echo origin/main)
   ```
   Verify it resolves: `git rev-parse --verify "$base"`. If it doesn't, stop and ask the user for the base branch.

3. **List branch commits**:
   ```
   git log <base>..HEAD --no-merges --format='%H|%s' --reverse
   ```
   If empty, say "no commits on this branch yet" and stop.

4. **Classify each commit** by conventional-commit type in the subject. Map to Keep a Changelog subsections:

   | Type | Subsection |
   |---|---|
   | `feat` | **Added** by default. Use **Changed** only when the subject starts with `update`/`refine`/`improve`/`tweak` or explicitly modifies an existing feature. Ask only when truly ambiguous. |
   | `fix` | **Fixed** |
   | `perf` | **Changed** |
   | `refactor` | **Changed** |
   | `revert` | **Removed** — only if the reverted feature actually left the product. If the revert cancels a sibling commit on the same branch, skip both. |
   | `docs` | skip (unless subject mentions user-facing doc like `README` — then **Changed**) |
   | `style`, `chore`, `test`, `ci`, `build` | skip |
   | no prefix | ask user which subsection, or skip |

   Skip any commit whose subject starts with `docs(changelog):` — those are previous runs of this skill.

5. **Build bullet lines**: one bullet per kept commit. Strip the `<type>(<scope>):` prefix from the subject; keep the rest as the bullet text. Example: `feat(skills): add update-changelog skill` → `- update-changelog skill — prepends branch commits to changelog.md's [Unreleased] section.` (paraphrase only if the bare subject is too terse; otherwise use as-is).

6. **Read `changelog.md`** and locate `## [Unreleased]`. For each target subsection (Added, Changed, Deprecated, Removed, Fixed, Security — in that order):
   - If the subsection exists, append new bullets to the end of its list.
   - If missing, create it in the canonical order above, immediately after the previous existing subsection (or immediately under `## [Unreleased]` if none).
   - **Skip bullets that already appear verbatim** in the target subsection (idempotency).

7. **Show the proposed diff**: `git diff changelog.md`. Ask the user to approve.

8. **On approval, commit on the current branch**:
   ```
   git add changelog.md
   git commit -m "docs(changelog): log $(git rev-parse --abbrev-ref HEAD) changes"
   ```
   Report the resulting commit SHA.

## Rules

- Never edit entries under released versions (`## [0.1.0]`, etc.) — only `## [Unreleased]`.
- Never reorder existing bullets.
- Never delete existing bullets from `[Unreleased]`. If a `revert` commit cancels an earlier commit *on the same branch* (before the entry is ever written), just skip both — don't add a spurious `### Removed`. `### Removed` is reserved for features actually removed from the product.
- Keep bullets concise — one line each, imperative or noun-phrase.
- If ambiguous `feat` classification: present a 2-option menu (`1) Added  2) Changed`).
- If `changelog.md` is missing or lacks `## [Unreleased]`, stop and surface that — do not fabricate structure.
- Safe to re-run after adding commits to the same branch — it only appends new bullets.
