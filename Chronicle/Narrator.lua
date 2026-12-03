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
    if hour >= 12 and hour < 17 then return "whilst the sun stood high" end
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

-- Darker versions of the item quality colours, readable on parchment.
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
    "{When} I did set foot in {zone} for the very first time. It smelt of adventure, and faintly of murlocs.",
    "The road brought me unto {zone}, a land I had never beheld. I said as much aloud, though none were there to hear it.",
    "I came into {zone}, squinting at my map as though it owed me coin.",
    "New lands! {zone} lay before me {when}, full of promise and of most ill-tempered beasts.",
    "{When} I crossed into {zone}. The folk thereabouts held no feast in mine honour. Most discourteous.",
    "Mine first steps in {zone}. I marked well where the flight master kept his roost, should I have need to flee.",
    "I wandered into {zone} {when} and resolved, then and there, that here my tale would grow more wondrous.",
    "Somewhere nigh {place} I perceived that I stood now in {zone}. A fresh page for a fresh land.",
}

T.level = {
    "{When} I attained the {ord} level. Somewhere a trainer did rub his hands and make ready his reckoning.",
    "The {ord} level! I felt me a little taller, a little stronger, and a great deal poorer once the trainer had his due.",
    "A golden light, a chime most triumphant: I was become of the {ord} level. The wolves nearby were unmoved.",
    "In {zone} I grew unto the {ord} level. {place} shall ever be remembered as the place where it befell.",
    "With a flash of light I reached the {ord} level. My packs were yet full of grey rubbish, but my spirits were high.",
    "The {ord} level, attained {when}. I marked the occasion with a brief and most dignified dance.",
}

T.levelMilestone = {
    "The {ord} level! A milestone. I paused in {zone} to reckon how far the road had brought me.",
    "{When} I reached the {ord} level. Bards would sing of it, had any bards been paying heed.",
    "The {ord} level at last. I counted my coin, I counted my scars, and found that both had grown.",
}

T.levelMax = {
    "THE {ord} LEVEL. I have reached the very summit of mortal might. The true adventure, all agree, beginneth now.",
    "{When}, in {zone}, I attained the {ord} level. No more doth the bar of experience vex me. There is only glory now, and mayhap raiding.",
    "The last chime of all: the {ord} level. I stood a moment in {place} and let it sink in, then went in search of trouble.",
}

T.deathKiller = {
    "{When} I was slain by {killer} in {place}. A lesson, chiefly for the spirit healer.",
    "{killer} did put a most sudden end to my designs in {zone}. The long walk back from the graveyard gave me much to ponder.",
    "I fell to {killer}. In fairness, {killer} had plainly been practising.",
    "I was laid low by {killer} near {place}. When I tell this tale hereafter, I shall tell it otherwise. Much otherwise.",
    "{When} {killer} taught me a sharp lesson in humility. I took the lesson lying down, being dead.",
    "{killer} and I fell to disputing in {zone}. {killer} carried the argument.",
}

T.deathEnv = {
    Falling = {
        "I learnt {when} that the ground in {zone} is every bit as hard as it looketh.",
        "A short cliff, a long fall. I perished in {place}, vanquished by the very earth.",
        "I essayed to take the scenic road down. The scenery won.",
    },
    Drowning = {
        "I held my breath for somewhat less time than was required, and so drowned in {zone}.",
        "The waters nigh {place} claimed me. Alas, I was not born with gills.",
    },
    Fatigue = {
        "I swam too far into the unknown deep and was taken by sheer weariness. The sea keepeth her secrets.",
    },
    Fire = {
        "I stood in the fire. Verily, we all knew this day would come.",
        "{When} I learnt that fire is hot. Let it be recorded at {place}.",
    },
    Lava = {
        "I mistook the molten rock for a warm bath. It was no warm bath.",
        "The molten rock, one; myself, none. A brief and fiery end in {zone}.",
    },
    Slime = {
        "I slipped into the slime and climbed not out again. A sticky end, and no mistake.",
    },
}

T.deathUnknown = {
    "{When} I died in {place}. The particulars are hazy; the shame is not.",
    "I perished in {zone}. Those who saw it declined to speak of it.",
    "Death came for me nigh {place}. The spirit healer, as ever, was most understanding.",
    "{When} I made an unlooked-for journey to the graveyard. The view, at least, was fair.",
    "A dark hour in {zone}: I fell. History may be kind. This journal shall not.",
}

T.loot = {
    "{When} I came upon {item}. I turned it over, admired it, and showed it to all who stood nearby.",
    "Fortune smiled on me in {place}: {item} fell into my pack.",
    "From the spoils of {zone} I prised {item}. A rare find, and well I knew it.",
    "Amongst the usual linen and wolf meat lay {item}. I held a small and private celebration.",
    "{item}! I looked twice to be certain mine eyes did not deceive me.",
    "{When} {zone} gave up a treasure unto me: {item}. I let on that I had planned it all along.",
}

T.lootEpic = {
    "Purple light spilled forth from the spoils: {item}! I shall remember this hour in {zone} till my dying day (and my several dying days thereafter).",
    "{When} I won {item}. Somewhere, a guild hall erupted in cheers.",
    "The odds said nay. The spoils said {item}. I was struck dumb, though but briefly.",
}

T.achievement = {
    "{When} I earned the honour \"{ach}\". A bright banner, a modest fanfare, and a most immodest grin.",
    "\"{ach}\": done. I have added it to the list of things to mention in passing, often.",
    "An honour won in {zone}: \"{ach}\". The heavens took note.",
    "I earned \"{ach}\". Not every hero is given a banner, but I was.",
}

T.mount = {
    "{When} I gained a new steed: {mount}. Walking is for other folk now.",
    "A new beast joined my stable: {mount}. I rode it in a small and smug circle.",
    "I came by {mount}. The road ahead seemed suddenly a great deal shorter.",
}

T.pet = {
    "A new companion: {pet}. It straightway began to follow me everywhere, as companions do.",
    "{When} I took in {pet}. I weighed many names, and gave it many snacks.",
    "I gained {pet}, a small friend for the long road through {zone}.",
}

T.group = {
    "{When} I joined company with {names} for the first time. Our greetings were brief; the pulling of foes was not.",
    "In {zone} I fell in with {names}. New names for my book of fellow travellers.",
    "Upon the road I met {names}. Strangers became allies, at least until the spoils were divided.",
    "{names} and I shared a company for the first time. Of who pulled the extra foe, I shall say nothing.",
    "For the first time I travelled with {names}. I strove to make a good impression and mostly did.",
}

T.diary = {
    "{text}",
}

-- Different seed offsets per type so two moments at the same second differ.
local TYPE_SALT = {
    zone = 3, level = 7, death = 11, loot = 13, achievement = 17,
    mount = 19, pet = 23, group = 29, diary = 31,
}

local function OrdinalLevel(n)
    n = tonumber(n)
    if not n then return "next" end
    return n .. DaySuffix(n)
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

function Narrator.Narrate(entry, hour)
    local d = entry.data or {}
    local t = entry.type
    local v = BaseVars(entry, EntryHour(entry, hour))
    local seed = (entry.time or 0) + (TYPE_SALT[t] or 0)

    if t == "zone" then
        v.zone = d.zone or v.zone
        return Fill(Pick(T.zone, seed), v)

    elseif t == "level" then
        local lvl = tonumber(d.level or entry.level) or 0
        v.level = lvl
        v.ord = OrdinalLevel(lvl)
        if lvl >= MaxLevel() then
            return Fill(Pick(T.levelMax, seed), v)
        elseif lvl > 0 and lvl % 10 == 0 then
            return Fill(Pick(T.levelMilestone, seed), v)
        end
        return Fill(Pick(T.level, seed), v)

    elseif t == "death" then
        if d.environment and T.deathEnv[d.environment] then
            return Fill(Pick(T.deathEnv[d.environment], seed), v)
        elseif d.killer then
            v.killer = d.killer
            return Fill(Pick(T.deathKiller, seed), v)
        end
        return Fill(Pick(T.deathUnknown, seed), v)

    elseif t == "loot" then
        v.item = InkItem(d.itemName, d.quality)
        if d.quantity and d.quantity > 1 then
            v.item = d.quantity .. " of " .. v.item
        end
        if (d.quality or 0) >= 4 then
            return Fill(Pick(T.lootEpic, seed), v)
        end
        return Fill(Pick(T.loot, seed), v)

    elseif t == "achievement" then
        v.ach = d.name or "a deed most remarkable"
        return Fill(Pick(T.achievement, seed), v)

    elseif t == "mount" then
        v.mount = d.name or "a trusty steed"
        return Fill(Pick(T.mount, seed), v)

    elseif t == "pet" then
        v.pet = d.name or "a small companion"
        return Fill(Pick(T.pet, seed), v)

    elseif t == "group" then
        v.names = JoinNames(d.names or {})
        return Fill(Pick(T.group, seed), v)

    elseif t == "diary" then
        v.text = d.text or ""
        return Fill(Pick(T.diary, seed), v)
    end

    return d.text or entry.text or ""
end

-- Narrate for display, falling back to the text saved at capture time.
function Narrator.EntryText(entry)
    local ok, text = pcall(Narrator.Narrate, entry)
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
}

local TITLES = {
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
    },
    loot = {
        "The Treasures of {zone}",
        "Fortune Favoureth the Greedy",
        "Wherein My Packs Grew Heavy",
        "Of Glittering Things and Where I Found Them",
        "A Most Profitable Day",
    },
    zone = {
        "The Wandering Days",
        "Far From Home",
        "Of Roads Less Travelled",
        "Wherein I Unfolded Many Maps",
        "Whither the Road Led Me",
    },
    achievement = {
        "Of Deeds Worthy of a Banner",
        "Small Glories, Duly Recorded",
        "A Day of Great Accomplishment",
    },
    collect = {
        "Of New Friends with Four Legs",
        "The Stable Groweth",
        "Companions of the Road",
    },
    group = {
        "A Fellowship of the Road",
        "Wherein Strangers Became Allies",
        "Of the Company I Kept",
        "Many Hands, One Pull",
    },
    diary = {
        "Musings in the Margin",
        "Thoughts by the Campfire",
        "Pages from Mine Own Hand",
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
    return tally
end

function Narrator.ChapterTitle(chapter)
    local entries = chapter.entries or {}
    local scores, total = {}, 0
    for _, e in ipairs(entries) do
        local tw = THEME_WEIGHT[e.type]
        if tw then
            scores[tw[1]] = (scores[tw[1]] or 0) + tw[2]
            total = total + tw[2]
        end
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
}

function Narrator.ChapterOpening(chapter)
    local first = (chapter.entries or {})[1]
    local v = BaseVars(first or {}, first and EntryHour(first))
    v.zone = (first and first.zone) or TopZone(chapter.entries or {}) or "Azeroth"
    return Fill(Pick(OPENINGS, chapter.startTime or 0), v)
end

local TALLY_ORDER = {
    { "zone", "new land", "new lands" },
    { "level", "level gained", "levels gained" },
    { "loot", "treasure", "treasures" },
    { "achievement", "honour", "honours" },
    { "mount", "steed", "steeds" },
    { "pet", "companion", "companions" },
    { "group", "new fellowship", "new fellowships" },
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
