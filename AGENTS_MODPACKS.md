# Modpack content convention

A user message prefaced `MODPACK: [name]` assigns that requested content to the named modpack (case insensitive). Register its stable ID in `vr-baseplate/modpacks/registry.gd` CONTENT and gate all acquisition paths and debug catalog entries using the active run pack set. Unprefixed content stays vanilla. Extreme Difficulty is disabled by default. The selection is locked once Begin Game is chosen. Do not move existing vanilla content into a pack without explicit instruction.

When these enemies are introduced, apply the following only on Extreme Difficulty.

- Razorbloom kills in 10 seconds instead of 15.
- Voidbreaker materializes an extra volley like Blade Bombardment.

Casual Mode and Extreme Difficulty are mutually exclusive. Both default to off.
When implementing Voidbreaker, Casual materializes one sword instead of two.
Scrapmaw uses 30–40 seconds on Casual and 20–30 otherwise. Extreme adds a one-second aimed warning on departure. Voidbreaker must share the Scrapmaw attack lock with Sigil and Voidbound ICBM when added.
