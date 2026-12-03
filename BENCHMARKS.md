# Performance baseline

## Current benchmark scopes

`make benchmark` reports two distinct scopes:

- `emit_admission_and_particle_budget`: 1,000 unthrottled emissions, including bounded
  particle creation and a coalesced request to start the overlay. Window creation is
  deferred beyond InsertCharPre's textlock and is not timed by this admission loop.
- `frame_update_grid_avoidance_and_api_submission`: 240 frames with signature effects,
  the 180-particle budget, text avoidance, and whitespace placement enabled. Reports p50,
  p95, and maximum CPU time for update, grid generation, avoidance, and Neovim buffer/extmark
  submission. It excludes terminal presentation and GPU/compositor latency.

Use `SPARKS_BENCH_MAX_MS` to cap the admission total and `SPARKS_FRAME_MAX_MS` to cap frame
p95 in milliseconds. Budgets should be calibrated on the same runner. The shared clock
also exposes recent smoothed cost and adaptive quality through `require("sparks").status()`.
These particle scopes disable Wukong to keep their measurements comparable. Wukong
has no idle frame loop; enabled break reminders use a separate one-second check.

Example local run on 2026-12-03, Neovim 0.12.6, macOS arm64:

| Scope | Result |
| --- | ---: |
| 1,000 admissions | 30.51 ms |
| Frame p50 | 0.144 ms |
| Frame p95 | 0.347 ms |
| Frame max | 0.664 ms |

This is a smoke measurement, not a cross-machine performance guarantee. A headless
Neovim frame measures API submission; terminal redraw performance needs an attached UI.

## Historical admission baseline

The benchmark exercises the stable public interface. It submits 1,000 unthrottled cursor-mode
events with the `power` preset, sound and combo disabled, and the default 180-particle budget.
It measures event admission, cursor capture, color lookup, effect creation, and bounded-particle
management. It does not claim to measure terminal drawing latency.

Baseline recorded on 2026-09-09:

| Environment | Runs | Median time | Median throughput | Median Lua memory delta |
| --- | ---: | ---: | ---: | ---: |
| Neovim 0.12.5, macOS arm64 | 5 | 5.90 ms | 169,405 events/s | 589.6 KiB |

Raw elapsed times were 7.96, 5.90, 6.01, 5.48, and 5.64 ms. Results vary by CPU, Neovim
build, allocator state, parsers, and active configuration. Compare changes on the same machine:

```sh
make benchmark
```

For a stable CI runner, set a local regression ceiling:

```sh
SPARKS_BENCH_MAX_MS=20 make benchmark
```

Functional compatibility is tested separately on Neovim 0.10.4, stable, and nightly. Nightly
is informative; the minimum and stable jobs are required.
