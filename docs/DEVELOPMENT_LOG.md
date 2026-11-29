# Development log

## 2026-11-28 — Repository onboarding

### History observed

- AvatarUI began as a Muddler-generated project skeleton and was populated with a modular Mudlet UI for Avatar MUD.
- The source tree now has 21 Lua files covering the framework core, persistence, seven themes, four managers, two shared components, five modules and startup bootstrap.
- The package metadata is version `1.0.0`; Muddler's `.output` points to `/build/AvatarUI.mpackage`.
- At the inspected state, `scripts.json` had been reduced to an empty array. Muddler's filtered output included all Lua source files, while the generated XML contained only an empty `AvatarUI` ScriptGroup. The current generated `.mpackage` is 1,555 bytes.

### Current status

- Read the source scripts and project metadata; documented architecture and onboarding instructions.
- Verified the Muddler 1.1.0 Scripts and Usage conventions against the project's official wiki and checked the 1.1.0 release tag.
- Diagnosis: source files are filtered/copied but are not registered as Mudlet script objects because there are no declarations in the `scripts.json` array. Muddler convention expects declarations beside their Lua files; nested script folders need their own `scripts.json` files.
- The official schema documents array order within a script list but no path or dependency/load-order key for scripts. Cross-group ordering needs a generated-XML validation and may require a deliberate layout strategy.
- No Lua source or Muddler configuration was modified. No build or Mudlet runtime test was run during this documentation task.

### Next work

1. Prepare the complete Muddler registration plan, including all 21 script objects and the required dependency order.
2. Apply only schema-supported registration/layout changes, keeping Lua filenames and behavior intact where possible.
3. Build with `muddle.bat`; inspect XML for all registered scripts and their order, not just the command exit status.
4. Install/reload in Mudlet 5.1.0 and verify startup against Avatar MUD GMCP.
5. Review the casing/default/persistence issues listed in `PROJECT_CONTEXT.md` as separate changes.

## 2026-11-28 — Script registration

- Added ordered `scripts.json` arrays at the AvatarUI scripts root and in Components, Core, Managers, Modules, Persistence and Themes.
- Renamed the 21 Lua basenames by replacing spaces with underscores, preserving their directory placement and file contents. A Muddler 1.1.0 probe confirmed its `name` to source-file mapping uses this convention.
- Built with the installed Muddler 1.1.0. The log reported a source file for every script and the XML contains 21 registered script nodes with nonempty script bodies.
- The generated XML group order is alphabetical by directory and does not match the required global order; Bootstrap is emitted before Themes. The JSON arrays order scripts within each group only. Global load order remains unresolved and requires a validated layout solution.
- No commit or push was made. Mudlet runtime behavior was not tested.

## 2026-11-29 — Ordered script group

- Moved all 21 Lua files into `src/scripts/AvatarUI/` beside a single root `scripts.json`; file contents and underscore-based names were preserved.
- Removed the six nested `scripts.json` files and their now-empty source folders.
- Ordered the root array as Core, Persistence, Themes, Theme Manager, Module Manager, Modules, Panel Manager, Layout Manager, Gauge, Configuration Panel, Bootstrap. Theme definitions and the five modules have explicit sub-order within their stages.
- The single script group allows the Muddler scripts array to specify the full sibling order rather than relying on nested folder order.
- Built with Muddler 1.1.0. The generated XML contains 21 script entries with nonempty code, and their names match the `scripts.json` array order exactly.
- No commit or push was made. Mudlet runtime behavior was not tested.

## 2026-11-29 — GUI Config alias

- Added the `GUI Config` alias using Muddler's `src/aliases/<package>/aliases.json` convention.
- The active alias matches `^avconfig$` and runs `lua avatarUI.toggleConfigPanel()`.
- Built the package and inspected the emitted alias XML. Mudlet runtime behavior was not tested.

## 2026-11-29 — Module-owned persistence

- Added optional `saveConfig()` and `loadConfig(saved)` hooks to the module contract. Persistence now stores and restores returned module data generically under `config.moduleData[<module name>]`.
- Moved Chat display mode and Colorizer intensity to their respective module hooks, retaining migration reads from their legacy `chat` and `colorizer` config sections.
- Updated project context with the module persistence contract. Build and runtime validation remain to be completed.
