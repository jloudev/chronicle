-- Chronicle: Events
-- Watches the game for memorable moments and hands them to Chronicle.AddEntry.
--
-- Written for the WoW: Forever / Classic-era client. Every optional API is
-- nil-checked and every handler runs inside pcall, so a missing system (no
-- achievements, no mount journal, a restricted combat log...) just means
-- that kind of moment is not recorded.

local ADDON_NAME, ns = ...
local Chronicle = ns.Chronicle
local Usable, CleanString, SafeCall = Chronicle.Usable, Chronicle.CleanString, Chronicle.SafeCall

local frame = CreateFrame("Frame")
local handlers = {}

---------------------------------------------------------------------------
-- Utilities
---------------------------------------------------------------------------

local function After(seconds, fn)
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(seconds, fn)
    else
        fn()
    end
end

-- RegisterEvent errors on events the client doesn't know about, so try each one.
local function SafeRegister(event)
    local ok = pcall(frame.RegisterEvent, frame, event)
    return ok
end

local function ReportError(err)
    local handler = type(geterrorhandler) == "function" and geterrorhandler()
    if handler then pcall(handler, err) end
end

local function PlayerName()
    return CleanString(SafeCall(UnitName, "player"))
end

local function MarkCollected(kind, name)
    if not name or not Chronicle.char then return false end
    local key = kind .. ":" .. name
    if Chronicle.char.seenCollect[key] then return false end
    Chronicle.char.seenCollect[key] = time()
    return true
end

---------------------------------------------------------------------------
-- Zones: first visit
---------------------------------------------------------------------------

-- Arrivals that make a zone a favorite haunt.
local HAUNT_VISITS = { [10] = true, [25] = true, [50] = true, [100] = true }

local function CheckZone()
    if not Chronicle.ready then return end
    local zone, sub = Chronicle.GetLocation()
    if not zone then return end
    local c = Chronicle.char
    -- Count arrivals, not reloads or relogs in the same place.
    if c.lastZone == zone then return end
    c.lastZone = zone
    local visits = (c.zoneVisits[zone] or 0) + 1
    c.zoneVisits[zone] = visits

    if not c.seenZones[zone] then
        c.seenZones[zone] = time()
        Chronicle.AddEntry("zone", { zone = zone, subzone = sub })
    elseif HAUNT_VISITS[visits] then
        Chronicle.AddEntry("haunt", { zone = zone, visits = visits })
    end
end

local function QueueZoneCheck()
    -- Zone text can lag a moment behind the loading screen.
    After(1.5, function()
        local ok, err = pcall(CheckZone)
        if not ok then ReportError(err) end
    end)
end

handlers.ZONE_CHANGED_NEW_AREA = QueueZoneCheck

---------------------------------------------------------------------------
-- Level ups
---------------------------------------------------------------------------

handlers.PLAYER_LEVEL_UP = function(level)
    -- UnitLevel hasn't updated yet when this fires; the event argument has.
    if not Usable(level) then level = nil end
    level = tonumber(level) or ((SafeCall(UnitLevel, "player") or 0) + 1)
    if Chronicle.char then Chronicle.char.level = level end
    Chronicle.AddEntry("level", { level = level })
end

---------------------------------------------------------------------------
-- Deaths
---------------------------------------------------------------------------

-- Who last hurt us, taken from the combat log when the client allows it.
-- Newer clients (WoW: Forever included) forbid addons the combat log: even
-- registering for it brings up "blocked from an action only available to the
-- Blizzard UI". Those clients have secret values (issecretvalue), so on them
-- we don't touch the combat log at all, and guess the killer from the
-- player's target instead.
local COMBAT_LOG_ALLOWED = type(issecretvalue) ~= "function"
    and type(CombatLogGetCurrentEventInfo) == "function"
-- Reused table, so no garbage per combat-log event.
local lastHit = { t = 0 }
local HIT_MEMORY_SECONDS = 10

local DAMAGE_EVENTS = {
    SWING_DAMAGE = true,
    RANGE_DAMAGE = true,
    SPELL_DAMAGE = true,
    SPELL_PERIODIC_DAMAGE = true,
    DAMAGE_SHIELD = true,
    DAMAGE_SPLIT = true,
}

local function NormalizeEnv(env)
    env = CleanString(env)
    if not env then return nil end
    return env:sub(1, 1):upper() .. env:sub(2):lower()
end

local playerGUID

local function HandleCombatLog()
    local _, sub, _, _, srcName, _, _, destGUID, _, _, _, arg12 = CombatLogGetCurrentEventInfo()
    if not Usable(destGUID) or not Usable(sub) then return end
    if destGUID ~= playerGUID then return end

    if sub == "ENVIRONMENTAL_DAMAGE" then
        lastHit.killer = nil
        lastHit.env = NormalizeEnv(arg12)
        lastHit.t = GetTime()
    elseif DAMAGE_EVENTS[sub] then
        local name = CleanString(srcName)
        if name and name ~= PlayerName() then
            lastHit.killer = name
            lastHit.env = nil
            lastHit.t = GetTime()
        end
    end
end

if COMBAT_LOG_ALLOWED then
    handlers.COMBAT_LOG_EVENT_UNFILTERED = function()
        if not playerGUID then return end
        -- Swallow errors here: this fires constantly, and a restricted value
        -- should cost us a killer name, never a Lua error popup.
        pcall(HandleCombatLog)
    end
end

-- Breath and fatigue bars: dying while one is running means drowning or
-- swimming too far out.
local mirrorTimers = {}
local MIRROR_ENV = { BREATH = "Drowning", EXHAUSTION = "Fatigue" }

handlers.MIRROR_TIMER_START = function(timer)
    timer = CleanString(timer)
    if timer then mirrorTimers[timer] = true end
end

handlers.MIRROR_TIMER_STOP = function(timer)
    timer = CleanString(timer)
    if timer then mirrorTimers[timer] = nil end
end

-- Without the combat log: whatever hostile creature I had targeted.
local function TargetKiller()
    if not SafeCall(UnitExists, "target") then return nil end
    local hostile = SafeCall(UnitCanAttack, "player", "target")
    if not Usable(hostile) or not hostile then return nil end
    local name = CleanString(SafeCall(UnitName, "target"))
    if name and name ~= PlayerName() then return name end
end

handlers.PLAYER_DEAD = function()
    local data = {}
    if lastHit.t > 0 and (GetTime() - lastHit.t) <= HIT_MEMORY_SECONDS then
        data.killer = lastHit.killer
        data.environment = lastHit.env
    end
    if not data.killer and not data.environment then
        for timer, env in pairs(MIRROR_ENV) do
            if mirrorTimers[timer] then data.environment = env end
        end
    end
    if not data.killer and not data.environment then
        data.killer = TargetKiller()
    end
    lastHit.killer, lastHit.env, lastHit.t = nil, nil, 0
    Chronicle.AddEntry("death", data)
end

---------------------------------------------------------------------------
-- Collections: mounts and companion pets
---------------------------------------------------------------------------

local HAS_MOUNT_JOURNAL = C_MountJournal and type(C_MountJournal.GetMountInfoByID) == "function"
local HAS_PET_JOURNAL = C_PetJournal and type(C_PetJournal.GetPetInfoByPetID) == "function"
local HAS_COMPANIONS = type(GetNumCompanions) == "function" and type(GetCompanionInfo) == "function"

-- Retail-style journals, if this client happens to have them.
handlers.NEW_MOUNT_ADDED = function(mountID)
    if not HAS_MOUNT_JOURNAL or not Usable(mountID) then return end
    local name = CleanString(SafeCall(C_MountJournal.GetMountInfoByID, mountID))
    if name and MarkCollected("mount", name) then
        Chronicle.AddEntry("mount", { name = name })
    end
end

handlers.NEW_PET_ADDED = function(petGUID)
    if not HAS_PET_JOURNAL or not Usable(petGUID) then return end
    local _, customName, _, _, _, _, _, name = SafeCall(C_PetJournal.GetPetInfoByPetID, petGUID)
    name = CleanString(customName) or CleanString(name)
    if name and MarkCollected("pet", name) then
        Chronicle.AddEntry("pet", { name = name })
    end
end

-- Wrath-style companion spellbook (GetNumCompanions), if present.
local companionTypes = { MOUNT = "mount", CRITTER = "pet" }

local function ScanCompanions(record)
    if not HAS_COMPANIONS then return end
    for apiType, kind in pairs(companionTypes) do
        local count = SafeCall(GetNumCompanions, apiType) or 0
        for i = 1, count do
            local _, name = SafeCall(GetCompanionInfo, apiType, i)
            name = CleanString(name)
            if name and MarkCollected(kind, name) and record then
                Chronicle.AddEntry(kind, { name = name })
            end
        end
    end
end

handlers.COMPANION_LEARNED = function()
    After(0.5, function()
        local ok, err = pcall(ScanCompanions, true)
        if not ok then ReportError(err) end
    end)
end

-- Classic-era fallback: mounts and pets are items. If neither a journal nor
-- the companion spellbook exists, a mount/pet item arriving in the bags is
-- the moment we record.
local USE_ITEM_FALLBACK = not (HAS_MOUNT_JOURNAL or HAS_COMPANIONS)
local ITEM_CLASS_MISC = 15
local ITEM_SUBCLASS_PET = 2
local ITEM_SUBCLASS_MOUNT = 5

local function GetInstantInfo(item)
    local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, _, _, classID, subclassID = SafeCall(fn, item)
    return classID, subclassID
end

---------------------------------------------------------------------------
-- Loot: rare or better
---------------------------------------------------------------------------

-- Build a Lua pattern from a GlobalStrings format such as "You receive loot: %sx%d."
-- Handles positional forms (%1$s) used by some locales.
local function FormatToPattern(fmt)
    local p = fmt:gsub("%%%d?%$?s", "\1"):gsub("%%%d?%$?d", "\2")
    p = p:gsub("([%^%$%(%)%.%[%]%*%+%-%?%%])", "%%%1")
    p = p:gsub("\1", "(.+)"):gsub("\2", "(%%d+)")
    return "^" .. p .. "$"
end

-- Multiple-quantity forms first: the single form would also match them.
local SELF_LOOT_FORMATS = {
    { "LOOT_ITEM_SELF_MULTIPLE", "You receive loot: %sx%d.", true },
    { "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "You receive item: %sx%d.", true },
    { "LOOT_ITEM_CREATED_SELF_MULTIPLE", "You create: %sx%d.", true },
    { "LOOT_ITEM_SELF", "You receive loot: %s." },
    { "LOOT_ITEM_PUSHED_SELF", "You receive item: %s." },
    { "LOOT_ITEM_CREATED_SELF", "You create: %s." },
}

local selfLootPatterns
local function GetSelfLootPatterns()
    if selfLootPatterns then return selfLootPatterns end
    selfLootPatterns = {}
    for _, f in ipairs(SELF_LOOT_FORMATS) do
        local fmt = _G[f[1]]
        if type(fmt) ~= "string" then fmt = f[2] end
        table.insert(selfLootPatterns, { FormatToPattern(fmt), f[3] })
    end
    return selfLootPatterns
end

-- Item quality from the link color, for when the item isn't cached yet.
local COLOR_QUALITY = {
    ff9d9d9d = 0, ffffffff = 1, ff1eff00 = 2, ff0070dd = 3,
    ffa335ee = 4, ffff8000 = 5, ffe6cc80 = 6,
}

local function ParseSelfLoot(msg)
    for _, entry in ipairs(GetSelfLootPatterns()) do
        local a, b = msg:match(entry[1])
        if a then
            local quantity = entry[2] and tonumber(b) or 1
            return a, quantity
        end
    end
end

local function HandleItem(link, quantity)
    local itemID = tonumber(link:match("item:(%d+)"))
    local name, _, quality = SafeCall(GetItemInfo, link)
    name = CleanString(name) or link:match("|h%[(.-)%]|h")
    if type(quality) ~= "number" then
        local color = link:match("|c(%x%x%x%x%x%x%x%x)")
        quality = color and COLOR_QUALITY[color:lower()]
    end

    if USE_ITEM_FALLBACK and name then
        local classID, subclassID = GetInstantInfo(itemID or link)
        if classID == ITEM_CLASS_MISC and (subclassID == ITEM_SUBCLASS_MOUNT or subclassID == ITEM_SUBCLASS_PET) then
            local kind = subclassID == ITEM_SUBCLASS_MOUNT and "mount" or "pet"
            if MarkCollected(kind, name) then
                Chronicle.AddEntry(kind, { name = name, itemID = itemID })
            end
            return
        end
    end

    if type(quality) == "number" and quality >= 3 then
        Chronicle.AddEntry("loot", {
            itemName = name,
            itemID = itemID,
            itemLink = link,
            quality = quality,
            quantity = quantity,
        })
    end
end

handlers.CHAT_MSG_LOOT = function(msg)
    msg = CleanString(msg)
    if not msg then return end
    local itemText, quantity = ParseSelfLoot(msg)
    if not itemText then return end -- someone else's loot
    local link = itemText:match("|c%x+|Hitem:.-|h.-|h|r") or itemText:match("|Hitem:.-|h.-|h")
    if not link then return end
    HandleItem(link, quantity)
end

---------------------------------------------------------------------------
-- Professions: learning one, and reaching each new rank
-- (75 journeyman, 150 expert, 225 artisan, 300 master)
---------------------------------------------------------------------------

local PROFESSION_RANKS = { [75] = true, [150] = true, [225] = true, [300] = true }

-- English names. On other clients a profession is recognized by sitting
-- under the Professions or Secondary Skills heading of the skill list.
local PROFESSION_NAMES = {
    Alchemy = true, Blacksmithing = true, Enchanting = true, Engineering = true,
    Herbalism = true, Leatherworking = true, Mining = true, Skinning = true,
    Tailoring = true, Fishing = true, Cooking = true, ["First Aid"] = true,
}

local function IsProfession(name)
    if PROFESSION_NAMES[name] then return true end
    local count = SafeCall(GetNumSkillLines)
    if type(count) ~= "number" then return false end
    local headings = {}
    for _, key in ipairs({ "TRADE_SKILLS", "SECONDARY_SKILLS" }) do
        local text = _G[key]
        if type(text) == "string" then headings[(text:gsub(":%s*$", ""))] = true end
    end
    local heading
    for i = 1, count do
        local skillName, isHeader = SafeCall(GetSkillLineInfo, i)
        if isHeader then
            heading = skillName
        elseif skillName == name then
            return heading ~= nil and headings[heading] == true
        end
    end
    return false
end

local skillPatterns
local function GetSkillPatterns()
    if skillPatterns then return skillPatterns end
    local up = type(SKILL_RANK_UP) == "string" and SKILL_RANK_UP or "Your skill in %s has increased to %d."
    local gained = type(ERR_SKILL_GAINED_S) == "string" and ERR_SKILL_GAINED_S or "You have gained the %s skill."
    skillPatterns = { up = FormatToPattern(up), gained = FormatToPattern(gained) }
    return skillPatterns
end

local function RecordProfession(skill, rank)
    local c = Chronicle.char
    if not c then return end
    c.professionMarks = c.professionMarks or {}
    local mark = skill .. ":" .. rank
    if c.professionMarks[mark] then return end -- relearned after unlearning
    c.professionMarks[mark] = true
    Chronicle.AddEntry("profession", { skill = skill, rank = rank })
end

handlers.CHAT_MSG_SKILL = function(msg)
    msg = CleanString(msg)
    if not msg or not Chronicle.ready then return end
    local patterns = GetSkillPatterns()
    local skill, rank = msg:match(patterns.up)
    rank = tonumber(rank)
    if skill and rank then
        if PROFESSION_RANKS[rank] and IsProfession(skill) then RecordProfession(skill, rank) end
        return
    end
    skill = msg:match(patterns.gained)
    if skill and IsProfession(skill) then RecordProfession(skill, 1) end
end

---------------------------------------------------------------------------
-- Quests: counted rather than written up one by one (there are hundreds),
-- with an entry at milestones and when the quest log fills up.
---------------------------------------------------------------------------

local QUEST_MILESTONES = {
    [1] = true, [10] = true, [25] = true, [50] = true, [100] = true,
    [250] = true, [500] = true, [750] = true, [1000] = true,
}

local completingTitle -- the quest whose reward window is open

local function QuestTitle(questID)
    if Usable(questID) and type(C_QuestLog) == "table" then
        local title = CleanString(SafeCall(C_QuestLog.GetTitleForQuestID, questID))
            or CleanString(SafeCall(C_QuestLog.GetQuestInfo, questID))
        if title then return title end
    end
    return completingTitle
end

-- Count quests finished before Chronicle was installed, so the milestones
-- carry on from the real number instead of starting again at one.
local function SeedQuests()
    local c = Chronicle.char
    if not c or c.questsDone then return end
    local done
    if type(C_QuestLog) == "table" then
        local ids = SafeCall(C_QuestLog.GetAllCompletedQuestIDs)
        if type(ids) == "table" then done = #ids end
    end
    if not done then
        local map = SafeCall(GetQuestsCompleted)
        if type(map) == "table" then
            done = 0
            for _ in pairs(map) do done = done + 1 end
        end
    end
    c.questsDone = done or 0
end

handlers.QUEST_COMPLETE = function()
    completingTitle = CleanString(SafeCall(GetTitleText))
end

handlers.QUEST_TURNED_IN = function(questID)
    local c, chapter = Chronicle.char, Chronicle.currentChapter
    if not c or not Chronicle.ready then return end
    local title = QuestTitle(questID)
    completingTitle = nil
    c.questsDone = (c.questsDone or 0) + 1
    if chapter then chapter.questsDone = (chapter.questsDone or 0) + 1 end
    if QUEST_MILESTONES[c.questsDone] then
        Chronicle.AddEntry("quest", { count = c.questsDone, title = title })
    end
end

handlers.QUEST_ACCEPTED = function()
    local chapter = Chronicle.currentChapter
    if not chapter or not Chronicle.ready then return end
    chapter.questsTaken = (chapter.questsTaken or 0) + 1
    local _, numQuests = SafeCall(GetNumQuestLogEntries)
    local max = tonumber(MAX_QUESTS) or 20
    if type(numQuests) == "number" and numQuests >= max and not chapter.questLogFull then
        chapter.questLogFull = true
        Chronicle.AddEntry("questLogFull", { count = numQuests })
    end
end

---------------------------------------------------------------------------
-- Merchants: what a visit earned or cost, and the repair bill
---------------------------------------------------------------------------

local BIG_SALE_MIN = 5 * 10000 -- a record sale must be at least 5 gold to be written up
local merchant -- money and repair cost when the merchant window opened

handlers.MERCHANT_SHOW = function()
    merchant = {
        money = SafeCall(GetMoney),
        repair = SafeCall(GetRepairAllCost) or 0,
    }
end

handlers.MERCHANT_CLOSED = function()
    local visit = merchant
    merchant = nil -- this event can fire twice
    local c, chapter = Chronicle.char, Chronicle.currentChapter
    if not visit or type(visit.money) ~= "number" or not c or not chapter or not Chronicle.ready then return end
    local now = SafeCall(GetMoney)
    if type(now) ~= "number" then return end

    -- Repairs: whatever the repair bill went down by was paid.
    local repairNow = SafeCall(GetRepairAllCost) or 0
    local repaired = 0
    if type(visit.repair) == "number" and type(repairNow) == "number" and repairNow < visit.repair then
        repaired = visit.repair - repairNow
        chapter.repairSpent = (chapter.repairSpent or 0) + repaired
    end

    -- The rest is selling and buying.
    local trade = now - visit.money + repaired
    if trade > 0 then
        chapter.merchantGain = (chapter.merchantGain or 0) + trade
        if trade >= BIG_SALE_MIN and trade > (c.bestSale or 0) * 1.5 then
            c.bestSale = trade
            Chronicle.AddEntry("bigSale", { copper = trade })
        end
    elseif trade < 0 then
        chapter.merchantSpent = (chapter.merchantSpent or 0) - trade
    end
end

---------------------------------------------------------------------------
-- Achievements (only if this client has them)
---------------------------------------------------------------------------

handlers.ACHIEVEMENT_EARNED = function(achievementID, alreadyEarned)
    if type(GetAchievementInfo) ~= "function" or not Usable(achievementID) then return end
    if Usable(alreadyEarned) and alreadyEarned then return end -- earned earlier on another character
    local _, name = SafeCall(GetAchievementInfo, achievementID)
    name = CleanString(name)
    if name then
        Chronicle.AddEntry("achievement", { name = name, id = achievementID })
    end
end

---------------------------------------------------------------------------
-- Grouping: first time with each player
---------------------------------------------------------------------------

local function GroupUnits()
    local units = {}
    local inRaid = type(IsInRaid) == "function" and IsInRaid()
    local count = SafeCall(GetNumGroupMembers)

    if type(count) == "number" then
        if inRaid then
            for i = 1, count do units[#units + 1] = "raid" .. i end
        else
            for i = 1, count - 1 do units[#units + 1] = "party" .. i end
        end
    else
        -- Very old API names, just in case.
        local raid = SafeCall(GetNumRaidMembers) or 0
        if raid > 0 then
            for i = 1, raid do units[#units + 1] = "raid" .. i end
        else
            local party = SafeCall(GetNumPartyMembers) or 0
            for i = 1, party do units[#units + 1] = "party" .. i end
        end
    end
    return units
end

local REUNION_SECONDS = 14 * 86400 -- apart this long counts as a reunion

local function ScanGroup()
    if not Chronicle.ready then return end
    local seen = Chronicle.char.seenGroupmates
    local last = Chronicle.char.groupLast
    local now = time()
    local reunited = {}
    local me = PlayerName()
    local myRealm = Chronicle.char.realm
    local unknown = UNKNOWNOBJECT or "Unknown"
    local newNames = {}

    for _, unit in ipairs(GroupUnits()) do
        local name, realm = SafeCall(UnitName, unit)
        name = CleanString(name)
        realm = CleanString(realm)
        local isPlayer = SafeCall(UnitIsPlayer, unit)
        if name and name ~= unknown and name ~= me and isPlayer ~= false then
            local key = name .. "-" .. (realm or myRealm or "")
            local display = realm and (name .. "-" .. realm) or name
            if not seen[key] then
                seen[key] = now
                newNames[#newNames + 1] = display
            else
                local before = last[key] or seen[key]
                if type(before) == "number" and now - before >= REUNION_SECONDS then
                    reunited[#reunited + 1] = display
                end
            end
            last[key] = now
        end
    end

    if #newNames > 0 then
        Chronicle.AddEntry("group", { names = newNames })
    end
    if #reunited > 0 then
        Chronicle.AddEntry("reunion", { names = reunited })
    end
end

-- Roster updates arrive in bursts; wait for them to settle.
local groupScanQueued = false
handlers.GROUP_ROSTER_UPDATE = function()
    if groupScanQueued then return end
    groupScanQueued = true
    After(2, function()
        groupScanQueued = false
        local ok, err = pcall(ScanGroup)
        if not ok then ReportError(err) end
    end)
end
handlers.PARTY_MEMBERS_CHANGED = handlers.GROUP_ROSTER_UPDATE -- old clients
handlers.RAID_ROSTER_UPDATE = handlers.GROUP_ROSTER_UPDATE

---------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------

handlers.ADDON_LOADED = function(name)
    if name == ADDON_NAME then
        Chronicle.OnAddonLoaded()
    end
end

---------------------------------------------------------------------------
-- Gold: milestones, and the session's takings (read by the epilogue)
---------------------------------------------------------------------------

local GOLD_MARKS = { 10, 100, 1000 } -- in gold

local function CheckMoney(record)
    local money = SafeCall(GetMoney)
    if type(money) ~= "number" or not Chronicle.char then return end
    if Chronicle.currentChapter then Chronicle.currentChapter.moneyEnd = money end
    local marks = Chronicle.char.moneyMarks
    for _, gold in ipairs(GOLD_MARKS) do
        if money >= gold * 10000 and not marks[gold] then
            marks[gold] = time()
            if record then Chronicle.AddEntry("wealth", { gold = gold }) end
        end
    end
end

handlers.PLAYER_MONEY = function()
    if Chronicle.ready then CheckMoney(true) end
end

handlers.PLAYER_LOGIN = function()
    Chronicle.OnLogin()
    pcall(SeedQuests)
    -- Gold already in the purse at login isn't a new milestone.
    pcall(CheckMoney, false)
    playerGUID = SafeCall(UnitGUID, "player")
    if not Usable(playerGUID) then playerGUID = nil end
end

local companionsSeeded = false

handlers.PLAYER_ENTERING_WORLD = function()
    pcall(Chronicle.FixRealm)
    if not playerGUID then
        playerGUID = SafeCall(UnitGUID, "player")
        if not Usable(playerGUID) then playerGUID = nil end
    end
    QueueZoneCheck()
    handlers.GROUP_ROSTER_UPDATE()
    if not companionsSeeded then
        -- Seed known companions silently (once the spellbook has loaded) so
        -- mounts and pets owned before installing aren't announced as new.
        companionsSeeded = true
        After(3, function() pcall(ScanCompanions, false) end)
    end
end

handlers.PLAYER_LOGOUT = function()
    Chronicle.EndSession()
end

---------------------------------------------------------------------------
-- Wire up
---------------------------------------------------------------------------

for event in pairs(handlers) do
    SafeRegister(event)
end

frame:SetScript("OnEvent", function(_, event, ...)
    local handler = handlers[event]
    if not handler then return end
    local ok, err = pcall(handler, ...)
    if not ok then ReportError(err) end
end)
