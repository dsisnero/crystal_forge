# Alys — Crystal allocation tracing

Alys records allocation, reallocation, and free events for conversion to JSON,
pprof, or folded stacks. Use it to attribute allocation churn. Measure application
latency and throughput separately with tracing disabled.

## Dependency and macOS compatibility

Keep a working existing dependency pin. For current Crystal on macOS, the tested
compatibility fork is:

```yaml
development_dependencies:
  alys:
    github: dsisnero/alys
    commit: f614736f127f807e94f6df375f9b411c67da3f91
```

Run `shards install` normally. This commit was verified on macOS arm64 with
Crystal 1.22.3; its manifest requires Crystal >= 1.22.3. Linux runtime execution
was not tested in that work. Keep the recorder and converter at the same commit;
trace compatibility is version-sensitive.

The upstream SourceHut v0.2.0 release fails on macOS because its libunwind probe
returns status 1 outside Linux. After that is fixed, removed Crystal DWARF fields
block compilation. The fork also fixes `enabled?`, bounded stacks, 32-bit source
lines, permanent-write-error retry loops, concurrent event serialization, and
exact byte-sampling boundaries. Do not describe skipping postinstall as a working
profiler installation: it omits the converter and leaves recorder compatibility
unfixed. Use `crystal-shard-lib-patch` when another shard repair is needed.

### LLVM libunwind on Linux

On Linux, Alys can link LLVM's libunwind to reduce unwinding overhead. Follow the
installed revision's README for the distribution-specific package or use
`lib/alys/tools/build_libunwind.sh` when building it is appropriate. Verify with:

```bash
lib/alys/tools/detect_libunwind.sh
```

A successful non-Linux no-op does not prove that a particular unwinder was linked.
The macOS fix does not require installing a separate Linux libunwind package.

## Instrument the intended runtime phase

Use a profiling entrypoint so the normal application does not load Alys by default:

```crystal
require "alys"
require "./application"

# Optional warmup goes here when measuring only steady-state work.
Alys.setup_from_env
# Execute the workload being investigated.
```

Configure and enable tracing before starting worker threads. Include lazy setup
when startup is the question; run warmup before `setup_from_env` when only warmed
matching or requests are the question. These are different measurements. Top-level
initializers that run before `setup_from_env` are excluded; invoke application
initialization explicitly after setup when it belongs in the trace.

Build first, then trace the executable. This separates application allocations
from Crystal compiler/macro work and preserves the exact binary for attribution:

```bash
mkdir -p temp
CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-${TMPDIR:-/tmp}/crystal-alys-cache}" \
  crystal build scripts/profile.cr -o temp/profile
ALYS_TRACING=file:temp/profile.alys ALYS_BACKTRACE_TYPE=name \
  ALYS_BACKTRACE_LIMIT=16 ALYS_SAMPLE_INTERVAL=bytes:65536 temp/profile
```

Adapt the entrypoint, arguments, and compile flags to the real path. The interval
and limit above are starting points, not fixed requirements. Set
`ALYS_SAMPLE_INTERVAL=bytes:0` for every allocation only on a bounded workload;
unsampled traces can produce large files and extreme write/unwind overhead.
`ALYS_TRACING=file` chooses a timestamped filename instead of a custom path.

## Backtraces and symbols

| Mode | Captured detail | Use |
| --- | --- | --- |
| `none` | No stack frames | Low-overhead event checks; sampled counts are still not complete counts. |
| `addr` | Instruction addresses | Linux default; use `--symbolize` and the matching binary when supported. |
| `name` | Function names | macOS default; works with PIE and is a useful first pass. |
| `full` | Names, source files, lines | Targeted attribution with bounded stacks and sampling. |

`ALYS_BACKTRACE_LIMIT=N` caps recorded frames. An unset limit permits all frames;
zero means no frames in the fixed fork. Record the limit because truncated stacks
may hide callers. Source file values may be basenames: confirm the shard revision,
line, and surrounding stack before attributing a shared filename.

Address-only postprocessing retains upstream's PIE limitations on macOS,
including Apple Silicon. Use `name` or `full` there; do not promise that
`--symbolize` will repair address-only traces. On supported platforms,
`--symbolize=path/to/executable` requires `llvm-symbolizer` and the exact traced
binary/debug symbols. Debug-friendly builds can make attribution practical;
optimized and debug builds may have very different unwinding costs. Report which
was used, and benchmark release performance with tracing disabled.

## Convert and verify

For a `name` or `full` trace, no external symbolizer is needed:

```bash
bin/alys_converter temp/profile.alys temp/profile.json
bin/alys_converter -f pprof temp/profile.alys temp/profile.pb.gz
bin/alys_converter -f folded-stacks temp/profile.alys temp/profile.folded
```

For supported address symbolization, add `--symbolize=temp/profile`. Explicit
output paths avoid guessing converter filename suffixes. The upstream converter
also supports `-f inferno-flamegraph` when `inferno-flamegraph` is installed; that
external rendering path was not part of the macOS compatibility validation.

Verify that JSON parses and contains expected event kinds and useful frames.
Check gzip integrity for pprof, and nonempty folded stacks when frames are expected.
A converter exiting successfully on an empty trace is insufficient evidence.
The pprof metrics are `alloc_objects`, `alloc_space`, `inuse_objects`, and
`inuse_space`; with sampling they describe the captured trace, not automatically
scaled process-wide totals or exact live heap/RSS.

JSON is an array of events with `id`, `time`, `kind`, `addr`, and `size`.
`kind` is `alloc`, `realloc`, or `free`. Allocation/reallocation events include
`stack` entries with `ip`, `name`, `file`, and optional `line`; reallocations also
have `prev_addr` and `prev_size`. Converted time is relative to the first raw
trace event, not necessarily process launch. File/line detail depends on mode and
available symbols.

## Interpret evidence and choose the next experiment

- Record the workload, exact build/run commands, shard/recorder revisions, tracing
  phase, mode, interval, frame limit, and whether the run was cold or warmed.
- Label sampled event counts as samples. Do not call them total allocations,
  retained heap, or exact byte totals. Inclusive frame counts overlap; do not add
  them or infer exclusive costs from them.
- A function named `compile_dfa` can execute lazily inside a running application.
  Determine the phase from the executable and call path, not the function name.
  Runtime startup/first-use allocation is actionable even when later searches
  reuse a cached DFA. Compiler-only work is a different issue.
- When recording a requested shard allocation issue, name whether the evidence
  concerns runtime initialization, repeated operations, or warmed matching. Do not
  claim runtime impact from compiler-only allocations or claim a steady-state
  regression from a cold trace.
- Repeated scratch sets/stacks are candidates for reuse, not proven fixes. Preserve
  ownership of interned state, look-around/match semantics, and independent worker
  state. Validate correctness and measure allocations before/after separately.
- Profiler elapsed time is not an application benchmark. Confirm any speedup with
  the same workload, named baseline, and tracing disabled.

## Validation when changing Alys itself

Use the shard patch workflow and retain a failing-before reproduction. The tested
fork has `crystal spec`, `sh tools/test_detect_libunwind.sh`, and
`python3 tools/test_tracing.py`. The integration test builds a real recorder and
converter, exercises all backtrace modes, JSON/pprof/folded output, limits 0/1/2,
source lines above 65,535, concurrent alloc/realloc/free events, exact sampling,
and fail-fast invalid writes. The invalid-write case deliberately aborts a child.
Verify normal host installation and trace a real host workload too; compiling an
unused `require "alys"` alone does not exercise the GC hooks or conversion.

## References

- [Verified compatibility commit](https://github.com/dsisnero/alys/commit/f614736f127f807e94f6df375f9b411c67da3f91)
- [Upstream SourceHut repository](https://git.sr.ht/~refi64/alys)
