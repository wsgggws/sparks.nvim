# sparks.nvim

[![CI](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml/badge.svg)](https://github.com/wsgggws/sparks.nvim/actions/workflows/ci.yml)
[![Neovim](https://img.shields.io/badge/Neovim-0.10%2B-57A143?logo=neovim)](https://neovim.io/)
[![License](https://img.shields.io/github/license/wsgggws/sparks.nvim)](LICENSE)

Physics-based typing feedback for Neovim. Particles can stay at the right edge or follow
the cursor, inherit syntax colors, build combos, and celebrate editor events without blocking input.

New effects, edit feedback, phrase scenes, companion, energy meter, and transparent
avoidance are enabled out of the box. Each can be disabled explicitly. Placement
still defaults to right-center; sound keeps its existing disabled default.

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
- Interactive gallery, optional edit feedback, phrase scenes, project themes, and a companion.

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

## Advanced Feedback and Personal Scenes

These settings show new defaults and customization options; merge them into an existing configuration:

```lua
require("sparks").setup({
  position = "right-center", -- Cursor following remains opt-in
  speed = 1, -- Overall speed, 0.1 to 5
  render = {
    fade = true,
    avoid_text = true,
    avoid_selection = true,
    prefer_whitespace = true,
  },
  performance = { adaptive = true, frame_budget_ms = 8, min_quality = 0.25 },
  combo = { smooth = true, cooldown = 1800, meter = true },
  feedback = { enabled = true, yank = true, paste = true, search = true, undo = true, duration = 300, max_cells = 2000 },
  scenes = {
    personal = {
      { effect = "constellation", text = "♥" },
      { delay = 1200, effect = "yueyue", intensity = 2 },
      { delay = 500, effect = "heart" },
    },
  },
  phrases = { ["hello stars"] = "personal" },
  phrase_cooldown = 3000,
  projects = { ["~/work/demo"] = { preset = "streamer", position = "bottom-right" } },
  companion = { enabled = true, zodiac = "random", right_padding = 12 },
})
```

All four `feedback` operations default to on. They observe existing commands without
replacing mappings: yank fades, normal-mode `p/P` sweeps, undo/redo pulses, and landing
on a single-line search match pulses. Custom operations can use byte-based ranges:

```lua
require("sparks").highlight({
  start = { 0, 0 }, -- Zero-based row and byte column
  finish = { 0, 12 }, -- Exclusive end byte column
  style = "pulse", -- fade, pulse, or sweep
})
```

Scene `delay` values are milliseconds after the preceding step. A new scene replaces
the previous one. Built-ins are `celebrate`, `love`, and `focus`. Their default phrase
triggers are `:spark:`, `:love:`, and `:zen:` respectively. Providing
`phrases` replaces this default map; an empty map disables phrase triggers. Detection
observes normal typing; it ignores existing file content, paste, and macros. Moving,
deleting, or replacing text breaks the sequence. Leaving the window, disabling Sparks,
or calling `setup()` cancels pending scene steps.

Project settings are resolved once at setup using the longest matching directory path;
they override general options. Call `setup()` again after changing the working directory.
`status()` reports combo, heat, particle count, smoothed frame cost, quality, and active
jobs for statusline integrations. `combo.meter` enables an energy bar; milestone fireworks
have a cooldown. `vim.g.sparks_enabled = false` and `vim.b.sparks_enabled = false` suppress
global/buffer feedback, including forced events. `:SparksToggle` closes all animations.

## Showcases and Companion

`:SparksShowcase stars`, `sand`, or `assemble` animates a disposable copy of visible
code, capped at 1,200 characters. The source, registers, and undo history remain intact.
The showcase closes after four seconds or with `q`, `Esc`, or `Enter`.

`:SparksCompanion` toggles a small companion. It animates only while typing in insert
or replace mode and stays still in normal mode. It defaults to on and keeps a lightweight
clock job alive. Text/selection avoidance and whitespace emission apply to transparent
particle overlays. Color fading uses finite highlight levels with a glyph fallback in
non-truecolor terminals; transparent themes use `Normal`'s background or a light/dark fallback.

The companion includes twelve **printable ASCII** zodiac sprites, each with idle,
typing, and success expressions; success jumps also require active typing. All animals share
the same compact **24-column × 10-row** canvas, about 52% less area than 42×12.
Larger animals have been redrawn to fit, including a tightly coiled airborne Chinese dragon. Smaller silhouettes
are padded at the bottom right. Switching animals does not resize the dock, which avoids text
and visual selections. Each animal has its
own compact 9–10 line silhouette, including an ordinary horse, a single-eyed snake
in profile with a coiled body, and a compact airborne Chinese dragon; see the
[ASCII catalog](docs/companions.md). Its canvas has **12 English-character columns**
of right padding within the active editing window, configurable with `right_padding`.
Narrow windows reduce this padding to keep the sprite inside the window.

Each animal has its own four-phase motion: rat tail swaying, ox chewing grass, tiger
tail whipping, rabbit ear/nose twitching, dragon soaring above clouds with a rippling body/tail,
snake flicking its tongue horizontally to the left only, horse stepping/mane movement,
goat beard swaying, monkey scratching above its ears, rooster pecking, dog barking with
an opening mouth and sound waves, and pig snorting. Snake eyes do not blink.
Pausing input for about 0.9 seconds or leaving insert mode restores the still frame.
Entering insert mode alone and test-success events do not start the animation.
Set `companion.enabled = false` to hide it completely. Canvas dimensions use the
same fixed 24×10 footprint for every species and pose, so movement never resizes the dock.

```lua
companion = { enabled = true, zodiac = "random", right_padding = 12 } -- Default: once per Neovim process
-- companion = { enabled = true, zodiac = "year" } -- Current local Gregorian year
-- companion = { enabled = true, zodiac = "dragon" } -- Fixed animal; Chinese names also work
```

Supported names, in cycle order: `rat` (鼠), `ox` (牛), `tiger` (虎), `rabbit` (兔),
`dragon` (龙), `snake` (蛇), `horse` (马), `goat` (羊), `monkey` (猴), `rooster` (鸡),
`dog` (狗), and `pig` (猪).

Random selection stays fixed across setup, window changes, and companion toggles.
The previous choice is stored in `stdpath("state")/sparks/companion-zodiac` so successive
sessions avoid repeating it when state storage is writable. Read-only storage does
not prevent startup. `year` follows the local Gregorian year and changes on January 1,
not Lunar New Year: 2026 is horse, 2027 is goat. `status().companion` reports the selected animal.
Try `:SparksCompanion dragon`, `:SparksCompanion 龙`, `:SparksCompanion year`, or
`:SparksCompanion random` to switch immediately. Without arguments it still toggles visibility.

## Disabling Features

```lua
opts = {
  feedback = { enabled = false }, -- Or disable individual yank/paste/search/undo flags
  phrases = {},
  companion = { enabled = false },
  combo = { meter = false },
  integrations = {
    save = { enabled = false },
    diagnostics_clear = { enabled = false },
    test_success = { enabled = false },
  },
  -- Keep your existing triggers here.
}
```

## Integrations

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
- `:SparksCompanion` toggles the idle companion.
- `:checkhealth sparks` checks compatibility, sound, colors, and render budget.

See `:help sparks` for the complete reference.

## Performance

Animations share one clock that stops when there are no jobs. Display FPS does not
change physical speed; legacy effect `life` and `update` retain a 30 Hz reference.
Particle count is bounded by `max_particles`, overloaded frames reduce new emissions,
and at most one frame callback is queued. Cursor colors and text geometry are cached.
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
