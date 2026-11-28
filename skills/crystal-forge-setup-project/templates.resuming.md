# Resuming Work

This is the first thing to read in a new session. It takes a few minutes to get
back to a known-good state.

## 1. Read where we are

- `{{PARITY_PLAN}}` — start at the **Where we are** block. It names the current
  focus, the ordered "Next up" list, per-area chunk status, and any scoping
  notes or gotchas, plus the last commit and current gate results. Do not
  re-derive state from git history. Inspect its size before a full read, then
  follow only the current area checklist and references relevant to this task.
- `{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_port_inventory.tsv` — the per-symbol
  ledger (status + `crystal_refs`), keyed to the baseline in its own leading
  `# baseline=` comment and re-based when the target release changes; the
  per-release history is `{{INVENTORY_DIR}}/v<NN>_delta_triage.tsv`. Run
  `{{INVENTORY_COMMAND}}` before trusting it: it fails on a stale row and on a
  `crystal_refs` file that no longer exists. Use it to see what is left inside
  the current chunk:

  ```bash
  awk -F '\t' '!/^#/ && NF {print $3}' \
    {{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_port_inventory.tsv | sort | uniq -c
  ```

## 2. Confirm the working tree

```bash
git log --oneline -10
git status
```

The last commit should be the previous feature (`port: ...`), committed
atomically. If the tree is dirty, finish or stash before starting.

## 3. Confirm a clean baseline

```bash
{{LINT_COMMAND}}
{{TEST_COMMAND}}
PARITY_SKILL_DIR="{{PARITY_SKILL_DIR}}"
"${PARITY_SKILL_DIR}/scripts/verify_skill_install.sh" . {{SOURCE_LANGUAGE}} {{PARITY_PARSER}}
PORT_PARSER={{PARITY_PARSER}} {{INVENTORY_COMMAND}}
```

Lint and tests must pass before changing anything. Run the inventory gate
and compare any drift with the **Where we are** block; recorded upstream drift
may be the next feature to fix. Confirm the command uses the installed skill
scripts and that its reported backend matches the ledger policy in `AGENTS.md`;
inspect `.metadata.json` when regenerating manifests.

## 4. Pick the next feature

Take the first unchecked item in the **Next up** list (or the next `[ ]` item in
the current phase). For each feature:

1. Read the upstream source under `{{VENDOR_PATH}}` and the nearest upstream
   tests.
2. Port the tests first (red → green); never weaken assertions.
3. Satisfy the **Definition of done** in `AGENTS.md` (API, tests, gates,
   inventory rows, `{{PARITY_PLAN}}` status + **Where we are** refresh,
   divergences).
4. Commit atomically with the `port: ...` message format from `AGENTS.md`.

## If the plan is split

Keep `{{PARITY_PLAN}}` within **200 lines / 16,000 UTF-8 bytes**. It holds
only the live handoff, next feature, gate counts and links; check with
`wc -l -c {{PARITY_PLAN}}` after updates. Before either limit is crossed, move
detailed checklists, references and feature history into linked pages under
`{{PARITY_PLAN_DIR}}/`, preserving evidence and updating relative links/anchors.
Mark each page's status and identify the file/feature being worked on next.
Historical counts and next steps must be labeled archived snapshots.

Read only the linked pages needed for the current feature; do not read every
archive at resume time or append long completed-feature narratives back to the
entrypoint. Retrofit this layout when an existing plan is oversized rather than
deleting its history. The canonical parity size gate is
`python3 "${PARITY_SKILL_DIR}/scripts/check_parity_plan.py" . --plan {{PARITY_PLAN}}`.

## Environment notes (optional)

Keep this section only when the checkout has a real environment quirk. Example:
on an exFAT or network volume, macOS writes AppleDouble `._*` sidecars; a
`._foo_spec.cr` sidecar can break test discovery, so the `Makefile` should strip
them before `format`/`lint`/`test`. If a git pack operation prints
`non-monotonic index .../._pack-*.idx`, delete the sidecars with
`find .git -name '._*' -delete`.
