---
name: initialize-crystal-porting-project
description: Initialize a Crystal porting repo with upstream source checkout, baseline gates, and source-of-truth documentation. Use when starting a new port or retrofitting an existing Crystal repo for structured parity work.
---

# Initialize Crystal Porting Project

Use this skill to create the project baseline before real porting starts.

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

## Inputs

Collect the minimum missing facts:

1. upstream repository URL
2. optional upstream subdirectory
3. port name if it should differ from the repo name
4. submodule path if it should differ from `vendor/<port-name>`
5. whether to track `main` or pin a tag/commit

If no upstream checkout exists, explicitly ask whether the source should be
added as a git submodule and where the source-of-truth lives.

## Workflow

### 0. Detect an existing parity workflow

Before replacing any parity files, run the setup skill's deterministic detector
and marker reader:

```bash
ruby "$SETUP_SKILL_DIR/scripts/parity_workflow.rb" --root "$PWD" --json
```

If it reports `legacy-tsv`, ask the user before migrating to
`dsisnero/porting`; if approved follow `porting-parity`'s strict import-repair
workflow and only then write the `AGENTS.md` marker
`<!-- crystal-forge: parity-workflow=porting-parity source=dsisnero/porting -->`
with `--write-marker`. Keep the old ledger and gates until strict import and
temporary-store checks complete. Install or update the portable skill with
`ruby crystal-forge-setup-project/scripts/install_porting_parity.rb` (add `--update`
to update and `--check-only` to verify the CLI capabilities).

### 1. Add upstream checkout

Prefer a git submodule:

```bash
git submodule add -b main <source_url> vendor/<port-name>
```

Pin a tag or commit immediately if that is the agreed policy.

### 2. Ensure Crystal baseline tooling

- `shard.yml` should include `ameba` as a development dependency.
- Add runtime dependencies only when parity work actually needs them.
- Reuse the shared `.ameba.yml` baseline from `crystal-forge-setup-project`.

### 3. Ensure standard repo commands

Expose at least:

- `install`
- `update`
- `format`
- `lint`
- `test`
- `clean`

For Crystal repos, prefer `format`, `ameba`, and `crystal spec` gates.

### 4. Add docs baseline

Create or update:

- `README.md` with clear upstream attribution and pinned source revision
- `AGENTS.md` (with `CLAUDE.md` symlinked to it, or the reverse) generated from
  `crystal-forge-setup-project/templates.AGENTS.md`
- `docs/resuming.md` from `crystal-forge-setup-project/templates.resuming.md`
- missing docs under `docs/`

Fill every `{{TOKEN}}` in the templates for this repo; the vendor path, upstream
pin, gates, and plan paths differ per project. The entrypoint is only correct
when it has a **How to resume** block, a **Session continuity** section, a
**Definition of done**, and the commit message convention, and all of their
commands and paths are real.

Do not replace useful local content wholesale; merge with it.

### 5. Bootstrap parity tracking

Follow `porting-parity` to configure `porting.json` and generate a full-scope
JSON baseline. For an existing TSV, import its reviewed decisions into a
separate manifest and finish the canonical repair/report loop before seeding
a temporary SQLite store. Audit, reconcile, export and compare its decisions
before adopting that store. A new port with no legacy ledger seeds directly
from its fresh baseline. Keep the old ledger and gates active during adoption.

Keep a curated `plans/parity.md` handoff with linked area checklists, within
200 lines / 16,000 UTF-8 bytes, and record selective reading in the resume
instructions. During adoption, record the repair report and reviewed map paths,
input hashes, pending decision counts and the next unresolved conflict there.

### 6. Verify setup

Run:

```bash
ruby "$SKILL_DIR/scripts/verify_initialized_project_baseline.rb" <project_root>
```

## Completion

Initialization is complete when:

1. upstream checkout exists at the agreed ref
2. baseline quality gates are present
3. README and the `AGENTS.md`/`CLAUDE.md` entrypoint document the source of truth
   and the resume workflow, and `docs/resuming.md` exists
4. the configured Porting inventory, audit, reconcile and export gates work,
   `AGENTS.md` carries the `crystal-forge: parity-workflow=porting-parity`
   marker that `parity_workflow.rb` reports as `porting-parity`, and
   `plans/parity.md` opens with a **Where we are** block
5. the baseline verifier passes

## Route next

- implementation work: `porting-to-crystal`
- Porting inventory, audit, and drift review: `porting-parity`
- dependency selection: `find-crystal-shards`
