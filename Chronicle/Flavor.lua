-- Chronicle: Flavor
-- The personal touches: class and race asides, running jokes (nemeses,
-- death streaks, milestones), late-night remarks, chapter epilogues and the
-- epithets the hero earns. All first person, all olde English.
--
-- Placeholders as in Narrator.lua, plus {n} (a count), {nth} ("third"),
-- {deaths} {levels} {loot} {zones} {groups}.
--
-- Want to add a joke? Add a line to any list. Lines are chosen per entry,
-- so the same moment always reads the same way.

local ADDON_NAME, ns = ...

local F = {}
ns.Flavor = F

---------------------------------------------------------------------------
-- Class asides (keys are the game's class tokens)
---------------------------------------------------------------------------

F.classLevel = {
    WARRIOR = {
        "I celebrated by hitting something. Then I hit it again, to be sure.",
        "My rage, for once, was entirely joyful.",
    },
    MAGE = {
        "I conjured a celebratory loaf, and a little water to wash it down.",
        "I marked the day by turning a passing sheep into a slightly different sheep.",
    },
    ROGUE = {
        "I celebrated quietly, in the shadows, as is our way. Also I picked a pocket.",
        "None saw me celebrate. That is rather the point.",
    },
    HUNTER = {
        "My pet seemed prouder of it than I, and asked to be fed in honor of the occasion.",
        "I loosed one arrow skyward in triumph and lost it at once.",
    },
    PRIEST = {
        "I offered a small prayer of thanks, and a larger one concerning my repair bill.",
        "I healed myself out of sheer habit, though nothing ailed me.",
    },
    PALADIN = {
        "The Light, I am certain, was very proud. It shone on me rather smugly.",
        "I blessed everyone within reach. Some of them had not asked.",
    },
    WARLOCK = {
        "My imp demanded a share of the credit. I gave it none.",
        "Somewhere, a demon updated its ledger of my soul. The terms are unchanged.",
    },
    DRUID = {
        "I celebrated in every shape I possess, one after another.",
        "I took the form of a bear to dance, as bears dance better.",
    },
    SHAMAN = {
        "The elements rumbled their approval. Or else it was my stomach.",
        "I set down a totem in honor of the day and, as ever, forgot to pick it up.",
    },
}

F.classDeath = {
    WARRIOR = { "In fairness, I had charged in first. I always charge in first." },
    MAGE = { "I had meant to cast Frost Nova. I cast nothing at all, and with great conviction." },
    ROGUE = { "Vanish, it transpires, doth not make one invisible to death." },
    HUNTER = { "My pet looked on, wounded more in pride than in body." },
    PRIEST = { "I healed every soul in the land save, somehow, mine own." },
    PALADIN = { "I had my divine shield ready. I simply forgot to raise it." },
    WARLOCK = { "My demon sniggered. I heard it plainly." },
    DRUID = { "I was a bear, then a cat, then a corpse." },
    SHAMAN = { "The spirits had counseled against it. I did not listen to the spirits." },
}

---------------------------------------------------------------------------
-- Race asides (keys are the game's race tokens; Scourge is the Undead)
---------------------------------------------------------------------------

F.raceDeath = {
    Scourge = { "Being already dead once, I found the experience less novel than most." },
    Gnome = { "Being but three feet tall, I had at least the shortest distance to fall." },
    Dwarf = { "My beard, thank the Titans, came through unharmed." },
    Tauren = { "The bigger they are, as the saying goes. I am very big." },
    NightElf = { "Ten thousand years of life, and this is how I spend them." },
    Orc = { "An orc doth not weep. An orc doth, however, sulk." },
    Troll = { "I shall regenerate from this, given time and a strong drink." },
    Human = { "Stormwind shall hear none of this." },
}

F.raceZone = {
    Gnome = { "Nobody here, I noted, had built anything with sufficient cogs." },
    Dwarf = { "I judged the local ale before I judged anything else." },
    NightElf = { "The trees here were very young. Practically saplings. Mere centuries." },
    Scourge = { "The locals regarded me with that look the living reserve for us." },
    Tauren = { "I ducked under the first doorway. Then the second." },
}

---------------------------------------------------------------------------
-- Classic-era level moments
---------------------------------------------------------------------------

F.levelMoments = {
    [10] = "My first talent point! I spent it at once, and very likely unwisely.",
    [20] = "At the twentieth level the land seemed a little less eager to kill me. Only a little.",
    [30] = "Thirty levels. I have begun to give advice to those of lower level, unasked.",
    [40] = "The fortieth level: at last I might learn to ride, if only I had the gold. I had not the gold.",
    [50] = "Fifty levels. The end of the road is in sight, and so, regrettably, is Un'Goro Crater.",
}

---------------------------------------------------------------------------
-- Running jokes
---------------------------------------------------------------------------

-- Slain by the same foe more than once. {nth} is "second", "third"...
F.nemesis = {
    [2] = {
        "{killer} again! We are become old acquaintances, {killer} and I.",
        "Slain once more by {killer}. I had hoped never to write that name twice.",
    },
    [3] = {
        "{killer} slew me for the {nth} time. I begin to suspect a grudge.",
        "The {nth} time {killer} hath bested me. I have started to learn its habits; it hath clearly learned mine.",
    },
    [5] = {
        "Slain by {killer}. Naturally. I have begun to set a place for {killer} at supper.",
        "{killer}, for the {nth} time. Our feud shall be sung of one day, though not kindly to me.",
        "{killer} and I met again, as we seemingly must. The outcome was as ever.",
    },
}

-- Died again within ten minutes of the last death.
F.deathStreak = {
    "Scarcely had the spirit healer bid me farewell than I returned to her. ",
    "Twice within the hour! ",
    "I had barely found my corpse before I needed another. ",
}

-- Total deaths reached a round number.
F.deathMilestone = {
    [1] = "My first death in these pages. Surely also the last.",
    [10] = "That maketh ten deaths in all. The spirit healer hath begun to call me by name.",
    [25] = "Five and twenty deaths. I am told there is a discount after thirty.",
    [50] = "My fiftieth death. I have composed a short speech for the spirit healer; she was unmoved.",
    [100] = "One hundred deaths. I am less an adventurer than a recurring event.",
}

-- The first purple item ever.
F.firstEpic = {
    "My very first purple treasure: {item}! I held it up to the light for an unseemly length of time.",
}

-- Every tenth new land.
F.zoneMilestone = "That maketh {n} lands I have walked. My boots wish it were fewer."
-- ({n} is spelled out: "ten", "twenty"...)

---------------------------------------------------------------------------
-- The real-world clock (the player's own time, not the game's)
---------------------------------------------------------------------------

F.lateNightOpening = {
    "Sleep being for lesser folk, I took up the road in the small hours.",
    "The candle was low and the hour indecent, yet I set forth.",
    "Long past any honest bedtime, I opened this book once more.",
}

F.earlyMorningOpening = {
    "I rose before the sun, which is to say before good sense, and set forth.",
}

---------------------------------------------------------------------------
-- Chapter epilogues (only for finished chapters)
---------------------------------------------------------------------------

F.epilogue = {
    death = {
        "And so ended a day upon which I died {times}. I regret nothing, save all of it.",
        "I closed my eyes that night, and was glad it was for sleep alone.",
    },
    level = {
        "I lay down that night {levels} level{levelsS} mightier, and no wiser.",
        "I went to bed taller in spirit, if not in stature.",
    },
    loot = {
        "I counted my treasures by candlelight. Then I counted them again.",
        "My packs were heavy and my heart was light.",
    },
    zone = {
        "My boots were worn, and my map more so.",
        "I fell asleep with the shape of new lands still behind my eyes.",
    },
    group = {
        "I went to my rest with new names in my book, and, I hope, none of them cross with me.",
    },
    collect = {
        "I bade my new companion goodnight. It did not reply, but I felt it understood.",
    },
    achievement = {
        "I polished my new honors before bed. They did not need it.",
    },
    diary = {
        "I had more to say than to do, it seemeth. So be it.",
    },
    mixed = {
        "A day of every sort of thing. I shall sleep well.",
        "And that was the day. Not a quiet one.",
    },
    quiet = {
        "Not every day need be a saga.",
    },
    lateNight = {
        "I put down my pen as the sky began to pale. Sleep, I am told, is a thing other people do.",
    },
}

---------------------------------------------------------------------------
-- Epithets: earned from how the hero actually plays (all chapters)
---------------------------------------------------------------------------

-- Checked in order; the first that fits is used.
F.epithets = {
    { title = "the Undying (Eventually)", test = function(s) return s.death >= 50 end },
    { title = "the Oft-Slain", test = function(s) return s.death >= 10 and s.death >= s.loot and s.death >= s.zone end },
    { title = "the Unbowed", test = function(s) return s.maxLevel and s.death <= 3 end },
    { title = "the Ascended", test = function(s) return s.maxLevel end },
    { title = "the Acquisitive", test = function(s) return s.loot >= 8 and s.loot > s.zone and s.loot > s.group end },
    { title = "the Companionable", test = function(s) return s.group >= 6 and s.group > s.zone end },
    { title = "the Wanderer", test = function(s) return s.zone >= 8 end },
    { title = "the Scribbler", test = function(s) return s.diary >= 5 and s.diary > s.death end },
    { title = "the Unlucky", test = function(s) return s.death >= 5 end },
    { title = "the Hopeful", test = function() return true end },
}

-- {nth} words
F.ordinals = {
    "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth",
    "eleventh", "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth", "seventeenth",
    "eighteenth", "nineteenth", "twentieth",
}

---------------------------------------------------------------------------
-- Real life: when and how long you played (the player's own clock)
---------------------------------------------------------------------------

-- Opening remarks. The first one that fits opens the chapter; a second that
-- fits is added after it. {days} {nth} {zone} as usual.

-- Holidays, keyed "month-day" (Pilgrim's Bounty is worked out separately).
F.holidays = {
    ["12-24"] = "It being the eve of Winter Veil, I hung a stocking by the inn's hearth. The innkeeper took it down.",
    ["12-25"] = "It being Winter Veil, I wore a festive hat and fought no one I was not already fighting.",
    ["12-31"] = "The last day of the year. I resolved to finish it with something worth writing down.",
    ["1-1"] = "A new year! I resolved to die less. We shall see.",
    ["2-14"] = "Love was in the air, and also, faintly, a perfume of most dubious origin.",
    ["4-1"] = "The first of April. I trusted nothing and no one, least of all the mailbox.",
    ["6-21"] = "Midsummer! I leapt the bonfires, and mostly cleared them.",
    ["7-4"] = "The Fourth of July. I set off fireworks in {zone} and was asked, politely, to stop.",
    ["10-31"] = "Hallow's End! Even the Forsaken seemed festive, which is to say slightly less grim.",
}
F.pilgrimsBounty = "Pilgrim's Bounty! I ate until my armor protested, then ate a little more."

F.anniversary = {
    "One year to the day since I began this journal. I have aged; the journal, more so.",
}

-- Coming back after time away, by the most days that apply.
F.absence = {
    { days = 30, lines = {
        "It had been {days} days since last I wrote. I blew the dust from these pages and tried to remember who I was.",
        "{days} days away! My bank had grown cobwebs, and I had forgotten which button did what.",
    } },
    { days = 7, lines = {
        "{days} days had passed since my last entry. Azeroth, I trust, had managed without me.",
        "After {days} days away, I found my packs exactly as I had left them: full of rubbish.",
    } },
    { days = 3, lines = {
        "After {days} days away, I returned to the road.",
        "{days} days of rest. My sword had missed me, or so I chose to believe.",
    } },
}

F.dayStreak = "The {nth} day running that I have taken up this book."
F.sittingsToday = "My {nth} sitting this day. I am nothing if not devoted."

F.weekday = {
    fridayNight = "A Friday evening, and I spent it here. I regret nothing.",
    monday = "It was a Monday. Even heroes dread them.",
    weekendMorning = "A lazy weekend morning; the road could not wait for breakfast.",
    lunch = "I stole an hour at midday, as one does.",
}

-- Closing remarks by session length (added to the chapter's epilogue).
F.duration = {
    short = "A brief outing; I had scarcely laced my boots.",
    long = "Some {hours} hours upon the road without proper rest. My legs have lodged a formal complaint.",
    marathon = "{hours} hours and more! I am no longer certain what the sun looks like.",
}

-- Title page: the whole journey in numbers.
F.journey = "Upon the road {days} day{daysS}, across {sittings} sitting{sittingsS}, some {hours} hour{hoursS} in all."

---------------------------------------------------------------------------
-- Pace and pride
---------------------------------------------------------------------------

F.fastLevel = {
    [2] = "Two levels within the hour! The trainers can scarce keep up.",
    [3] = "Three levels in so short a span. I have become a blur.",
}
F.slowLevel = "It had been {days} days since last I grew. I had begun to fear I was finished growing."
F.deathAfterLevel = "Not ten minutes mightier, and already slain. Pride goeth before a fall, and so did I."

---------------------------------------------------------------------------
-- Favorite places, gold, reunions, and your own words
---------------------------------------------------------------------------

-- Arriving in the same land for the 10th / 25th / 50th / 100th time.
F.haunt = {
    [10] = {
        "{zone} hath become mine old haunt. Ten times now I have come here, and still the wolves do not know my name.",
        "Back in {zone}, for the tenth time. The innkeeper no longer asks what I will have.",
    },
    [25] = {
        "Five and twenty visits to {zone}. I have begun to give directions to strangers, mostly wrong ones.",
    },
    [50] = {
        "My fiftieth return to {zone}. I am less a visitor here than a piece of the furniture.",
    },
    [100] = {
        "One hundred times to {zone}. They should name a road after me. They have not.",
    },
}

-- Reaching 10 / 100 / 1000 gold for the first time.
F.wealth = {
    [10] = "Ten gold pieces to my name! I jingled as I walked, and walked more than strictly necessary.",
    [100] = "One hundred gold! I could at last afford a proper steed, or a great many cheeses. I thought long on the cheeses.",
    [1000] = "A thousand gold. I am wealthy beyond the dreams of the goblins, and they dream very large.",
}

-- Grouping again with someone not seen for two weeks or more.
F.reunion = {
    "{When} I fell in again with {names}, whom I had not seen in many a day. We spoke of old times, and old wipes.",
    "A reunion! {names} and I traveled together once more, as though no time had passed. Much time had passed.",
    "Who should I meet in {zone} but {names}, my companion of days gone by. I pretended to remember everything.",
}

-- The session's takings, added to the chapter's closing lines. {money} is "3 gold and 20 silver".
F.money = {
    gain = {
        "I was richer by {money} by day's end, and poorer only in dignity.",
        "My purse was heavier by {money}. I shook it, to hear the difference.",
    },
    loss = {
        "I ended the day {money} the poorer. The repair bills alone were a scandal.",
        "Some {money} departed my purse this day, and I could not say where most of it went.",
    },
}

-- Quoting the last /diary line of a chapter in its closing.
F.diaryQuote = {
    "Of all the day, I shall remember chiefly what I wrote: \"{text}\"",
    "As I set down at the time: \"{text}\" I stand by it.",
    "And let it be remembered, in mine own words: \"{text}\"",
}
