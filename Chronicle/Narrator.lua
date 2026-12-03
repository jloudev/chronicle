-- Chronicle: Narrator
-- Turns raw moments into prose, and sessions into chapter titles.
--
-- Templates use {placeholders}:
--   {player} {zone} {sub} {place} {when} {When} {level} {item} {killer}
--   {names} {ach} {mount} {pet} {text} {count}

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
        return list[(seed % #list) + 1]
    end
    return list[math.random(#list)]
end

local function WhenPhrase(hour)
    if type(hour) ~= "number" then return "one day" end
    if hour >= 5 and hour < 9 then return "at dawn" end
    if hour >= 9 and hour < 12 then return "in the morning" end
    if hour >= 12 and hour < 17 then return "in the afternoon" end
    if hour >= 17 and hour < 21 then return "as evening fell" end
    return "in the dead of night"
end

local function Capitalize(s)
    return (s:gsub("^%l", string.upper))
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
    return table.concat(names, ", ", 1, 3) .. " and " .. (n - 3) .. " others"
end

local function MaxLevel()
    local lvl = Chronicle.SafeCall(GetMaxPlayerLevel)
    if type(lvl) == "number" and lvl > 0 then return lvl end
    return 60
end

---------------------------------------------------------------------------
-- Sentence templates
---------------------------------------------------------------------------

local T = {}

T.zone = {
    "{When}, {player} set foot in {zone} for the very first time. It smelled of adventure, and faintly of murlocs.",
    "The road led to {zone}. {player} had never been here before, and said so loudly to no one in particular.",
    "{player} arrived in {zone}, squinting at the map as if it owed them money.",
    "New lands! {zone} unfolded before {player} {when}, full of promise and suspiciously aggressive wildlife.",
    "{When}, {player} crossed into {zone}. The locals did not throw a parade. Rude, frankly.",
    "First steps in {zone}. {player} made a mental note of where the nearest flight master was. Just in case.",
    "{player} wandered into {zone} {when} and decided, on the spot, that this was where the story got interesting.",
    "Somewhere around {place}, {player} realised they were officially in {zone}. A fresh page for a fresh land.",
}

T.level = {
    "{When}, {player} reached level {level}. Somewhere, a trainer rubbed their hands together and readied the invoice.",
    "Level {level}! {player} felt a little taller, a little stronger, and a lot poorer after visiting the trainer.",
    "A golden light, a triumphant chime: {player} was now level {level}. The nearby wolves were not impressed.",
    "{player} grew to level {level} in {zone}. {place} would forever be remembered as the spot where it happened.",
    "With a flash of light, {player} became level {level}. The bags were still full of grey items, but spirits were high.",
    "Level {level}, reached {when}. {player} celebrated with a brief, dignified dance.",
}

T.levelMilestone = {
    "Level {level}. A milestone! {player} paused in {zone} to take stock of how far the road had come.",
    "{When}, {player} reached level {level}. Bards would sing of it, if any bards had been paying attention.",
    "Level {level} at last. {player} counted their gold, counted their scars, and found both had grown.",
}

T.levelMax = {
    "LEVEL {level}. {player} had reached the summit of mortal power. The real adventure, everyone agreed, starts now.",
    "{When}, in {zone}, {player} reached level {level}. No more experience bar. Only glory, and possibly raiding.",
    "The final ding: level {level}. {player} stood a moment in {place}, let it sink in, then went looking for trouble.",
}

T.deathKiller = {
    "{When}, {player} was slain by {killer} in {place}. A learning experience, mostly for the spirit healer.",
    "{killer} put an abrupt end to {player}'s plans in {zone}. The corpse run was long and full of reflection.",
    "{player} fell to {killer}. In fairness, {killer} seemed to have been practising.",
    "Defeated by {killer} near {place}. {player} would tell the story differently later. Much differently.",
    "{When}, {killer} taught {player} a sharp lesson about overconfidence. Class dismissed, permanently, until the corpse run.",
    "{player} and {killer} had a disagreement in {zone}. {killer} won the argument.",
}

T.deathEnv = {
    Falling = {
        "{player} discovered, {when}, that gravity in {zone} works exactly as advertised.",
        "A short cliff, a long fall. {player} died in {place}, defeated by the ground itself.",
        "{player} tried to take the scenic route down. The scenery won.",
    },
    Drowning = {
        "{player} held their breath for slightly less time than required. Drowned in {zone}.",
        "The waters near {place} claimed {player}. Gills, sadly, were not part of the kit.",
    },
    Fatigue = {
        "{player} swam too far into the unknown and was claimed by sheer exhaustion. The sea keeps its secrets.",
    },
    Fire = {
        "{player} stood in the fire. We all knew this day would come.",
        "{When}, {player} learned that fire is hot. Lesson recorded at {place}.",
    },
    Lava = {
        "{player} mistook the lava for a warm bath. It was not a warm bath.",
        "Molten rock, one; {player}, nil. A brief and spicy end in {zone}.",
    },
    Slime = {
        "{player} slipped into the slime and did not climb out. A sticky end, quite literally.",
    },
}

T.deathUnknown = {
    "{When}, {player} died in {place}. The details are hazy; the embarrassment is not.",
    "{player} perished in {zone}. Witnesses declined to comment.",
    "Death came for {player} near {place}. The spirit healer, as ever, was very understanding.",
    "{player} took an unscheduled trip to the graveyard {when}. The view was nice, at least.",
    "A dark moment in {zone}: {player} fell. History will be kind. This diary, less so.",
}

T.loot = {
    "{When}, {player} found {item}. It was immediately inspected, admired, and shown to anyone standing nearby.",
    "Fortune smiled in {place}: {item} dropped into {player}'s bags.",
    "{player} pried {item} from the spoils of {zone}. A rare find, and they knew it.",
    "Among the usual linen and wolf meat lay {item}. {player} did a small, private celebration.",
    "{item}! {player} checked twice to be sure it was real.",
    "{When}, {zone} gave up a treasure: {item}. {player} pretended this was all part of the plan.",
}

T.lootEpic = {
    "Purple light spilled from the loot window: {item}! {player} would remember this moment in {zone} forever.",
    "{When}, {player} obtained {item}. Somewhere, a guild chat erupted.",
    "The odds said no. The loot said {item}. {player} was speechless (briefly).",
}

T.achievement = {
    "{When}, {player} earned the achievement \"{ach}\". A shiny banner, a modest fanfare, an immodest grin.",
    "\"{ach}\": done. {player} added it to the list of things to casually mention later.",
    "Achievement unlocked in {zone}: \"{ach}\". The universe took note.",
    "{player} earned \"{ach}\". Not every hero gets a banner, but this one did.",
}

T.mount = {
    "{When}, {player} gained a new mount: {mount}. Walking was, at last, for other people.",
    "A new steed joined the stable: {mount}. {player} rode it in a small, smug circle.",
    "{player} acquired {mount}. The road ahead suddenly looked a lot shorter.",
}

T.pet = {
    "A new companion: {pet}. It immediately began following {player} everywhere, as companions do.",
    "{When}, {player} adopted {pet}. Names were considered. Snacks were provided.",
    "{player} gained {pet}, a tiny friend for the long road through {zone}.",
}

T.group = {
    "{When}, {player} joined forces with {names} for the first time. Introductions were brief; the pulling was not.",
    "In {zone}, {player} grouped up with {names}. A new name in the address book of adventure.",
    "{player} met {names} on the road. Strangers became allies, at least until the loot was rolled.",
    "{names} and {player} shared a party for the first time. History doesn't record who pulled the extra mob.",
    "First time in a group with {names}. {player} tried to make a good impression and mostly succeeded.",
}

T.diary = {
    "{text}",
}

---------------------------------------------------------------------------
-- Narrate one entry
---------------------------------------------------------------------------

local function BaseVars(entry, hour)
    local player = (Chronicle.char and Chronicle.char.name) or "our hero"
    local when = WhenPhrase(hour)
    return {
        player = player,
        zone = entry.zone or "parts unknown",
        sub = entry.subzone or entry.zone or "parts unknown",
        place = entry.subzone or entry.zone or "parts unknown",
        when = when,
        When = Capitalize(when),
        level = entry.level or "?",
    }
end

function Narrator.Narrate(entry, hour)
    local d = entry.data or {}
    local v = BaseVars(entry, hour)
    local t = entry.type

    if t == "zone" then
        v.zone = d.zone or v.zone
        return Fill(Pick(T.zone), v)

    elseif t == "level" then
        v.level = d.level or v.level
        local lvl = tonumber(v.level) or 0
        if lvl >= MaxLevel() then
            return Fill(Pick(T.levelMax), v)
        elseif lvl > 0 and lvl % 10 == 0 then
            return Fill(Pick(T.levelMilestone), v)
        end
        return Fill(Pick(T.level), v)

    elseif t == "death" then
        if d.environment and T.deathEnv[d.environment] then
            return Fill(Pick(T.deathEnv[d.environment]), v)
        elseif d.killer then
            v.killer = d.killer
            return Fill(Pick(T.deathKiller), v)
        end
        return Fill(Pick(T.deathUnknown), v)

    elseif t == "loot" then
        v.item = InkItem(d.itemName, d.quality)
        if d.quantity and d.quantity > 1 then
            v.item = d.quantity .. "x " .. v.item
        end
        if (d.quality or 0) >= 4 then
            return Fill(Pick(T.lootEpic), v)
        end
        return Fill(Pick(T.loot), v)

    elseif t == "achievement" then
        v.ach = d.name or "something remarkable"
        return Fill(Pick(T.achievement), v)

    elseif t == "mount" then
        v.mount = d.name or "a trusty steed"
        return Fill(Pick(T.mount), v)

    elseif t == "pet" then
        v.pet = d.name or "a small companion"
        return Fill(Pick(T.pet), v)

    elseif t == "group" then
        v.names = JoinNames(d.names or {})
        return Fill(Pick(T.group), v)

    elseif t == "diary" then
        v.text = d.text or ""
        return Fill(Pick(T.diary), v)
    end

    return d.text or ""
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
        "The Spirit Healer's Favourite Customer",
        "Many Roads, Most of Them to the Graveyard",
        "In Which Gravity and Monsters Were Undefeated",
        "Lessons Written in Repair Bills",
        "The Corpse Run Chronicles",
    },
    level = {
        "Growing Pains in {zone}",
        "Onward and Upward",
        "The Experience Bar Trembles",
        "A Hero Grows Taller",
        "Of Dings and Trainers",
    },
    loot = {
        "Treasures of {zone}",
        "Fortune Favours the Greedy",
        "Bags Heavier Than Before",
        "The Glittering Haul",
        "Shiny Things and Where to Find Them",
    },
    zone = {
        "The Wandering Days",
        "Far From Home",
        "Maps, Mostly Unfolded",
        "Roads Less Travelled",
        "Where the Road Led Next",
    },
    achievement = {
        "Feats Worth a Banner",
        "Small Glories, Neatly Recorded",
        "A Day of Accomplishments",
    },
    collect = {
        "New Friends With Four Legs",
        "The Growing Stable",
        "Companions of the Road",
    },
    group = {
        "Fellowship of the Road",
        "Strangers Become Allies",
        "Many Hands, One Pull",
        "The Company We Keep",
    },
    diary = {
        "Musings and Margins",
        "Thoughts by the Campfire",
        "Pages From a Private Hand",
    },
    mixed = {
        "A Little of Everything",
        "The Day Things Happened",
        "An Eventful Outing",
        "Adventures, Assorted",
        "Odds, Ends and Glory",
    },
    quiet = {
        "A Quiet Interlude",
        "The Calm Between",
        "Nothing Much, and That Was Fine",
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
    local seed = math.floor((chapter.startTime or 0) / 7) + #entries
    local zone = TopZone(entries) or "Azeroth"
    return Fill(Pick(TITLES[theme], seed), { zone = zone })
end

local OPENINGS = {
    "{When}, {player} took up the road once more.",
    "The tale resumed {when}, with {player} in {zone}.",
    "{player} stretched, checked their bags, and set out {when}.",
    "Another day, another page. {player} began in {zone}.",
}

function Narrator.ChapterOpening(chapter)
    local first = (chapter.entries or {})[1]
    local hour
    if first and first.gameTime then hour = tonumber(first.gameTime:match("^(%d+)")) end
    local v = BaseVars(first or {}, hour)
    v.zone = (first and first.zone) or TopZone(chapter.entries or {}) or "Azeroth"
    return Fill(Pick(OPENINGS, chapter.startTime or 0), v)
end

local TALLY_ORDER = {
    { "zone", "new place", "new places" },
    { "level", "level gained", "levels gained" },
    { "loot", "treasure", "treasures" },
    { "achievement", "achievement", "achievements" },
    { "mount", "mount", "mounts" },
    { "pet", "companion", "companions" },
    { "group", "new ally group", "new ally groups" },
    { "death", "death", "deaths" },
    { "diary", "diary note", "diary notes" },
}

-- "3 new places, 2 levels gained, 4 deaths"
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
