# Changelog

All notable changes follow [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
The stable public interface follows semantic versioning from 1.0.0 onward.

## [Unreleased]

## [1.0.0] - 2026-12-04

### Changed

- Counted movements now climb without staff effects or ear-stowing, including
  counted line-start/end motions; counted gg/G keep their cloud gesture.
- The static search lookout now has an 11x6 silhouette with a palm above the
  eye, a bent elbow and an upper arm connected to the shoulder, still facing left.
- All staff gestures share a roughly 45-degree opening grip. Forward/reverse
  spins rotate oppositely, vault landings join the ear-stowing grip, and saves
  shrink the staff while raising it toward the ear. The yy embrace stays horizontal.
- Line-start/end staff actions now begin on their own first frame and take
  280ms, instead of sampling a global animation phase.
- The dd gesture now raises the staff and strikes down into a triangular
  ground trail and dust, replacing the horizontal sweep.
- Automatic typing, deletion, and editor-integration particles play only in
  insert/replace mode and close immediately on leaving edit mode.
- Text/selection avoidance and nearby whitespace emission remain enabled by default.
- Manual previews, scenes, showcases, and explicit `emit()` calls remain available.

### Added

- Completed yy-style line yanks twirl the staff and finish with a chest-level
  embrace. Counted yanks keep spinning for up to five revolutions, with native
  yank counts/registers unchanged and no copied text retained by the observer.
- Manual pole-vault previews with ear-stowing landings, successful dd sweeps
  and u reverse spins, plus needle-stowing and clapping after saving the
  active file. The default-on skills.staff switch controls staff gestures.
- A still left-facing, hand-shaded lookout pose throughout / and ? query entry,
  controlled by skills.eyes, with fiery eyes reserved for confirmed matches.
- Normal-mode ASCII Wukong: small half-body climbing for h/j/k/l and words,
  cloud somersaults for gg/G, and fiery eyes for confirmed searches.
- Independent Wukong/skill switches, reduced motion, per-window heights and
  text/popup avoidance without replacing user mappings.
- A default 30-minute focus-aware break reminder with transparent UI-wide
  clouds, deferred delivery, input-through dismissal, snooze and session mute.
- Retained and simplified first-version design and native-input regression tests.
- Staff-assisted 0/^/$ and backward ge/gE navigation; :SparksWukong status
  reports height and visibility without recording keystrokes.
- Launch/burst fireworks, ripples, orbital stars, petals, Unicode text assembly, and deletion debris.
- Interactive `:SparksPreview` with preset/placement/speed tuning and copyable configuration.
- Manual named scenes, project overrides, combo status, and read-only `stars`, `sand`, and `assemble` showcases.
- Shared bounded scheduling, adaptive emission budgets, finite color fades, and a frame-pipeline benchmark.

### Removed

- Edit range feedback, phrase triggers, zodiac companions, and the energy bar,
  including their implementation modules, commands, options, and `highlight()` API.

### Fixed

- Pending operators and unfinished normal/visual mappings now pause Wukong
  rendering before any float mutation. Timer-driven writes under textlock
  raised E565 and could interrupt delayed yi'/yi" and related textobjects.
- Float frames reuse blank canvases instead of rewriting buffer text, also
  protecting normal-mode character mappings waiting inside getchar().
- Regression coverage compares native text, registers, cursor and undo state
  with Wukong enabled/disabled across delayed yank/delete/change textobjects,
  counts, named registers, visual operators and mapped character arguments.
- User-triggered Lua/<Cmd> mappings no longer lose normal! gg/G: their generated
  keys were incorrectly filtered as independent programmatic input.
- Wukong now keeps three blank rows above and below its whole body, including
  clouds and window resizing; windows shorter than 12 rows hide the actor.
- Search-entry floats repaint immediately in the terminal; command-line-only
  redraws could leave an old pose onscreen after its extmarks had changed.
- Wukong no longer drops LazyVim gj/gk mappings or gg/G at file boundaries.
  Small-window steps now move at least one visible row; reversals cancel old destinations.
- Wukong's left-facing profile, round muzzle, curled ear, hands and circlet are
  redrawn; eye rays extend left and expanded effects retain the body anchor.
- Cloud poses now end in a top grab or landing crouch, with light-theme colors.
- Physics and lifetimes no longer depend on display FPS; legacy custom updates use 30 Hz.
- Combo heat cannot overwrite personalized palettes or glyphs.
- Disabled animations, replaced scenes, and closed previews cannot leave pending timers running.

## [0.1.5] - 2026-09-11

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
