# Inventory Manager

Optional AvatarUI extension package for inventory tracking.

Run `invscan` in game to capture the current character's inventory and the
contents of accessible containers. It requests one GMCP list at a time. Nested
containers are temporarily retrieved to inventory before their contents are
requested, then put back into their parent and checked before the scan moves on.

Container movement commands use GMCP item IDs rather than item or container
names. If a container fails or is too full for the MUD to return a usable GMCP
list, scanning continues where possible and saves the items that were captured.
Each scan replaces that character's previous snapshot with its collected
results, including a partial or empty result if the initial inventory request
fails.
The scanner identifies containers by their GMCP item IDs, so it scans
duplicate-named containers independently. It skips the legacy-excluded small
wooden lockbox and containers beyond the nesting limit. Keep the game window
available while the scan runs; it uses the commands
`get <item ID> <container ID>` and `put <item ID> <container ID>`.

Use `invitems` to display the saved inventory for the current character and
`invfind <text>` to search saved item names across characters. The Inventory
button in the Utilities dock opens a styled panel with Scan and List buttons,
cross-character search, grouped item counts, per-character locations, and
scrollable one-click filters for each stored item type.

This package declares AvatarUI as a dependency and stores its table in the
shared database under the `inventory_manager_` namespace.

Build from this directory with the repository's `muddle.bat`.
