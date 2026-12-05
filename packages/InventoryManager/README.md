# Inventory Manager

Optional AvatarUI extension package for inventory tracking.

Run `invscan` in game to capture the current character's inventory and the
contents of accessible containers. It requests one GMCP list at a time. Nested
containers are temporarily retrieved to inventory before their contents are
requested, then put back into their parent and checked before the scan moves on.
The database snapshot is replaced only after every container responds and all
temporary moves are restored.

If a container is too full for the MUD to return a usable GMCP item list, that
scan is reported as incomplete and the previous saved snapshot is retained.
The scanner skips the legacy-excluded small wooden lockbox, duplicate-named
nested containers (to avoid retrieving the wrong one), and containers beyond
the nesting limit. Keep the game window available while the scan runs; it uses
the commands `get <container> from <parent>` and `put <container> in <parent>`.

Use `invitems` to display the saved inventory for the current character and
`invfind <text>` to search saved item names across characters. The Inventory
button in the Utilities dock opens a panel with Scan and List buttons, a search
field and Search button, and a scrollable output area for results and progress.

This package declares AvatarUI as a dependency and stores its table in the
shared database under the `inventory_manager_` namespace.

Build from this directory with the repository's `muddle.bat`.
