# Inventory Sections

Organize your backpack in **S.T.A.L.K.E.R. Anomaly** with collapsible sections. Put Medical next to Food & drink, pin bandages to the top, and see how much weight each section adds. The layout changes where icons appear. Your carrying capacity, stacks and item transfers still work as usual.

Built for **GAMMA 0.9.5.1**. English only. In-game verification is still pending.

> [!IMPORTANT]
> **Modpack authors need prior written permission from MichaelHochriegl/Dr_Cox1911.** This applies to the original mod and modified versions, including packs that download the mod during installation. See the [Inventory Sections License 1.0](LICENSE).

## Install or update

1. Under **Releases → Assets**, download the `Inventory-Sections-…zip` mod archive. Skip GitHub’s **Source code** downloads.
2. Close the game. Keep GAMMA’s usual inventory mods and SortingPlus settings.
3. In Mod Organizer 2, choose **Install a new mod from an archive** and select the ZIP. When updating, choose **Replace** or disable the old copy.
4. Enable Inventory Sections, start the game and open your backpack. Look for colored bars above your items. No special load order is required.

Under **MCM → Inventory Sections**, adjust header height, opacity, colors, counts and weights. You can also switch off header dragging, stash grouping or trade grouping independently. Close and reopen the inventory to refresh it.

## Arrange your backpack

| To do this | Use this control |
| --- | --- |
| Fold or open a section | Click its header. A `[+]` marks a folded section. |
| Fold or open several | Right-click a header → **Collapse visible sections** or **Expand all in this bag**. |
| Reorder sections | Drag a header onto another in the same bag. Drop elsewhere to cancel. You can also right-click to move up, down, first or last. |
| Put two sections side by side | Right-click a header → **Pair with another section...** and choose a second visible section. |
| Move or split a pair | Drag either header to move both. Right-click either one → **Swap pair sides** or **Unpair sections**. |
| Keep an item type at the top | Right-click an item in your regular backpack → **Pin type to section top**. A gold stripe marks pins. Choose **Unpin item type** to undo. |
| Change where an item appears | Right-click it in your regular backpack → **Change section for type...**. Choose a section, even an empty one, or **Automatic** to undo. |

**Folding and pinning do not protect items.** Take All and Put All still include eligible items in folded sections. Pinned items can still be transferred, sold or disassembled.

Each half of a pair folds separately. The earlier section starts on the left. If one side is empty, the other uses the full width. If both sides won’t fit, they stack vertically until there’s room again.

Pins and assignments apply to every item of that type, including future pickups. Changing a section leaves filter tabs unchanged. **Favorites**, **Junk** and **Carried magazines** take priority. Clear that status in the mod that set it to use your assignment again.

## Loot, trade and totals

- Your backpack is grouped during inventory, repair and looting. Ordinary stashes and both sides of trade stock also get sections. Equipment, pending offers, companion and corpse inventories keep their usual layout. Inventory Tetris can add sections to fully revealed loot.
- With **GAMMA Fast Transfer**, hold **Shift** and sweep over the icons you want. Gaps stay open so another item won’t slide under a stationary pointer. Release both Shift keys to close the gaps. Switching tabs, resizing or receiving items can refresh the layout.
- Headers total the items in the current filter, including folded items and individual stack members. Ammunition counts boxes. The icon shows rounds. A `-- kg` total means a weight was unavailable. Equipped items are outside the backpack total.

## Save, reset or remove

**Save your game to keep changes.** You can keep your existing character and layout when updating from alpha.5. Loading an older save restores its layout. Order, pairs, pins and assignments are shared across grouped inventories. The backpack, stashes, your trade stock and the trader’s stock each remember their own folds. All stashes share one set.

- To follow SortingPlus or the default order again, right-click a header → **Restore automatic order**. This keeps your pairs.
- To clear all layout preferences, right-click a header → **Reset Inventory Sections...**, confirm and save. MCM and SortingPlus settings stay intact.
- To uninstall, close the game and disable the mod in MO2. Reset and save first if you want to remove the preferences from that save.

## Troubleshooting

**No headers?** Check that only one copy is enabled, F.I.U.T. is off and **Enable inventory sections** is on. Large bags may take a moment while Inventory Antifreeze finishes. If only stashes are affected, check **Group stash contents**. When Looting Takes Time searches containers, those boxes keep their usual layout.

**Missing item options?** Open your backpack outside trade or looting. Check the current filter and expand folded sections. Special groups such as Favorites allow pinning but block reassignment.

**Still stuck?** Turn on **Log layout details** in MCM, reopen the window and look for `[Inventory Sections]` in the X-Ray log. Include the build number, window, filter, last action, resolution and a screenshot or relevant log lines in your report. For crashes, include the fatal error and Lua traceback.

## License

The [Inventory Sections License 1.0](LICENSE) allows private edits. If you share a copy, include the complete editable source, keep the original credits and distribute it under the same license. Mark modified versions clearly and describe your changes. Modpacks also require prior written permission.
