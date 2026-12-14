# Modpack content convention

A user message prefaced `MODPACK: [name]` assigns that requested content to the named modpack (case insensitive). Register its stable ID in `vr-baseplate/modpacks/registry.gd` CONTENT and gate all acquisition paths and debug catalog entries using the active run pack set. Unprefixed content stays vanilla. Vanilla+ Curses is initially empty and disabled by default. The selection is locked once Begin Game is chosen. Do not move existing vanilla content into a pack without explicit instruction.
