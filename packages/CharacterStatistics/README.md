# Character Statistics

Optional AvatarUI extension package for recording and comparing level gains.

The package captures level gains after Avatar MUD's level-up message and saves
character status in the shared AvatarUI database. The Character Statistics
button in AvatarUI's Utilities dock opens an averages panel with HP, MP,
movement, and practice gains grouped by race, class, or character.

The panel accepts `race [name]`, `class [name]`, `character [name]`, and `all`
in its input line. Bars scale within each metric; the panel shows up to the
twelve groups with the highest average HP gain. The `sublevel == 999` sentinel
advances `adjusted_level` from the character's highest stored value, so gains
after level 999 remain countable.

This package depends on AvatarUI and registers its own table through the shared
database service. Build it from this directory with `muddle.bat`.
