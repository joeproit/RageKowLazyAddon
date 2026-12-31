# RageKow's Lazy Addon

Automatic chat setup for English World of Warcraft Forever clients (interface 16001). Version 0.1.0 is a preview. The Lua tests use a simulated chat UI. Live client testing is still pending.

## Install

1. [Download the ZIP](https://github.com/joeproit/RageKowLazyAddon/archive/refs/heads/main.zip) and extract it.
2. Rename the extracted folder from `RageKowLazyAddon-main` to `RageKowLazyAddon`.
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

From the addon folder run `pandoc lua test-chat.lua` or `lua test-chat.lua`. The harness exercises combat deferral, tab reuse, city channel changes, login, routing and undo.
