# RageKow's Lazy Addon

A chat organizer and solo Hunter leveling helper for English WoW Forever clients (interface 16001). Version 0.2.0-beta1 has passed simulated Lua tests. Live client testing is still pending.

## Leveling beta

The movable panel opens for Hunters. Drag it by the background. **Skip** ignores a quest until Reset or the next reload. **X** hides the panel.

- `/lazy guide` opens the panel and offers to enable Questie when it is disabled. Accepting reloads the UI. Use `/lazy guide log` to show the panel without the prompt.
- `/lazy guide off` hides the guide and stops its updates. `/lazy guide reset` clears skipped quests.
- **LOG** shows an active quest and unfinished objective using the game alone. Returns come first. Without locations the guide cannot tell which quest is closest.
- **LOCAL** uses existing Questie map pins for nearby pickups, objectives and returns. Distances are straight lines. Directions are relative to the character. Movement of 25 yards triggers a new ranking. Quest events refresh the list, with a two-second minimum scan interval.
- Nearby clusters and hand-ins are favored. The guide skips known group objectives and quests more than two levels up, except hand-ins. It cannot see terrain, patrols or unmarked elite enemies.
- The bottom line shows current Beast Mastery / Marksmanship / Survival totals and a suggested next rank. The plan favors pet support and movement, keeps an existing Endurance Training or Deadly Aspects opener, and aims for 35/16/0 with ordinary points. Check the live tree for prerequisites and changes. No points are spent.

This is a local suggestion list, not a complete 1–60 itinerary. The optional adapter reads internal Questie 12.23.1 pin fields, which can change. No quest database, commercial route data or other addon code is bundled. No BoF installation is needed. Talent references include [StatRat](https://statrat.info/classes/hunter/levelling/) and [WoW Handbook](https://wowhandbook.com/classes/hunter/leveling/).

## Install

1. [Download the ZIP](https://github.com/joeproit/RageKowLazyAddon/archive/refs/heads/preview/lazy-level.zip) and extract it.
2. Rename the extracted folder from `RageKowLazyAddon-preview-lazy-level` to `RageKowLazyAddon`.
3. Put it in `World of Warcraft/_forever_/Interface/AddOns/`. The file `RageKowLazyAddon.toc` should be directly inside the renamed folder.
4. Restart WoW and enable **RageKow's Lazy Addon** in the AddOns list. Log in with any character to start.

## What changes

| Tab | Messages |
| --- | --- |
| General | Keeps local conversation, quests, loot and system messages. General is gold and LocalDefense is coral. |
| Social | Guild, officer, party, instance chat and whispers |
| Public | Trade in cyan, LookingForGroup in green and World in violet |

The addon requests channels at login. Trade is city-only. World is community-run and availability varies. Other tabs, including Combat Log, are left alone. If Social or Public already exists, the new tab uses an RK prefix. Two free chat windows are required.

Whispers switch to inline display across the account. Other characters with the addon active will apply that preference again at login. Chat colors follow channel numbers. Avoid renaming the two managed tabs before undoing setup.

## Commands

- `/lazy` lists the current channel numbers and setup status. Use the displayed number followed by a space to talk in that channel.
- `/lazy setup` reapplies the layout or enables it after undo.
- `/lazy undo` closes the managed tabs, restores saved routing, colors and whisper mode, and disables automatic setup for this character. Run it before uninstalling on each configured character. Any edits you made inside the managed tabs will be lost.
- `/rklazy` works if another addon uses `/lazy`.

## Tests

For leveling run `pandoc lua test-guide.lua`. For chat run `pandoc lua test-chat.lua` or `lua test-chat.lua`. The harness exercises combat deferral, tab reuse, city channel changes, login, routing and undo.
