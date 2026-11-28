# AvatarUI project context

## Purpose and repository layout

AvatarUI is a modular user interface package for Mudlet 5.1.0 and Avatar MUD. It is written in Lua and uses Mudlet's Geyser widgets, GMCP data/events, anonymous event handlers, temporary triggers/timers, and Mudlet persistence APIs. The intended development source is `src/scripts/AvatarUI/`; Mudlet is the runtime and manual test environment. Muddler 1.1.0 and Java 11 are the stated build prerequisites. Run `muddle.bat` from the package project directory (`AvatarUI/`); the intended artifact is `build/AvatarUI.mpackage`.

This workspace contains a Git repository at its outer root and the Muddler project nested in `AvatarUI/`. The outer README describes AvatarUI briefly. `AvatarUI/README.md` is still Muddler's generic starter README and should eventually be replaced with package-specific installation and usage documentation. The package's `mfile` identifies package `AvatarUI`, version `1.0.0`, author `Syndran`, and enables `.output` generation. Both ignore files exclude build output (the package `.gitignore` also excludes `.output`).

## Source map

There are 21 Lua files plus one `scripts.json`:

| Area | Files | Responsibility |
| --- | --- | --- |
| Core | `Core/AvatarUI - Core.lua` | Creates/reuses the global `avatarUI` namespace and framework registries/config state; provides debug logging, initialization and panel background layering. |
| Persistence | `Persistence/AvatarUI - Persistence.lua` | Default configuration, schema-tolerant restoration and saving to `<Mudlet home>/avatarui_config.lua`. Persists panels, module enabled states, theme, chat mode and typography. |
| Themes | `Themes/Themes - *.lua` (Arcane, Default, Necromancer, Obsidian, Sovereign, Tempest, Venom) | Register named theme tables containing CSS-like Geyser styles. Theme identifiers are capitalized. |
| Theme Manager | `Managers/AvatarUI - Theme_Manager.lua` | Theme lookup/application, styled-widget tracking/refresh, typography roles, font and size controls. |
| Module Manager | `Managers/AvatarUI - Module_Manager.lua` | Module metadata defaults/validation, registration, enable/disable lifecycle, refresh and listing. Modules self-register. |
| Panel Manager | `Managers/AvatarUI - Panel_Manager.lua` | Panel creation/configuration, Geyser backgrounds, panel dimensions/state and module assignments. |
| Layout Manager | `Managers/AvatarUI - Layout_Manager.lua` | Allocates screen borders and module rectangles, distributes module sizes, refreshes layouts and reacts to window resize events. |
| Components | `Components/AvatarUI - Gauge.lua` | Shared Geyser gauge creation, value/text/geometry/style management and cleanup. |
| Components | `Components/AvatarUI - Configuration_Panel.lua` | Interactive configuration UI for modules, panel state/sizes, assignments, theme selection and typography. |
| Modules | `Modules/AvatarUI - Vitals_Module.lua` | Character status, vitals and six gauges from `gmcp.Char.Status`/`gmcp.Char.Vitals`. |
| Modules | `Modules/AvatarUI - Group_Module.lua` | Group member rows and health/mana gauges from `gmcp.Char.Group.List`; polls for group data. |
| Modules | `Modules/AvatarUI - Affects_Module.lua` | Tracks configured affects from character status; requests skill groups and filters skill-dependent affects. |
| Modules | `Modules/AvatarUI - Chat_Module.lua` | Public/group/buddy chat consoles, tabbed/stacked views, temporary regex capture triggers. |
| Modules | `Modules/AvatarUI - Color_Module.lua` | Nonvisual Colorizer module that creates temporary triggers to color game output. |
| Bootstrap | `AvatarUI - Bootstrap.lua` | Loads persisted state, initializes theme and panels, restores assignments/enabled modules, applies layout, then marks framework started. |

## Runtime architecture and dependencies

All source scripts extend a shared global `avatarUI` table. The Core script initializes its registries. Managers and components add services to that namespace. Theme scripts register data in `avatarUI.themes`; module scripts construct local module objects and register them through `avatarUI.registerModule`. Bootstrap is the side-effecting entry point and calls `avatarUI.start()` as the script loads.

The intended source/runtime sequence supplied for this project is:

1. Core
2. Persistence
3. Theme definitions
4. Theme Manager
5. Module Manager
6. Modules
7. Panel Manager
8. Layout Manager
9. Gauge component
10. Configuration Panel
11. Bootstrap

Dependencies visible in the code explain this order: Persistence relies on `avatarUI`/logging; Theme Manager relies on registered theme tables; Module Manager must exist before module scripts self-register; module code calls the gauge, panel assignment, styling and layout APIs; Panel Manager and Layout Manager must be initialized before Bootstrap startup; Bootstrap must run last so every service and module is available. Runtime module enables call each module's `initialize`; disables call `shutdown`. Modules register GMCP or other event handlers and are responsible for removing them on shutdown.

The principal external runtime dependencies are Mudlet APIs, Geyser (including `Geyser.Gauge`, `Geyser.ScrollBox`, `Geyser.MiniConsole`), and Avatar MUD GMCP shape/semantics. The project does not use a Lua package manager or additional vendored library in the inspected tree.

## Muddler registration finding

`src/scripts/AvatarUI/scripts.json` currently contains an empty array. Muddler 1.1.0's documented script schema takes an array of script objects. An object includes `name`, optional `isActive`, optional `eventHandlerList`, and optional `script`; if `script` is omitted, Muddler reads the corresponding `<name>.lua` from the same directory (with spaces represented as underscores in the filename convention). A directory is treated as a script group when it has its own `scripts.json`. The schema does not document a `path`, `dependsOn`, or load-order property.

The current build proves the distinction between source filtering and registration: all 21 Lua files are present under `build/filtered/src/scripts/AvatarUI/...`, but the generated `build/AvatarUI.xml` and `build/tmp/AvatarUI.xml` contain only an empty AvatarUI `<ScriptGroup>` with `<script/>`. The filtered `scripts.json` is also still empty. Consequently, Muddler copies the source tree but has no declared script objects to emit. The `.mpackage` is therefore a successful but empty package with respect to scripts; the Muddler success status does not mean the files were registered.

The documented convention requires script declarations next to the Lua files they describe. Thus the present root-level empty array cannot register the Lua files in nested directories. A safe repair proposal is to add ordered `scripts.json` declarations beside each script group and register every Lua file, then inspect the generated XML to establish actual emitted order. Since the published schema has no cross-group dependency ordering key, guaranteeing the stated global sequence may require a deliberate source grouping/layout adjustment while retaining current Lua filenames, or another empirically validated Muddler 1.1.0 technique. Do not assume an arbitrary `path` or `loadOrder` property works. Validate with the installed `muddle.bat` and inspect XML before treating registration and execution order as fixed. No Lua source or Muddler configuration was changed during this onboarding pass.

## Design decisions to preserve

- Keep module enablement independent and preserve each module's initialize/refresh/shutdown lifecycle.
- Keep panel assignment constraints and per-module sizing/layout metadata; do not assume every module supports every panel.
- Preserve theme names, style keys, CSS-like palettes, typography roles and persisted user overrides.
- Keep saved configuration under Mudlet's home directory, not in the source tree or package output.
- Keep game-specific parsing and GMCP handling localized to modules.
- Avoid changing filenames or replacing functional scripts for stylistic reasons.

## Outstanding issues and review items

1. **Build registration (blocking):** empty `scripts.json` produces no Mudlet script objects. Add schema-correct registrations and verify the resulting XML contains all scripts.
2. **Load order:** script dependency order is required, but ordering between nested script groups is not specified by the documented schema. Verify the emitted order empirically or choose a structure that explicitly preserves it.
3. **Theme key casing:** persisted defaults use `theme = "default"`, while theme tables are keyed by capitalized names (`Default`, etc.) and lookup is case-sensitive. Bootstrap can therefore request a nonexistent lowercase key. Confirm and resolve consistently without dropping support for existing saved values.
4. **Module defaults:** `getDefaultConfig()` does not enable any modules; Bootstrap sets a module to enabled only when its persisted setting is exactly `true`. Confirm whether first-run defaults should remain an empty UI or select modules.
5. **Module-specific persistence:** Colorizer writes `config.colorizer.intensity`, but the persistence load/save path explicitly handles only selected sections, so this setting may not survive a restart. Review desired compatibility before altering persistence.
6. **Configuration panel height:** it starts with a fixed 800-pixel layout and later resizes to content; verify it on smaller Mudlet windows.
7. **Documentation:** replace the nested project's generic Muddler starter README with actual AvatarUI build/install/configuration guidance after the package builds correctly.
8. **Runtime validation:** exercise install/reload, startup, module enable/disable, resize, theme selection, persistence and Avatar GMCP events in Mudlet 5.1.0. A package build alone cannot validate those behaviors.

## References

- Muddler 1.1.0 Scripts schema: <https://github.com/demonnic/muddler/wiki/Scripts>
- Muddler usage and directory conventions: <https://github.com/demonnic/muddler/wiki/Usage>
- Muddler 1.1.0 release (watch option; release tag): <https://github.com/demonnic/muddler/releases/tag/1.1.0>
- Project repository: <https://github.com/syndran/AvatarUI>
