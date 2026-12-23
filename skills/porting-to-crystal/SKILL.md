---
name: porting-to-crystal
description: Port behavior from Go, Rust, and similar upstreams into Crystal while preserving semantics, tests, and fixtures. Use when upstream behavior is the contract and Crystal implementation work is the main task.
---

# Porting To Crystal

Use this as the default implementation loop for behavior-faithful Crystal
ports.

## Choose the parity workflow

Use the installed [`porting-parity` skill](https://github.com/dsisnero/porting/tree/main/skills/porting-parity)
for a new supported port, an existing `porting.json` project, or an explicit
adoption. Follow it for discovery, baseline, inventory, audit, reconciliation,
vendor drift review, planning, and completion. The `porting` CLI emits versioned
JSON. Its SQLite project store is the live ledger, and the JSON manifest is the
seed and reviewable export.

Read and follow the installed skill when the task needs those operations. If it
is required and absent, ask the user to install it for the active agent and
scope, or provide the path to an existing installation. For Codex user scope:

```bash
gh skill install dsisnero/porting porting-parity --agent codex --scope user
```

For legacy TSV adoption, follow the canonical skill's import-repair workflow:
first generate a baseline covering the full ledger scope, repair a temporary
import, then verify a temporary SQLite store with audit, reconciliation and
export. Keep the original ledger and gates authoritative until every legacy
decision is accounted for and strict import completes. Import exit 0 or a green
candidate audit alone does not prove that decisions transferred.

Verify the selected binary supports the canonical skill's repair flags; updating
a skill does not update an older cached CLI. Use its reviewed identity maps and
persistent reports to track conflicts and untransferred rows. Do not guess among
ambiguous identities or narrow scope to get a passing import. Keep detailed
commands and map formats in `porting-parity`, not copied Forge parity code.
If the language is unsupported, preserve the existing ledger and gates.

## Parity roadmap context

When this repo uses `plans/parity.md` (or a configured equivalent), inspect its
size before reading it in full. Keep the live entrypoint within **200 lines /
16,000 UTF-8 bytes**: handoff, next feature, gate counts and links. Move detailed
checklists, references and history into linked pages before adding more content;
preserve evidence, fix moved links and mark archived snapshots. Read only the
pages needed for this task. Retrofit this rule into the repo's resume instructions
when maintaining its plan; do not create a parity plan solely to use this skill.

## Route first

- Missing repo baseline or source checkout:
  `initialize-crystal-porting-project`
- Need inventory, reconciliation, or drift checks for a supported Porting
  project: `porting-parity`
- Legacy TSV ledger: migrate it with `porting-parity`'s documented import
- Need dependency selection:
  `find-crystal-shards`
- Need to patch installed shard code under `lib/`:
  `crystal-shard-lib-patch`
- Need Bubble Tea example parity:
  `bubbletea-port-example-parity` and `bubbletea-parity-workflow`

## Core rule

Upstream behavior is the source of truth. Port behavior first, then express it
with Crystal idioms only where semantics stay unchanged.

## Resume first

For an existing port, `AGENTS.md` (often symlinked to `CLAUDE.md`) is the
entrypoint:

1. Read its **How to resume** block.
2. Read the **Where we are** block in `plans/parity.md` for current focus, next
   up, and gate state. Do not re-derive state from git history or chat.
3. Confirm the working tree and run the gates before changing anything.

If the repo has no entrypoint yet, scaffold one from
`crystal-forge-setup-project/templates.AGENTS.md` plus
`crystal-forge-setup-project/templates.resuming.md` (→ `docs/resuming.md`), and
fill every placeholder for that repo.

## Preflight

Before implementation:

1. Confirm the source-of-truth checkout exists and is pinned.
2. Confirm repo scaffolding is in place.
3. Confirm the configured parity workflow and find its current ledger. Read the
   deterministic marker in `AGENTS.md`
   (`<!-- crystal-forge: parity-workflow=porting-parity source=dsisnero/porting -->`);
   run `crystal-forge-setup-project/scripts/parity_workflow.rb --root "$PWD" --json`
   to classify `porting-parity`, legacy TSV (ask the user before migrating to
   `dsisnero/porting`), or none. Install/update the portable skill with
   `crystal-forge-setup-project/scripts/install_porting_parity.rb` (`--update` or
   `--check-only`).
4. If upstream location is still ambiguous, stop and resolve it first.

## Porting loop

### 1. Lock the source of truth

- Record the exact upstream revision.
- Treat upstream tests and fixtures as normative.
- Read the relevant source module and the nearest upstream tests before editing.

### 1.5 Use DeepWiki for vendor logic lookup

When the vendor code is large, subtle, or unfamiliar, ask DeepWiki about the
actual upstream repository that owns the source under `vendor/`.

- Use the real vendor repo identity such as `{owner}/{repo}`, not this Crystal
  port repo, when you ask for logic explanations.
- Ask for the behavior and invariants of the exact upstream module, type, or
  function you are porting, plus the nearest upstream tests when relevant.
- Use DeepWiki to accelerate reading and to surface relationships you may miss,
  but do not treat it as a substitute for reading the vendor source and tests.
- After using DeepWiki, verify the answer against the checked-in vendor files
  before changing Crystal code or updating parity status.

### 2. Work from the parity inventory

For a Porting project, read the inventory and worklist through the CLI and
record reviewed changes in the store. Keep the feature roadmap current where
the repo uses one. A legacy TSV project is adopted through `porting-parity`;
until then its existing plan and ledger stay authoritative.

When a legacy repo has a generated parity bundle, use these priorities:

- `parity.tsv`, `completion_status.tsv`, and `completion_incomplete.tsv` are
  the main signals for what is still missing, drifting, or untested.
- `rank.tsv`, `safe.tsv`, `slices.tsv`, `seed.md`, and `track.tsv` are
  secondary planning heuristics for centrality and batching.
- Helper, closure, and inlined-local-function rows are useful for discovering
  renamed or absorbed behavior, but they should not become the default unit of
  signoff if the user-visible feature is already represented elsewhere.

### 3. Translate behavior, not style

- Preserve parameter order, edge cases, and invalid-input behavior.
- Use explicit numeric widths when signedness or range matters.
- Use `Bytes` for binary semantics instead of `String`.
- Preserve data-structure and boundary semantics when behavior depends on them.

### 4. Port tests early

- Port upstream tests as first-class work.
- If upstream lacks tests, write characterization specs from observable
  behavior and mark inferred behavior clearly.
- Do not weaken assertions or change fixtures just to fit the current Crystal
  implementation.
- Prefer testing the user-visible behavior or exported unit when upstream local
  helpers were inlined, converted to closures, or absorbed into a larger
  Crystal method.

### 5. Use small red-green cycles

For each feature:

1. port the next missing or failing upstream-parity spec
2. make the smallest change that turns it green
3. run focused checks
4. repeat until the whole feature is done

Do not stop at helper-sized progress while the top-level feature is still open.
Use helper-level parity rows as breadcrumbs, not as the default finish line.

### 6. Verify continuously

Run focused checks during implementation, then the full repo gates before
closing the feature:

```bash
crystal tool format --check src spec
ameba src spec
crystal spec
```

Follow `porting-parity` for audit, reconciliation, verification evidence,
completion, and export. A legacy TSV repo keeps its own gates until the reviewed
import replaces them, and `porting-parity` records the same evidence.

## Completion

A feature is complete only when all are true:

1. the API surface is implemented
2. relevant upstream tests or equivalent characterization specs exist
3. Crystal gates pass
4. fixtures or output-sensitive behavior match upstream expectations
5. parity inventory and plan entries are updated, including the **Where we are**
   block in `plans/parity.md`
6. any intentional divergence is documented
7. the feature is committed atomically (`port: ...`) before the next one starts

Internal helper rows that only document inlining or closure conversion should
not outweigh a green top-level feature unless the behavior they carry is still
unverified.

## Common failure modes

- changing behavior in the name of being more idiomatic
- picking the wrong numeric width or signedness
- using `String` for binary data
- porting implementation without parity tests
- forgetting to cite the upstream revision used

## Extra references

- `references/rust-porting.md`
- `references/completion-gate.md`
- `references/crystal-collection-design.md`
