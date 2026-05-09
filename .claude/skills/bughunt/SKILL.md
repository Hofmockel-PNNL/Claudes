---
name: bughunt
description: Proactive bug hunt by targeted code review. Logs findings to bughunt/bughunt.md, appends session to bughunt/bughuntlog.md, promotes H-severity to backlog.md. Log-only — never fixes.
---

Log-only skill. Never patch, never commit, never invoke `/fix-bug`. Use `Edit` on every output file — never `Write` (except to create a file the first time it is missing).

## 1. Scope

If `$ARGUMENTS` is set, use it verbatim as the hunt target (path, glob, `--diff`, or `--recent N`). Resolve the git flags as:

- `--diff` → `git diff origin/main...HEAD --name-only`
- `--recent N` → `git diff HEAD~N --name-only`

`--promote-medium` also promotes `M` findings to backlog.

Else ask once, menu format:
```
Scope: 1) diff vs main  2) specific module  3) top-churn files last 7d  4) files from last bughuntlog entry — pick one.
```

## 2. Pre-load

- If `bughunt/` directory missing at repo root, create it.
- If `bughunt/bughunt.md` missing, create empty stub: `# Bug hunt — open findings\n\n`.
- If `bughunt/bughuntlog.md` missing, create empty stub: `# Bug hunt log\n\n`.
- Read existing `bughunt/bughunt.md` — extract every `<file>:<line>:<category>` triple as the duplicate-skip set.
- Read the scoped source files.

## 3. Hunt passes

Cite `file:line` on every finding. Categories:

- null/None deref on unchecked return
- swallowed exception, missing error path
- off-by-one, empty-collection, boundary
- race / TOCTOU on shared state, subprocess, file io
- input validation gap at system boundary (see `.claude/rules/security.md`)
- resource leak (unclosed file, connection, subprocess)
- silent type coercion, implicit truthiness
- dead / unreachable branch hiding a bug
- test asserting on mock without asserting behavior
- secret / PII logging (see `.claude/rules/security.md`)

Skip any finding whose `<file>:<line>:<category>` is already in the duplicate-skip set.

## 4. Triage

Each finding gets `Severity: H|M|L` + one-sentence impact.

- **H**: crash, data loss, security, silent wrong result in a hot path
- **M**: wrong result in edge case, leak under sustained load, test that does not test
- **L**: style-adjacent, low-frequency, defensive-only

## 5. Prepend to `bughunt/bughunt.md`

One block per new finding, prepended after the `#` title:

```
### <slug> — <file>:<line>
- **Severity**: H|M|L
- **Category**: <one from step 3>
- **Found**: YYYY-MM-DD
- **Impact**: <one sentence>
- **Repro hint**: <call or input that triggers it>
- **Promoted**: no
```

`<slug>` = `kebab-case` 3-5 words. If the slug collides with an existing `### <slug>` heading in `bughunt/bughunt.md`, append `-2`, `-3`, ... until unique. Use `Edit` to prepend; never `Write` over existing content.

## 6. Prepend session block to `bughunt/bughuntlog.md`

Journal-style — same pattern as `.claude/skills/journal/SKILL.md`. Prepend after the `#` title:

```
## YYYY-MM-DD HH:MM — <scope>
- Files reviewed: N
- New findings: H=<n> M=<n> L=<n>
- New slugs: <slug>, <slug>, ...
- Skipped as duplicate: <n>
```

## 7. Promote to `backlog.md`

For each `Severity: H` finding (and `M` if `--promote-medium`):

- `Edit` one bullet into the existing **Bugs** section of `backlog.md`, matching its exact template:
  ```
  - **<Bold title>** — <one-sentence description>. Fix: <one-sentence approach>. (`<file>:<line>`)
  ```
  Do not invent sections or sub-headings.
- Flip `Promoted: yes` on the matching entry in `bughunt/bughunt.md`.

## 8. Report

Print a table, then stop. No questions.

```
| Severity | Found | Promoted | Skipped dup |
|----------|-------|----------|-------------|
| H        |       |          |             |
| M        |       |          |             |
| L        |       |          | —           |
```

## Guardrails

- `Edit` only on `bughunt/bughunt.md`, `bughunt/bughuntlog.md`, `backlog.md`. `Write` only permitted to create an initial empty stub (step 2).
- No patches, no commits, no pushes, no `/fix-bug`.
- No mid-run questions after step 1.
- If a finding is ambiguous, log it as `Severity: L` — do not invent evidence.
- If the hunt produces zero findings, still write the `bughunt/bughuntlog.md` session block so re-runs stay idempotent.
- Dedupe key `<file>:<line>:<category>` is line-number fragile: post-refactor, a moved bug can re-log at its new line. Accept for v1; revisit if duplicates become noisy.
