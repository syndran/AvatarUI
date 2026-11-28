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
