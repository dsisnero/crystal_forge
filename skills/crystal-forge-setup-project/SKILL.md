---
name: crystal-forge-setup-project
description: Set up or retrofit a repo with Crystal Forge project scaffolding. Use when a repository lacks `CLAUDE.md`, `AGENTS.md`, baseline docs, or consistent local quality gates, or when the entrypoint needs a resumable session-continuity and definition-of-done section.
---

# Crystal Forge Project Setup

This skill owns repo-level scaffolding only. Use
`initialize-crystal-porting-project` for upstream submodule bootstrap and
`porting-to-crystal` for implementation work.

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
ambiguous identities or narrow scope to get a passing import. Keep the frozen
legacy TSV as provenance; when one legacy row represents several same-name
declarations (the report lists only `#occ:` candidates of one base ID), split
that row into identical rows per exact baseline ID in a reviewed TSV copy and
rerun the complete reviewed input. Keep detailed commands, map formats and
repair recipes in `porting-parity`, not copied Forge parity code. If the
language is unsupported, preserve the existing ledger and gates.

## Detect and migrate a repo's parity workflow

Never guess whether an existing repository is a Porting project or silently
rewrite its ledger. Run the deterministic detector from this skill before
changing parity files:

```bash
ruby "$SKILL_DIR/scripts/parity_workflow.rb" --root "$PWD" --json
```

The marker is a deterministic line in `AGENTS.md` (or `CLAUDE.md`):

```html
<!-- crystal-forge: parity-workflow=porting-parity source=dsisnero/porting -->
```

The script reads the marker first, then `porting.json`/baseline artifacts and
legacy TSV parity signals. Use its exit status and JSON `next_action`:

- **exit 0, `workflow: porting-parity`**: proceed with the Porting gates. If the
  marker is missing (`next_action: write-marker`), confirm `porting.json` and
  the committed baseline first, then write it with
  `ruby "$SKILL_DIR/scripts/parity_workflow.rb" --root "$PWD" --write-marker`.
  Refresh the marker when migrating; never write it on an un-migrated repo.
- **exit 10, `workflow: legacy-tsv`**: stop and **ask the user** whether to
  migrate the legacy parity workflow to `dsisnero/porting` (`porting-parity`).
  If approved, follow `porting-parity`'s strict import-repair workflow (baseline
  covering full ledger scope, reviewed identity map or reviewed TSV copy,
  persistent report, `--require-complete`, temporary store
  audit/reconcile/export, then live store) and only then add the marker. If
  declined, keep the existing ledger and gates untouched and do not add a
  Porting marker.
- **exit 11, `workflow: unknown-parity` / `none`**: ask the user whether the
  repository is a porting project. If yes, configure it through `porting-parity`
  and then write the marker; if no, keep only the general resume scaffolding
  (do not create a parity plan just for setup).

Keep installation and updates of the portable skill scripts explicit and easy:
use the companion helper in this skill (it installs or updates `porting-parity`,
resolves the verified CLI, and checks the required capabilities):

```bash
ruby skills/crystal-forge-setup-project/scripts/install_porting_parity.rb \
  --agent opencode --scope user          # install
ruby skills/crystal-forge-setup-project/scripts/install_porting_parity.rb --update
ruby skills/crystal-forge-setup-project/scripts/install_porting_parity.rb --check-only
```

When a repo's `AGENTS.md` already has the Porting marker, the detector must
agree with `porting.json`; treat a missing `porting.json` or conflicting marker
as an issue to resolve before editing parity files.

## Parity roadmap context

When this repo uses `plans/parity.md` (or a configured equivalent), inspect its
size before reading it in full. Keep the live entrypoint within **200 lines /
16,000 UTF-8 bytes**: handoff, next feature, gate counts and links. Move detailed
checklists, references and history into linked pages before adding more content;
preserve evidence, fix moved links and mark archived snapshots. Read only the
pages needed for this task. Retrofit this rule into the repo's resume instructions
when maintaining its plan; do not create a parity plan solely to use this skill.

## Workflow

### 1. Inspect before editing

Run the parity detector above first when the repo has a vendored upstream or
parity files, and ask the user before migrating any legacy parity workflow.
Then check which of these already exist and reuse real project commands instead
of inventing generic ones:

- `CLAUDE.md`
- `AGENTS.md`
- `README.md`
- `CHANGELOG.md`
- `.gitignore`
- `docs/`
- `Makefile` or equivalent scripts

### 2. Create or tighten the agent entrypoint

Use `templates.AGENTS.md` (next to this `SKILL.md`) as the baseline for the
agent entrypoint file, then fill the placeholders and delete anything that does
not apply. It is written to work in any repository: the upstream project,
vendor path, gates, and plan paths are all placeholders.

Include only:

1. Project name and one-line purpose (for ports: "Crystal port of X from Y,
   vendored at `<vendor-path>` (release/commit)"). The vendor path varies per
   repo — never copy another project's `vendor/<name>`.
2. Verified commands such as `install`, `update`, `format`, `lint`, `test`
3. Links to the core docs
4. A short principles section
5. A **How to resume** block plus the **Definition of done** and commit message
   conventions (see step 2a)
6. Concrete project conventions when they are real and repo-specific

For Crystal projects, prefer:

```bash
crystal tool format --check src spec
ameba src spec
crystal spec
```

### 2a. Make the entrypoint resumable

The first screen of the entrypoint must tell a new session how to recover
state without reading git history:

- a `**How to resume:**` blockquote that names the parity plan
  (`plans/parity.md` by default), its **Where we are** block, and the gates to
  run;
- a **Session continuity** section with the three start-of-session steps
  (read where we are → skim `git log`/`git status` → run the gates);
- a **Definition of done** section listing the API, tests, gates, inventory,
  plan refresh, and divergence-documentation requirements;
- the commit message convention (`port: <feature>` plus bullets and the pin).

For a Porting project, adapt the templates so **Parity tooling** in
`AGENTS.md` and the preflight in `docs/resuming.md` follow `porting-parity`.
Include the deterministic marker line in `AGENTS.md` (the template carries it),
use the installed skill's resolver and the project's `porting.json`, and record
the CLI capabilities, inventory, audit, reconciliation and export commands that
the project uses. Replace any legacy TSV commands, artifact paths, and parser
checks with the JSON baseline and SQLite store workflow. During adoption, record
the repair report and reviewed map paths, input hashes and pending decision
counts in the resume handoff. Treat strict import completion as a gate for
switching ledgers; a passing candidate audit is insufficient.

For an existing legacy TSV project, ask the user first and keep its current
ledger and gates while the reviewed `porting-parity` import replaces them; the
templates describe the Porting workflow, so rewrite their **Parity tooling**
section rather than reintroducing retired TSV scripts. Only add the Porting
marker after the strict import and temporary-store checks complete. Apply the
resume template to porting repos and use the existing roadmap format. For a
non-port repo, retain only the general resume steps, gates, and definition of
done.

Keep the curated parity entrypoint within **200 lines / 16,000 UTF-8 bytes**.
When retrofitting an oversized plan, preserve its live handoff and move detailed
checklists, references and history into linked pages. Rebase links, label archived
snapshots and update the repo's resume instructions so sessions open only the
current area's detail. Check size with `wc -l -c <plan-path>`; never discard history to meet the
budget. The plan template links area checklists rather than growing inline phases.

### 2b. Template placeholders

`templates.AGENTS.md` and `templates.resuming.md` use `{{TOKEN}}` placeholders.
Substitute all of them; the names vary per repo, so never inherit another
project's values:

| Token | Meaning | Example |
| --- | --- | --- |
| `{{PROJECT_NAME}}` | repo/port name | `parquet-cr` |
| `{{UPSTREAM_PROJECT}}` | upstream component | `parquet` crate |
| `{{UPSTREAM_LANGUAGE}}` | upstream language | `Rust` |
| `{{UPSTREAM_REPO}}` | upstream `owner/name` | `apache/arrow-rs` |
| `{{UPSTREAM_URL}}` | upstream URL | `https://github.com/apache/arrow-rs` |
| `{{UPSTREAM_RELEASE}}` | pinned release/tag | `60.0.0` |
| `{{UPSTREAM_COMMIT}}` | pinned commit SHA | `ef1fa157...` |
| `{{VENDOR_PATH}}` | upstream checkout path | `vendor/arrow-rs` |
| `{{SOURCE_LANGUAGE}}` | inventory language prefix | `rust` |
| `{{PARITY_PLAN}}` | curated plan path | `plans/parity.md` |
| `{{PARITY_PLAN_DIR}}` | linked plan/detail directory | `plans/parity` |
| `{{INVENTORY_DIR}}` | inventory directory (JSON baseline/scope, not a TSV ledger) | `plans/inventory` |
| `{{LINT_COMMAND}}` / `{{TEST_COMMAND}}` | real local gates | `make lint` / `make test` |
| `{{INVENTORY_COMMAND}}` / `{{AUDIT_COMMAND}}` / `{{RECONCILE_COMMAND}}` / `{{EXPORT_COMMAND}}` | real Porting CLI gates | `make porting-inventory` / `make porting-audit` / `make porting-reconcile` / `make porting-export` |
| `{{INSTALL_HINT}}`, `{{UPDATE_HINT}}`, `{{FORMAT_HINT}}`, `{{LINT_HINT}}`, `{{TEST_HINT}}`, `{{CLEAN_HINT}}` | what each make target does | `shards install` |

The `parity_plan.md` template also carries content placeholders
(`{{CURRENT_FEATURE}}`, `{{NEXT_FEATURE_*}}`, `{{AREA_*}}`, `{{STATUS}}`,
`{{GOTCHA}}`, `{{LAST_COMMIT}}`, `{{LINT_RESULT}}`, `{{TEST_RESULT}}`,
`{{PHASE_NAME}}`, `{{FEATURE_*}}`, `{{DIVERGENCE}}`, `{{RATIONALE}}`); fill them
from the real repo state and delete any section that does not apply.

### 3. Sync the entrypoint names

Different tools look for different filenames (`AGENTS.md`, `CLAUDE.md`), so
keep one real file and symlink the other:

```bash
ln -sf CLAUDE.md AGENTS.md
```

Either direction works; make the real file the one the team edits, and never
maintain two diverging copies.

### 4. Ensure core docs exist

Create concise starter docs only for missing files:

- `docs/resuming.md` (porting repos or any repo with multi-session work) —
  start from `templates.resuming.md`
- `docs/architecture.md`
- `docs/development.md`
- `docs/coding-guidelines.md`
- `docs/testing.md`
- `docs/pr-workflow.md`

Rules for content placement:

- **`README.md`** describes what the project is and how to use it. It must
  include links to all `docs/*` files. Do not put porting notes, upstream
  references, or implementation history in README — that goes in
  `docs/development.md`.
- **`docs/development.md`** is where porting/upstream notes, project structure,
  and workflow details live — referenced from README via a link.
- **`docs/resuming.md`** is the operator checklist linked from the **How to
  resume** block. It must not restate the plan; it points at it.

### 5. Normalize repo-local temp and ignore rules

- Keep generated scratch data under `./temp`.
- Ensure `.gitignore` ignores `temp/` and `.crystal-cache/`.
- Do not ignore `docs/`.
- Use `templates.gitignore` as the baseline if a file is missing.

### 6. Ensure cleanup and lint config

- `Makefile` should expose `clean` and remove `./temp/*`.
- Crystal repos should also have:
  - `.ameba.yml` from `templates.ameba.yml`
  - `.rumdl.toml` from `templates.rumdl.toml`
- Exclude `temp/` from lint/format/documentation tooling where needed.

## Verification

Confirm all of the following:

1. Commands listed in the entrypoint exist and run.
2. `AGENTS.md` resolves to `CLAUDE.md` (or the reverse).
3. Doc links resolve, including `docs/resuming.md` when the repo has one.
4. Repo policy text is not duplicated across multiple files.
5. `temp/` is ignored and the cleanup path is explicit.
6. The entrypoint has a **How to resume** block, a **Session continuity**
   section, a **Definition of done**, and the commit message convention, and
   every path/command in them is real for this repo.
7. No placeholder tokens (`{{...}}`) remain in `AGENTS.md`/`CLAUDE.md`.
8. If a parity roadmap exists, it fits the 200-line / 16,000-byte budget, its
   moved links resolve, and resume instructions require selective reading.
9. For a Porting project, the gates use the versioned `porting` CLI and the
   configured SQLite store, JSON export and rules paths; the
   `parity_workflow.rb` detector reports `porting-parity` (exit 0) and agrees
   with the marker in `AGENTS.md`. A legacy TSV project keeps its own gates
   until the user approves and completes the reviewed import; the entrypoint
   never routes work to a retired parity skill, and the marker is not written
   before strict adoption completes.
