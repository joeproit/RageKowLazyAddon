# RageKow's Lazy Addon

**WoW Forever · 0.3.0-beta1 · Interface 16001 · English client**

A solo leveling guide and Hunter combat helper for WoW Forever. Lazy tracks your next objective, uses Questie pins to guide you between stops and points you back to your body after a death.

**Hunter skill chaining** uses one optional macro. Press the same key repeatedly to send your pet, keep Auto Shot running and cycle through the shots you’ve learned. The macro updates as you train new abilities.

Between pulls, Lazy watches pet health, ammo and bag space, handles repairs and gray-item sales, and keeps guild chat separate from public channels.

[Download the main branch ZIP](https://github.com/joeproit/RageKowLazyAddon/archive/refs/heads/main.zip) · [Install](#install) · [Quest guide](#quest-guide) · [Hunter combat](#hunter-combat) · [Troubleshooting](#troubleshooting) · [Uninstall](#uninstall)

> [!IMPORTANT]
> **Repairs and gray-item sales start enabled.** Open `/lazy settings` before your first vendor visit if you collect gray equipment or want to save gold. Hold **Shift** while opening a merchant to skip both actions for that visit.

## What’s included

| Feature | What you get in game |
| --- | --- |
| [Quest guide](#quest-guide) | A movable tracker with progress, quest locking and skips. Questie adds nearby pickups, objectives and turn-ins with a directional arrow, distance and coordinates. |
| [Hunter skill chaining](#hunter-combat) | One button for pet attack, Auto Shot and a sequence that adapts to Serpent Sting, Arcane Shot and Summon Hawk as you learn them. |
| [Navigation fixes](#when-a-marker-points-at-the-wrong-place) | Reject a bad pin, save a cave entrance or use the built-in Frostmane Hold route. |
| [Corpse recovery](#corpse-recovery) | After you release spirit, the compass points back to your body when coordinates are available. Quest guidance resumes on revival. |
| [Supplies and vendors](#supplies-and-vendors) | Bag space and trainer notices, automatic repairs and gray-item sales. Hunters also get pet, ammo, range and aggro alerts. |
| [Chat](#chat) | General, Social, Guild and Public tabs, color-coded channels and a command to undo the layout. |

Start with `/lazy settings` to adjust alerts, vendor actions, guide size and opacity. Use `/lazy guide log` to try the tracker without Questie.

## Install

1. Exit WoW. Download and extract the ZIP above.
2. Rename the extracted `RageKowLazyAddon-main` directory to `RageKowLazyAddon`.
3. Move it into `World of Warcraft/_forever_/Interface/AddOns/`. Check that the manifest is at `Interface/AddOns/RageKowLazyAddon/RageKowLazyAddon.toc` with no extra folder in between.
4. Enable **RageKow's Lazy Addon** at character selection. Enable **Questie** too for nearby quest locations.
5. Log in, run `/lazy settings` and adjust the defaults. Type `/lazy status` to check supplies.

**Updating an existing install?** Replace the addon files with WoW closed. Keep the character's SavedVariables. A full client restart picks up new files in the manifest. If you use Git, update your checkout instead of dropping the ZIP over it.

### What you need

| Feature | Requirements |
| --- | --- |
| Chat, vendors and settings | Base addon. Chat setup runs automatically on English clients. |
| Quest log and corpse compass | Base addon with the guide open. Location quality depends on the map data WoW provides. |
| Local quest compass and pickups | Questie with quest pins enabled. The adapter uses internal fields from Questie 12.23.1. |
| Hunter guidance | Hunter character. Pet happiness depends on client support. |
| One-button combat | Existing character macro named `RK Spam Shot` with the exact starting text given below. |

No BoF guide pack is required. Lazy does not bundle a quest database or a scripted 1–60 route. The guide opens automatically for Hunters. Type `/lazy guide log` on another class to open it without a Questie prompt.

## Quick controls

| I want to… | Action |
| --- | --- |
| Open the control panel | `/lazy settings` |
| Check ammo, pet and bag space | `/lazy status` |
| Show the guide | `/lazy guide` |
| Keep the current quest selected | Right-click the guide background |
| Ignore one bad spawn | `/lazy guide reject` |
| Hide the guide and compass | **X** or `/lazy guide off` |
| Recover a misplaced guide or arrow | `/lazy guide home` |
| See chat channel numbers | `/lazy` |
| Jump to Guild | `/lazy guild` |
| Inspect the macro on key 4 | `/lazy combat` |

Use `/rklazy` in place of `/lazy` if another addon claims the command.

## Quest guide

The large line names your current quest. The next line shows the target or NPC, with progress when available. The compass points relative to the direction your character faces. The panel shows straight-line yards and map coordinates. A check within eight yards means you reached a pin. The quest log decides when you get credit.

With Questie loaded, Lazy ranks pickups, active objectives and turn-ins on your current map. It considers distance, nearby stops, quest level and your previous target. It skips known group objectives, quests more than two levels above you and pickups more than five levels below you. Turn-ins remain eligible. A nearby suggestion can be within 120 yards of your destination. Without usable pins, Lazy falls back to the quest log and hides the directional arrow.

Drag the panel and compass separately. **Nav** toggles the arrow. **–** collapses the lower rows. **Skip** sets aside the whole quest until you undo, reset or reload. **Undo** restores the latest skip.

| Command after `/lazy guide` | Effect |
| --- | --- |
| `log` | Open without asking to enable Questie. Available map pins still work. |
| `lock` / `unlock` | Keep the current quest through reranking or return to automatic selection. A lock waits when the quest has no eligible local pin. |
| `reject` / `restore` | Remember a bad coordinate for this map, quest and step, or clear **all** rejected pins. |
| `entrance` / `forget` | Save your current position as the selected objective's cave entrance, or remove that entrance. |
| `frost` | Prioritize Frostmane Hold in Dun Morogh while it is in your log. |
| `reset` | Clear the quest lock and session skips. Saved entrances and rejected pins remain. |
| `compact` / `arrow` | Toggle the lower rows or floating compass. |
| `home` / `off` | Reset both positions or hide the guide. |

### When a marker points at the wrong place

For a bad outdoor spawn, use `/lazy guide reject`. To record an entrance, stand at the cave mouth with the relevant objective selected and use `/lazy guide entrance`. On a later approach, lock that quest. Lazy leads you to the saved entrance first and switches to the objective within 15 yards.

**Frostmane Hold** has a built-in exception. Use `/lazy guide frost` to approach the cave near **24, 50**, then follow the left passages toward **21.2, 54** underground. The counter tracks the five Headhunters. You also need exploration credit before turning in to Senir Whitebeard. The arrow cannot distinguish a hillside from the tunnel below it.

Dun Morogh also has situational hints for hearthing to Kharanos and heading east to Loch Modan. These appear only when their conditions are met. Lazy never uses the Hearthstone for you.

### Corpse recovery

Death pauses quest routing. Release spirit to follow your corpse marker. If WoW temporarily loses the marker, Lazy can show an approximate same-map death position recorded this session. Without usable coordinates the arrow hides. **Body in range** follows the game's range event. You still control resurrection. Quest navigation resumes when you revive.

## Supplies and vendors

Open `/lazy settings` to toggle features and adjust the following values per character.

| Setting | Default | Range |
| --- | ---: | ---: |
| Low ammunition | 100 | 25–500 |
| Free general bag slots | 3 | 0–12 |
| Low pet health | 35% | 10–85% |
| Guide and compass scale | 100% | 75–140% |
| Panel opacity | 100% | 45–100% |

The full guide shows a supply line. Compact mode hides it. Lock positions to prevent accidental dragging. Pet notices cover missing, dead, injured and less-than-happy pets when the client supplies that data. The range hint reacts to the game's too-close error. The aggro hint checks whether your hostile target is attacking you. Opening a trainer can print available skills. Lazy does not buy training or ammunition, feed your pet or cast healing spells.

- **Repair** uses personal gold only when you can afford the full repair. It never requests guild funds.
- **Sell** checks for gray quality, positive value, locks and quest flags. Gray equipment can qualify. Lazy attempts up to 12 stacks per visit and rechecks each slot before selling. Further sales can displace older buyback items.
- **AutoGear** takes precedence when its own repair or gray-sale option is enabled. Shift bypasses Lazy's vendor actions only. Check other vendor addons separately.

## Hunter combat

This optional feature updates one existing character macro in place. If you never create it, the rest of Lazy works independently.

1. Open `/macro` and create a **character-specific** macro named `RK Spam Shot`. Use the question-mark icon.
2. Paste the exact three lines below. Lazy checks this starting text to avoid overwriting custom macros.
3. Put it on main bar page 1, slot 4, with **4** bound to Action Button 4. Run `/lazy combat setup` out of combat.

```text
#showtooltip [mod:shift] Arcane Shot; [mod:ctrl] Serpent Sting; Auto Shot
/cast [harm,nodead] !Auto Shot
/cast [mod:shift,harm,nodead] Arcane Shot; [mod:ctrl,harm,nodead] Serpent Sting
```

After setup, select a hostile target and press **4** repeatedly. The macro sends your pet and keeps Auto Shot active. With both shots learned, the sequence is Serpent Sting followed by three Arcane Shots. Summon Hawk replaces the first Arcane Shot once learned. Each successful cast advances the sequence. Cooldowns can stall it. Changing targets or leaving combat resets it.

Lazy checks your actual spellbook at login and after spell changes. It defers edits during combat. The managed sequence replaces the original Shift and Ctrl actions everywhere that macro is used. Hunter's Mark, melee attacks and area damage stay separate.

| Command | Effect |
| --- | --- |
| `/lazy combat` | Print the binding, slot, management state and macro text. |
| `/lazy combat setup` | Enable refreshes and check the spellbook again. |
| `/lazy combat undo` | Restore the saved original and disable refreshes. Custom changes are preserved. |

**Talent suggestions are inactive in 0.3.0-beta1.** The repository includes a Beast Mastery leveling plan in [Hunter.lua](Hunter.lua), but the [addon manifest](RageKowLazyAddon.toc) leaves that file out. The guide shows pet information in that row. You choose and spend your own talent points.

## Chat

| Tab | Messages |
| --- | --- |
| General | Local chat, loot, quests and system messages. General is gold and LocalDefense is coral. |
| Social | Party, instance chat and whispers. |
| Guild | Guild and officer chat. Use `/g` to speak to the guild. |
| Public | Trade in cyan, LookingForGroup in green and World in violet. |

A fresh setup needs three available tabs. Existing names get an `RK` prefix on the new tabs. If Guild cannot be created, guild and officer messages stay in Social. Combat Log stays separate. Trade is city-only and World availability varies. Use `/lazy` to see current channel numbers, then type the number as a slash command followed by a space.

**Whispers switch to inline display account-wide.** Other characters with automatic setup active can reapply that preference. Keep the managed tab names unchanged so undo can identify them. Use `/lazy setup` to reapply chat routing or `/lazy undo` to restore saved routing, colors and whisper mode for the configured layout.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Addon missing or a new command fails | Check for a nested folder, verify the manifest and restart the client. |
| Guide has no arrow | Turn on **Nav**, enable Questie and check for local pins. Try `/lazy guide unlock` or `/lazy guide restore`. |
| Quest changes while running | Right-click the background to lock it. Use **Skip** to move on. |
| Key 4 still only uses Auto Shot | Run `/lazy combat`. Check the character macro, page, binding and learned shots. |
| A quest repeatedly accepts and abandons | Check Questie's **Auto** options for a conflict between auto-accept and breadcrumb protection. Complete the breadcrumb first if you want both quests. |
| Vendor actions do nothing | Check Shift, combat, cursor, available funds, the buy tab, AutoGear and Lazy's settings. Items without usable data may be skipped. |

## Uninstall

Before disabling Lazy, run `/lazy combat undo` if you used the macro, then `/lazy undo` on each configured character. Chat undo closes the managed tabs, including edits made inside them. It does not reverse purchases, repairs or sales. Disable the addon and exit WoW before removing its folder.

WoW stores the shared whisper preference backup in `RageKowLazyAccount`. Character settings use `RageKowLazyDB`, `RageKowGuideDB`, `RageKowCombatDB` and `RageKowMaintenanceDB`. These live in WoW's SavedVariables outside the addon directory.

## Development and tests

Run these from the addon folder with Pandoc's Lua runtime. The test files are excluded from the game manifest.

```sh
pandoc lua test-chat.lua
pandoc lua test-guide.lua
pandoc lua test-combat.lua
pandoc lua test-maintenance.lua
```

The suites simulate chat migration, combat deferral, quest selection, recovery, spellbook changes, vendor safeguards and settings. They cannot validate all live API behavior. The beta has had an initial in-game smoke test. Coverage across zones, classes and client builds is still limited.
