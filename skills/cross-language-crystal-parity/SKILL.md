---
name: cross-language-crystal-parity
description: Track source-to-Crystal parity with reproducible manifests and a curated `plans/parity.md`. Use for Go, Rust, Crystal, Java, Ruby, or TypeScript/JavaScript upstreams when ad-hoc parity tracking is too loose.
---

# Cross-Language Crystal Parity

Use one workflow for parity planning, drift checks, and signoff across supported
upstream languages: `go`, `rust`, `crystal`, `java`, `csharp`, `ruby`,
`typescript`/`javascript`, and `python`. The workflow is grammar-driven: any
language with an available tree-sitter grammar (bundled in `chiasmus-discover`,
`CHIASMUS_GRAMMAR_DIR`, or a repo-local `./grammars`) works without editing the
skill. Regex extractor lists and curated-kind filters are language-specific;
inspect both when adopting a new native discovery vocabulary.

Read `references/usage-guidelines.md` or `references/invariants.md` only when
you need the extra detail.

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

Keep the configured TSV workflow for a legacy repo until adoption is requested
and the project has the required CLI capabilities and grammar. For a repo whose
language is unsupported by its Porting bundle, keep using its supported parity
workflow. Use existing installed Forge scripts for TSV compatibility and never
copy them into a new Porting project.

## Parity roadmap context

When this repo uses `plans/parity.md` (or a configured equivalent), inspect its
size before reading it in full. Keep the live entrypoint within **200 lines /
16,000 UTF-8 bytes**: handoff, next feature, gate counts and links. Move detailed
checklists, references and history into linked pages before adding more content;
preserve evidence, fix moved links and mark archived snapshots. Read only the
pages needed for this task. Retrofit this rule into the repo's resume instructions
when maintaining its plan; do not create a parity plan solely to use this skill.

## Legacy TSV artifacts

- Session entrypoint: `AGENTS.md` (often symlinked to `CLAUDE.md`) with a
  **How to resume** block that points at `plans/parity.md`
- Curated feature plan: `plans/parity.md` (skeleton:
  `templates/parity_plan.md`)
- Curated working ledger: `plans/inventory/<language>_port_inventory.tsv`
- Generated manifests:
  - `plans/inventory/<language>_source_parity.tsv`
  - `plans/inventory/<language>_test_parity.tsv`
- Optional deterministic notes:
  - `plans/inventory/<language>_source_notes.tsv`

## Resumable plan contract

`plans/parity.md` is the first thing a new session reads, so it must carry the
state instead of leaving it in git history or chat:

- Start the file with a `## Where we are` block containing **Current focus**,
  an ordered **Next up** list, status by area, scoping notes/gotchas, the last
  commit, and the current gate results.
- Keep per-symbol detail in the ledger, not in the plan.
- Refresh the block after every feature, before committing and before ending a
  session. A stale block is a broken resume path.
- Enforce the 200-line / 16,000-byte entrypoint budget with
  `python3 scripts/check_parity_plan.py <repo-root>` before and after updating
  the plan. `PORT_PARITY_PLAN` or `--plan` selects a configured alternative.
  The inventory wrapper checks existing roadmaps automatically; the gate never
  creates, truncates or automatically splits a curated plan.
- Keep detailed feature checklists, references, divergences and completed-feature
  narratives in linked pages under `plans/parity/` (or the repo's established
  layout), with status and the current/next file named in the live index.
  Preserve evidence and update relative links/anchors when splitting. Mark
  historical counts and queues as archived snapshots, not live instructions.
- Repo-level rules (gates, definition of done, commit message) live in
  `AGENTS.md`; the plan links to them instead of restating them.

Use `templates/parity_plan.md` when the plan is new, and the
`crystal-forge-setup-project` templates for `AGENTS.md` and `docs/resuming.md`.

## Legacy TSV scripts

- `scripts/ensure_parity_plan.sh`
- `scripts/generate_port_inventory.sh`
- `scripts/generate_source_parity_manifest.sh`
- `scripts/generate_test_parity_manifest.sh`
- `scripts/check_parity_plan.py` (live roadmap size; no writes)
- `scripts/check_port_inventory.sh`
- `scripts/check_source_parity.sh`
- `scripts/check_test_parity.sh`
- `scripts/verify_parity_adversarial.sh`
- `scripts/reconcile_parity.sh`
- `scripts/check_kind_vocabulary.py` (gate the curated kind sets)
- `scripts/migrate_crystal_refs.py` (file refs -> symbol refs)
- `scripts/vendor_drift.py` (per-declaration vendor bump report)

The Python tools resolve `chiasmus-discover` / `chiasmus-facts` through
`resolve_toolchain.py` like the wrappers; `--discover-bin` / `--facts-bin` override.

## Explicit standalone porting workflow

For an existing local Chiasmus toolchain integration, use
`scripts/porting_workflow.py` for projects with an explicit version 1
Chiasmus Porting configuration. Inspect the selected binary's capabilities and
pass the configuration and any command request explicitly.

```bash
python3 scripts/porting_workflow.py capabilities
python3 scripts/porting_workflow.py inventory --config /path/to/porting-project.json
python3 scripts/porting_workflow.py plan --config /path/to/porting-project.json --request /path/to/plan-request.json
```

The wrapper resolves a complete toolchain with `porting.cli-v1` and forwards
the command and every argument. Verification execution, mutable store
enablement and reviewed migrations use explicit CLI inputs. Keep existing
downstream regex inventories in place until migration is separately reviewed.
See [toolchain resolution](references/toolchain-resolution.md) for local,
offline and pinned toolchain selection.

## Parser mode

All generators accept `auto`, `regex`, or `tree-sitter` via `--parser` or
`PORT_PARSER`.

- `auto`: preferred default
- `tree-sitter`: require the Chiasmus discovery binary; fail when it is not
  available rather than silently producing a regex inventory. A configured
  binary is authoritative for grammar availability: its bundled grammars are
  used even when the target repository has no local `grammars/` directory.
- `regex`: lowest-fidelity fallback

Tree-sitter discovery resolves one verified Chiasmus release toolchain, then uses
its discovery CLI and matching grammars. The resolver checks the newest stable
compatible release on each top-level run and caches complete archives by platform
and tag. `CHIASMUS_TOOLCHAIN_DIR` selects a complete, manifest-verified local
toolchain; `CHIASMUS_TOOLCHAIN_OFFLINE=1` uses the last verified cached release.
Set `CHIASMUS_VERSION=<exact-tag>` to pin all commands to a stable release.
Individual `CHIASMUS_*_BIN` overrides and stale bundled/repo binaries are not
accepted. See `references/toolchain-resolution.md` for details.

Available languages depend on the selected release's grammar bundle. The strict
preflight checks that the requested language actually uses tree-sitter.

### Curated kind vocabulary

Each language's curated kind set decides which discovered declarations reach the
generated manifests. Go and Rust admit both native and historical vocabularies.

| Native Chiasmus label | Go declaration | Rust declaration |
| --- | --- | --- |
| `function` | free function | free function |
| `class` | struct | struct or enum |
| `interface` | interface | trait |

Go retains the historical regex labels `func`, `struct`, and `type`. Rust retains
`func`, `struct`, `enum`, and `trait`. Curated defaults exclude auxiliary captures:
`definition.type`, `field`, `field_prop` (TypeScript interface properties),
`package`, `reference.call`.
Removing historical labels or renaming native labels changes which IDs can
appear in a manifest. Treat those changes as migrations.
Never copy discovery's `status` column into a curated ledger; it identifies symbols, not implementation status.

The split matters because discovery writes declaration rows and auxiliary rows
into the same TSV. A curated set can only drop declarations, so run the gate
before trusting a generated ledger:

```bash
python3 "${SKILL_DIR}/scripts/check_kind_vocabulary.py" \
  --scan rust=vendor/upstream/crates/core/src --scan go=vendor/upstream
```

A non-empty `dropped` list means a whole category is missing; prove the gate
with `--curated-override` (it must then report the historical gap).

### Existing repositories with copied parity scripts

Inspect the script the repository actually invokes before diagnosing a parser
failure: older copied `scripts/parity_inventory_lib.rb` versions have a
placeholder `tree-sitter` branch that still calls `discover_with_regex` (it may
warn and exit zero). Use this skill's canonical scripts directly, or deliberately
migrate the repository's wrappers; never call a gate blocked on a regex exit zero.

Confirm the effective backend with `PARITY_DISCOVERY_BACKEND` and the generated
manifest's `.metadata.json`; a requested parser mode does not prove which
extractor ran. In the canonical scripts, explicit `tree-sitter` mode requires a
verified `chiasmus-discover` toolchain and fails if it cannot run. `auto` can
fall back to regex, so pin `PORT_PARSER=regex` when maintaining a ledger created
with that vocabulary until a reviewed migration is complete.

To migrate an existing regex-based Go ledger, generate a separate native
candidate and review it against the curated baseline: named types such as
`type Counter int` appear only as `definition.type` (outside the curated
defaults), so audit those and any duplicate captures before mapping ids.

## Scope and preflight

Use `PORT_SCOPE_INCLUDE` (comma-separated roots relative to the upstream source)
and `PORT_SCOPE_EXCLUDE` (comma-separated relative globs) to make a workspace
scope explicit. Every generated TSV has a sibling `.metadata.json` recording
the effective backend, discovery command, and effective scope.

New source parity manifests and port inventories declare their complete curated
source-kind scope in a `# kinds=` comment. The checkers use the declared kinds
even when a kind has no rows in the manifest. Keep the comment when editing
rows so the checker detects new declarations and deletions of the last row of
a tracked kind. Existing ledgers without a kind header continue to infer kinds
from their IDs. To retain a reviewed narrower scope explicitly, list its kinds
separated by commas in one comment, for example `# kinds=class,const`.

Run `scripts/verify_skill_install.sh <target-root> <language> tree-sitter`
before a strict downstream refresh. It verifies wrapper permissions and executes
a minimal tree-sitter discovery probe. `auto` remains allowed to report regex
when no discovery binary is available; `tree-sitter` fails instead.

## Canonical script execution

When adopting the skill in a porting repository, add a **Parity tooling** section
to its `AGENTS.md` (and the matching `docs/resuming.md` step). Name the current
installed skill directory, the parser mode used by the curated ledger, and the
inventory command. Require that command to invoke the installed skill's current
scripts directly or through forwarding wrappers, never a copied implementation.
The `crystal-forge-setup-project/templates.AGENTS.md` template contains the
starter section. Retrofit existing entrypoints as well as new ones; installing
a newer skill does not rewrite a repository's copied scripts or instructions.

Run scripts from this canonical skill directory. Do not copy them into a target
repo or maintain a second installed script snapshot: both drift and become
stale. If a Codex-installed skill needs these scripts, point its `scripts/`
directory at this one (for example with a symlink) rather than copying files.

Resolve script paths relative to this `SKILL.md` file, then pass the target repo
root as the first argument.

Example:

```bash
SKILL_DIR=/Users/dominic/.agents/skills/crystal_forge/skills/cross-language-crystal-parity
"${SKILL_DIR}/scripts/ensure_parity_plan.sh" /path/to/repo <source_path> <language> auto 0
```

Release archives resolve automatically; for an air-gapped install set
`CHIASMUS_TOOLCHAIN_DIR` (or warm the cache) before
`CHIASMUS_TOOLCHAIN_OFFLINE=1`. Install explicitly with
`scripts/install_chiasmus_toolchain.sh` (`--version <tag>`); refresh workspace
skills with `scripts/sync_workspace_skills.py` and check drift with `--check`.

## Standard flow

### 1. Create or refresh the plan

```bash
"${SKILL_DIR}/scripts/ensure_parity_plan.sh" . <source_path> <language> auto 0
```

This should leave you with validated inventory manifests plus a curated
`plans/parity.md`. If the plan does not exist yet, seed it from
`templates/parity_plan.md` and fill the **Where we are** block.

### 2. Keep the right files curated

`plans/parity.md` is a feature roadmap, not a generated dump;
`<language>_port_inventory.tsv` is the day-to-day ledger; the source and test
parity TSVs are generated reference manifests, refreshed only on an intentional
upstream bump.

### 3. Implement from the plan

For each feature:

1. Pick the next feature and record it as current in `plans/parity.md`.
2. Read the upstream source module and nearest upstream tests.
3. Port the next failing or missing parity spec first.
4. Make the smallest behavior change that turns the spec green.
5. Keep looping until the whole feature is done.
6. Update the affected inventory rows before closing the feature.
7. Mark the feature complete in its linked area checklist; refresh its summary
   in `plans/parity.md` rather than appending a completed-feature narrative.
8. Refresh the **Where we are** block (current focus, next up, last commit,
   gate results) so the next session can resume without reading git history.

Check the roadmap size before committing. If it is already oversized, read its
handoff and heading outline first, then split the relevant detail without losing
prior evidence. Keep the current feature visible in the top-level index; follow
only relevant links when resuming. This applies to existing repos as well as new
ones; retrofit their `AGENTS.md` and `docs/resuming.md` with the same budget.

Do not stop at helper-sized milestones if the top-level feature is still open.

### 4. Commit at feature completion (required)

**Every feature completed in `plans/parity.md` is committed before the next
one starts** — one atomic change, after its checkbox is checked, however many
files it spans.

Before committing:

1. Check `git status` and `git diff --stat` to review scope.
2. Stage only files belonging to the feature (plus `plans/parity.md` and
   inventory updates).
3. Write a commit message starting with `port:` followed by the feature
   name(s) and a bullet list of what was implemented.
4. Run `crystal tool format --check src spec` and `crystal build --no-codegen`
   to verify nothing is broken.
5. Push or keep local — but the commit must exist.

Example subject: `port: JobExecutor execute, SubscriptionManager`, then bullets
for each feature's behavior and the gate results.

### 5. Re-run drift checks continuously

Wire these into the repo's own gates (a `make inventory` target plus the
definition of done) — a check that only runs at release time does not run. The
inventory check also fails on a `crystal_refs` entry whose file no longer
exists, which is the failure mode that silently accumulates whenever this repo's
own files move.

When the pinned release changes, **re-base** the ledger rather than appending to
it (see *Vendor refresh & re-reconcile* below).

```bash
"${SKILL_DIR}/scripts/check_port_inventory.sh" . plans/inventory/<language>_port_inventory.tsv <source_path> <language>
"${SKILL_DIR}/scripts/check_source_parity.sh" . plans/inventory/<language>_source_parity.tsv <source_path> <language>
"${SKILL_DIR}/scripts/check_test_parity.sh" . plans/inventory/<language>_test_parity.tsv <source_path> <language>
```

### 6. Run adversarial signoff

```bash
"${SKILL_DIR}/scripts/verify_parity_adversarial.sh" . <source_path> <language> \
  'crystal spec' \
  '<upstream test command>'
```

Run it as an independent review pass.

## Cross-language reconciliation (maps / surfaces / divergences)

Beyond generated manifests, the skill can reconcile a source tree against the
Crystal port by entity identity using declarative rule data, and surface
ledger-vs-structure disagreements. Requires a compatible complete Chiasmus
toolchain resolved as described above.

Rule data lives in the port repo (recommended `plans/parity_rules.yml`):

```yaml
version: 1
source_language: java
target_language: crystal
match_owner: true
source:
  strip_namespace: ["org.apache.pdfbox."]
  strip_prefix: [COS, PD, FDF, PDF]
  strip_accessor: true
  type_map: { void: nil, int: int, boolean: bool }
target:
  strip_namespace: ["Pdfbox::"]
  strip_prefix: [COS, PD, PDF]
  type_map: { Nil: nil, Int32: int, Bool: bool }
renames: [{ source: DefaultResourceCache, target: ResourceCache }]
consolidate: [{ source: "Operator*", target: process_operator }]
owner_aliases: [{ source: contentstream, target: content_stream }]
```

Drive the full reconciliation:

```bash
"${SKILL_DIR}/scripts/reconcile_parity.sh" . <source-path> <source-language> <target-dir> [rules-file]
# e.g. Java -> Crystal
"${SKILL_DIR}/scripts/reconcile_parity.sh" . vendor/pdfbox java src plans/parity_rules.yml
```

The wrapper uses Chiasmus's persistent extraction cache for both facts runs
(`PORT_RECONCILE_CACHE_DIR`, else `CHIASMUS_CACHE_DIR`). It requires the typed
declaration and bundle capabilities and rejects older or mixed binary versions:
run the install preflight before a strict refresh.

Outputs in `plans/generated/parity/<language>/`:

- `maps.tsv` - `matched` / `ambiguous` / `unmapped_source` per source entity
- `surfaces.tsv` - arity drift on matched method pairs
- `divergences.tsv` - `falsely_missing` / `falsely_ported` ledger disagreements
- `maps.pl` - a Prolog program (`maps_to/2`, `surface_ok/1`, `incomplete/1`)
  queryable via `swipl` or the MCP `chiasmus_verify` tool

Control scope with `PORT_SCOPE_EXCLUDE` (comma-separated paths/globs, passed to
`chiasmus-facts --exclude`) so out-of-scope trees stop inflating the map.

See the tool docs `chiasmus.cr/docs/parity-rule-data.md` for the full schema,
authoring workflow, and the worked PDFBox example.

## Vendor refresh & re-reconcile

When the upstream/vendor source moves (submodule bump, new tag), the generated
manifests and reconciliation go stale while the curated ledger and
`plans/parity.md` stay authoritative. Re-derive the generated layer without
clobbering curated work:

1. Bump the vendor checkout and record the new revision:

   ```bash
   git -C vendor/<upstream> fetch --tags
   git -C vendor/<upstream> checkout <new-tag-or-sha>
   ```

2. **Sweep the target for the release's behavior first.** A released symbol often
   already exists in the port under another name, so ask
   `chiasmus_search(query: "<behavior>", directory: "<repo>/src",
   include: ["<pkg>/**/*.cr"])` (scope it: an unscoped directory scan fails over
   its file cap) about every new subsystem before planning it. A hit means replace
   it or register its retirement, never add beside it. The tree wins over the
   changelog too: work superseded inside the release is not a work item.

3. Refresh the generated manifests and gate the scan, keeping the curated ledger:

   ```bash
   PORT_PARSER=regex "${SKILL_DIR}/scripts/ensure_parity_plan.sh" . <source_path> <language> regex 1
   python3 "${SKILL_DIR}/scripts/check_kind_vocabulary.py" --scan <language>=<source_path>/src
   ```

   `REFRESH=1` regenerates `<language>_source_parity.tsv` and
   `<language>_test_parity.tsv` and re-runs `check_*`; it never overwrites the
   curated `<language>_port_inventory.tsv` (never run `generate_port_inventory.sh`
   against a live ledger). Keep the parser the ledger is keyed on — switching
   discovery mid-ledger churns every id. The kind gate catches a curated kind set
   that silently drops a declaration category.

4. Re-derive the reconciliation (idempotent):

   ```bash
   "${SKILL_DIR}/scripts/reconcile_parity.sh" . <source_path> <language> <target-dir> plans/parity_rules.yml
   ```

5. Diff and triage, in two views:

   - **Per declaration** (what the phases own):

     ```bash
     python3 "${SKILL_DIR}/scripts/vendor_drift.py" \
       --vendor vendor/<upstream> --old <previous-tag> --new <new-tag> \
       --scan-subdirs crates/core/src crates/core/tests \
       --ledger plans/inventory/<language>_port_inventory.tsv \
       --triage plans/inventory/<version>_delta_triage.tsv \
       --out plans/inventory/<version>_delta_symbols.tsv
     ```

     Rows carry visibility, the triage phase, and ledger status — including ids
     still claiming `ported` for a declaration upstream deleted. It is a
     **report**, not a re-base input: extraction uses tree-sitter's kinds
     (`class`/`interface`/`function`) while the ledger is keyed on discovery's
     (`struct`/`enum`/`trait`/`func`), so join by name and re-base from the
     generator's rows.

   - **Per fact** (what the call graph sees): `chiasmus-plan refresh
     --previous-facts <previous>.pl`, then review `maps.tsv`, `surfaces.tsv`, and
     `divergences.tsv` for new unmapped, arity, and falsely-* rows.

6. Re-base the ledger; never append across versions. Carry a row only for an id
   the tree still has. Match a move on **area + file stem + kind + name** — a bare
   kind-and-name match hands one symbol's decision to another (`parse`, `new`,
   `get` recur everywhere), the mis-pointed evidence the refs guard exists to
   catch — and record `Moved upstream in v<NN>: was <old id>`. Close a vanished id
   with its record in the per-release artifacts; register a new one as `missing`
   with the phase that owns its file; move any triage ratchet in the same commit.

7. **Check what the pin deleted besides code** — fixtures, cassettes, goldens the
   target's specs read. A pin that removes them must not delete cells: give the
   target its own copy, resolve the local copy first, record its provenance.

8. Update the ledger rows and `plans/parity.md`, then run adversarial signoff:

   ```bash
   "${SKILL_DIR}/scripts/verify_parity_adversarial.sh" . <source_path> <language> 'crystal spec' '<upstream test command>'
   ```

Guardrail: the generated layer is disposable; the curated `port_inventory.tsv`
and `plans/parity.md` are not.

## Ledger rules

Allowed `port_inventory` statuses:

- `missing`
- `in_progress`
- `partial`
- `ported`
- `skipped`
- `intentional_divergence`

Rules:

- `partial` and `ported` rows must include `crystal_refs`.
- Use `-` for intentionally unfilled TSV cells; do not leave empty columns.
- Record naming differences and Crystal-native replacements in `notes`.
- Keep deterministic source notes in `<language>_source_notes.tsv` if they must
  survive regeneration.

### Crystal refs

Separate several refs with `,`. That is the canonical form every script writes;
parsing also accepts `;` and ` + ` for older ledgers, and `--strict-refs`
(`PORT_REF_STRICT=1`) rejects them so a new repo can require the exact form.

| Form | Example | Checked |
| --- | --- | --- |
| file | `src/tea/clipboard.cr` | file exists |
| file + line anchor (advisory) | `src/tea/clipboard.cr:68-70` | file exists; lines never compared |
| file + symbol | `src/tea/clipboard.cr::method::Bubbletea.read_clipboard` | file, syntax, and with `--crystal-source` the discovered id |

The `::` form is the discovery id prefixed with the repo-relative path, so a row
is validated rather than trusted; the file half is what `split(":")` returns.

```bash
python3 "${SKILL_DIR}/scripts/migrate_crystal_refs.py" \
  --ledger plans/inventory/<language>_port_inventory.tsv \
  --port-dir src --port-dir spec --out plans/inventory/<language>_port_inventory.migrated.tsv
```

It stages every row and refuses to guess. Unresolved rows are usually
**many-to-one collapse** (150 upstream accessors realized by a few Crystal
methods): point them at the one symbol, or keep the file ref and mark the row
`aggregate` in `notes`. A ref that names a directory (`src`) is reported as
`coarse`, never name-matched — the ledger is not a mapping at that point.

```bash
"${SKILL_DIR}/scripts/check_port_inventory.sh" . plans/inventory/<language>_port_inventory.tsv \
  <source_path> <language>   # PORT_CRYSTAL_SOURCE=src verifies symbols; PORT_REQUIRE_FILE=1 rejects directories
```

## Feature slicing rules

- `plans/parity.md` items should be branch-sized user-visible features, not
  single helper methods.
- Mark a feature complete only when its mapped rows are closed with rationale
  and the parity checks are green.
- If a feature is too large, split it into several still-meaningful features.

## Guardrails

- Use the inventory to decide scope and `plans/parity.md` to decide sequence.
- Commit after every completed feature in `plans/parity.md`. Never batch
  multiple unrelated features into one commit. Never leave completed features
  uncommitted at session end.
- Never end a session with a stale **Where we are** block: refresh focus, next
  up, last commit, and gate results before you stop.
- Do not regenerate curated ledgers on top of active manual work.
- Do not weaken upstream tests or fixtures to make Crystal look green.
- Preserve behaviorally important internal data structures when upstream
  semantics depend on them.

## Related skills

- `initialize-crystal-porting-project`
- `porting-to-crystal`
