---
name: bubbletea-go-teatest-golden
description: Generate or refresh Go Bubble Tea golden fixtures when Go is the source of truth and tests use Charm `teatest` or `golden`.
---

# Go Teatest Golden

Use this skill when Go owns the canonical terminal output and you need fresh
`*.golden` artifacts for downstream Crystal parity checks.

## Parity roadmap context

When this repo uses `plans/parity.md` (or a configured equivalent), inspect its
size before reading it in full. Keep the live entrypoint within **200 lines /
16,000 UTF-8 bytes**: handoff, next feature, gate counts and links. Move detailed
checklists, references and history into linked pages before adding more content;
preserve evidence, fix moved links and mark archived snapshots. Read only the
pages needed for this task. Retrofit this rule into the repo's resume instructions
when maintaining its plan; do not create a parity plan solely to use this skill.

## Scripts

- `scripts/bootstrap_go_module.sh`: install module dependencies locally
- `scripts/run_go_teatest_golden.sh`: default golden update path
- `scripts/generate_go_golden.sh`: raw capture fallback

## Default flow

1. Bootstrap the Go workdir if needed.
2. Run the Go teatest update command to regenerate goldens.
3. Sync those goldens into the Crystal repo before Crystal verification.
4. Use raw capture only when no teatest harness exists.

## Typical commands

```bash
./scripts/bootstrap_go_module.sh --workdir <go_dir>
./scripts/run_go_teatest_golden.sh --workdir <go_dir> --cmd 'go test ./...'
```

## Guardrails

- Keep `GOCACHE` and `GOMODCACHE` local to the workdir when possible.
- Do not treat Crystal output as an oracle when Go fixtures are available.
- If the task is only Crystal-side verification, route to
  `bubbletea-crystal-teatest-golden`.
