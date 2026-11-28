# Parity Plan — {{PROJECT_NAME}}

<!--
Curated live index: at most 200 lines / 16,000 UTF-8 bytes. Fill placeholders and
remove these comments. Keep detailed checklists, references and completed-feature
history in linked pages; read only pages relevant to the current task. Generated
manifests and per-symbol state belong in {{INVENTORY_DIR}}/.
Use parity_area.md for an area's checklist. Resolve links relative to this file.
-->

## Where we are

- **Current focus:** {{CURRENT_FEATURE}}
- **Last landed:** `{{LAST_COMMIT}}`
- **Next up:** {{NEXT_FEATURE_ONE}}, then {{NEXT_FEATURE_TWO}}
- **Gates:** `{{LINT_COMMAND}}` {{LINT_RESULT}}; `{{TEST_COMMAND}}` {{TEST_RESULT}}
- **Scoping note:** {{GOTCHA}}

## Plan files

| File | Status / read when |
| --- | --- |
| [{{AREA_ONE}}]({{AREA_ONE_PATH}}) | {{STATUS}} — current area's checklist and deferrals |
| [{{AREA_TWO}}]({{AREA_TWO_PATH}}) | {{STATUS}} — next area's checklist |

## Pick up here

- **Next feature:** {{CURRENT_FEATURE}}
- **Work in:** {{NEXT_FEATURE_FILES}}
- **Keep green:** {{NEXT_FEATURE_SPECS}}
- **Read next:** [current area]({{AREA_ONE_PATH}}); follow other links as needed.

## Keeping this index small

Check `wc -l -c plans/parity.md` after updates (use the configured plan path when
different). Before crossing either limit, move detail into linked area/reference/
history pages. Preserve evidence, rebase links/anchors and mark each page's
status; archived counts and queues are snapshots, not the live next step.
Do not load every archive to resume or append long completed-feature narratives
here. Repo rules and the definition of done live in `AGENTS.md`.
