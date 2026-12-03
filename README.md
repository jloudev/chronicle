# Chronicle

*An automatic adventure diary for World of Warcraft: Forever.*

Chronicle quietly notes the memorable moments of your journey and writes them up as a storybook,
one chapter per play session. Open it with `/chronicle` and read back your adventures as
lightly humorous prose instead of a combat log.

> Built for **WoW: Forever** (the Classic-era "Classic+" client: original Azeroth, level cap 60).
> It uses Classic-compatible APIs only, and every optional system is checked before use, so
> anything the client lacks is skipped rather than raising an error.

## Install

1. Download or clone this repository.
2. Copy the **`Chronicle`** folder (the one containing `Chronicle.toc`) into your AddOns folder.
   For Forever this is the AddOns folder of the Forever client install, e.g.
   `World of Warcraft/_forever_/Interface/AddOns/`. The exact client folder name may differ on your
   machine; it's the folder next to `Wow.exe` for the Forever client.
   You should end up with `.../Interface/AddOns/Chronicle/Chronicle.toc`.
3. Restart the game (or `/reload` if it was already running), and make sure **Chronicle** is ticked in
   the AddOns list on the character select screen.

### Interface version

`Chronicle.toc` declares `## Interface: 16001`, the value community sources report for Forever
(build 1.60.1). If the game lists Chronicle as *out of date*, check your client's number with:

```
/dump select(4, GetBuildInfo())
```

and put that number on the `## Interface:` line of `Chronicle.toc` (or tick *Load out of date AddOns*).

## Commands

| Command | What it does |
| --- | --- |
| `/chronicle` (or `/chron`) | Open or close the storybook |
| `/chronicle latest` | Open the book at the current chapter |
| `/chronicle help` | List commands |
| `/diary <text>` | Write your own line into the current chapter, e.g. `/diary Hogger cheated.` |

In the book: **Prev / Next** turn the page (the mouse wheel works too), **Contents** jumps to the
table of contents, **Latest** jumps to the newest chapter. Drag the book to move it; Escape closes it.

## What gets recorded

Everything is saved per character in `ChronicleDB` (`WTF/Account/<account>/SavedVariables/Chronicle.lua`),
with real time, in-game time, zone, subzone and your level.

| Moment | How it's detected |
| --- | --- |
| First visit to a zone | `ZONE_CHANGED_NEW_AREA` / `PLAYER_ENTERING_WORLD`, once per zone name |
| Level up | `PLAYER_LEVEL_UP` (10, 20, … and the level cap get special lines) |
| Death | `PLAYER_DEAD`. The killer (or falling, drowning, lava…) comes from the last damage you took in the combat log within 10 seconds. If the combat log isn't available, the death is still recorded without a culprit. |
| Rare-or-better loot | `CHAT_MSG_LOOT`, your own loot, items you receive and items you create, quality Rare (blue) or above |
| Achievements | `ACHIEVEMENT_EARNED`, **only if the client has achievements** (Classic-era clients usually don't; then nothing happens) |
| New mounts and pets | Uses the mount/pet journal or companion spellbook if the client has one. Otherwise falls back to spotting a mount or companion-pet *item* arriving in your bags. |
| First time grouping with someone | `GROUP_ROSTER_UPDATE`, once per player, people who join together are written up as one entry |
| Your own notes | `/diary <text>` |

### Chapters

A chapter is one play session, from login to logout. A `/reload` (or relogging within ~20 seconds)
continues the same chapter. Sessions where nothing happened are dropped so the book has no blank pages.

Each chapter gets a title based on what dominated it: lots of deaths gives something like
*"A Day of Humbling Lessons"*, a pile of loot gives *"Treasures of Westfall"*, and a varied session gives
*"Adventures, Assorted"*. A tally of the chapter's moments is written in the margin at the end.

### Notes

- On a character that already existed before you installed Chronicle, the first visit to each zone
  after installing counts as a "first visit", because Chronicle can't know where you'd been before.
- Mounts and pets you already own are not announced. Only new ones are.

## Files

```
Chronicle/
  Chronicle.toc   addon manifest
  Core.lua        saved data, sessions/chapters, slash commands
  Narrator.lua    sentence and chapter-title templates
  Events.lua      game event capture
  UI.lua          the parchment book frame
```
