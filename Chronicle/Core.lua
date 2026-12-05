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

-- The realm's name, from whichever of the game's realm functions answers.
local function RealmName()
    local realm = Chronicle.CleanString(Chronicle.SafeCall(GetRealmName))
        or Chronicle.CleanString(select(2, Chronicle.SafeCall(UnitFullName, "player")))
        or Chronicle.CleanString(Chronicle.SafeCall(GetNormalizedRealmName))
    return realm
end

local function GetCharKey()
    local name = Chronicle.CleanString(Chronicle.SafeCall(UnitName, "player")) or "Unknown"
    local realm = RealmName() or UNKNOWN_REALM
    return name .. "-" .. realm, name, realm
end

function Chronicle.KnowsRealm(c)
    return c and c.realm and c.realm ~= UNKNOWN_REALM
end

-- If the realm wasn't known at login, try again later, and move this
-- character's journal from "Name-Unknown Realm" to its proper place.
function Chronicle.FixRealm()
    local c = Chronicle.char
    if not c or Chronicle.KnowsRealm(c) then return end
    local realm = RealmName()
    if not realm then return end
    local oldKey = Chronicle.charKey
    local newKey = (c.name or "Unknown") .. "-" .. realm
    local existing = ChronicleDB.chars[newKey]
    if existing and existing ~= c then
        -- Both exist: fold this session's chapters into the proper journal.
        for _, ch in ipairs(c.chapters or {}) do table.insert(existing.chapters, ch) end
        table.sort(existing.chapters, function(a, b) return (a.startTime or 0) < (b.startTime or 0) end)
        c = existing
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

    -- Optionally speak the new moment aloud straight away.
    local settings = ChronicleDB.settings
    if settings and settings.narrateLive and ns.Speech and ns.Speech.IsAvailable()
        and not ns.Speech.IsReading() then
        pcall(ns.Speech.Read, { { text = ns.Narrator.EntryText(entry) } }, true)
    end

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
        Chronicle.Print("/chronicle read - read the book aloud from the open page;  /chronicle hush - stop")
        Chronicle.Print("/chronicle narrate on|off - speak each new moment aloud as it happens")
        Chronicle.Print("/chronicle book <name> - read another of thy characters' journals (book me to return)")
        Chronicle.Print("/chronicle epithet <title>|auto|none - the title thou art known by (earned automatically)")
        Chronicle.Print("/chronicle voices - list voices and show which one reads your book")
        Chronicle.Print("/chronicle voice <name>|auto|game - choose the voice;  voice slow|normal|fast - speed")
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
    elseif msg == "read" or msg == "speak" then
        ns.UI.ReadAloud()
    elseif msg == "hush" or msg == "stop" then
        ns.Speech.Stop()
    elseif msg:match("^narrate") then
        local arg = msg:match("^narrate%s+(%a+)")
        ChronicleDB.settings = ChronicleDB.settings or {}
        if arg == "on" then
            ChronicleDB.settings.narrateLive = true
        elseif arg == "off" then
            ChronicleDB.settings.narrateLive = false
        else
            ChronicleDB.settings.narrateLive = not ChronicleDB.settings.narrateLive
        end
        if ChronicleDB.settings.narrateLive and not ns.Speech.IsAvailable() then
            Chronicle.Print("This client has no text-to-speech, so nothing can be spoken.")
        end
        Chronicle.Print("Speaking new moments aloud: " .. (ChronicleDB.settings.narrateLive and "on" or "off"))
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
    elseif msg == "voices" then
        ns.Speech.ListVoices()
    elseif msg:match("^voice") then
        local arg = msg:match("^voice%s+(.+)$")
        local rates = { slow = -4, normal = 0, fast = 4 }
        if not arg then
            ns.Speech.ListVoices()
        elseif rates[arg] then
            ns.Speech.SetRate(rates[arg])
            Chronicle.Print("The reader will now speak " .. arg .. ".")
        else
            ns.Speech.SetVoice(arg) -- "auto", "game", or part of a voice's name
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
