# AvatarUI development instructions

- The Mudlet package project is in `AvatarUI/`; its source of truth is `AvatarUI/src/scripts/AvatarUI/`. Treat generated files under `AvatarUI/build/` as disposable output.
- Read `AvatarUI/docs/PROJECT_CONTEXT.md` before changing code. Keep the existing module architecture, APIs, themes and typography behavior intact unless the task requires a change.
- Preserve Mudlet 5.1.0 compatibility. AvatarUI uses Lua, Geyser and Mudlet GMCP/event APIs; do not add dependencies without a clear need.
- Do not invent missing behavior or reformat working scripts wholesale. Keep existing Lua filenames unless a concrete build or runtime requirement justifies moving/renaming them.
- Modules should remain independently enabled/configurable and observe their panel constraints and declared data needs.
- Build from `AvatarUI/` with `muddle.bat`; intended package output is `AvatarUI/build/AvatarUI.mpackage`. Inspect the generated XML to verify scripts were registered; a successful Muddler exit alone does not establish that.
- Use the documented Muddler 1.1.0 `scripts.json` conventions: script entries are declared in an ordered JSON array; each entry's `name` identifies the Mudlet script, and an omitted `script` value loads the matching Lua file from that same directory. A Lua file copied into `build/filtered` is not thereby registered.
- Test runtime behavior in Mudlet 5.1.0 with the Avatar MUD GMCP environment where relevant. Do not claim runtime validation from a package build alone.
- Update `AvatarUI/docs/DEVELOPMENT_LOG.md` when a substantive project change is completed.
