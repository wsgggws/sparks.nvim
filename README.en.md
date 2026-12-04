# sparks.nvim

[![CI](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml/badge.svg)](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml)
[![Neovim](https://img.shields.io/badge/Neovim-0.10%2B-57A143?logo=neovim)](https://neovim.io/)
[![License](https://img.shields.io/github/license/wsgggws/sparks.nvim)](LICENSE)

Physics-based typing feedback for Neovim. Particles can stay at the right edge or follow
the cursor, inherit syntax colors, build combos, and celebrate editor events without blocking input.

Typing plays particle animations only in insert/replace mode; leaving editing stops
those particles immediately. A half-visible Wukong responds to normal-mode motions and searches.
Text/selection avoidance is enabled by default. Placement
remains right-center and sound defaults to off. Manual previews and public API calls
can still play animations explicitly.

[简体中文](README.md)

![sparks.nvim cursor particles](assets/demo.gif)

## Highlights

- Fixed right-center feedback by default, with right-top, right-bottom, and cursor-local options.
- Transparent cursor overlays leave the code beneath empty particle cells readable.
- Four tuned presets: `subtle`, `power`, `zen`, and `streamer`.
- Unicode-safe rendering for CJK text, symbols, and emoji.
- Public `emit()` and `register_effect()` interfaces for plugin integrations.
- Optional feedback for saves, cleared diagnostics, and test-success user events.
- Treesitter-aware colors, combos, heat levels, and optional screen shake.
- Bounded particle count, adaptive overlay size, and a self-stopping render loop.
- Optional cross-platform sound playback. Sound is disabled by default.
- Signature fireworks, ripples, orbits, petals, text assembly, and deletion debris.
- Interactive gallery, manual scenes, project settings, and read-only showcases.
- Normal-mode Wukong climbing, cloud somersaults, fiery eyes, and a 30-minute break reminder.

## Requirements

- Neovim 0.10 or newer.
- A Treesitter parser is optional; fallback highlight groups are used without one.
- Sound optionally uses `afplay`, `paplay`, `aplay`, `ffplay`, PowerShell, or
  `canberra-gtk-play`.

## Installation

With lazy.nvim:

```lua
{
  "wsgggws/sparks.nvim",
  event = "VeryLazy",
  opts = {
    preset = "power",
  },
}
```

With the built-in package loader or another manager:

```lua
require("sparks").setup()
```

## Presets

| Preset | Character | FPS | Particle budget | Delete feedback | Shake |
| --- | --- | ---: | ---: | --- | --- |
| `subtle` | Restrained sparkle | 24 | 80 | Off | Off |
| `power` | Balanced and punchy | 30 | 180 | On | On |
| `zen` | Slow snow and fizz | 20 | 60 | Off | Off |
| `streamer` | High-energy recording mode | 60 | 400 | On | On |

Explicit options override the selected preset:

```lua
require("sparks").setup({
  preset = "subtle",
  position = "cursor",
  render = {
    radius = 5,
    avoid_completion_menu = true,
    transparent = true,
    show_text = false,
    combo_position = "top",
    safe_radius = { x = 1, y = 0 },
    offset = { x = 2, y = 1 },
  },
  max_particles = 100,
})
```

Run `:SparksPreview` for the interactive gallery, or `:SparksTest` for an automatic tour.

## Signature Effects and Gallery

| Effect | Appearance |
| --- | --- |
| `firework` | Launch, burst, and fading embers |
| `ripple` | Expanding ring |
| `orbit` | Orbiting stars with a tangential release |
| `sakura` | Swaying petals |
| `constellation` | Particles assemble into `text`, hold, and scatter; supports Unicode |
| `debris` | Falling text fragments, also used for single-line insert-mode deletions |

```lua
require("sparks").emit({ effect = "constellation", text = "SPARKS", throttle = false })
require("sparks").play("celebrate")
```

In the gallery: `j/k` select, `Enter` replay, `p` preset, `l` placement, `+/-` particle
budget, `[/]` duration, `</>` speed, `y` copy configuration, and `q`/`Esc` close.
Closing restores the previous configuration. Merge copied settings into your existing
options to retain personalized triggers. The gallery needs 60 columns and 20 rows;
use `:SparksTest` in smaller windows.

## Configuration

These commonly used options are part of the stable v1 configuration interface. A
preset is applied first, then explicit values override it. See `:help sparks-config`
for the complete reference.

```lua
require("sparks").setup({
  enabled = true,
  preset = "power",
  position = "right-center", -- "top-right", "right-center", "bottom-right", or "cursor"
  duration = 1200,
  throttle = 30,
  border = "none",
  animation_fps = 30,
  max_particles = 180,
  particle_multiplier = 1,
  default_effect = { "ripple", "sparkle", "orbit", "sakura", "confetti" },

  render = {
    radius = 6,
    avoid_completion_menu = true,
    transparent = true, -- Set false for an opaque overlay
    show_text = true, -- Fixed default; cursor placement defaults to false
    combo_position = "center", -- Cursor placement defaults to "top"; "none" hides it
    safe_radius = { x = 1, y = 0 }, -- Cursor mode only
    offset = { x = 2, y = 1 }, -- Cursor mode only
  },

  show_on_insert = true,
  show_on_delete = true,
  enable_combo = true,
  combo_threshold = 1,
  combo_timeout = 400,
  heat_map = {
    [10] = "rainbow",
    [20] = "fire",
  },
  enable_shake = true,
  shake_intensity = 1,

  triggers = {
    ["{"] = "explode",
    ["["] = "matrix",
    ["?"] = "sparkle",
    ["+"] = "fire",
    ["<"] = "heart",
  },

  enable_sound = false,
  sound_pack = "default", -- "default" or "none"
  sound_volume = 1,
  sound_on_insert = true,
  sound_on_delete = true,
  sound_file_insert = nil, -- String or list of paths
  sound_file_delete = nil,

  ignore_paste = true,
  disable_on_macro = true,
  excluded_filetypes = { "TelescopePrompt", "NvimTree", "neo-tree", "lazy", "mason", "dashboard" },
  excluded_buftypes = { "nofile", "terminal", "prompt" },
  winblend = 0, -- Used by fixed positions, or when render.transparent is false

  integrations = {
    save = { enabled = true, effect = "ripple", intensity = 1 },
    diagnostics_clear = { enabled = true, effect = "firework", intensity = 2 },
    test_success = {
      enabled = true,
      effect = "firework",
      intensity = 3,
      user_events = { "SparksTestSuccess" },
    },
  },
})
```

`position` is the primary placement option. Fixed positions use a transparent overlay,
show event text, and center the combo. Set `render.transparent = false` to honor `winblend`.
`position = "cursor"` hides repeated input text, moves the combo to the top, and protects three cells on
the cursor row. `render.offset` affects cursor placement only; positive `x` moves right and
positive `y` moves down. The legacy `render.mode = "cursor" | "corner"` interface remains
accepted, but new configurations should use `position`. Mode-specific defaults are selected
only when the corresponding render field is omitted; explicit render values always win.
Legacy `render.mode = "corner"` keeps its opaque default; other placement modes default to transparent.

Per-effect palettes accept Neovim highlight group names:

```lua
require("sparks").setup({
  particle_colors = {
    confetti = { "DiagnosticOk", "DiagnosticInfo", "DiagnosticWarn" },
    fire = { "DiagnosticWarn", "DiagnosticError" },
  },
})
```

## Public Interface

Emit feedback from another plugin or your own mapping:

```lua
local sparks = require("sparks")

local accepted, reason = sparks.emit({
  effect = "confetti",
  text = "PASS",
  intensity = 2,
  force = true,     -- Ignore filetype/buftype exclusions
  throttle = false, -- Ignore the input throttle for this event
})
```

`emit()` returns `true` when accepted. A rejected event returns `false` and one of
`"disabled"`, `"excluded"`, `"throttled"`, `"unknown_effect"`, `"invalid_event"`, or `"invalid_window"`.

Register a data-driven effect:

```lua
require("sparks").register_effect("comet", {
  chars = { "*", ".", "+" },
  count = 8,
  life = { 20, 35 },
  gravity = 0.04,
  drag = 0.98,
  velocity = function(context)
    return (math.random() - 0.5) * 1.8, -0.8
  end,
})
```

Built-in effects are `confetti`, `explode`, `fire`, `fizz`, `heart`, `matrix`,
`rain`, `snow`, and `sparkle`. The legacy personalized effects remain available
for compatibility.
The personalized `yueyue`, `manman`, `nghuhu`, and `shenyiao` effects retain their
glyphs and palettes even at high combo heat. Existing trigger mappings remain valid.

## Animation Enhancements and Manual Scenes

Merge these settings into existing options while keeping your personal `triggers`:

```lua
require("sparks").setup({
  position = "right-center", -- Cursor following remains opt-in
  speed = 1,
  render = {
    transparent = true,
    fade = true,
    avoid_text = true,
    avoid_selection = true,
    prefer_whitespace = true,
  },
  performance = { adaptive = true, frame_budget_ms = 8, min_quality = 0.25 },
  combo = { smooth = true, cooldown = 1800 },
  scenes = {
    personal = {
      { effect = "constellation", text = "SPARKS" },
      { delay = 1200, effect = "yueyue", intensity = 2 },
    },
  },
  projects = { ["~/work/demo"] = { preset = "streamer" } },
})
```

Text/selection avoidance and nearby whitespace emission default to on. Color fading,
smooth heat, milestone fireworks, shake, adaptive particle budgets, and elapsed-time
physics remain available. `combo.cooldown` limits milestone fireworks.

Play scenes explicitly with `:SparksScene personal` or `require("sparks").play("personal")`.
Built-ins are `celebrate`, `love`, and `focus`. Scene delays are milliseconds after the
previous step; a new scene replaces the old one. Leaving the window, disabling Sparks,
or calling `setup()` cancels pending steps.

Project overrides resolve at setup using the longest matching directory path. Call
`setup()` again after changing directories. `status()` reports combo, heat, particle
count, frame cost, quality, and active jobs for statuslines. Global/buffer switches
(`vim.g.sparks_enabled`, `vim.b.sparks_enabled`) suppress even forced emissions.

## Normal Mode: Wukong Climbing

The active window's right edge is an invisible tree. Only a small ASCII half-body is
visible, facing left (up to 7 columns × 6 rows at rest). It stays still when idle and retreats in
about 100ms on entering insert/replace mode. Existing typing effects and triggers remain intact.
The whole actor stays at least three rows from both editing-area edges; windows shorter than 12 rows hide it.

![Recorded Wukong navigation, search and break reminder](assets/wukong.gif)

| Motion | Gesture |
| --- | --- |
| `h/k`, left/up arrows | Climb up |
| `j/l`, right/down arrows | Climb down |
| `gj/gk` | Down/up; compatible with LazyVim's default mappings |
| `w/e/W/E`; `b/B/ge/gE` | Faster downward/upward climbing |
| `0/^/$` | Staff-assisted climb: up at line start/first nonblank, down at line end |
| Counted motions such as `5j`, `10k`, `2w` | Faster climbing scaled by the count, without a staff |
| `dd`, `2dd` | Raise the staff, strike diagonally down, then scatter a triangular ground trail and dust |
| `yy` | Twirl the staff once, then hold it across the chest |
| Counted line yanks such as `3yy`, `5yy` | Keep twirling, then embrace the staff; visuals cap at five revolutions without limiting the yank |
| `u` | Reverse the staff spin after a successful undo, without changing tree height |
| Successful save of the current file | Shrink the staff into a needle, tuck it into the ear, then clap |
| `gg/G` | Cloud to the top/bottom; explicit line counts land proportionally |
| `/ ?` and query entry | Palm above the eye, bent elbow connected to the shoulder, still gaze to the left while typing or deleting |
| Confirmed `/ ?`, `n/N/*/#` | Fiery eyes after a successful movement to a match |

Single steps travel at least one visible row. File cursor boundaries do not constrain
the independent tree height; gg/G always reach its endpoints. Eye rays extend left
only, and effect expansion keeps the body's horizontal anchor fixed. Clouds finish
with a short grab/crouch pose. Counts coalesce instead of queueing. Ctrl combinations,
folds, marks, other edit operators and jump plugins have no dedicated gestures. The actor avoids text,
selections and floating UI; each split remembers its height but only the active one renders.
Staff gestures are enabled by default; `skills.staff = false` disables them.
Counted basic/word and line-start/end motions climb without a staff. `0/^/$` also use `skills.word`.
Staff sequences occupy at most 11×6 cells and keep the same body anchor and margins.
Every staff action starts with the same roughly 45-degree grip. Forward and reverse
spins use opposite rotations, while `yy` finishes with a horizontal embrace.
The static lookout uses 11×6 cells for a clear palm and bent arm, with the same body anchor.
Saving plays a gesture only for a successful write of the active buffer's own file;
insert-mode saves, background writes and failures neither play nor queue it.
Counted `gg/G` retain their cloud gesture. Canceled or ineffective edits do not wave the staff.
Each twirl lasts about 320ms, followed by a 260ms embrace. New actions replace
the sequence; insert mode retracts it, and macros stay quiet.
Synchronous motions inside user Lua/`<Cmd>` mappings are supported. Canceling or failing
a search returns to the idle grip; query entry never moves or flashes the actor.
Rendering pauses during pending operators and unfinished mappings,
so delayed textobjects such as `yi'`, `yi"`, `di'`, and `ci'` can finish without
float updates touching Neovim's textlock.
Frame updates reuse a blank canvas instead of rewriting float text, including
while a character mapping waits in `getchar()`.

```lua
wukong = {
  enabled = true, -- false disables Wukong and reminders, not typing particles
  intensity = "balanced", -- subtle / balanced / streamer
  reduced_motion = false,
  skills = { climb = true, word = true, cloud = true, eyes = true, staff = true },
  rest = {
    enabled = true, interval = 30, -- minutes
    duration = 2400, snooze = 5, -- milliseconds / minutes
    language = "zh", ascii_text = false, -- use en or ASCII text if preferred
  },
}
```

Reading and typing count toward the reminder. Focus events enable focused-time accounting;
terminals without them use session time. Lost focus pauses counting; long suspend gaps are
ignored. A due reminder waits for a safe normal-mode pause. Its transparent cloud scene
lasts about 2.4s, followed by at most 6s of static text. Any input dismisses it and still executes.

Use `:SparksWukong [on|off|toggle|status]` and `:SparksRest [now|snooze|dismiss|mute|resume]`.
The latter supports a preview, a five-minute snooze, dismissal, and session muting.
`status().wukong` reports motion, height, reminder progress, and the timing mode.
The retained [design](docs/wukong-normal-mode-design.md) is in Chinese.

## Showcases

`:SparksShowcase stars`, `sand`, or `assemble` animates a disposable copy of visible
code, capped at 1,200 characters. Source text, registers, and undo history stay intact.
The showcase closes after four seconds or with `q`, `Esc`, or `Enter`.
The shared timer stops whenever no animations remain.

## Integrations

Automatic save, diagnostics-clear, and test-success particles play only in
insert/replace mode. These integrations stay silent in normal mode; Wukong handles navigation.

Save and diagnostics integrations work through Neovim autocmds. Test runners vary,
so test success uses `User` events. To celebrate any runner, emit the configured
event after a successful run:

```lua
vim.api.nvim_exec_autocmds("User", { pattern = "SparksTestSuccess" })
```

Runner integrations can fire that event after a successful result. They can also call
`require("sparks").emit()` directly when they need custom text or intensity.

## Commands

- `:SparksToggle` enables or disables all feedback and immediately closes the overlay.
- `:SparksTest` cycles through registered effects.
- `:SparksPreview` opens the interactive gallery.
- `:SparksScene {name}` plays a named scene.
- `:SparksShowcase [stars|sand|assemble]` starts a read-only showcase.
- `:checkhealth sparks` checks compatibility, sound, colors, and render budget.

See `:help sparks` for the complete reference.

## Performance

Animations share one clock that stops when there are no jobs. Display FPS does not
change physical speed; legacy effect `life` and `update` retain a 30 Hz reference.
Particle count is bounded by `max_particles`, overloaded frames reduce new emissions,
and at most one frame callback is queued. Cursor colors and text geometry are cached.
Wukong has no idle frame loop; break reminders use one separate once-per-second check.
Run both event-admission and frame-pipeline benchmarks with:

```sh
make benchmark
```

The frame benchmark includes update, grid generation, text avoidance, and Neovim API
submission, reporting p50/p95/max. It does not measure terminal presentation latency.
Use `SPARKS_BENCH_MAX_MS` for admission and `SPARKS_FRAME_MAX_MS` for frame p95 budgets.
The recorded methodology and baseline are in [BENCHMARKS.md](BENCHMARKS.md).

## Development

```sh
make test
make lint
make benchmark
make demo
```

Preset and effect contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md)
and [CHANGELOG.md](CHANGELOG.md).

## License

MIT
