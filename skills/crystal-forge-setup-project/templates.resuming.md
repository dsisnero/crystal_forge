# Resuming Work

This is the first thing to read in a new session. It takes a few minutes to get
back to a known-good state.

## 0. Resolve the porting CLI

```bash
export SKILL_DIR="$HOME/.config/opencode/skills/porting-parity"
export PORTING_BIN="$(sh "$SKILL_DIR/scripts/resolve.sh")"
"$PORTING_BIN" capabilities
```

If the resolver cannot reach GitHub, a verified cached release binary may be
used; the resolver still validates checksums against the release manifest.
`native_discovery`, `typed_extraction`, `sqlite`, `typed_reconcile` and
`process_verification` must be `true`.

## 1. Read where we are

- `{{PARITY_PLAN}}` — start at the **Where we are** block. It names the current
  focus, the ordered "Next up" list, and the last commit and gate results. Do
  not re-derive state from git history. Inspect its size before a full read, then
  follow only the current area checklist and references relevant to this task.
- The live ledger is the SQLite store at `plans/project/` (gitignored);
  `{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_baseline.json` is the committed seed
  and reviewable export, and `porting.json` holds the roots and planning scope.
  Read the ledger through the CLI, never by editing the export:

  ```bash
  "$PORTING_BIN" inventory --config porting.json
  "$PORTING_BIN" worklist --config porting.json --limit 20
  ```

Fresh clone only (the store is ignored in Git): create `temp/init.json` with
`{"version":1,"store":"project","seed":"{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_baseline.json"}`
and run:

```bash
"$PORTING_BIN" initialize --config porting.json --request temp/init.json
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
{{INVENTORY_COMMAND}}
{{AUDIT_COMMAND}}
{{RECONCILE_COMMAND}}
```

Lint and tests must pass before changing anything. `audit` must exit 0; compare
`reconcile --typed` status and diagnostics with the **Where we are** block.
Recorded drift or pre-existing failures are the next work to address rather
than something to ignore. Confirm the gates call the installed `porting-parity`
workflow (the versioned `porting` CLI against `porting.json`), never a copied
implementation.

After any ledger change, export the manifest for review:

```bash
{{EXPORT_COMMAND}}
```

If adoption is in progress, resume the canonical skill's import-repair loop
from the recorded report and reviewed map or reviewed TSV copy. Check the input
hashes and pending decisions before retrying the complete original input. Keep
the old ledger and gates active until strict import and temporary-store checks
complete; retain the frozen original and reviewed copy only as provenance.

## 4. Pick the next feature

Take the first unchecked item in the **Next up** list (or the next prioritized
unit from `worklist`/`plan`). For each feature:

1. Read the upstream source under `{{VENDOR_PATH}}` and the nearest upstream
   tests.
2. Port the tests first (red → green); never weaken assertions.
3. Record references/status with the CLI (`update` for `missing`,
   `in_progress`, or `partial`; `complete` only with verification evidence when
   completion is configured), then export the manifest.
4. Satisfy the **Definition of done** in `AGENTS.md` (API, tests, gates,
   ledger + export, `{{PARITY_PLAN}}` status + **Where we are** refresh,
   divergences).
5. Commit atomically with the `port: ...` message format from `AGENTS.md`.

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
deleting its history. Check the budget with `wc -l -c {{PARITY_PLAN}}`.

## Environment notes (optional)

Keep this section only when the checkout has a real environment quirk. Example:
on an exFAT or network volume, macOS writes AppleDouble `._*` sidecars; a
`._foo_spec.cr` sidecar can break test discovery, so the `Makefile` should strip
them before `format`/`lint`/`test`. If a git pack operation prints
`non-monotonic index .../._pack-*.idx`, delete the sidecars with
`find .git -name '._*' -delete`.
