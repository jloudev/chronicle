-- Chronicle: Core
-- Saved data, sessions (chapters) and the shared helpers the other files use.
--
-- ChronicleDB layout:
--   ChronicleDB = {
--     version = 1,
--     chars = {
--       ["Name-Realm"] = {
--         name, realm, class, race,
--         seenZones      = { [zoneName] = firstVisitTime },
--         seenGroupmates = { ["Name-Realm"] = firstGroupedTime },
--         seenCollect    = { ["mount:Name"] = time, ["pet:Name"] = time },
--         lastLogout     = time,
--         chapters = {
--           { startTime, endTime, startLevel, entries = {
--               { type, time, gameTime, zone, subzone, level, text, data = {...} }, ... } },
--         },
--       },
--     },
--   }

local ADDON_NAME, ns = ...

local Chronicle = {}
ns.Chronicle = Chronicle
_G.Chronicle = Chronicle -- handy for /dump and for other addons

Chronicle.VERSION = "1.0.0"
Chronicle.DB_VERSION = 1

-- A logout followed by a login within this many seconds is treated as a
-- /reload (or a quick relog) and continues the same chapter.
local RELOAD_GRACE_SECONDS = 20

Chronicle.ready = false

---------------------------------------------------------------------------
-- Small safety helpers
---------------------------------------------------------------------------

-- True if the value is usable: not nil and not a restricted "secret" value.
-- issecretvalue only exists on clients that have secret values; elsewhere
-- every non-nil value is usable.
function Chronicle.Usable(v)
    if v == nil then return false end
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, v)
        if not ok or secret then return false end
    end
    return true
end

-- Returns v if it is a usable, non-empty string, otherwise nil.
function Chronicle.CleanString(v)
    if not Chronicle.Usable(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end

-- Call an optional API function safely. Returns nothing if the function
-- does not exist or errors.
function Chronicle.SafeCall(fn, ...)
    if type(fn) ~= "function" then return end
    local function pack(...) return select("#", ...), { ... } end
    local n, results = pack(pcall(fn, ...))
    if not results[1] then return end
    return unpack(results, 2, n)
end

function Chronicle.Print(msg)
    local frame = DEFAULT_CHAT_FRAME
    if frame then
        frame:AddMessage("|cffc8a165Chronicle:|r " .. tostring(msg))
    end
end

---------------------------------------------------------------------------
-- Location and time
---------------------------------------------------------------------------

function Chronicle.GetLocation()
    local zone = Chronicle.CleanString(Chronicle.SafeCall(GetRealZoneText))
        or Chronicle.CleanString(Chronicle.SafeCall(GetZoneText))
    local sub = Chronicle.CleanString(Chronicle.SafeCall(GetSubZoneText))
    if sub == zone then sub = nil end
    return zone, sub
end

function Chronicle.GetGameTimeString()
    local h, m = Chronicle.SafeCall(GetGameTime)
    if type(h) ~= "number" or type(m) ~= "number" then return nil end
    return string.format("%02d:%02d", h, m), h
end

---------------------------------------------------------------------------
-- Database
---------------------------------------------------------------------------

local function InitDB()
    if type(ChronicleDB) ~= "table" then ChronicleDB = {} end
    ChronicleDB.version = ChronicleDB.version or Chronicle.DB_VERSION
    ChronicleDB.chars = ChronicleDB.chars or {}
end

local UNKNOWN_REALM = "Unknown Realm"

local function Squash(s) return s and s:gsub("[%s%-']", ""):lower() end

-- The realm's name, if the game will say.
local function RealmName()
    return Chronicle.CleanString(Chronicle.SafeCall(GetRealmName))
        or Chronicle.CleanString(Chronicle.SafeCall(GetNormalizedRealmName))
end

-- WoW: Forever gives characters a last name, and hands it back where other
-- clients put the realm (the second value of UnitName / UnitFullName).
-- Elsewhere that value is the realm itself, so it only counts as a last name
-- when it isn't the realm.
local function Surname()
    local second = Chronicle.CleanString(select(2, Chronicle.SafeCall(UnitFullName, "player")))
        or Chronicle.CleanString(select(2, Chronicle.SafeCall(UnitName, "player")))
    if not second then return end
    local realm = Squash(Chronicle.CleanString(Chronicle.SafeCall(GetRealmName)))
    local normalized = Squash(Chronicle.CleanString(Chronicle.SafeCall(GetNormalizedRealmName)))
    if Squash(second) == realm or Squash(second) == normalized then return end
    return second
end

local function GetCharKey()
    local name = Chronicle.CleanString(Chronicle.SafeCall(UnitName, "player")) or "Unknown"
    local realm = RealmName() or UNKNOWN_REALM
    return name .. "-" .. realm, name, realm
end

-- "Thedragon Warrior" where there's a last name, else just "Thedragon".
function Chronicle.FullName(c)
    if not c then return end
    if c.surname and c.name then return c.name .. " " .. c.surname end
    return c.name
end

function Chronicle.KnowsRealm(c)
    return c and c.realm and c.realm ~= UNKNOWN_REALM
end

-- Fold one journal of a character into another (used when the same character
-- was once saved under "Unknown Realm"): chapters in date order, every place
-- and milestone either journal remembers, and the larger of any running count.
local UNION = { "seenZones", "seenGroupmates", "seenCollect", "moneyMarks", "professionMarks" }
local LARGEST = { "questsDone", "bestSale", "lastLogout", "level" }

local function MergeJournal(into, from)
    into.chapters = into.chapters or {}
    for _, ch in ipairs(from.chapters or {}) do table.insert(into.chapters, ch) end
    table.sort(into.chapters, function(a, b) return (a.startTime or 0) < (b.startTime or 0) end)
    for _, field in ipairs(UNION) do
        if type(from[field]) == "table" then
            into[field] = into[field] or {}
            for k, v in pairs(from[field]) do
                if into[field][k] == nil then into[field][k] = v end
            end
        end
    end
    if type(from.zoneVisits) == "table" then
        into.zoneVisits = into.zoneVisits or {}
        for zone, n in pairs(from.zoneVisits) do into.zoneVisits[zone] = (into.zoneVisits[zone] or 0) + n end
    end
    if type(from.groupLast) == "table" then
        into.groupLast = into.groupLast or {}
        for who, t in pairs(from.groupLast) do into.groupLast[who] = math.max(into.groupLast[who] or 0, t) end
    end
    for _, field in ipairs(LARGEST) do
        if type(from[field]) == "number" then into[field] = math.max(into[field] or 0, from[field]) end
    end
    for k, v in pairs(from) do
        if into[k] == nil then into[k] = v end -- epithet, class, race and the like
    end
end

local function Adopt(c, key, oldKey)
    local old = ChronicleDB.chars[oldKey]
    if not old or old == c or oldKey == key then return end
    MergeJournal(c, old)
    ChronicleDB.chars[oldKey] = nil
    if ChronicleDB.exports then
        if ChronicleDB.exports[oldKey] and not ChronicleDB.exports[key] then
            ChronicleDB.exports[key] = ChronicleDB.exports[oldKey]
        end
        ChronicleDB.exports[oldKey] = nil
    end
end

-- Fold in any journal this character kept under the wrong name, so there is
-- only ever one book: one filed under its last name as if that were the
-- realm, and (once the realm is known) one filed under "Unknown Realm".
local function AdoptUnknownRealm(c, key)
    local name = c.name or "Unknown"
    if c.surname then Adopt(c, key, name .. "-" .. c.surname) end
    if Chronicle.KnowsRealm(c) then Adopt(c, key, name .. "-" .. UNKNOWN_REALM) end
end

-- If the realm wasn't known at login, try again at each loading screen.
function Chronicle.FixRealm()
    local c = Chronicle.char
    if not c or Chronicle.KnowsRealm(c) then return end
    local realm = RealmName()
    if not realm then return end
    local oldKey = Chronicle.charKey
    local newKey = (c.name or "Unknown") .. "-" .. realm
    local existing = ChronicleDB.chars[newKey]
    if existing and existing ~= c then
        -- Both exist: this journal joins the proper one.
        existing.realm = realm
        ChronicleDB.chars[oldKey] = c
        Chronicle.char, Chronicle.charKey = existing, newKey
        AdoptUnknownRealm(existing, newKey)
        return
    end
    c.realm = realm
    ChronicleDB.chars[oldKey] = nil
    ChronicleDB.chars[newKey] = c
    if ChronicleDB.exports and ChronicleDB.exports[oldKey] then
        ChronicleDB.exports[newKey] = ChronicleDB.exports[oldKey]
        ChronicleDB.exports[oldKey] = nil
    end
    Chronicle.char, Chronicle.charKey = c, newKey
end

local function InitChar()
    local key, name, realm = GetCharKey()
    local c = ChronicleDB.chars[key]
    if not c then
        c = {}
        ChronicleDB.chars[key] = c
    end
    c.name, c.realm = name, realm
    c.surname = Surname() or c.surname
    c.class = Chronicle.CleanString(Chronicle.SafeCall(UnitClass, "player")) or c.class
    c.race = Chronicle.CleanString(Chronicle.SafeCall(UnitRace, "player")) or c.race
    -- Locale-independent tokens ("MAGE", "Scourge") for class and race flavor.
    c.classFile = Chronicle.CleanString(select(2, Chronicle.SafeCall(UnitClass, "player"))) or c.classFile
    c.raceFile = Chronicle.CleanString(select(2, Chronicle.SafeCall(UnitRace, "player"))) or c.raceFile
    c.sex = Chronicle.SafeCall(UnitSex, "player") or c.sex           -- 2 male, 3 female
    c.faction = Chronicle.CleanString(Chronicle.SafeCall(UnitFactionGroup, "player")) or c.faction -- "Alliance" / "Horde"
    c.level = Chronicle.SafeCall(UnitLevel, "player") or c.level     -- for reading this book from another character
    c.seenZones = c.seenZones or {}
    c.zoneVisits = c.zoneVisits or {}       -- arrivals per zone, for favorite places
    c.seenGroupmates = c.seenGroupmates or {}
    c.groupLast = c.groupLast or {}         -- last time grouped with each player, for reunions
    c.moneyMarks = c.moneyMarks or {}       -- gold milestones already reached
    c.seenCollect = c.seenCollect or {}
    c.chapters = c.chapters or {}
    AdoptUnknownRealm(c, key)
    Chronicle.char = c
    Chronicle.charKey = key
    return c
end

---------------------------------------------------------------------------
-- Chapters (one per play session)
---------------------------------------------------------------------------

local function NewChapter()
    local c = Chronicle.char
    local chapter = {
        startTime = time(),
        startLevel = Chronicle.SafeCall(UnitLevel, "player"),
        moneyStart = Chronicle.SafeCall(GetMoney),
        entries = {},
    }
    table.insert(c.chapters, chapter)
    return chapter
end

-- Drop chapters that never got a single entry (e.g. a 30-second login to
-- check the mailbox) so the book doesn't fill with blank pages.
local function PruneEmptyChapters()
    local chapters = Chronicle.char.chapters
    for i = #chapters, 1, -1 do
        local ch = chapters[i]
        if not ch.entries or #ch.entries == 0 then
            table.remove(chapters, i)
        end
    end
end

function Chronicle.StartSession()
    local c = Chronicle.char
    local last = c.chapters[#c.chapters]
    local now = time()
    if last and c.lastLogout and (now - c.lastLogout) <= RELOAD_GRACE_SECONDS then
        -- Reload or quick relog: keep writing in the same chapter.
        last.endTime = nil
        Chronicle.currentChapter = last
    else
        PruneEmptyChapters()
        Chronicle.currentChapter = NewChapter()
    end
end

function Chronicle.EndSession()
    if not Chronicle.char then return end
    local now = time()
    Chronicle.char.lastLogout = now
    if Chronicle.currentChapter then
        Chronicle.currentChapter.endTime = now
        Chronicle.currentChapter.moneyEnd = Chronicle.SafeCall(GetMoney) or Chronicle.currentChapter.moneyEnd
    end
end

function Chronicle.GetCurrentChapter()
    if not Chronicle.currentChapter and Chronicle.char then
        Chronicle.currentChapter = NewChapter()
    end
    return Chronicle.currentChapter
end

---------------------------------------------------------------------------
-- Entries
---------------------------------------------------------------------------

-- Record a moment. `data` holds the type-specific fields (item, killer, ...).
-- The narrator turns it into a sentence right away so the prose is stable
-- every time the book is reopened.
function Chronicle.AddEntry(entryType, data)
    if not Chronicle.ready then return end
    local chapter = Chronicle.GetCurrentChapter()
    if not chapter then return end

    data = data or {}
    local zone, sub = Chronicle.GetLocation()
    local gameTime, hour = Chronicle.GetGameTimeString()
    local entry = {
        type = entryType,
        time = time(),
        gameTime = gameTime,
        zone = data.zone or zone,
        subzone = data.subzone or sub,
        level = Chronicle.SafeCall(UnitLevel, "player"),
        data = data,
    }

    local ok, text = pcall(ns.Narrator.Narrate, entry, hour, ns.Narrator.ContextBefore(entry))
    entry.text = (ok and text) or (data.text or entryType)

    table.insert(chapter.entries, entry)

    if ns.UI and ns.UI.OnEntryAdded then
        pcall(ns.UI.OnEntryAdded)
    end
    return entry
end

---------------------------------------------------------------------------
-- Startup
---------------------------------------------------------------------------

function Chronicle.OnAddonLoaded()
    InitDB()
end

function Chronicle.OnLogin()
    InitDB()
    InitChar()
    Chronicle.StartSession()
    Chronicle.ready = true
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local function Trim(s)
    return (s or ""):match("^%s*(.-)%s*$")
end

SLASH_CHRONICLE1 = "/chronicle"
SLASH_CHRONICLE2 = "/chron"
SlashCmdList["CHRONICLE"] = function(msg)
    msg = Trim(msg):lower()
    if msg == "help" or msg == "?" then
        Chronicle.Print("/chronicle - open or close your storybook")
        Chronicle.Print("/chronicle latest - open the book at the current chapter")
        Chronicle.Print("/chronicle export - copy the whole book out as plain text")
        Chronicle.Print("/chronicle book <name> - read another of thy characters' journals (book me to return)")
        Chronicle.Print("/chronicle epithet <title>|auto|none - the title thou art known by (earned automatically)")
        Chronicle.Print("/diary <text> - write your own line in the current chapter")
        return
    end
    if not Chronicle.ready then
        Chronicle.Print("The ink is still drying. Try again in a moment.")
        return
    end
    if msg == "latest" or msg == "last" then
        ns.UI.Open(true)
    elseif msg == "export" or msg == "copy" then
        ns.UI.OpenExport()
    elseif msg:match("^epithet") then
        local arg = msg:match("^epithet%s+(.+)$")
        local c = Chronicle.char
        if not arg then
            Chronicle.Print("Thou art known as: " .. (ns.Narrator.Epithet() or "(no epithet)")
                .. ". /chronicle epithet <title>, auto, or none.")
            return
        elseif arg == "auto" then
            c.epithet = nil
        elseif arg == "none" then
            c.epithet = "none"
        else
            if not arg:match("^the ") then arg = "the " .. arg end
            arg = arg:gsub("(%s)(%l)", function(sp, ch) return sp .. ch:upper() end)
            c.epithet = arg -- per character
        end
        Chronicle.Print("Thou art now known as: " .. (ns.Narrator.Epithet() or "(no epithet)") .. ".")
    elseif msg:match("^book") then
        local arg = msg:match("^book%s+(.+)$")
        if not arg then
            ns.UI.ListShelf()
        elseif arg == "me" or arg == "mine" then
            ns.UI.Open(true)
        else
            ns.UI.OpenBook(arg)
        end
    else
        ns.UI.Toggle()
    end
end

SLASH_CHRONICLEDIARY1 = "/diary"
SlashCmdList["CHRONICLEDIARY"] = function(msg)
    msg = Trim(msg)
    if msg == "" then
        Chronicle.Print("Usage: /diary <what happened>  (e.g. /diary Finally found the Defias hideout.)")
        return
    end
    if not Chronicle.ready then
        Chronicle.Print("The ink is still drying. Try again in a moment.")
        return
    end
    if #msg > 500 then msg = msg:sub(1, 500) end
    Chronicle.AddEntry("diary", { text = msg })
    Chronicle.Print("Thy words are set down in today's chapter.")
end
