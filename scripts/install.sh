#!/usr/bin/env bash
# install.sh — idempotent setup for the Claudes workflow.
# Safe to re-run: check-before-act at every step. Never overwrites .env,
# settings.local.json, or existing venv packages. See install.md.

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

OK_COUNT=0
SKIP_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0

ok()   { echo -e "  ${GREEN}OK${NC}    $1"; OK_COUNT=$((OK_COUNT+1)); }
skip() { echo -e "  ${BLUE}SKIP${NC}  $1"; SKIP_COUNT=$((SKIP_COUNT+1)); }
warn() { echo -e "  ${YELLOW}WARN${NC}  $1"; WARN_COUNT=$((WARN_COUNT+1)); }
fail() { echo -e "  ${RED}FAIL${NC}  $1"; FAIL_COUNT=$((FAIL_COUNT+1)); }

# Anchor paths to the repo root (parent of this script's dir).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

echo "=== Claudes install ==="
echo "Repo: $REPO_ROOT"
echo ""

# --- 1. Prerequisites ---
echo "Prerequisites:"

have() { command -v "$1" >/dev/null 2>&1; }

if have git; then ok "git ($(git --version | awk '{print $3}'))"
else fail "git not found — install git first"; fi

if have python3; then ok "python3 ($(python3 --version | awk '{print $2}'))"
else fail "python3 not found — install Python 3.10+"; fi

# bash >=4 is required for associative arrays used by hooks; macOS ships 3.2.
bash_major="${BASH_VERSINFO[0]:-0}"
if (( bash_major >= 4 )); then ok "bash $bash_major.x"
else warn "bash $bash_major.x — some hooks need bash 4+ (brew install bash)"; fi

if have gh; then ok "gh ($(gh --version | head -1 | awk '{print $3}'))"
else warn "gh not found — /create-pr and /ci-fix need it"; fi

if (( FAIL_COUNT > 0 )); then
  echo ""
  echo -e "${RED}Hard prereq missing — aborting.${NC}"
  exit 1
fi

echo ""

# --- 2. Python venv + dev tooling ---
echo "Python venv:"

if [[ -x ".venv/bin/python" ]]; then
  skip ".venv already present"
else
  python3 -m venv .venv
  ok ".venv created"
fi

# pip install is naturally idempotent — re-runs just verify satisfied.
# Quiet output unless something actually installs.
# shellcheck disable=SC1091
source .venv/bin/activate
pip install --quiet --upgrade pip >/dev/null
pip install --quiet ruff mypy pytest
ok "ruff + mypy + pytest installed/verified"
deactivate

echo ""

# --- 3. .env ---
echo ".env:"

if [[ -f ".env" ]]; then
  skip ".env exists — not touching"
else
  if [[ -f ".env.example" ]]; then
    cp .env.example .env
    chmod 600 .env
    ok ".env created from .env.example (chmod 600)"
    warn "edit .env and set GITHUB_TOKEN before /create-pr"
  else
    warn ".env.example missing — create .env by hand"
  fi
fi

echo ""

# --- 4. settings.local.json ---
echo "Claude settings:"

if [[ -f ".claude/settings.local.json" ]]; then
  skip ".claude/settings.local.json exists — not touching"
elif [[ -f ".claude/settings.local.json.example" ]]; then
  cp .claude/settings.local.json.example .claude/settings.local.json
  ok "settings.local.json seeded from example"
else
  warn ".claude/settings.local.json.example missing"
fi

echo ""

# --- 5. Git hooks path ---
echo "Git hooks:"

current_hooks_path="$(git config --local --get core.hooksPath 2>/dev/null || true)"
if [[ "$current_hooks_path" == ".githooks" ]]; then
  skip "core.hooksPath already .githooks"
else
  git config --local core.hooksPath .githooks
  ok "core.hooksPath set to .githooks"
fi

if [[ -f ".githooks/pre-commit" ]]; then
  ok ".githooks/pre-commit present (worktree guard)"
else
  warn ".githooks/pre-commit missing — worktree guard inactive"
fi

echo ""

# --- 6. Executable bits ---
echo "Executable bits:"

# chmod +x is idempotent. Only touch files that exist.
chmod +x .githooks/pre-commit 2>/dev/null || true
chmod +x scripts/*.sh 2>/dev/null || true
# Some hooks are .sh, others are .py; only chmod shells.
if compgen -G ".claude/hooks/*.sh" >/dev/null; then
  chmod +x .claude/hooks/*.sh
fi
ok "hooks and scripts marked executable"

echo ""

# --- 7. Remote check ---
echo "Git remotes:"

if git remote get-url origin >/dev/null 2>&1; then
  ok "origin → $(git remote get-url origin)"
else
  warn "no 'origin' remote — add with: git remote add origin <url>"
fi

echo ""

# --- Summary ---
echo "=== Summary ==="
echo -e "  ${GREEN}OK${NC}:      $OK_COUNT"
echo -e "  ${BLUE}SKIP${NC}:    $SKIP_COUNT"
echo -e "  ${YELLOW}WARN${NC}:    $WARN_COUNT"
echo -e "  ${RED}FAIL${NC}:    $FAIL_COUNT"
echo ""
echo "Next step: create a worktree before your first commit."
echo "  git worktree add ../Claudes-<branch> -b <branch>"
echo "  cd ../Claudes-<branch> && bash scripts/install.sh"
echo ""
echo "Re-run this installer anytime — it's idempotent."
