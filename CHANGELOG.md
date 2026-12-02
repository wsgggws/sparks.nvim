# Changelog

All notable changes follow [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
The stable public interface follows semantic versioning from 1.0.0 onward.

## [Unreleased]

### Zodiac companions

- Companions now animate only during insert/replace input and stay still in
  normal mode or after 900ms without input; success events alone do not animate them.
- Ox chews grass, monkey scratches above its ears, and dog barks with mouth and
  sound-wave poses. Snake keeps its head fixed and flicks its tongue left only.
- A tightly coiled Chinese dragon soars above moving clouds with an undulating tail;
  horse forelegs sit closer beneath the neck for a connected chest silhouette.
- Companion position updates no longer pass the creation-only `noautocmd`
  option to existing windows, fixing repeated redraws on Neovim 0.10.
- All twelve species are redrawn to fit one compact 24x10 canvas, cutting its
  area by about 52% from 42x12 without clipping the art.
  Smaller silhouettes are padded at the bottom right so changing animals does
  not resize the dock.
- Redrawn as compact 9-10 line animal silhouettes and an ASCII catalog, with an
  ordinary horse and a snake in single-eyed profile instead of a humanoid head.
- Twelve species-specific four-phase gestures, including tongue flicking for the snake.
  Animated canvases use all poses' bounds to avoid resizing and dock jitter.
- Configurable right padding defaults to 12 English-character columns.
- Refined rat, ox, tiger, and goat side profiles and an airborne Chinese dragon.

- Twelve distinct printable-ASCII zodiac companions with idle, typing, and success poses.
- Random selection once per Neovim process, with best-effort non-repetition across sessions;
  Gregorian-year selection and fixed English/Chinese animal names are also supported.
- A shared canvas dock and the selected zodiac in `status().companion`.

### Added

- New effects, edit feedback, built-in phrase scenes, companion, energy meter, transparent
  avoidance, and editor integrations are enabled out of the box with explicit opt-outs.
- Launch/burst fireworks, ripples, orbital stars, petals, Unicode text assembly, and deletion debris.
- Interactive `:SparksPreview` gallery with preset/placement/speed tuning and copyable configuration.
- Optional yank, paste, undo/redo, and search range feedback without remapping user keys.
- Named scenes, normal-typing phrase triggers, project overrides, combo status and energy meter.
- Read-only `stars`, `sand`, and `assemble` showcases and an optional idle companion.
- Shared bounded animation scheduling, adaptive emission budgets, finite color fades, text/selection
  avoidance, whitespace emission, and a frame-pipeline performance benchmark.
- Feature regression tests covering frame rates, custom effects, all personalized mappings,
  budgets, gallery cleanup, edit feedback, scenes, project settings, and read-only showcases.

### Fixed

- Animation physics and lifetimes no longer depend on display FPS; legacy custom updates use 30 Hz.
- Combo heat cannot overwrite the personalized effects' palettes or glyphs.
- Disabled animations, replaced scenes, and closed previews cannot leave pending timers running.

## [1.0.0] - 2026-09-09

### Added

- A documented and tested stable interface: `setup`, `emit`, `register_effect`,
  `enable`, `disable`, `toggle`, and `version`.
- Neovim 0.10, stable, and nightly CI coverage.
- Public-interface performance benchmark and reproducible demo GIF generator.
- Complete `:help sparks`, English documentation, release notes, and contribution guide.

### Fixed

- Cursor overlays no longer hide code behind an opaque rectangular background.
- Cursor particles retain full color opacity, while inserted text is hidden by
  default and a configurable safe area protects the active cursor row.
- Combo labels can be placed at the top, center, or bottom of the overlay, or hidden.
- Cursor-mode visuals default to a configurable two-column, one-row offset from the cursor.
- Placement now uses one `position` option and defaults to `right-center`; cursor following
  and fixed `top-right` or `bottom-right` placement remain available.

## [0.4.0] - 2026-09-09

### Added

- Public event emission and custom effect registration.
- Optional save, diagnostics-cleared, and test-success event integrations.

## [0.3.0] - 2026-09-09

### Added

- Cursor-local rendering and retained corner rendering.
- `subtle`, `power`, `zen`, and `streamer` presets.
- `:SparksPreview` effect showcase.

## [0.2.0] - 2026-09-09

### Fixed

- Toggle behavior, combo timeout, multi-window placement, adaptive sizing, and
  bottom-corner calculation.
- Unicode display width and extmark byte offsets.
- Shell-safe asynchronous sound playback and sound-disabled default.

### Added

- Headless behavior tests, CI, health checks, particle budgets, and help documentation.

## [0.1.4] - 2026-02-05

- Added the original video demo.
