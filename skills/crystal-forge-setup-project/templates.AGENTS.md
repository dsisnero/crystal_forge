# {{PROJECT_NAME}}

<!-- crystal-forge: parity-workflow=porting-parity source=dsisnero/porting -->

> **How to resume:** read `{{PARITY_PLAN}}` first and use its **Where we are**
> block (current focus + ordered "Next up"), then run `{{LINT_COMMAND}}` and
> `{{TEST_COMMAND}}`. Details: [docs/resuming.md](docs/resuming.md). Do not
> re-derive state from git.

Crystal port of {{UPSTREAM_PROJECT}} ({{UPSTREAM_LANGUAGE}}) from
[{{UPSTREAM_REPO}}]({{UPSTREAM_URL}}), vendored at `{{VENDOR_PATH}}` (release
`{{UPSTREAM_RELEASE}}`, commit `{{UPSTREAM_COMMIT}}`).

## Commands

```bash
make install   # {{INSTALL_HINT}}
make update    # {{UPDATE_HINT}}
make format    # {{FORMAT_HINT}}
make lint      # {{LINT_HINT}}
make test      # {{TEST_HINT}}
make clean     # {{CLEAN_HINT}}
```

If the repository has no `Makefile`, list the real commands instead of inventing
targets, and keep the placeholder names above out of the file.

## Docs

- [Resuming work](docs/resuming.md)
- [Architecture](docs/architecture.md)
- [Development](docs/development.md)
- [Coding Guidelines](docs/coding-guidelines.md)
- [Testing](docs/testing.md)
- [PR Workflow](docs/pr-workflow.md)

## Principles

1. Upstream behavior is the source of truth; `{{VENDOR_PATH}}` wins over local
   preference.
2. Port behavior, not style.
3. Port upstream tests early and never weaken assertions.
4. Track parity in `{{PARITY_PLAN}}` and `{{INVENTORY_DIR}}/`.
5. Commit one completed feature at a time.

## Parity tooling

Parity runs through the [`porting-parity` skill](https://github.com/dsisnero/porting/tree/main/skills/porting-parity)
and the versioned `porting` CLI. `porting.json` names the roots
(`{{VENDOR_PATH}}` to `.`), the SQLite project store (`plans/project/`,
gitignored), and the curated planning scope (inline or file-backed at
`{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_scope.json`). The JSON manifest at
`{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_baseline.json` is the seed and reviewable
export; `plans/parity_rules.yml` holds normalization rules and generated
reconcile snapshots live under `plans/generated/parity/{{SOURCE_LANGUAGE}}/`.

Resolve the CLI from the installed skill (or set `PORTING_BIN` to a verified
binary whose `capabilities` report `native_discovery`, `typed_extraction`,
`sqlite`, `typed_reconcile` and `process_verification` as true):

```bash
export SKILL_DIR="$HOME/.config/opencode/skills/porting-parity"
export PORTING_BIN="$(sh "$SKILL_DIR/scripts/resolve.sh")"
"$PORTING_BIN" capabilities
```

Parity gates (run from the repository root):

```bash
{{INVENTORY_COMMAND}}
{{AUDIT_COMMAND}}
{{RECONCILE_COMMAND}}
```

After a workflow batch, export the ledger for review:

```bash
{{EXPORT_COMMAND}}
```

Fresh clone only (the store is ignored in Git): create `temp/init.json` with
`{"version":1,"store":"project","seed":"{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_baseline.json"}`
(or commit the equivalent request file) and run:

```bash
"$PORTING_BIN" initialize --config porting.json --request temp/init.json
```

Record the CLI capability list, audit result, reconcile status, and store
revision in the **Where we are** block. Never copy parity logic into this
repository, and never run an older TSV workflow alongside it; the legacy TSVs
and copied scripts were retired after the reviewed migration. Keep the frozen
legacy ledger (and any reviewed TSV copy used to split collapsed multi-declaration
rows) only as provenance, never as a gate input. During legacy adoption, follow
the canonical skill's reviewed import and repair reports; keep the old ledger
and gates active until strict import is complete and the temporary store passes
audit, reconciliation and export checks. Track report/map/reviewed-copy paths,
input hashes and pending decisions in `{{PARITY_PLAN}}`; audit success alone
does not prove that old decisions transferred. If the skill is required and
absent, ask the user or install it:

```bash
gh skill install dsisnero/porting porting-parity --agent codex --scope user
```

## Session continuity (read this first)

`{{PARITY_PLAN}}` is the single source of truth for where we are. At the start
of every session:

1. Read `{{PARITY_PLAN}}` and use its **Where we are** block to find the current
   focus and the ordered "Next up" list. Do not re-derive state from git
   history. Follow only the current area's linked detail and relevant
   references; do not load all history to resume.
2. Skim `git log --oneline -10` and `git status` to confirm the working tree.
3. Confirm `PORTING_BIN` resolves through the installed `porting-parity` skill,
   then run `{{LINT_COMMAND}}`, `{{TEST_COMMAND}}`, and the porting gates
   (`{{INVENTORY_COMMAND}}`, `{{AUDIT_COMMAND}}`, `{{RECONCILE_COMMAND}}`)
   before changes.

See [docs/resuming.md](docs/resuming.md) for the full resume checklist.

### Keeping `{{PARITY_PLAN}}` resumable

- `{{PARITY_PLAN}}` starts with a **Where we are** block (`Current focus`,
  `Next up`, gate results). Keep it accurate after every feature.
- Work items are feature-sized (roughly one branch/commit). Per-symbol state
  lives in the SQLite store (`plans/project/`, ignored) and the reviewable
  export `{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_baseline.json`, not in the plan.
- The baseline manifest is a **current-state** artifact for the pinned baseline
  (`{{UPSTREAM_REPO}} {{UPSTREAM_COMMIT}}`); re-base it with the skill's reviewed
  `refresh`/`migrate` workflow instead of appending across versions.
- Keep the live entrypoint within **200 lines / 16,000 UTF-8 bytes**; inspect
  size before a full read and check `wc -l -c {{PARITY_PLAN}}` after updates.
  It holds only the live handoff, next feature, gate counts and links.
- Before crossing either limit, move detailed checklists, references and history
  into linked files under `{{PARITY_PLAN_DIR}}/`. Preserve evidence and rebase
  relative links/anchors. Mark each page's status and name the file/feature being
  worked on next; archived counts and queues are snapshots, not current work.
- Read only linked pages needed for the current task. Do not append long
  completed-feature narratives back into the entrypoint. Retrofit this structure
  when the existing plan is oversized; do not truncate it to meet the budget.

### Definition of done for every feature (required)

A feature is complete only when all of the following are true, and all of it
must be committed as **one** atomic commit before starting the next feature:

1. the API surface is implemented and behavior matches `{{VENDOR_PATH}}`;
2. upstream tests (or equivalent characterization specs) exist and pass;
3. gates pass: `{{LINT_COMMAND}}`, `{{TEST_COMMAND}}`, and the porting gates
   (`{{INVENTORY_COMMAND}}`, `{{AUDIT_COMMAND}}`, `{{RECONCILE_COMMAND}}`);
4. parity ledger rows for the feature are updated through the Porting CLI
   (`update`/`complete`; `export` refreshes
   `{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_baseline.json`) and the porting gates
   pass — `audit` checks every row against discovery *and* that each reference
   path still exists;
5. `{{PARITY_PLAN}}` status is updated and the **Where we are** block refreshed
   (current focus + next up);
6. any intentional divergence is documented (row notes plus a `documentation`
   reference; also in `{{PARITY_PLAN}}` and/or the commit message).

### Commit message

Start with `port:` and a one-line feature name, then bullets for what changed,
then the upstream revision (`{{UPSTREAM_REPO}} {{UPSTREAM_RELEASE}}
({{UPSTREAM_COMMIT}})`). Include new/changed files, divergences, and the gate
results so a new session can resume from the commit alone.
