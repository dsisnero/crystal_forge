# Crystal Forge

Reusable agent skills for Crystal development, porting, parity verification,
concurrency, benchmarking, and dependency maintenance.

Canonical skills live under [skills/](skills/). Each skill has a `SKILL.md`
entrypoint and any scripts or references it needs.

Every skill keeps an existing parity roadmap small: at most 200 lines / 16,000
UTF-8 bytes for the live handoff, next feature, gates and links. Read only relevant
linked checklists/references/history. Setup templates carry this into new and
retrofitted repos; the parity tooling checks existing roadmap sizes. This does
not create parity plans in repos that do not use them.

## Workspace Installation

From this checkout:

```bash
python3 scripts/sync_workspace_skills.py
python3 scripts/sync_workspace_skills.py --check
```

The sync command refreshes this workspace's `.agents/skills/`, preserves
installed origin metadata, and links resource directories to canonical sources.
Replaced files are backed up in a temporary directory. Existing local binary
bundles are left untouched. After editing a source `SKILL.md`, run sync again;
resource edits are visible immediately through the links.

## Porting parity

For new supported ports, repositories with `porting.json`, and explicit TSV
adoptions, use the [Porting parity skill](https://github.com/dsisnero/porting/tree/main/skills/porting-parity)
for discovery, inventory, reconciliation, drift, and completion. The installed
skill uses the versioned `porting` CLI with a SQLite project store and an
exportable JSON manifest. If the task requires the skill and it is absent,
install it for the active agent. For Codex user scope:

```bash
gh skill install dsisnero/porting porting-parity --agent codex --scope user
```

This repository does not ship a parity skill of its own; `dsisnero/porting`'s
`porting-parity` skill is the only parity workflow. Legacy TSV repositories are
adopted by importing their reviewed decisions through `porting-parity`, and a
repo whose language the Porting bundle does not support keeps its existing
ledger and gates untouched. `crystal-forge-setup-project` detects the workflow
from the deterministic marker in `AGENTS.md`
(`<!-- crystal-forge: parity-workflow=porting-parity source=dsisnero/porting -->`)
and asks the user before migrating legacy repositories. Its
`scripts/install_porting_parity.rb` installs/updates the skill and verifies the
`porting` CLI capabilities; `scripts/parity_workflow.rb` reports the marker and
next action.

During adoption, keep the legacy ledger and gates active until the canonical
skill's strict import and temporary-store checks complete. Its reviewed maps
and persistent reports track conflicts and untransferred decisions; candidate
audit success alone does not prove a complete migration. Verify repair-flag
support in the selected binary before using them.

## Verification

Requires Python 3 and Ruby. Markdown and shell linting additionally use
`rumdl` and `shellcheck`.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s scripts/tests -v
python3 scripts/sync_workspace_skills.py --check
ruby skills/crystal-forge-setup-project/scripts/parity_workflow.rb --root . --json
rumdl check skills
shellcheck -S warning skills/*/scripts/*.sh
git diff --check
```

Crystal examples under `skills/crystal-concurrency/examples/` can be compiled
and run separately with the Crystal toolchain. Release artifact smoke tests
belong in `dsisnero/chiasmus.cr`.
