# Inventory Sections development

## Checks

From the project root, run `python3 tools/package.py --check` with Python 3.9+ and LuaJIT. This compiles the five scripts, parses the two XML files, runs `tests/layout.lua` and `tests/rules.lua`, and verifies an in-memory ZIP. It needs no game files and writes nothing. Update `RUNTIME` in the packager when adding or removing game files.

Run the integration suite locally before publishing. Pass the GAMMA 0.9.5.1 CUSTOM directory containing `mods/`. The optional second argument is the installed folder name for Inventory Tetris or the older Pack Grid. Use the version you have installed.

```sh
GAMMA="/path/to/drive_c/GAMMA"
luajit tests/profile.lua "$GAMMA"
luajit tests/profile.lua "$GAMMA" "Inventory-Tetris-v0.18.0-alpha.7.5"
luajit tests/profile.lua "$GAMMA" "Pack-Grid-v0.15.0-alpha.4"
```

The profile suite loads installed inventory, sorting and Fast Transfer methods. It simulates windows, items, timers, save tables and MCM state. The FIUT warning, invalid icon and injected move failure are intentional. The optional tests verify hidden loot, Shift release on a revealed corpse and ordinary stash behavior. GitHub runners lack these third-party files.

## Packaging and releases

- **Local alpha.** Run `python3 tools/package.py` to write the next alpha to `../10_Artifacts/`. The number is the greater of the source alpha and one above the highest existing alpha ZIP. This mode updates the source version after writing the archive. Keep previous builds.
- **Release preview.** Run `python3 tools/package.py --release v1.0.0-alpha.6` to build `dist/Inventory-Sections-v1.0.0-alpha.6.zip`. Use the intended tag. This runs the same checks, stamps the log version inside the ZIP and leaves source files alone. Both modes refuse to overwrite a ZIP.
- **GitHub.** Commit the workflow and sources before tagging. Pushes and pull requests run the portable checks. Publishing a release or prerelease runs them on the tagged commit and attaches the verified ZIP. Saving a draft does nothing. Only the upload job has write access. An existing asset with the same name is preserved.

Use a version tag such as `v1.0.0` or `v1.0.0-beta.1`. Both package modes include `README.md`, the full [Inventory Sections License 1.0](LICENSE) in `LICENSE` and `gamedata/` at the ZIP root. The log adds its own leading `v`. The release tag does not change the save format. Alpha.6 uses the same version 1 preferences as alpha.5 and fixes Shift release on Inventory Tetris loot panes.

## In-game release checks

1. Install the ZIP with MO2. Pair Medical with another section, swap sides and check icons, highlights, tooltips and menus on both sides. Drag the pair and fold Medical.
2. Switch tabs and return to All. Check the first header position and the fold. Expand Medical, pin a medkit and transfer one bandage from a stack to a stash. Check both totals.
3. Hold Shift over one icon, pause, sweep to another icon and release. Only the selected items or stacks should move. Check that the gaps close after both keys are up, including at the bottom of a large stash and on both trade sides.
4. With Inventory Tetris, search a corpse before opening a stash. Check that hidden items stay hidden. Once revealed, repeat the Shift test. Open a stash and repeat.
5. Save in a separate slot and reload. Check the pair, order, folds and pins. Unpair from either side. Confirm pending offers still use GAMMA’s normal interface.

## Runtime boundaries

The layout module owns category identities, fallback ordering and 2D placement. Add kinds in its definition list. Keep category keys stable across releases. Equal sorting ranks do not merge groups. Each stack stays in one hit window. The top item determines the stack's section. Pinned cells are placed first. Smaller items can fill gaps only after the last pin. Folded groups contribute their totals and header height. Their cells and highlights stay outside the viewport so the native visibility flag remains available to other code.

The rules module saves a versioned table under `mdata.inventory_sections`. It stores the complete custom order, folds by bag ID, pin order, assignments by item section and an optional array of category pairs. Existing version 1 records without pairs still load. The first valid pair for each category wins. A clean layout omits the entry. Only values copied through validation enter or leave the active state. No object IDs, positions or controls persist.

The layout engine joins pairs before omitting empty sections. Movement operates on the joined blocks. Each column gets a local first-fit grid within its own bounds. The next row starts below the taller column. An absent partner releases the whole row. A six-unit gap and minimum column widths protect the hit regions. A pair that cannot fit is rendered as two normal sections.

GAMMA Fast Transfer tracks the last bag and slot index. Moving a different slot under a stationary cursor can trigger a second transfer. During a Shift sweep the planner reuses the previous header and cell rectangles for a shrinking set of cells and preserves the scroll height. It recomputes stack counts and weights from the current cells. The next update after both physical Shift keys are released packs the bag normally. Resets clear temporary gaps. Inventory Tetris and Pack Grid run their own updates for revealed loot. The first Shift sweep installs a release check for the active loot layout. Transfer functions stay untouched.

The controls module wraps `UIInventory.OnKeyboard` once for header mouse gestures on bound windows. Normal clicks pass through to the existing handler. Each inventory instance gets two additional item properties. Submenus open on the next bag update because the native list closes after dispatch. The object and bag are checked again before an item command runs. Canceling a header gesture consumes its pending release even if a tab changed underneath it.

The runtime attaches to individual open inventory containers. The original Update, Reset, Callback, scrolling and inventory refresh methods remain in the call chain. The scroll view gets the computed height. GAMMA checks the native row count separately for short bags, so the wrapper substitutes the visible row count only during that check and restores it on return or Lua error. No changes are made to the grid, native item areas, sort factory or object ownership.

Test the actual game after changing the UI. LuaJIT cannot test Luabind dispatch, texture rendering, engine clipping, input or third-party callback order.
