# {{PROJECT_NAME}}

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
and the versioned `porting` CLI. `porting.json` names the roots and the SQLite
project store; the JSON manifest under `{{INVENTORY_DIR}}/` is the seed and the
reviewable export. If the skill is required and absent, ask the user to install
it for the active agent and scope:

```bash
gh skill install dsisnero/porting porting-parity --agent codex --scope user
```

During legacy adoption, follow the canonical skill's reviewed import and repair
reports. Keep the old ledger and gates active until strict import is complete
and the temporary store passes audit and export checks. Track report/map paths,
input hashes and pending decisions in `{{PARITY_PLAN}}`; audit success alone
does not prove that old decisions transferred.

Gates:

```bash
{{INVENTORY_COMMAND}}
{{AUDIT_COMMAND}}
```

Record the CLI capability list, the audit result and the store revision in the
**Where we are** block. Never copy parity logic into this repository, and never
run an older Forge parity workflow alongside it.

## Session continuity (read this first)

`{{PARITY_PLAN}}` is the single source of truth for where we are. At the start
of every session:

1. Read `{{PARITY_PLAN}}` and use its **Where we are** block to find the current
   focus, the ordered "Next up" list, and per-area chunk status. Do not
   re-derive state from git history. Follow only the current area's linked detail
   and relevant references; do not load all history to resume.
2. Skim `git log --oneline -10` and `git status` to confirm the working tree.
3. Confirm the **Parity tooling** command uses the installed skill scripts
   and the ledger's parser mode, then run `{{LINT_COMMAND}}`,
   `{{TEST_COMMAND}}`, and `{{INVENTORY_COMMAND}}` before changes.

See [docs/resuming.md](docs/resuming.md) for the full resume checklist.

### Keeping `{{PARITY_PLAN}}` resumable

- `{{PARITY_PLAN}}` starts with a **Where we are** block (`Current focus`,
  `Next up`, chunk status by area). Keep it accurate after every feature.
- Work items are feature-sized (roughly one branch/commit). Per-symbol state
  lives in `{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_port_inventory.tsv`, not in
  the plan.
- The ledger is a **current-state** artifact of the pinned baseline (say so in
  its leading `# baseline=` comment). Re-base it when the target release
  changes; never append across versions. Per-release history belongs in
  `{{INVENTORY_DIR}}/v<NN>_delta_triage.tsv` — one file per release, never
  edited afterwards.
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

1. the API surface is implemented;
2. upstream tests (or equivalent characterization specs) exist and pass;
3. gates pass: `{{LINT_COMMAND}}`, `{{TEST_COMMAND}}`, and
   `{{INVENTORY_COMMAND}}`;
4. parity inventory rows for the feature are updated
   (`{{INVENTORY_DIR}}/{{SOURCE_LANGUAGE}}_port_inventory.tsv`) and
   `{{INVENTORY_COMMAND}}` passes — it checks every row against the pinned tree
   *and* that each `crystal_refs` file still exists, which is the half that rots
   when this repo's own files move;
5. `{{PARITY_PLAN}}` status is updated and the **Where we are** block refreshed
   (current focus + next up);
6. any intentional divergence is documented (in `{{PARITY_PLAN}}` and/or the
   commit message).

### Commit message

Start with `port:` and a one-line feature name, then bullets for what changed,
then the upstream revision (`{{UPSTREAM_REPO}} {{UPSTREAM_RELEASE}}
({{UPSTREAM_COMMIT}})`). Include new/changed files, divergences, and the gate
results so a new session can resume from the commit alone.
