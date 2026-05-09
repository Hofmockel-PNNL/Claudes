# Workflow Rules

Loaded on demand. Complements the non-negotiables in `CLAUDE.md`.

## Developer as Reviewer

Your role is architect and reviewer, not typist. Claude builds; you:
- Approve plans before execution (plan mode)
- Review diffs before commits (`/review`)
- Own architectural decisions (`decisions.md`)
- Reject any output that deviates from scope

## Documentation Discipline

- `backlog.md`: append or edit in place only — never overwrite. Use Edit, not Write.
- `plan.md` = future actions only.
- `changelog.md`: [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/). Prepend new entries to `[Unreleased]`; never append.
- `decisions.md`: architectural decisions. Do not mix into `specification.md` or changelog.
- Past-session context lives in `.claude/state/` (handover files written by `/handover` and the Stop hook).

## Verification Before Shipping

After any multi-file change: run the full test suite and report pass count before declaring done. Bug fixes include a regression test in the same commit. Run `/ship` before any `git push`.

Never propose deleting a confirmation or safety alert without explicit user approval.

## Environment & Secrets

All secrets load from `.env` — never hardcode. Required env vars:
- `GITHUB_TOKEN` with `repo` + `workflow` scopes — gh CLI / PR creation

Run `scripts/preflight.sh` at session start. If env vars are missing, surface them immediately rather than failing mid-session.

## Bug Fix Workflow

Use `/fix-bug` for all backlog items. Commit format: `fix: <one-line summary>`. Each fix is one atomic commit — no bundling.

## Pushing Code

Use `/ship` before any `git push`. It runs ruff + mypy + pytest, then calls `scripts/push-all.sh` to push to **every** configured remote.

A "ship" is not complete until every configured remote accepts the push. If one fails, retry only that remote (`git push <remote> <branch>`) — do not skip it.

## CI Failures

Use `/ci-fix` when CI is red. It fetches the failing job logs via `gh`, classifies the failure, fixes locally, and re-verifies. Never push a "maybe this fixes it" commit without running the full local equivalent first.

## Worktree Policy

All development happens in a git worktree, not the primary checkout. `main` is protected — every change reaches `main` through a Pull Request.

**Claude agents**: call `EnterWorktree` as the first tool of every new session. Skip only if the user is already inside an existing worktree, explicitly opts out, or the session is pure read-only investigation.

**Humans**: `git worktree add ../Claudes-<branch> -b <branch>` before committing. A client-side `pre-commit` hook (wired by `scripts/install.sh` via `core.hooksPath=.githooks`) refuses commits from the primary checkout.

**Caveat**: `core.hooksPath` is resolved relative to each worktree's own directory, so worktrees created from a commit that does not include `.githooks/` will silently skip the hook. Keep `.githooks/` committed on `main`.

## Parallel Work

`/batch-fix` is the only sanctioned multi-agent path — 2–5 sub-agents in git worktrees on independent backlog items.

- Agents operate on disjoint files. Shared file → sequence, not parallel.
- Shared interface or contract → land it in a single seed commit on `main` first, then fan out.
- Start with 2–3 agents on unfamiliar territory; scale to 5 only when file-disjointness is obvious.
- No ad-hoc role splits (PM / architect / engineer). Plan mode + `/review` cover the architect/reviewer hat.
