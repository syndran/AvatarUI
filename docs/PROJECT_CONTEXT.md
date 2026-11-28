# AvatarUI project context

## Purpose and repository layout

AvatarUI is a modular user interface package for Mudlet 5.1.0 and Avatar MUD. It is written in Lua and uses Mudlet's Geyser widgets, GMCP data/events, anonymous event handlers, temporary triggers/timers, and Mudlet persistence APIs. The Git repository root is also the Muddler project root. The intended development source is `src/scripts/AvatarUI/`; Mudlet is the runtime and manual test environment. Muddler 1.1.0 and Java 11 are the stated build prerequisites. Run `muddle.bat` from the repository root; the intended artifact is `build/AvatarUI.mpackage`.

The root `README.md` is still largely Muddler's generic starter README and should eventually be replaced with package-specific installation and usage documentation. The root `mfile` identifies package `AvatarUI`, version `1.0.0`, author `Syndran`, and enables `.output` generation. The root `.gitignore` excludes `build/` and `.output`.

## Source map

There are 21 Lua files plus one `scripts.json`:

| Area | Files | Responsibility |
| --- | --- | --- |
| Core | `AvatarUI_-_Core.lua` | Creates/reuses the global `avatarUI` namespace and framework registries/config state; provides debug logging, initialization and panel background layering. |
| Persistence | `AvatarUI_-_Persistence.lua` | Default configuration, schema-tolerant restoration and saving to `<Mudlet home>/avatarui_config.lua`. Persists panels, module enabled states, theme, chat mode and typography. |
| Themes | `Themes_-_*.lua` (Arcane, Default, Necromancer, Obsidian, Sovereign, Tempest, Venom) | Register named theme tables containing CSS-like Geyser styles. Theme identifiers are capitalized. |
| Theme Manager | `AvatarUI_-_Theme_Manager.lua` | Theme lookup/application, styled-widget tracking/refresh, typography roles, font and size controls. |
| Module Manager | `AvatarUI_-_Module_Manager.lua` | Module metadata defaults/validation, registration, enable/disable lifecycle, refresh and listing. Modules self-register. |
| Panel Manager | `AvatarUI_-_Panel_Manager.lua` | Panel creation/configuration, Geyser backgrounds, panel dimensions/state and module assignments. |
| Layout Manager | `AvatarUI_-_Layout_Manager.lua` | Allocates screen borders and module rectangles, distributes module sizes, refreshes layouts and reacts to window resize events. |
| Components | `AvatarUI_-_Gauge.lua` | Shared Geyser gauge creation, value/text/geometry/style management and cleanup. |
| Components | `AvatarUI_-_Configuration_Panel.lua` | Interactive configuration UI for modules, panel state/sizes, assignments, theme selection and typography. |
| Modules | `AvatarUI_-_Vitals_Module.lua` | Character status, vitals and six gauges from `gmcp.Char.Status`/`gmcp.Char.Vitals`. |
| Modules | `AvatarUI_-_Group_Module.lua` | Group member rows and health/mana gauges from `gmcp.Char.Group.List`; polls for group data. |
| Modules | `AvatarUI_-_Affects_Module.lua` | Tracks configured affects from character status; requests skill groups and filters skill-dependent affects. |
| Modules | `AvatarUI_-_Chat_Module.lua` | Public/group/buddy chat consoles, tabbed/stacked views, temporary regex capture triggers. |
| Modules | `AvatarUI_-_Color_Module.lua` | Nonvisual Colorizer module that creates temporary triggers to color game output. |
| Bootstrap | `AvatarUI_-_Bootstrap.lua` | Loads persisted state, initializes theme and panels, restores assignments/enabled modules, applies layout, then marks framework started. |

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

Muddler 1.1.0's documented script schema takes an array of script objects. An object includes `name`, optional `isActive`, optional `eventHandlerList`, and optional `script`; if `script` is omitted, Muddler reads the corresponding same-directory Lua file with spaces represented as underscores. The project keeps one script group and one `scripts.json` beside all 21 Lua files. Its array is the explicit load order. `eventHandlerList` declares Mudlet events for a script; it does not set load order.

An earlier build had all 21 Lua files in filtered output, but an empty root `scripts.json`, and therefore emitted an empty `AvatarUI` ScriptGroup. The source filenames initially contained spaces, which Muddler did not match to the JSON `name`; a local probe confirmed that it resolves the filename by replacing spaces in `name` with underscores. The Lua files now use underscore filenames and are colocated with the single root `scripts.json`; their contents are unchanged.

With one group, the single ordered array controls the sibling script sequence and avoids the earlier cross-folder ordering problem. The current array follows Core, Persistence, Themes, Theme Manager, Module Manager, Modules, Panel Manager, Layout Manager, Gauge, Configuration Panel and Bootstrap. Themes and modules each have an explicit internal order. Verify every build by comparing the emitted `<Script>` order and checking that each script body is nonempty.

## Design decisions to preserve

- Keep module enablement independent and preserve each module's initialize/refresh/shutdown lifecycle.
- Keep panel assignment constraints and per-module sizing/layout metadata; do not assume every module supports every panel.
- Preserve theme names, style keys, CSS-like palettes, typography roles and persisted user overrides.
- Keep saved configuration under Mudlet's home directory, not in the source tree or package output.
- Keep game-specific parsing and GMCP handling localized to modules.
- Avoid changing filenames or replacing functional scripts for stylistic reasons.

## Outstanding issues and review items

1. **Script filename convention:** Lua basenames use underscores to match Muddler's name-to-file convention. Keep JSON names and Lua basenames synchronized.
3. **Theme key casing:** persisted defaults use `theme = "default"`, while theme tables are keyed by capitalized names (`Default`, etc.) and lookup is case-sensitive. Bootstrap can therefore request a nonexistent lowercase key. Confirm and resolve consistently without dropping support for existing saved values.
4. **Module defaults:** `getDefaultConfig()` does not enable any modules; Bootstrap sets a module to enabled only when its persisted setting is exactly `true`. Confirm whether first-run defaults should remain an empty UI or select modules.
5. **Module-specific persistence:** Colorizer writes `config.colorizer.intensity`, but the persistence load/save path explicitly handles only selected sections, so this setting may not survive a restart. Review desired compatibility before altering persistence.
6. **Configuration panel height:** it starts with a fixed 800-pixel layout and later resizes to content; verify it on smaller Mudlet windows.
7. **Documentation:** replace the generic starter README with actual AvatarUI build/install/configuration guidance.
8. **Runtime validation:** exercise install/reload, startup, module enable/disable, resize, theme selection, persistence and Avatar GMCP events in Mudlet 5.1.0. A package build alone cannot validate those behaviors.

## References

- Muddler 1.1.0 Scripts schema: <https://github.com/demonnic/muddler/wiki/Scripts>
- Muddler usage and directory conventions: <https://github.com/demonnic/muddler/wiki/Usage>
- Muddler 1.1.0 release (watch option; release tag): <https://github.com/demonnic/muddler/releases/tag/1.1.0>
- Project repository: <https://github.com/syndran/AvatarUI>
