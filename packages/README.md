# AvatarUI extension packages

Each subdirectory is an independent Muddler project with its own `mfile`,
`src/`, and `build/` output. Build a package by running `muddle.bat` from that
project directory. The main AvatarUI project only scans the root `src/` tree,
so extension packages remain separate from `build/AvatarUI.mpackage`.

## Shared database API

AvatarUI provides one Mudlet database per profile through
`avatarUI.database`. Optional packages should register only their own
namespaced tables, using a lowercase owner identifier and the same prefix for
each table name:

```lua
local ok, databaseOrError = avatarUI.database.registerPackage(
    "inventory_manager",
    {
        inventory_manager_example = {
            id = 0,
            value = ""
        }
    }
)

if not ok then
    error(databaseOrError)
end

local exampleTable = avatarUI.database.getTable(
    "inventory_manager",
    "inventory_manager_example"
)
```

Schemas use Mudlet's `db:create()` format. Registration creates missing
tables and applies additive schema updates. Packages should not alter tables
owned by another package. Use `avatarUI.database.getDatabase()` when the
Mudlet database handle itself is needed.

## Shared Utilities dock

AvatarUI includes an always-visible Utilities dock with Setup and Config
buttons. An extension can register a button that opens its own UI:

```lua
avatarUI.registerUtilityButton(
    "inventory_manager",
    "Inventory",
    function()
        inventoryManager.openPanel()
    end
)
```

Button keys may contain letters, numbers, underscores, or hyphens. A package
can remove its button with `avatarUI.unregisterUtilityButton(key)` when it is
unloaded.
