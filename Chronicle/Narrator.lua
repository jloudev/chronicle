-- Chronicle: Narrator
-- Turns raw moments into prose, and sessions into chapter titles.
--
-- The book is the character's own journal, written in the first person in a
-- (lightly comic) olde English. Entries are narrated when the book is drawn,
-- with a choice of template that depends only on the entry itself, so the
-- wording is stable between viewings and improves if the templates do.
--
-- Templates use {placeholders}:
--   {zone} {place} {when} {When} {level} {item} {killer} {names}
--   {ach} {mount} {pet} {text} {ord}

local ADDON_NAME, ns = ...
local Chronicle = ns.Chronicle

local Narrator = {}
ns.Narrator = Narrator

-- Whose journal is being narrated: the logged-in character unless the UI
-- is showing another one from the bookshelf.
Narrator.subject = nil
local function Subject()
    return Narrator.subject or Chronicle.char
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function Fill(template, vars)
    return (template:gsub("{(%w+)}", function(key)
        local v = vars[key]
        if v == nil then return "" end
        return tostring(v)
    end))
end

local function Pick(list, seed)
    if not list or #list == 0 then return "" end
    if seed then
        return list[(math.floor(seed) % #list) + 1]
    end
    return list[math.random(#list)]
end

local function WhenPhrase(hour)
    if type(hour) ~= "number" then return "upon a day" end
    if hour >= 5 and hour < 8 then return "at cock-crow" end
    if hour >= 8 and hour < 12 then return "in the forenoon" end
    if hour >= 12 and hour < 17 then return "while the sun stood high" end
    if hour >= 17 and hour < 21 then return "at eventide" end
    return "in the dead of night"
end

local function Capitalize(s)
    return (s:gsub("^%l", string.upper))
end

local ORDINAL_WORDS = {
    "First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth",
    "Ninth", "Tenth", "Eleventh", "Twelfth", "Thirteenth", "Fourteenth", "Fifteenth",
    "Sixteenth", "Seventeenth", "Eighteenth", "Nineteenth", "Twentieth",
}

local ROMAN = {
    { 1000, "m" }, { 900, "cm" }, { 500, "d" }, { 400, "cd" }, { 100, "c" }, { 90, "xc" },
    { 50, "l" }, { 40, "xl" }, { 10, "x" }, { 9, "ix" }, { 5, "v" }, { 4, "iv" }, { 1, "i" },
}

function Narrator.Roman(n)
    n = math.floor(tonumber(n) or 0)
    if n <= 0 then return tostring(n) end
    local out = {}
    for _, pair in ipairs(ROMAN) do
        while n >= pair[1] do
            out[#out + 1] = pair[2]
            n = n - pair[1]
        end
    end
    return table.concat(out)
end

function Narrator.ChapterLabel(i)
    if ORDINAL_WORDS[i] then return "Chapter the " .. ORDINAL_WORDS[i] end
    return "Chapter " .. Narrator.Roman(i):upper()
end

local function DaySuffix(d)
    if d % 100 >= 11 and d % 100 <= 13 then return "th" end
    local last = d % 10
    if last == 1 then return "st" elseif last == 2 then return "nd" elseif last == 3 then return "rd" end
    return "th"
end

-- "Thursday, the 3rd day of December, 2026"
function Narrator.OldDate(t)
    local day = tonumber(date("%d", t))
    return date("%A", t) .. ", the " .. day .. DaySuffix(day) .. " day of " .. date("%B", t) .. ", " .. date("%Y", t)
end

-- Darker versions of the item quality colors, readable on parchment.
local QUALITY_INK = {
    [3] = "ff1a4f9c", -- rare
    [4] = "ff6a1b9a", -- epic
    [5] = "ffb35900", -- legendary
    [6] = "ff8a6d00", -- artifact
}

local function InkItem(name, quality)
    if not name then return "a curious trinket" end
    local ink = QUALITY_INK[quality or 0]
    if ink then
        return "|c" .. ink .. "[" .. name .. "]|r"
    end
    return "[" .. name .. "]"
end

local function JoinNames(names)
    local n = #names
    if n == 0 then return "a stranger" end
    if n == 1 then return names[1] end
    if n <= 4 then
        return table.concat(names, ", ", 1, n - 1) .. " and " .. names[n]
    end
    return table.concat(names, ", ", 1, 3) .. " and " .. (n - 3) .. " others besides"
end

local function MaxLevel()
    local lvl = Chronicle.SafeCall(GetMaxPlayerLevel)
    if type(lvl) == "number" and lvl > 0 then return lvl end
    return 60
end

---------------------------------------------------------------------------
-- Sentence templates (first person, olde English)
---------------------------------------------------------------------------

local T = {}

T.zone = {
    "{When} I did set foot in {zone} for the very first time. It smelled of adventure, and faintly of murlocs.",
    "The road brought me unto {zone}, a land I had never beheld. I said as much aloud, though none were there to hear it.",
    "I came into {zone}, squinting at my map as though it owed me coin.",
    "New lands! {zone} lay before me {when}, full of promise and of most ill-tempered beasts.",
    "{When} I crossed into {zone}. The folk thereabouts held no feast in mine honor. Most discourteous.",
    "Mine first steps in {zone}. I marked well where the flight master kept his roost, should I have need to flee.",
    "I wandered into {zone} {when} and resolved, then and there, that here my tale would grow more wondrous.",
    "Somewhere nigh {place} I perceived that I stood now in {zone}. A fresh page for a fresh land.",
}

T.level = {
    "{When} I attained the {ord} level. Somewhere a trainer did rub his hands and make ready his reckoning.",
    "The {ord} level! I felt me a little taller, a little stronger, and a great deal poorer once the trainer had his due.",
    "A golden light, a chime most triumphant: I was become of the {ord} level. The wolves nearby were unmoved.",
    "In {zone} I grew unto the {ord} level. {place} shall ever be remembered as the place where it befell.",
    "With a flash of light I reached the {ord} level. My packs were yet full of gray rubbish, but my spirits were high.",
    "The {ord} level, attained {when}. I marked the occasion with a brief and most dignified dance.",
    "I grew unto the {ord} level {when}, and celebrated by spending every copper I had at the trainer.",
    "The {ord} level. I flexed before a puddle in {zone} and liked what I saw.",
    "{When} a golden glow came upon me in {place}. The {ord} level! The local wildlife looked unimpressed.",
    "I reached the {ord} level, and the quests that had vexed me so now seemed very small. Some of them went gray with shame.",
    "Ding, as the bards say. The {ord} level, won in {zone}.",
    "The {ord} level came upon me mid-battle. I was so pleased that I nearly forgot the battle.",
    "{When} I became of the {ord} level. I wrote to my mother. She asked when I would get a proper job.",
    "Another level, the {ord}. My spellbook grew heavier, and my purse lighter, in equal measure.",
    "At the {ord} level I felt wiser. This feeling lasted until my next fight.",
    "The {ord} level! I announced it to everyone in {place}. Nobody asked.",
    "I attained the {ord} level in {zone}, and took a moment to admire my new and very slightly larger numbers.",
    "Up I went, to the {ord} level. A small step for Azeroth; a great one for me.",
    "{When} the {ord} level found me, sweaty and triumphant, in {place}.",
    "I reached the {ord} level and resolved to visit my trainer at once. I then went questing for three more hours instead.",
}

T.levelMilestone = {
    "The {ord} level! A milestone. I paused in {zone} to reckon how far the road had brought me.",
    "{When} I reached the {ord} level. Bards would sing of it, had any bards been paying heed.",
    "The {ord} level at last. I counted my coin, I counted my scars, and found that both had grown.",
    "The {ord} level, a round and handsome number. I stood a little straighter in {zone} for the rest of the day.",
    "{When} I passed the {ord} level. I have now been at this longer than some of my enemies have been alive.",
    "The {ord} level! I treated myself to a hot meal at the inn and told the tale three times before the soup arrived.",
}

T.levelMax = {
    "THE {ord} LEVEL. I have reached the very summit of mortal might. The true adventure, all agree, beginneth now.",
    "{When}, in {zone}, I attained the {ord} level. No more doth the bar of experience vex me. There is only glory now, and mayhap raiding.",
    "The last chime of all: the {ord} level. I stood a moment in {place} and let it sink in, then went in search of trouble.",
    "The {ord} level, and no further. I have climbed the whole mountain. The view is mostly of other folk's raids.",
    "{When} the last of the golden light faded and I was of the {ord} level. I wept, a little, in {place}. Mostly from relief.",
}

T.deathKiller = {
    "{When} I was slain by {killer} in {place}. A lesson, chiefly for the spirit healer.",
    "{killer} did put a most sudden end to my designs in {zone}. The long walk back from the graveyard gave me much to ponder.",
    "I fell to {killer}. In fairness, {killer} had plainly been practicing.",
    "I was laid low by {killer} near {place}. When I tell this tale hereafter, I shall tell it otherwise. Much otherwise.",
    "{When} {killer} taught me a sharp lesson in humility. I took the lesson lying down, being dead.",
    "{killer} and I fell to disputing in {zone}. {killer} carried the argument.",
    "{killer} ended my day early {when}. I lay in {place} and reconsidered several of my choices.",
    "I was slain by {killer}. I would like it noted that I was winning, right up until the end.",
    "{When} {killer} struck me down in {zone}. I rose as a ghost and glared at it for some while.",
    "{killer} killed me in {place}. It did not even have the decency to look surprised.",
    "Felled by {killer}! I had underestimated it. I had, in truth, not estimated it at all.",
    "I picked a fight with {killer} in {zone}. I should have picked a different fight.",
    "{killer} sent me to the spirit healer {when}. She asked who had done it; I mumbled.",
    "My last sight in {place} was {killer}, looking very pleased with itself.",
    "I died to {killer}. I shall be telling everyone it was three of them.",
}

T.deathEnv = {
    Falling = {
        "I learned {when} that the ground in {zone} is every bit as hard as it looketh.",
        "A short cliff, a long fall. I perished in {place}, vanquished by the very earth.",
        "I essayed to take the scenic road down. The scenery won.",
        "I stepped off a ledge in {zone} to save time. It saved me no time at all.",
        "I was certain I could make that jump. I could not make that jump.",
        "The ground and I met {when}, very suddenly, in {place}.",
    },
    Drowning = {
        "I held my breath for somewhat less time than was required, and so drowned in {zone}.",
        "The waters nigh {place} claimed me. Alas, I was not born with gills.",
        "I forgot, briefly, that I need air. The waters of {zone} reminded me.",
        "I went swimming nigh {place} and stayed down rather too long.",
    },
    Fatigue = {
        "I swam too far into the unknown deep and was taken by sheer weariness. The sea keepeth her secrets.",
        "I swam out past where the map ends. The map ends there for a reason.",
    },
    Fire = {
        "I stood in the fire. Verily, we all knew this day would come.",
        "{When} I learned that fire is hot. Let it be recorded at {place}.",
        "The floor was on fire. I noticed this after it was too late to matter.",
        "I stood in the flames at {place} out of sheer stubbornness. The flames were more stubborn.",
    },
    Lava = {
        "I mistook the molten rock for a warm bath. It was no warm bath.",
        "The molten rock, one; myself, none. A brief and fiery end in {zone}.",
        "I learned that molten rock is not a floor one may walk upon. A hard lesson, and a hot one.",
    },
    Slime = {
        "I slipped into the slime and climbed not out again. A sticky end, and no mistake.",
        "The slime of {zone} got the better of me. I shall be scrubbing for a week.",
    },
}

T.deathUnknown = {
    "{When} I died in {place}. The particulars are hazy; the shame is not.",
    "I perished in {zone}. Those who saw it declined to speak of it.",
    "Death came for me nigh {place}. The spirit healer, as ever, was most understanding.",
    "{When} I made an unlooked-for journey to the graveyard. The view, at least, was fair.",
    "A dark hour in {zone}: I fell. History may be kind. This journal shall not.",
    "{When} I died in {zone}. I am still not entirely sure what happened, nor do I wish to be.",
    "Something killed me in {place}. I did not see it. I suspect it saw me.",
    "I died nigh {place}, which was not where I had planned to die, nor when.",
    "{When} my health ran out before my courage did. Courage, it transpires, healeth nothing.",
    "I fell in {zone}. I shall describe it, when asked, as a tactical retreat to the graveyard.",
    "One moment I was fighting in {place}; the next I was a ghost, running back with a grim face.",
    "I died in {zone}. The repair bill shall be the true villain of this tale.",
}

T.loot = {
    "{When} I came upon {item}. I turned it over, admired it, and showed it to all who stood nearby.",
    "Fortune smiled on me in {place}: {item} fell into my pack.",
    "From the spoils of {zone} I prised {item}. A rare find, and well I knew it.",
    "Among the usual linen and wolf meat lay {item}. I held a small and private celebration.",
    "{item}! I looked twice to be certain mine eyes did not deceive me.",
    "{When} {zone} gave up a treasure unto me: {item}. I let on that I had planned it all along.",
    "{item}! I tucked it carefully into my pack, between a wolf pelt and a broken tooth.",
    "I found {item} in {place}, and decided at once that it had been waiting for me.",
    "Lo, {item}! The dead beast had clearly not needed it, and I clearly did.",
    "{When} I came by {item}. I immediately began to wonder what it would sell for.",
    "My reward in {zone}: {item}. I said a small thanks to whatever gods arrange these things.",
    "I pulled {item} from the spoils and held it aloft. Nobody was watching. I held it aloft anyway.",
    "{item} fell to me in {place}. I compared it to what I was wearing and did some very careful arithmetic.",
    "Among the spoils was {item}, gleaming. My pack grew heavier and my head grew bigger.",
}

T.lootEpic = {
    "Purple light spilled forth from the spoils: {item}! I shall remember this hour in {zone} till my dying day (and my several dying days thereafter).",
    "{When} I won {item}. Somewhere, a guild hall erupted in cheers.",
    "The odds said nay. The spoils said {item}. I was struck dumb, though but briefly.",
    "{item}! The very air seemed to hum with it. I hummed along.",
    "{When} the spoils glowed purple, and there lay {item}. I looked about to make sure it was truly mine.",
    "I came by {item} in {zone}. I have not stopped looking at it since.",
    "Fortune, who hath so often spat upon me, handed me {item}. I have chosen to forgive her.",
}

T.achievement = {
    "{When} I earned the honor \"{ach}\". A bright banner, a modest fanfare, and a most immodest grin.",
    "\"{ach}\": done. I have added it to the list of things to mention in passing, often.",
    "An honor won in {zone}: \"{ach}\". The heavens took note.",
    "I earned \"{ach}\". Not every hero is given a banner, but I was.",
    "{When} I earned \"{ach}\". I told the whole of {zone}, whether it wished to know or not.",
    "\"{ach}\". I read the words several times, to be sure they were about me.",
    "An honor: \"{ach}\". I stood a little taller, and walked a little slower, so folk might notice.",
}

T.mount = {
    "{When} I gained a new steed: {mount}. Walking is for other folk now.",
    "A new beast joined my stable: {mount}. I rode it in a small and smug circle.",
    "I came by {mount}. The road ahead seemed suddenly a great deal shorter.",
    "{mount}! I rode it up and down the road for no reason at all.",
    "{When} I took the reins of {mount}. My boots, at last, may rest.",
    "I came by {mount} and named it, privately, something very grand.",
}

T.pet = {
    "A new companion: {pet}. It straightway began to follow me everywhere, as companions do.",
    "{When} I took in {pet}. I weighed many names, and gave it many snacks.",
    "I gained {pet}, a small friend for the long road through {zone}.",
    "{pet} joined me {when}. It is small, and I would die for it.",
    "I took in {pet}. It hath already eaten something it should not have.",
    "{When} {pet} decided I was its person now. I did not argue.",
}

T.group = {
    "{When} I joined company with {names} for the first time. Our greetings were brief; the pulling of foes was not.",
    "In {zone} I fell in with {names}. New names for my book of fellow travelers.",
    "Upon the road I met {names}. Strangers became allies, at least until the spoils were divided.",
    "{names} and I shared a company for the first time. Of who pulled the extra foe, I shall say nothing.",
    "For the first time I traveled with {names}. I strove to make a good impression and mostly did.",
    "{When} I joined with {names}. We agreed on a plan and then, as is tradition, ignored it.",
    "{names} and I took to the road together in {zone}. I tried not to pull anything I should not.",
    "In {place} I met {names}. We fought side by side, and only occasionally on each other's toes.",
    "I traveled with {names} for the first time. Someone said \"just one more,\" and an hour passed.",
    "{names} joined my company. We were a fine sight, if a slightly disorganized one.",
    "I fell in with {names} {when}. We split the spoils fairly, or near enough that no one complained aloud.",
    "First time in company with {names}. I learned their names, their habits, and whom to stand behind.",
    "{names} and I joined forces in {zone}. Strength in numbers, and also more people to blame.",
}

T.diary = {
    "{text}",
}

-- Different seed offsets per type so two moments at the same second differ.
local TYPE_SALT = {
    zone = 3, level = 7, death = 11, loot = 13, achievement = 17,
    mount = 19, pet = 23, group = 29, diary = 31,
    haunt = 37, wealth = 41, reunion = 43, profession = 47,
    quest = 53, questLogFull = 59, bigSale = 61,
}

local function OrdinalLevel(n)
    n = tonumber(n)
    if not n then return "next" end
    return n .. DaySuffix(n)
end

---------------------------------------------------------------------------
-- Memory: what has happened so far, so entries can call back to it
---------------------------------------------------------------------------

local Flavor = ns.Flavor

local STREAK_SECONDS = 600

function Narrator.NewContext()
    return { deaths = 0, killers = {}, lastDeath = nil, epics = 0, zones = 0, n = 0, asides = {}, levelTimes = {} }
end

-- Record an entry in the running memory (call after narrating it).
function Narrator.Advance(ctx, entry)
    local d = entry.data or {}
    ctx.n = ctx.n + 1
    if entry.type == "death" then
        ctx.deaths = ctx.deaths + 1
        if d.killer then ctx.killers[d.killer] = (ctx.killers[d.killer] or 0) + 1 end
        ctx.lastDeath = entry.time
    elseif entry.type == "loot" and (d.quality or 0) >= 4 then
        ctx.epics = ctx.epics + 1
    elseif entry.type == "zone" then
        ctx.zones = ctx.zones + 1
    elseif entry.type == "level" and entry.time then
        ctx.levelTimes[#ctx.levelTimes + 1] = entry.time
    end
end

-- The memory as it stood just before `entry` (or after everything, if it isn't found).
function Narrator.ContextBefore(entry)
    local ctx = Narrator.NewContext()
    local c = Subject()
    for _, ch in ipairs((c and c.chapters) or {}) do
        for _, e in ipairs(ch.entries or {}) do
            if e == entry then return ctx end
            Narrator.Advance(ctx, e)
        end
    end
    return ctx
end

local CARDINALS = {
    "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
    "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen",
    "eighteen", "nineteen", "twenty",
}

local function Cardinal(n)
    return CARDINALS[n] or tostring(n)
end

-- "3 gold and 20 silver" (copper is beneath the notice of this journal).
local function MoneyWords(copper)
    copper = math.abs(math.floor(copper or 0))
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    if gold > 0 and silver > 0 then
        return Cardinal(gold) .. " gold and " .. Cardinal(silver) .. " silver"
    elseif gold > 0 then
        return Cardinal(gold) .. " gold"
    end
    return Cardinal(silver) .. " silver"
end

-- "but once", "twice", "four times"
local function Times(n)
    if n == 1 then return "but once" elseif n == 2 then return "twice" end
    return Cardinal(n) .. " times"
end

local function Ordinal(n)
    return Flavor.ordinals[n] or (n .. DaySuffix(n))
end

-- An aside from `pool`, for roughly `chance` (0..1) of entries, chosen by the
-- entry itself so it reads the same every time. The same aside is never
-- used twice within a few entries, so a running joke doesn't become a tic.
local ASIDE_GAP = 6

local function Aside(ctx, pool, seed, chance)
    if not pool or #pool == 0 then return nil end
    local roll = (math.floor(seed / 3) * 7919) % 100
    if roll >= chance * 100 then return nil end
    local line = Pick(pool, math.floor(seed / 11))
    local last = ctx.asides[line]
    if last and ctx.n - last < ASIDE_GAP then return nil end
    ctx.asides[line] = ctx.n
    return line
end

-- Like Pick, but never the same line from `list` twice running.
local function PickFresh(ctx, list, seed)
    if not list or #list == 0 then return "" end
    local idx = (math.floor(seed) % #list) + 1
    ctx.lastPick = ctx.lastPick or {}
    if #list > 1 and ctx.lastPick[list] == idx then idx = (idx % #list) + 1 end
    ctx.lastPick[list] = idx
    return list[idx]
end

local NUMBER_WORDS = {
    [10] = "ten", [20] = "twenty", [30] = "thirty", [40] = "forty", [50] = "fifty",
    [60] = "sixty", [70] = "seventy", [80] = "eighty", [90] = "ninety", [100] = "a hundred",
}

local function Join(...)
    local parts = {}
    for i = 1, select("#", ...) do
        local s = select(i, ...)
        if s and s ~= "" then parts[#parts + 1] = s end
    end
    return table.concat(parts, " ")
end

---------------------------------------------------------------------------
-- Narrate one entry
---------------------------------------------------------------------------

local function BaseVars(entry, hour)
    local when = WhenPhrase(hour)
    return {
        zone = entry.zone or "lands unknown",
        place = entry.subzone or entry.zone or "lands unknown",
        when = when,
        When = Capitalize(when),
        level = entry.level or "?",
    }
end

local function EntryHour(entry, hour)
    if type(hour) == "number" then return hour end
    if entry.gameTime then return tonumber(entry.gameTime:match("^(%d+)")) end
end

-- Everything worth saying about a land on first arrival: a joke, its
-- history, and anything that depends on my faction.
local function ZoneRemarks(zone)
    local pool = {}
    local function add(list)
        for _, line in ipairs(list or {}) do pool[#pool + 1] = line end
    end
    zone = zone or ""
    add(Flavor.zoneRemarks[zone])
    add(Flavor.zoneLore and Flavor.zoneLore[zone])
    local byFaction = Flavor.zoneLoreFaction and Flavor.zoneLoreFaction[zone]
    local c = Subject()
    if byFaction and c and c.faction then add(byFaction[c.faction]) end
    return pool
end

local function CharTokens()
    local c = Subject() or {}
    return c.classFile, c.raceFile
end

local function NarrateDeath(entry, d, v, seed, ctx)
    local classFile, raceFile = CharTokens()
    local count = ctx.deaths + 1
    local base

    if d.environment and T.deathEnv[d.environment] then
        base = Fill(PickFresh(ctx, T.deathEnv[d.environment], seed), v)
    elseif d.killer then
        v.killer = d.killer
        local times = (ctx.killers[d.killer] or 0) + 1
        v.nth = Ordinal(times)
        local tier = (times >= 5 and 5) or (times >= 3 and 3) or (times == 2 and 2) or nil
        base = Fill(PickFresh(ctx, tier and Flavor.nemesis[tier] or T.deathKiller, seed), v)
    else
        base = Fill(PickFresh(ctx, T.deathUnknown, seed), v)
    end

    local prefix
    if ctx.lastDeath and entry.time and entry.time - ctx.lastDeath <= STREAK_SECONDS then
        prefix = (PickFresh(ctx, Flavor.deathStreak, seed):gsub("%s+$", ""))
    end

    local lastLevel = ctx.levelTimes[#ctx.levelTimes]
    local justLeveled = lastLevel and entry.time and entry.time - lastLevel <= 600
    -- A famous foe, the first time it kills me.
    local foe
    if d.killer and not ctx.killers[d.killer] then
        local name = d.killer:lower()
        for _, f in ipairs(Flavor.knownFoes) do
            if (f.exact and name == f.match) or (not f.exact and name:find(f.match, 1, true)) then
                foe = Pick(f.lines, seed)
                break
            end
        end
    end

    local suffix = foe
        or Flavor.deathMilestone[count]
        or (justLeveled and Flavor.deathAfterLevel)
        or Aside(ctx, Flavor.classDeath[classFile or ""], seed, 0.3)
        or Aside(ctx, Flavor.raceDeath[raceFile or ""], seed + 5, 0.25)
    return Join(prefix, base, suffix)
end

local function NarrateLevel(entry, d, v, seed, ctx)
    local classFile = CharTokens()
    local lvl = tonumber(d.level or entry.level) or 0
    v.level = lvl
    v.ord = OrdinalLevel(lvl)
    if lvl >= MaxLevel() then
        return Fill(PickFresh(ctx, T.levelMax, seed), v)
    end
    local base
    if lvl > 0 and lvl % 10 == 0 then
        base = Fill(PickFresh(ctx, T.levelMilestone, seed), v)
    else
        base = Fill(PickFresh(ctx, T.level, seed), v)
    end
    -- How quickly (or slowly) this level came, by the real clock.
    local pace
    if entry.time then
        local recent = 1
        for _, t in ipairs(ctx.levelTimes) do
            if entry.time - t <= 3600 then recent = recent + 1 end
        end
        local last = ctx.levelTimes[#ctx.levelTimes]
        if recent >= 3 then
            pace = Flavor.fastLevel[3]
        elseif recent == 2 then
            pace = Flavor.fastLevel[2]
        elseif last and entry.time - last >= 7 * 86400 then
            pace = Fill(Flavor.slowLevel, { days = Cardinal(math.floor((entry.time - last) / 86400)) })
        end
    end
    local classMoments = Flavor.classLevelMoments[classFile or ""]
    local suffix = (classMoments and classMoments[lvl]) or Flavor.levelMoments[lvl] or pace
        or Aside(ctx, Flavor.classLevel[classFile or ""], seed, 0.4)
    return Join(base, suffix)
end

function Narrator.Narrate(entry, hour, ctx)
    ctx = ctx or Narrator.NewContext()
    local d = entry.data or {}
    local t = entry.type
    local v = BaseVars(entry, EntryHour(entry, hour))
    local seed = (entry.time or 0) + (TYPE_SALT[t] or 0)

    if t == "zone" then
        v.zone = d.zone or v.zone
        v.place = entry.subzone or "the border"
        local base = Fill(PickFresh(ctx, T.zone, seed), v)
        local n = ctx.zones + 1
        local suffix
        if n % 10 == 0 then
            suffix = Fill(Flavor.zoneMilestone, { n = NUMBER_WORDS[n] or n })
        else
            local remarks = ZoneRemarks(v.zone)
            if #remarks > 0 then
                suffix = Pick(remarks, seed)
            else
                local _, raceFile = CharTokens()
                suffix = Aside(ctx, Flavor.raceZone[raceFile or ""], seed, 0.35)
            end
        end
        return Join(base, suffix)

    elseif t == "level" then
        return NarrateLevel(entry, d, v, seed, ctx)

    elseif t == "death" then
        return NarrateDeath(entry, d, v, seed, ctx)

    elseif t == "loot" then
        v.item = InkItem(d.itemName, d.quality)
        if d.quantity and d.quantity > 1 then
            v.item = d.quantity .. " of " .. v.item
        end
        if (d.quality or 0) >= 4 then
            if ctx.epics == 0 then return Fill(PickFresh(ctx, Flavor.firstEpic, seed), v) end
            return Fill(PickFresh(ctx, T.lootEpic, seed), v)
        end
        return Fill(PickFresh(ctx, T.loot, seed), v)

    elseif t == "achievement" then
        v.ach = d.name or "a deed most remarkable"
        return Fill(PickFresh(ctx, T.achievement, seed), v)

    elseif t == "mount" then
        v.mount = d.name or "a trusty steed"
        return Fill(PickFresh(ctx, T.mount, seed), v)

    elseif t == "pet" then
        v.pet = d.name or "a small companion"
        return Fill(PickFresh(ctx, T.pet, seed), v)

    elseif t == "group" then
        v.names = JoinNames(d.names or {})
        return Fill(PickFresh(ctx, T.group, seed), v)

    elseif t == "diary" then
        v.text = d.text or ""
        return Fill(PickFresh(ctx, T.diary, seed), v)

    elseif t == "haunt" then
        v.zone = d.zone or v.zone
        local pool = Flavor.haunt[d.visits] or Flavor.haunt[10]
        return Fill(PickFresh(ctx, pool, seed), v)

    elseif t == "wealth" then
        return Flavor.wealth[d.gold] or ("I counted " .. tostring(d.gold) .. " gold to my name.")

    elseif t == "profession" then
        v.skill = d.skill or "a trade"
        local rank = tonumber(d.rank) or 1
        local pool = Flavor.profession[rank] or Flavor.profession.learned
        local base = Fill(PickFresh(ctx, pool, seed), v)
        return Join(base, Aside(ctx, Flavor.professionAside[d.skill or ""], seed + 3, 0.6))

    elseif t == "quest" then
        v.quest = d.title and ("\"" .. d.title .. "\"") or "a task whose name escapes me"
        local pool = Flavor.questMilestone[tonumber(d.count) or 0]
        local text = Fill(pool and PickFresh(ctx, pool, seed) or "I completed {quest}.", v)
        -- American style: commas and periods go inside the quotation marks.
        -- (A title ending in ! or ? needs no period of its own.)
        text = text:gsub('"([%.,])', '%1"'):gsub('([!?])[%.,]"', '%1"')
        return text

    elseif t == "questLogFull" then
        return Fill(PickFresh(ctx, Flavor.questLogFull, seed), v)

    elseif t == "bigSale" then
        v.money = MoneyWords(tonumber(d.copper) or 0)
        v.Money = Capitalize(v.money)
        return Fill(PickFresh(ctx, Flavor.bigSale, seed), v)

    elseif t == "reunion" then
        v.names = JoinNames(d.names or {})
        return Fill(PickFresh(ctx, Flavor.reunion, seed), v)
    end

    return d.text or entry.text or ""
end

-- Narrate for display, falling back to the text saved at capture time.
-- Pass the running context when narrating in order; without one, the
-- memory up to this entry is worked out.
function Narrator.EntryText(entry, ctx)
    ctx = ctx or Narrator.ContextBefore(entry)
    local ok, text = pcall(Narrator.Narrate, entry, nil, ctx)
    if ok and text and text ~= "" then return text end
    return entry.text or ""
end

---------------------------------------------------------------------------
-- Chapter titles
---------------------------------------------------------------------------

-- Which "theme" an entry type counts towards, and how strongly.
local THEME_WEIGHT = {
    death = { "death", 1.5 },
    level = { "level", 1.3 },
    loot = { "loot", 1.0 },
    zone = { "zone", 0.9 },
    achievement = { "achievement", 1.2 },
    mount = { "collect", 2.0 },
    pet = { "collect", 1.5 },
    group = { "group", 1.0 },
    diary = { "diary", 0.4 },
    haunt = { "zone", 0.5 },
    wealth = { "loot", 1.0 },
    reunion = { "group", 1.2 },
    profession = { "craft", 1.0 },
    quest = { "quest", 1.0 },
    questLogFull = { "quest", 0.5 },
    bigSale = { "loot", 1.0 },
}

local TITLES = {
    quest = {
        "Of Errands and Their Rewards",
        "Wherein I Was Most Helpful",
        "Ten Bear Rumps, and Other Tasks",
        "The Questgiver's Favorite",
        "Of Strangers in Need, and There Were Many",
    },
    craft = {
        "Of Honest Work and Sore Hands",
        "Wherein I Learned a Trade",
        "The Apprentice's Lot",
        "Of Tools, and the Using of Them",
        "Of Craft and Patience",
    },
    death = {
        "A Day of Humbling Lessons",
        "Wherein I Did Die, and Die Again",
        "The Spirit Healer's Most Faithful Customer",
        "Of Many Roads, and Most of Them to the Graveyard",
        "Lessons Writ in Repair Bills",
        "The Long Walk Back",
    },
    level = {
        "Of Growing Pains in {zone}",
        "Onward and Ever Upward",
        "Wherein I Grew Mightier",
        "Of Trainers and Their Fees",
        "How I Waxed in Strength",
        "A Taller Me",
    },
    loot = {
        "The Treasures of {zone}",
        "Fortune Favoreth the Greedy",
        "Wherein My Packs Grew Heavy",
        "Of Glittering Things and Where I Found Them",
        "A Most Profitable Day",
    },
    zone = {
        "The Wandering Days",
        "Far From Home",
        "Of Roads Less Traveled",
        "Wherein I Unfolded Many Maps",
        "Whither the Road Led Me",
    },
    achievement = {
        "Of Deeds Worthy of a Banner",
        "Small Glories, Duly Recorded",
        "A Day of Great Accomplishment",
        "Honors, Fairly Won",
        "A Banner Day",
    },
    collect = {
        "Of New Friends with Four Legs",
        "The Stable Groweth",
        "Companions of the Road",
        "Of Steeds and Small Friends",
        "The Menagerie Groweth",
    },
    group = {
        "A Fellowship of the Road",
        "Wherein Strangers Became Allies",
        "Of the Company I Kept",
        "Many Hands, One Pull",
        "Of Friends Made on the Road",
    },
    diary = {
        "Musings in the Margin",
        "Thoughts by the Campfire",
        "Pages from Mine Own Hand",
        "In Mine Own Words",
        "A Day of Much Thinking",
    },
    mixed = {
        "A Little of Everything",
        "The Day Things Befell",
        "Of Adventures, Assorted",
        "Odds, Ends and Glory",
        "An Eventful Outing",
    },
    quiet = {
        "A Quiet Interlude",
        "The Calm Between",
        "Wherein Little Happened, and That Was Well",
        "A Gentle Day",
        "Of Small Things",
    },
}

-- Most frequent zone in a chapter's entries.
local function TopZone(entries)
    local counts, best, bestN = {}, nil, 0
    for _, e in ipairs(entries) do
        if e.zone then
            counts[e.zone] = (counts[e.zone] or 0) + 1
            if counts[e.zone] > bestN then best, bestN = e.zone, counts[e.zone] end
        end
    end
    return best
end
Narrator.TopZone = TopZone

-- Counts entries by type: { death = 3, loot = 1, ... }
function Narrator.Tally(chapter)
    local tally = {}
    for _, e in ipairs(chapter.entries or {}) do
        tally[e.type] = (tally[e.type] or 0) + 1
    end
    tally.questDone = tonumber(chapter.questsDone) or nil
    return tally
end

local function ChapterTheme(chapter)
    local entries = chapter.entries or {}
    local scores, total = {}, 0
    for _, e in ipairs(entries) do
        local tw = THEME_WEIGHT[e.type]
        if tw then
            scores[tw[1]] = (scores[tw[1]] or 0) + tw[2]
            total = total + tw[2]
        end
    end
    -- Quests are counted rather than written up, so weigh the count.
    local quests = tonumber(chapter.questsDone) or 0
    if quests > 0 then
        scores.quest = (scores.quest or 0) + quests * 0.25
        total = total + quests * 0.25
    end

    local theme, best = "quiet", 0
    for k, s in pairs(scores) do
        if s > best or (s == best and k < theme) then theme, best = k, s end
    end
    if total == 0 then
        theme = "quiet"
    elseif total >= 6 and best / total < 0.35 then
        theme = "mixed"
    end
    return theme
end

function Narrator.ChapterTitle(chapter)
    local entries = chapter.entries or {}
    local theme = ChapterTheme(chapter)

    -- Deterministic pick so a chapter keeps its title between viewings.
    local seed = math.floor((chapter.startTime or 0) / 7)
    local zone = TopZone(entries) or "Azeroth"
    return Fill(Pick(TITLES[theme], seed), { zone = zone })
end

local OPENINGS = {
    "{When} I took up the road once more.",
    "My tale resumeth {when}, in {zone}.",
    "I stretched, looked to my packs, and set forth {when}.",
    "Another day, another page. I began in {zone}.",
    "I took up my pen and my sword {when}, in {zone}, and not in that order.",
    "{When} I laced my boots and stepped out into {zone}.",
    "The road called, and {when} I answered it.",
    "I dusted off my armor and began anew in {zone}.",
    "{When} I opened this book again and found {zone} waiting for me.",
    "Adventure would not seek itself. {When} I went looking for it in {zone}.",
}

-- The player's own clock (not the game's), for remarks about late nights.
local function RealHour(t)
    if not t then return nil end
    return tonumber(date("%H", t))
end

-- A calendar day number, for comparing days by the player's own clock.
local function DayNumber(t)
    local d = date("*t", t)
    return math.floor(time({ year = d.year, month = d.month, day = d.day, hour = 12 }) / 86400)
end

local function HolidayRemark(d)
    local line = Flavor.holidays[d.month .. "-" .. d.day]
    if line then return line end
    -- Fourth Thursday of November.
    if d.month == 11 and d.wday == 5 and d.day >= 22 and d.day <= 28 then
        return Flavor.pilgrimsBounty
    end
end

-- Remarks about when this chapter was played, most notable first.
local function RealLifeRemarks(chapter, index, chapters)
    local t = chapter.startTime
    if not t then return {} end
    local d = date("*t", t)
    local remarks = {}
    local function add(line) if line then remarks[#remarks + 1] = Capitalize(line) end end
    local sittings = 1

    add(HolidayRemark(d))

    local first = chapters and chapters[1]
    if first and first.startTime and first ~= chapter then
        local fd = date("*t", first.startTime)
        if fd.month == d.month and fd.day == d.day and d.year > fd.year then
            add(Pick(Flavor.anniversary, t))
        end
    end

    local prev = chapters and index and chapters[index - 1]
    if prev and prev.startTime then
        local days = math.floor((t - (prev.endTime or prev.startTime)) / 86400)
        for _, tier in ipairs(Flavor.absence) do
            if days >= tier.days then
                add(Fill(Pick(tier.lines, t), { days = Cardinal(days) }))
                break
            end
        end
    end

    if d.hour < 5 then
        add(Pick(Flavor.lateNightOpening, t))
    elseif d.hour < 7 then
        add(Pick(Flavor.earlyMorningOpening, t))
    end

    if chapters and index then
        local today = DayNumber(t)
        for j = index - 1, 1, -1 do
            if chapters[j].startTime and DayNumber(chapters[j].startTime) == today then sittings = sittings + 1 end
        end
        if sittings >= 3 then
            add(Fill(Flavor.sittingsToday, { nth = Ordinal(sittings) }))
        elseif sittings == 1 then
            local streak, cur = 1, today
            for j = index - 1, 1, -1 do
                local dj = chapters[j].startTime and DayNumber(chapters[j].startTime)
                if dj == cur - 1 then
                    streak, cur = streak + 1, dj
                elseif dj ~= cur then
                    break
                end
            end
            if streak >= 3 then add(Fill(Flavor.dayStreak, { nth = Ordinal(streak) })) end
        end
    end

    -- Day-of-week remarks only on the day's first sitting.
    local w = Flavor.weekday
    if sittings > 1 then
        -- nothing
    elseif d.wday == 6 and d.hour >= 18 then
        add(w.fridayNight)
    elseif d.wday == 2 and d.hour >= 7 then
        add(w.monday)
    elseif (d.wday == 1 or d.wday == 7) and d.hour >= 7 and d.hour < 12 then
        add(w.weekendMorning)
    elseif d.wday >= 2 and d.wday <= 6 and d.hour >= 11 and d.hour < 14 then
        add(w.lunch)
    end
    return remarks
end

function Narrator.ChapterOpening(chapter, index, chapters)
    local first = (chapter.entries or {})[1]
    local v = BaseVars(first or {}, first and EntryHour(first))
    v.zone = (first and first.zone) or TopZone(chapter.entries or {}) or "Azeroth"

    local remarks = RealLifeRemarks(chapter, index, chapters)
    if #remarks > 0 then
        return Fill(Join(remarks[1], remarks[2]), v)
    end
    return Fill(Pick(OPENINGS, chapter.startTime or 0), v)
end

local TALLY_ORDER = {
    { "zone", "new land", "new lands" },
    { "level", "level gained", "levels gained" },
    { "questDone", "quest completed", "quests completed" },
    { "loot", "treasure", "treasures" },
    { "achievement", "honor", "honors" },
    { "mount", "steed", "steeds" },
    { "pet", "companion", "companions" },
    { "group", "new fellowship", "new fellowships" },
    { "reunion", "reunion", "reunions" },
    { "haunt", "old haunt revisited", "old haunts revisited" },
    { "wealth", "fortune made", "fortunes made" },
    { "profession", "step in a trade", "steps in a trade" },
    { "death", "death", "deaths" },
    { "diary", "private musing", "private musings" },
}

-- "3 new lands, 2 levels gained, 4 deaths"
function Narrator.TallyLine(chapter)
    local tally = Narrator.Tally(chapter)
    local parts = {}
    for _, row in ipairs(TALLY_ORDER) do
        local n = tally[row[1]]
        if n and n > 0 then
            table.insert(parts, n .. " " .. (n == 1 and row[2] or row[3]))
        end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, ", ")
end


-- The last /diary line of a chapter, if short enough to quote.
local function LastDiaryLine(chapter)
    local entries = chapter.entries or {}
    for i = #entries, 1, -1 do
        local e = entries[i]
        if e.type == "diary" and e.data and e.data.text and #e.data.text <= 140 then
            return e.data.text
        end
    end
end

-- A closing line for a finished chapter, or nil while it's still being written.
function Narrator.ChapterEpilogue(chapter, isCurrent)
    if isCurrent or not chapter.endTime then return nil end
    local tally = Narrator.Tally(chapter)
    local hour = RealHour(chapter.endTime)
    local pool
    if hour and hour >= 1 and hour < 6 then
        pool = Flavor.epilogue.lateNight
    else
        pool = Flavor.epilogue[ChapterTheme(chapter)] or Flavor.epilogue.mixed
    end
    local levels = tally.level or 0
    local closing = Fill(Pick(pool, chapter.endTime), {
        deaths = Cardinal(tally.death or 0),
        times = Times(tally.death or 0),
        levels = Cardinal(levels),
        levelsS = levels == 1 and "" or "s",
    })

    -- How long the sitting lasted.
    local seconds = chapter.endTime - (chapter.startTime or chapter.endTime)
    local hours = math.floor(seconds / 3600)
    local length
    if seconds < 15 * 60 then
        length = Flavor.duration.short
    elseif hours >= 6 then
        length = Fill(Flavor.duration.marathon, { hours = Capitalize(Cardinal(hours)) })
    elseif hours >= 3 then
        length = Fill(Flavor.duration.long, { hours = Cardinal(hours) })
    end
    -- Your own words, quoted back (unless the chapter was all diary anyway).
    local quote
    local text = LastDiaryLine(chapter)
    if text and ChapterTheme(chapter) ~= "diary" then
        quote = Fill(Pick(Flavor.diaryQuote, chapter.startTime or 0), { text = text })
    end

    -- The day's takings: only for a gain or loss of at least a gold piece.
    -- A big repair bill or a good day at the merchants is mentioned instead.
    local money
    local GOLD = 10000
    local repairs = tonumber(chapter.repairSpent) or 0
    local sold = tonumber(chapter.merchantGain) or 0
    local seedM = chapter.endTime
    if chapter.moneyStart and chapter.moneyEnd then
        local delta = chapter.moneyEnd - chapter.moneyStart
        local vars = { money = MoneyWords(delta), repair = MoneyWords(repairs), sold = MoneyWords(sold) }
        vars.Money, vars.Sold = Capitalize(vars.money), Capitalize(vars.sold)
        if chapter.moneyEnd < 100 and (tonumber(chapter.startLevel) or 0) >= 10 then
            money = Fill(Pick(Flavor.money.broke, seedM), vars)
        elseif repairs >= GOLD and delta < 0 then
            money = Fill(Pick(Flavor.money.repairs, seedM), vars)
        elseif sold >= GOLD and delta > 0 then
            money = Fill(Pick(Flavor.money.merchant, seedM), vars)
        elseif math.abs(delta) >= GOLD then
            local pool = delta > 0 and Flavor.money.gain or Flavor.money.loss
            money = Fill(Pick(pool, seedM), vars)
        end
    end

    -- Quests: a busy day, or one spent collecting tasks rather than doing them.
    local questLine
    local done, taken = tonumber(chapter.questsDone) or 0, tonumber(chapter.questsTaken) or 0
    local qv = { done = Cardinal(done), Done = Capitalize(Cardinal(done)),
        taken = Cardinal(taken), Taken = Capitalize(Cardinal(taken)) }
    if taken >= 8 and taken - done >= 5 then
        questLine = Fill(Pick(Flavor.questDay.hoarder, seedM), qv)
    elseif done >= 10 then
        questLine = Fill(Pick(Flavor.questDay.busy, seedM), qv)
    end

    -- At most three remarks after the closing line, so it stays a closing
    -- and not a speech: your own words first, then money, quests, length.
    local extras = {}
    for _, line in ipairs({ quote or false, money or false, questLine or false, length or false }) do
        if line and #extras < 3 then extras[#extras + 1] = line end
    end
    return Join(closing, extras[1], extras[2], extras[3])
end

-- The hero's epithet, earned from the whole journal ("the Oft-Slain").
-- /chronicle epithet sets one by hand, or "none" for no epithet.
function Narrator.Epithet()
    local c = Subject()
    if c and c.epithet then
        if c.epithet == "none" then return nil end
        return c.epithet
    end
    local stats = { death = 0, loot = 0, zone = 0, group = 0, diary = 0, level = 0, profession = 0,
        quests = tonumber(c and c.questsDone) or 0 }
    local entries = 0
    for _, ch in ipairs((c and c.chapters) or {}) do
        for _, e in ipairs(ch.entries or {}) do
            entries = entries + 1
            if stats[e.type] then stats[e.type] = stats[e.type] + 1 end
            if e.type == "level" and (tonumber(e.data and e.data.level) or 0) >= MaxLevel() then
                stats.maxLevel = true
            end
        end
    end
    if entries == 0 then return nil end
    if (tonumber(c and c.level) or 0) >= MaxLevel() then stats.maxLevel = true end
    for _, rule in ipairs(Flavor.epithets) do
        local ok, fits = pcall(rule.test, stats)
        if ok and fits then return rule.title end
    end
end

-- "Upon the road 34 days, across 51 sittings, some 80 hours in all."
function Narrator.JourneyLine()
    local c = Subject()
    local days, sittings, seconds = {}, 0, 0
    local dayCount = 0
    for _, ch in ipairs((c and c.chapters) or {}) do
        if ch.startTime and #(ch.entries or {}) > 0 then
            sittings = sittings + 1
            local dn = DayNumber(ch.startTime)
            if not days[dn] then days[dn] = true; dayCount = dayCount + 1 end
            local finish = ch.endTime or ((ch == Chronicle.currentChapter) and time()) or ch.startTime
            seconds = seconds + math.max(0, finish - ch.startTime)
        end
    end
    if sittings == 0 then return nil end
    local hours = math.max(1, math.floor(seconds / 3600 + 0.5))
    return Fill(Flavor.journey, {
        days = Cardinal(dayCount), daysS = dayCount == 1 and "" or "s",
        sittings = Cardinal(sittings), sittingsS = sittings == 1 and "" or "s",
        hours = Cardinal(hours), hoursS = hours == 1 and "" or "s",
    })
end
