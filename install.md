# Install — Developer Setup

Full setup for contributors. Follow top-to-bottom; each section builds on the last.

See [README.md](README.md) for the short version and [CLAUDE.md](CLAUDE.md) for the workflow contract.

Re-running any step is safe. The installer in §2.5 is explicitly idempotent.

---

## 1. Prerequisites

| Tool | Min version | Purpose |
|---|---|---|
| [Claude Code](https://claude.ai/code) | latest | CLI harness |
| `git` | 2.30+ | worktrees require 2.17+, safer UX on 2.30+ |
| `bash` | 4+ | hooks and scripts (macOS stock bash 3.2 is too old — install via `brew install bash`) |
| `gh` | 2.40+ | PRs, CI status, auth |
| Python | 3.10+ | `ruff`, `mypy`, `pytest` hooks |

Optional: `jq` (readable settings inspection), `shellcheck` (hook development).

---

## 2. Clone

```bash
git clone git@github.com:Hofmockel-PNNL/Claudes.git
cd Claudes
git remote -v   # expect: origin (fetch/push)
```

`scripts/push-all.sh` iterates every configured remote. If you later add a mirror (GitLab, etc.), add it with `git remote add <name> <url>` and it joins the next push.

---

## 2.5. Run the installer

One command bootstraps the workflow infrastructure:

```bash
bash scripts/install.sh
```

What it does (check-before-act, always idempotent):

- Verifies `git`, `python3`, `bash`, `gh` are present (warns on missing optionals).
- Creates `.venv` and installs `ruff`, `mypy`, `pytest` if absent.
- Copies `.env.example` → `.env` (chmod 600) **only if `.env` doesn't exist**.
- Copies `.claude/settings.local.json.example` → `.claude/settings.local.json` **only if absent**.
- Sets `git config core.hooksPath=.githooks` so `.githooks/pre-commit` fires.
- Marks hook scripts executable.
- Confirms `origin` remote is present.

Re-run anytime — `.env`, `settings.local.json`, and existing git config are never overwritten. See §4–§7 below for the manual equivalents.

---

## 3. Python virtualenv

`install.sh` handles this. Manual equivalent if you need to rebuild:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install ruff mypy pytest
```

Hooks and `/ship` resolve `ruff`, `mypy`, `pytest` from `.venv/bin` first, falling back to `$PATH`. A project-local venv avoids version drift.

Override with `VENV_BIN` if you prefer a different path:

```bash
export VENV_BIN="$HOME/.venvs/claudes/bin"
```

---

## 4. Secrets (`.env`)

`.env` is gitignored. Never commit it. `install.sh` seeds it from `.env.example` — edit after the first install:

```bash
$EDITOR .env       # replace ghp_replace_me with a real token
```

Required:

- `GITHUB_TOKEN` — scopes `repo`, `workflow`. Used by `gh` for PR creation and CI lookups.

Authenticate `gh`:

```bash
gh auth login                      # use GITHUB_TOKEN or browser
gh auth refresh -s repo -s workflow
```

---

## 5. Personal Claude settings

`.claude/settings.json` is committed and conservative. Write-ops live in `.claude/settings.local.json` (gitignored) so each dev opts in deliberately. `install.sh` seeds it from the example.

Edit to taste — it controls which `git commit`, `git push`, `pip install`, `gh pr create` calls skip the approval prompt.

---

## 6. Preflight

`scripts/preflight.sh` is the session-start check that verifies env + toolchain each time you run `claude`:

```bash
bash scripts/preflight.sh
```

Expected tail:

```
All checks passed — good to go.
```

Fix any `MISSING` lines before starting a session.

---

## 7. Worktree (required for all dev)

The client-side hook at `.githooks/pre-commit` refuses commits from the primary checkout. All work happens in a worktree.

```bash
git worktree add ../Claudes-feat-xyz -b feat/xyz
cd ../Claudes-feat-xyz
bash scripts/install.sh     # re-wires core.hooksPath for this worktree
```

`core.hooksPath` is resolved per-worktree, so re-running the installer inside a new worktree is required — fast because every step hits its SKIP branch.

Claude agents call `EnterWorktree` automatically on session start; you do not need to pre-create one when driving via Claude Code.

Remove when done:

```bash
git worktree remove ../Claudes-feat-xyz
git branch -D feat/xyz   # only if merged or abandoned
```

---

## 8. Verify the install

```bash
bash scripts/preflight.sh      # env + tools OK
bash scripts/local-ci.sh       # ruff + mypy + pytest pass
claude                         # opens session, loads CLAUDE.md + rules
```

Inside Claude, run `/session-start`. You should see preflight output, unchecked backlog rows, and a goal prompt.

---

## 9. Daily loop

```bash
cd <worktree>
claude
/session-start              # preflight + backlog + handover
# ...build...
/review                     # code-reviewer sub-agent
/ship                       # local CI + push to every configured remote
/create-pr                  # opens PR on GitHub
/handover                   # writes .claude/state/handover-YYYYMMDD-HHMM.md
```

---

## 10. Troubleshooting

| Symptom | Fix |
|---|---|
| `pre-commit: refusing commit in the primary checkout` | You are not in a worktree. `cd` into one or create with `git worktree add`. |
| Preflight reports `ruff/mypy/pytest not found` | Activate `.venv` or re-run `bash scripts/install.sh`. |
| `gh auth: missing scope repo` | `gh auth refresh -s repo -s workflow`. |
| Commits go through on the primary checkout | `.githooks/` missing from the branch the worktree was cut from, or `core.hooksPath` not set. Re-run `bash scripts/install.sh` inside the worktree. |
| `bash: declare -A: invalid option` | macOS stock bash. `brew install bash` and put `/opt/homebrew/bin` ahead of `/bin` in `$PATH`. |

---

## 11. What you get

After install, every session has:

- **Skills**: `/session-start`, `/handover`, `/commit`, `/create-pr`, `/review`, `/ship`, `/check-drift`, `/fix-bug`, `/ci-fix`, `/batch-fix`, `/bughunt`, `/journal`, `/update-changelog`
- **Sub-agent**: `code-reviewer` (invoked by `/review`)
- **Hooks**: pre-bash safety, post-edit lint, output truncation, compact trigger, caveman reminder, stop handover
- **Rules**: security, caveman prose, testing, API design, workflow (all in `.claude/rules/`)
- **Guardrails**: worktree enforcement (`.githooks/pre-commit`), `.env` secret handling, dual-remote aware push
