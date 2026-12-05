# Chronicle

*An automatic adventure diary for World of Warcraft: Forever.*

Chronicle quietly notes the memorable moments of your journey and writes them up as a storybook,
one chapter per play session. Open it with `/chronicle` and read back your adventures in an aged,
leather-bound journal, written in your character's own voice in (lightly comic) olde English:

> *14:41 — Upon the road I met Bob and Ann. Strangers became allies, at least until the spoils were divided.*
>
> *15:38 — Hogger and I fell to disputing in Westfall. Hogger carried the argument.*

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
| `/chronicle export` | Copy the whole book out as plain text (see below) |
| `/chronicle read` | Read the book aloud from the open page (`/chronicle hush` stops) |
| `/chronicle narrate on` / `off` | Speak each new moment aloud the instant it's recorded |
| `/chronicle book` | List your other characters' journals |
| `/chronicle book <name>` / `me` | Read another character's journal / go back to your own |
| `/chronicle epithet <title>` / `auto` / `none` | Set the title you're known by (it's earned automatically otherwise) |
| `/chronicle voices` | List the speech voices on your computer and show which one reads your book |
| `/chronicle voice <name>` | Choose a voice by part of its name, e.g. `/chronicle voice hazel` |
| `/chronicle voice auto` / `game` | Go back to automatic matching / use the game's own Text to Speech voice |
| `/chronicle voice slow` / `normal` / `fast` | How quickly the reader speaks |
| `/chronicle help` | List commands |
| `/diary <text>` | Write your own line into the current chapter, e.g. `/diary Hogger cheated.` |

In the book: **Turn back / Turn forth** turn the page (the mouse wheel works too), **Contents** jumps
to the table of contents, **Read aloud** reads from the open page (it becomes **Hush** while reading),
**Latest** jumps to the newest chapter, **Export** copies the book out.
Drag the book to move it; Escape or the **x** closes it.

## Reading aloud

Chronicle can read your journal back to you using the game's built-in text-to-speech, which speaks
with the voices installed on your computer. It's the same system the game uses for its own
"read chat aloud" accessibility option.

- Click **Read aloud** in the book (or type `/chronicle read`). It reads paragraph by paragraph from
  the page you're on and turns the pages itself to follow along. It skips the table of contents and the
  times. Click **Hush**, close the book, or type `/chronicle hush` to stop.
- `/chronicle narrate on` speaks each new moment as it happens ("I fell to Hogger. In fairness, Hogger
  had plainly been practicing."). Turn it off with `/chronicle narrate off`.
- **The voice is matched to your character.** Out of the voices installed on your computer, Chronicle picks
  one of the same sex as your character and in the same language as your game client. Among English
  voices it leans towards British ones, because olde English sounds best that way. A female Gnome gets
  Hazel, a male Orc gets George (on a typical Windows install with those voices). `/chronicle voices`
  shows what it picked and why, `/chronicle voice <name>` picks one yourself, and `/chronicle voice game`
  uses the voice from the game's Text to Speech options instead.
- **Better-sounding voices.** Chronicle prefers the newer, natural-sounding voices when you have them:
  - **Windows:** install the free [NaturalVoiceSAPIAdapter](https://github.com/gexgd0419/NaturalVoiceSAPIAdapter),
    which makes Windows' "Natural" voices available to games. Restart WoW afterwards.
  - **Mac:** System Settings → Accessibility → Spoken Content → System voice → Manage Voices, and
    download a **Premium** or **Enhanced** English voice (e.g. Daniel, Serena, Jamie). Restart WoW afterwards.
- Speed and volume come from the game's **Text to Speech** options, if your client has them.
  `/chronicle voice slow|normal|fast` sets Chronicle's own speed.
- **Plays nicely with [Spoken](https://github.com/rusty-key/spoken-wow).** If you have the Spoken addon
  (voiced quests, zones and books), Chronicle never talks over it. It waits while Spoken plays a line.
  If Spoken starts while Chronicle is mid-paragraph, Chronicle stops and says that paragraph again once
  Spoken is quiet.
- **No sound?** Your computer needs a speech voice installed. On Windows, see Settings > Time & language >
  Speech, then restart the game. If the client has no text-to-speech at all, the **Read aloud** button
  is simply hidden.

## Saving your book to your computer

WoW addons aren't allowed to write files, so Chronicle gives you two ways to get your book out:

1. **Copy and paste.** `/chronicle export` (or the **Export** button) opens a window with the whole
   book as plain text, already selected. Press **Ctrl+C** (Cmd+C on a Mac), then paste it into Notepad,
   Word, Google Docs or anything else and save it.
2. **From the SavedVariables file.** Every export is also stored in Chronicle's saved data, which the
   game writes to disk when you log out or `/reload`:
   `World of Warcraft/<client folder>/WTF/Account/<ACCOUNT>/SavedVariables/Chronicle.lua`.
   Look for `exports` in that file; the text is in there with escaped line breaks (`\n`).

Your raw journal (every recorded moment) lives in that same file under `chars`, so back it up if you
reinstall the game.

## What gets recorded

Everything is saved per character in `ChronicleDB` (`WTF/Account/<account>/SavedVariables/Chronicle.lua`),
with real time, in-game time, zone, subzone and your level.

| Moment | How it's detected |
| --- | --- |
| First visit to a zone | `ZONE_CHANGED_NEW_AREA` / `PLAYER_ENTERING_WORLD`, once per zone name |
| Level up | `PLAYER_LEVEL_UP` (10, 20, … and the level cap get special lines) |
| Death | `PLAYER_DEAD`. On WoW: Forever, addons may not read the combat log, so the killer is the hostile creature you had targeted, and drowning or swimming too far out are read from the breath and fatigue bars. On clients that still allow the combat log, the killer (or falling, drowning, lava…) comes from the last damage you took there within 10 seconds. With neither, the death is still recorded without a culprit. |
| Rare-or-better loot | `CHAT_MSG_LOOT`, your own loot, items you receive and items you create, quality Rare (blue) or above |
| Achievements | `ACHIEVEMENT_EARNED`, **only if the client has achievements** (Classic-era clients usually don't; then nothing happens) |
| New mounts and pets | Uses the mount/pet journal or companion spellbook if the client has one. Otherwise falls back to spotting a mount or companion-pet *item* arriving in your bags. |
| First time grouping with someone | `GROUP_ROSTER_UPDATE`, once per player, people who join together are written up as one entry |
| Professions | `CHAT_MSG_SKILL`: learning a profession, and reaching 75, 150, 225 and 300 (weapon skills are ignored) |
| Quests | `QUEST_TURNED_IN` and `QUEST_ACCEPTED`: counted per chapter, with an entry at your 1st, 10th, 25th, 50th, 100th, 250th, 500th, 750th and 1000th quest, and when your quest log fills up |
| Merchants | `MERCHANT_SHOW` / `MERCHANT_CLOSED`: what each visit earned or cost, and what you paid in repairs; a record sale of 5 gold or more gets its own entry |
| Your own notes | `/diary <text>` |

### It remembers, and it knows who you are

The journal isn't just fill-in-the-blanks. It keeps a running memory of your whole story, so later
entries call back to earlier ones:

- **Nemeses:** die to the same foe again and it notices. *"Hogger again! We are become old acquaintances,
  Hogger and I."* By the fifth time: *"Slain by Hogger. Naturally. I have begun to set a place for Hogger
  at supper."*
- **Streaks and milestones:** *"Twice within the hour!"*, your tenth death (*"The spirit healer hath begun
  to call me by name."*), your first purple item, every tenth new land.
- **Your class and race:** a Mage might *"turn a passing sheep into a slightly different sheep"* to celebrate
  a level, a Paladin *"had my divine shield ready, I simply forgot to raise it"*, and a Gnome notes that
  *"being but three feet tall, I had at least the shortest distance to fall."*
- **Classic-era moments:** your first talent point at 10, and finally being able to ride at 40 (*"if only
  I had the gold. I had not the gold."*).
- **Class milestones:** the levels that matter to your class, such as a Hunter's first pet (*"It bit me at
  once, which I took for affection."*), a Warlock's demons and felsteed, a Druid's forms, a Mage's
  teleports and a Rogue's poisons.
- **Lore:** the journal knows the history of Azeroth as it stands in the Classic era. Arriving somewhere
  new, it may recall what happened there: the stonemasons VanCleef never paid, Grom Hellscream slaying
  Cenarius in Ashenvale, Stratholme burned by Arthas. Every Classic zone, capital, dungeon and raid is
  covered, plus WoW: Forever's new lands (Zephras Isle, Mount Hyjal, the Riverglades, Shen'dralas and the
  new dungeons). Some lines depend on your faction: a Horde hero walking into Stormwind *"The guards
  noticed. All of them."* Dying to a great foe of the age (VanCleef, Arugal, Ragnaros, Onyxia, Nefarian,
  Hakkar, C'Thun, Kel'Thuzad and more) gets a line of its own: *"Ragnaros the Firelord slew me. BY FIRE BE
  PURGED, he said, and I was."* The Skyborne, Forever's new race, have their own asides too.
- **Famous places:** the first visit to about forty lands gets its own remark. The Barrens *"went on, and on,
  and then on a little further"*, and Un'Goro has *"Dinosaurs. Actual dinosaurs. Large ones. Hungry ones."*
- **Famous foes:** the first time Hogger, Mor'Ladim, Stitches, a murloc, a kobold and other infamous
  creatures kill you, the journal remarks on it: *"Slain by a kobold, a creature that wears a candle on its
  head. I shall never live it down."*
- **Professions:** learning a trade and every new rank, with a joke for each profession: *"Seventy-five
  points of Fishing. I am a journeyman now, and insufferable about it. I sat by the water for hours,
  catching mostly boots."* Keep at it and you may earn the epithet *the Industrious*.
- **Late nights:** play in the small hours (by your real clock) and the chapter opens with *"Sleep being for
  lesser folk…"* and closes with *"Sleep, I am told, is a thing other people do."*
- **How long you played:** a quick login is *"A brief outing; I had scarcely laced my boots."* Three hours or
  more and *"My legs have lodged a formal complaint."* Six or more: *"I am no longer certain what the sun
  looks like."* The title page totals it all up: *"Upon the road 34 days, across 51 sittings, some 80 hours
  in all."*
- **When you played:**
  - **Coming back after a break:** *"It had been 40 days since last I wrote. I blew the dust from these
    pages…"*
  - **Daily streaks:** *"The fifth day running that I have taken up this book."*
  - **Several sittings in one day:** *"My third sitting this day. I am nothing if not devoted."*
  - **Day of the week:** Friday nights, Mondays, lazy weekend mornings and a stolen lunch hour.
  - **Holidays by your real calendar:** Winter Veil (Christmas), Hallow's End (Halloween), New Year's,
    Valentine's, Midsummer, April Fools', Pilgrim's Bounty (Thanksgiving) and the Fourth of July.
  - **The journal's anniversary:** one year to the day since it began.
- **Favorite places:** a land you keep coming back to becomes *"mine old haunt"* on your 10th, 25th, 50th
  and 100th arrival.
- **Gold:** your first 10, 100 and 1000 gold (*"I could at last afford a proper steed, or a great many
  cheeses. I thought long on the cheeses."*), and each chapter's closing notes what you gained or lost:
  *"I ended the day 65 gold the poorer. The repair bills alone were a scandal."* It also notices a big
  repair bill (*"Dying is free; it is the armor that costeth."*), a good day selling to merchants, a
  record-breaking sale, and ending a session nearly broke (*"My purse was empty enough to echo."*).
- **Quests:** quests are counted rather than written up one at a time (there are hundreds). The tally shows
  how many you finished, your milestone quests are named (*"Fifty tasks completed, the fiftieth being
  'Wolves Across the Border.' I can no longer pass a yellow exclamation mark without stopping."*), a full
  quest log gets a remark, and so does a busy day (*"Twelve tasks completed in one sitting. I have run so many
  errands I could open a shop."*) or picking up far more than you finish (*"My quest log is less a list
  than a wish."*). Quests finished before you installed Chronicle are counted too, so the milestones are
  real. Do 200 of them and you may become *the Dutiful*.
- **Reunions:** grouping again with someone you haven't seen in two weeks or more: *"A reunion! Bob and I
  traveled together once more, as though no time had passed. Much time had passed."*
- **Your own words:** the last `/diary` line of a chapter is quoted back in its closing:
  *"Of all the day, I shall remember chiefly what I wrote: 'Hogger owes me money.'"*
- **Pace and pride:** *"Two levels within the hour! The trainers can scarce keep up."*, *"It had been twelve
  days since last I grew."*, and dying right after a level-up: *"Not ten minutes mightier, and already slain."*
- **Epilogues:** each finished chapter ends with a closing line, e.g. *"And so ended a day upon which I died
  4 times. I regret nothing, save all of it."*
- **An epithet you earn:** the book's title becomes *The Chronicle of Jessie the Oft-Slain* (or the
  Wanderer, the Acquisitive, the Companionable, the Unbowed…) based on how you actually play.
  `/chronicle epithet` shows yours, `/chronicle epithet the Bold` sets your own, `/chronicle epithet none`
  removes it and `/chronicle epithet auto` goes back to earning it.

The same moment always reads the same way, and the same joke never appears twice within a few entries.
All the jokes live in `Flavor.lua` and the history in `Lore.lua`, so it's easy to add your own.

### Several characters

Every character keeps their own journal (and their own epithet), saved per character and realm. The title
page lists the others on your **bookshelf**, set between two ruled lines with each name underlined. Click a
name (or type `/chronicle book <name>`) to open that journal, read aloud in a voice that suits that character. `/chronicle book me` (or just `/chronicle`) goes back to your own.

### Chapters

A chapter is one play session, from login to logout. A `/reload` (or relogging within ~20 seconds)
continues the same chapter. Sessions where nothing happened are dropped so the book has no blank pages.

Each chapter gets a title based on what dominated it: lots of deaths gives something like
*"Wherein I Did Die, and Die Again"*, a pile of loot gives *"The Treasures of Westfall"*, and a varied
session gives *"Of Adventures, Assorted"*. A tally of the chapter's moments is written in the margin at the end.

### Notes

- On a character that already existed before you installed Chronicle, the first visit to each zone
  after installing counts as a "first visit", because Chronicle can't know where you'd been before.
- Mounts and pets you already own are not announced. Only new ones are.

## Files

```
Chronicle/
  Chronicle.toc   addon manifest
  Core.lua        saved data, sessions/chapters, slash commands
  Flavor.lua      the personal touches: class/race jokes, nemeses, epilogues, epithets
  Lore.lua        the history of each land, faction lines, and the great foes of the age
  Narrator.lua    sentence and chapter-title templates, and the running memory
  Events.lua      game event capture
  UI.lua          the book frame and the export window
  Speech.lua      reading aloud (text-to-speech)
  Media/
    BookSpread.tga  the aged two-page book texture, with its soft shadow
    BookPage.tga    a single loose page, for the export window
tools/
  make_book_texture.py   regenerates both book textures in Media/ (Python 3 + Pillow + NumPy)
```

Entries are worded when the book is drawn, not when they're recorded, so changing the templates in
`Narrator.lua` rewrites old entries too. Your `/diary` lines are always kept exactly as you wrote them.
