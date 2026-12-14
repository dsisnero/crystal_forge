#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${1:-$(pwd)}"

failures=0

pass() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }

require_file() {
  local path="$1"
  local label="$2"
  if [[ -f "$path" ]]; then
    pass "$label exists ($path)"
  else
    fail "$label missing ($path)"
  fi
}

require_dir() {
  local path="$1"
  local label="$2"
  if [[ -d "$path" ]]; then
    pass "$label exists ($path)"
  else
    fail "$label missing ($path)"
  fi
}

require_pattern() {
  local file="$1"
  local pattern="$2"
  local label="$3"
  if [[ -f "$file" ]] && rg -n --pcre2 "$pattern" "$file" >/dev/null 2>&1; then
    pass "$label"
  else
    fail "$label"
  fi
}

echo "Verifying initialized Crystal port baseline in: ${ROOT_DIR}"

# Makefile + required targets
MAKEFILE="${ROOT_DIR}/Makefile"
require_file "$MAKEFILE" "Makefile"
for target in install update format lint test clean; do
  require_pattern "$MAKEFILE" "^${target}:" "Makefile target '${target}' present"
done

# Ameba config
AMEBA="${ROOT_DIR}/.ameba.yml"
require_file "$AMEBA" ".ameba.yml"
require_pattern "$AMEBA" '^Version:\s*"?.+"?$' ".ameba.yml has Version"
require_pattern "$AMEBA" '^Excluded:' ".ameba.yml has Excluded block"
for path in 'lib/\*\*/\*' 'temp/\*\*/\*' 'vendor/\*\*/\*'; do
  require_pattern "$AMEBA" "${path}" ".ameba.yml excludes ${path}"
done

# rumdl config (.rumdl.toml preferred)
RUMDL_TOML="${ROOT_DIR}/.rumdl.toml"
RUMDL_ALT="${ROOT_DIR}/.rumdl"
if [[ -f "$RUMDL_TOML" ]]; then
  pass ".rumdl.toml exists"
  RUMDL_FILE="$RUMDL_TOML"
elif [[ -f "$RUMDL_ALT" ]]; then
  pass ".rumdl exists"
  RUMDL_FILE="$RUMDL_ALT"
else
  fail ".rumdl.toml (or .rumdl) missing"
  RUMDL_FILE=""
fi

if [[ -n "$RUMDL_FILE" ]]; then
  require_pattern "$RUMDL_FILE" '^\[global\]' "rumdl has [global] section"
  require_pattern "$RUMDL_FILE" '^exclude\s*=\s*\[' "rumdl has exclude list"
  require_pattern "$RUMDL_FILE" '"temp"' "rumdl excludes temp"
  require_pattern "$RUMDL_FILE" '"vendor"' "rumdl excludes vendor"
fi

# docs baseline
DOCS_DIR="${ROOT_DIR}/docs"
require_dir "$DOCS_DIR" "docs directory"
for doc in architecture.md development.md coding-guidelines.md testing.md pr-workflow.md; do
  f="$DOCS_DIR/$doc"
  require_file "$f" "docs/$doc"
  require_pattern "$f" '^#\s+.+$' "docs/$doc has top-level heading"
done

# .gitignore baseline
GITIGNORE="${ROOT_DIR}/.gitignore"
require_file "$GITIGNORE" ".gitignore"
require_pattern "$GITIGNORE" '(^|/)\.crystal-cache/$|^\.crystal-cache/$' ".gitignore ignores .crystal-cache/"
if [[ -f "$GITIGNORE" ]] && rg -n --pcre2 '^(\/)?docs\/$' "$GITIGNORE" >/dev/null 2>&1; then
  fail ".gitignore must not ignore docs/ (required baseline docs must be committed)"
else
  pass ".gitignore does not ignore docs/"
fi

# README baseline elements
README="${ROOT_DIR}/README.md"
require_file "$README" "README.md"
require_pattern "$README" '(?i)crystal\s+port\s+of\s+https?://' "README includes 'Crystal port of <upstream-url>' attribution"
require_pattern "$README" 'https?://|github\.com' "README contains source attribution URL"
require_pattern "$README" '(?im)^##\s+Upstream README Highlights\s*$' "README includes 'Upstream README Highlights' section"
require_pattern "$README" '(?i)submodule\s+README|upstream\s+README' "README references merged upstream/submodule README context"

# agent entrypoint: AGENTS.md (preferred) or CLAUDE.md
ENTRYPOINT=""
for candidate in AGENTS.md CLAUDE.md; do
  if [[ -f "${ROOT_DIR}/${candidate}" ]]; then
    ENTRYPOINT="${ROOT_DIR}/${candidate}"
    pass "agent entrypoint exists (${candidate})"
    break
  fi
done
if [[ -z "$ENTRYPOINT" ]]; then
  fail "agent entrypoint missing (AGENTS.md or CLAUDE.md)"
else
  require_pattern "$ENTRYPOINT" '(?i)\*\*how to resume:\*\*' "entrypoint has a 'How to resume' block"
  require_pattern "$ENTRYPOINT" '(?i)plans/parity\.md' "entrypoint resume block points at plans/parity.md"
  require_pattern "$ENTRYPOINT" '(?i)source of truth|vendor/' "entrypoint names the source of truth"
  require_pattern "$ENTRYPOINT" '(?im)^##\s+Principles\s*$' "entrypoint has Principles section"
  require_pattern "$ENTRYPOINT" '(?im)^#{2,3}\s+Session continuity' "entrypoint has Session continuity section"
  require_pattern "$ENTRYPOINT" '(?i)definition of done' "entrypoint has Definition of done section"
  require_pattern "$ENTRYPOINT" 'port:' "entrypoint documents the 'port:' commit prefix"
  if rg -n --pcre2 '\{\{[A-Z][A-Z0-9_]*\}\}' "$ENTRYPOINT" >/dev/null 2>&1; then
    fail "entrypoint still contains unfilled {{PLACEHOLDER}} tokens"
  else
    pass "entrypoint has no unfilled template placeholders"
  fi
fi

if [[ -f "${ROOT_DIR}/AGENTS.md" && -f "${ROOT_DIR}/CLAUDE.md" ]]; then
  if [[ -L "${ROOT_DIR}/AGENTS.md" || -L "${ROOT_DIR}/CLAUDE.md" ]] \
    || cmp -s "${ROOT_DIR}/AGENTS.md" "${ROOT_DIR}/CLAUDE.md"; then
    pass "AGENTS.md and CLAUDE.md are one file (symlink or identical)"
  else
    fail "AGENTS.md and CLAUDE.md diverge; keep one file and symlink the other"
  fi
fi

# resume checklist doc
RESUMING="${DOCS_DIR}/resuming.md"
require_file "$RESUMING" "docs/resuming.md"
require_pattern "$RESUMING" '^#\s+.+$' "docs/resuming.md has top-level heading"
require_pattern "$RESUMING" '(?i)where we are' "docs/resuming.md reads the 'Where we are' block"
require_pattern "$RESUMING" '(?i)git status|git log' "docs/resuming.md checks the working tree"

# The roadmap is the small resume entrypoint, not the full feature history.
PLAN_FILE="${ROOT_DIR}/plans/parity.md"
if [[ ! -f "$PLAN_FILE" ]]; then
  pass "no parity roadmap to size-check"
else
  plan_lines="$(wc -l < "$PLAN_FILE" | tr -d ' ')"
  plan_bytes="$(wc -c < "$PLAN_FILE" | tr -d ' ')"
  if (( plan_lines <= 200 && plan_bytes <= 16000 )); then
    pass "parity roadmap fits the live context budget (${plan_lines} lines, ${plan_bytes} bytes)"
  else
    fail "parity roadmap exceeds 200 lines / 16,000 bytes (${plan_lines} lines, ${plan_bytes} bytes); preserve detail in linked pages"
  fi
fi

if [[ "$failures" -eq 0 ]]; then
  echo "Baseline verification passed."
  exit 0
fi

echo "Baseline verification failed with ${failures} issue(s)."
exit 1
