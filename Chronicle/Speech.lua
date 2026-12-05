-- Chronicle: Speech
-- Reads the book aloud with the game's built-in text-to-speech
-- (C_VoiceChat.SpeakText), which uses the voices installed on your computer.
--
-- Paragraphs are spoken one at a time, moving on when the game reports the
-- line has finished (with a timer as a safety net), so they never play out
-- of order. The book turns its own pages to follow along.
--
-- Voice: unless the player picks one, Chronicle chooses the installed voice
-- that best fits the character: same sex, same language as the game client,
-- with a slight lean to British English voices for the olde-English prose.
--
-- Spoken: if the Spoken addon is installed, Chronicle never talks over it.
-- It waits while Spoken plays a line, and if Spoken starts mid-paragraph it
-- stops and says that paragraph again once Spoken is quiet.
--
-- SpeakText's arguments changed in patch 12.0:
--   old: SpeakText(voiceID, text, destination, rate, volume)
--   new: SpeakText(voiceID, text, rate, volume [, overlap])
-- The old form goes with Enum.VoiceTtsDestination, so its presence picks the form.

local ADDON_NAME, ns = ...
local Chronicle = ns.Chronicle
local SafeCall = Chronicle.SafeCall

local Speech = {}
ns.Speech = Speech

local queue = {}       -- { { text = ..., spread = ... }, ... }
local position = 0
local reading = false
local waitingForSpoken = false
local generation = 0   -- bumps on every line, so stale safety timers do nothing

local frame = CreateFrame("Frame")

local function Settings()
    ChronicleDB.settings = ChronicleDB.settings or {}
    return ChronicleDB.settings
end

local function After(seconds, fn)
    if C_Timer and C_Timer.After then C_Timer.After(seconds, fn) else fn() end
end

---------------------------------------------------------------------------
-- Availability
---------------------------------------------------------------------------

function Speech.IsAvailable()
    return C_VoiceChat ~= nil and type(C_VoiceChat.SpeakText) == "function"
end

local function GetVoices()
    local voices = SafeCall(C_VoiceChat and C_VoiceChat.GetTtsVoices)
    if type(voices) ~= "table" then return {} end
    local out = {}
    for _, v in ipairs(voices) do
        if type(v) == "table" and v.voiceID then
            out[#out + 1] = { voiceID = v.voiceID, name = tostring(v.name or ("Voice " .. v.voiceID)) }
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Choosing a voice
---------------------------------------------------------------------------

-- Common speech voices on Windows and macOS, by the first name in the voice's title.
local MALE_NAMES = {
    david = true, mark = true, george = true, james = true, richard = true, sean = true,
    ravi = true, guy = true, ryan = true, stefan = true, paul = true, pablo = true,
    raul = true, jorge = true, daniel = true, andrei = true, ivan = true, pavel = true,
    kangkang = true, ichiro = true, danny = true, kenji = true, cosimo = true, claude = true,
    alex = true, fred = true, tom = true, oliver = true, arthur = true, thomas = true,
    diego = true, luca = true, yuri = true, xander = true, aaron = true, rishi = true,
    christopher = true, eric = true, roger = true, steffan = true, brian = true, andrew = true,
}
local FEMALE_NAMES = {
    zira = true, hazel = true, susan = true, catherine = true, linda = true, heera = true,
    heidi = true, hedda = true, katja = true, helena = true, laura = true, sabina = true,
    hortense = true, julie = true, elsa = true, irina = true, huihui = true, yaoyao = true,
    tracy = true, hanhan = true, ayumi = true, haruka = true, heami = true, maria = true,
    eva = true, aria = true, jenny = true, sonia = true, libby = true, natasha = true,
    clara = true, sara = true, samantha = true, victoria = true, karen = true, moira = true,
    tessa = true, fiona = true, serena = true, kate = true, amelie = true, anna = true,
    paulina = true, monica = true, alice = true, milena = true, yuna = true, kyoko = true,
    tingting = true, meijia = true, sinji = true, emma = true, michelle = true, ava = true,
}

-- Locale prefix -> words a voice's title uses for that language.
local LANGUAGE_WORDS = {
    en = { "english" }, de = { "german", "deutsch" }, fr = { "french", "fran" },
    es = { "spanish", "espa" }, it = { "italian", "italiano" }, pt = { "portuguese", "portugu" },
    ru = { "russian", "русск" }, ko = { "korean", "한국" }, zh = { "chinese", "中文" },
}
local ALL_LANGUAGE_WORDS = {}
for _, words in pairs(LANGUAGE_WORDS) do
    for _, w in ipairs(words) do ALL_LANGUAGE_WORDS[#ALL_LANGUAGE_WORDS + 1] = w end
end

-- "male", "female" or nil, from a voice's title.
local function VoiceSex(name)
    local lower = name:lower()
    if lower:find("female") or lower:find("woman") then return "female" end
    if lower:find("male") or lower:find("%f[%a]man%f[%A]") then return "male" end
    for word in lower:gmatch("%a+") do
        if word ~= "microsoft" and word ~= "desktop" and word ~= "apple" then
            if FEMALE_NAMES[word] then return "female" end
            if MALE_NAMES[word] then return "male" end
        end
    end
end

local function PlayerSex()
    -- The character whose book is open (another one's, from the bookshelf).
    local c = ns.UI and ns.UI.ViewedChar and ns.UI.ViewedChar()
    local sex = (c and c ~= Chronicle.char and c.sex) or SafeCall(UnitSex, "player")
    if sex == 2 then return "male" elseif sex == 3 then return "female" end
end

local function Score(voice, wantSex, lang, region)
    local lower = voice.name:lower()
    local score = 0

    local words = LANGUAGE_WORDS[lang]
    local saysLanguage = false
    for _, w in ipairs(ALL_LANGUAGE_WORDS) do
        if lower:find(w, 1, true) then saysLanguage = true break end
    end
    if words then
        for _, w in ipairs(words) do
            if lower:find(w, 1, true) then score = score + 10 break end
        end
    end
    if saysLanguage and score == 0 then score = score - 10 end -- another language entirely

    local sex = VoiceSex(voice.name)
    if wantSex and sex == wantSex then
        score = score + 5
    elseif wantSex and sex and sex ~= wantSex then
        score = score - 3
    end

    -- Neural voices (Windows "Natural"/"Online" ones, e.g. via the
    -- NaturalVoiceSAPIAdapter; macOS "Premium" and "Enhanced" downloads)
    -- sound far less robotic than the old ones.
    if lower:find("natural") or lower:find("neural") or lower:find("online")
        or lower:find("premium") then
        score = score + 8
    elseif lower:find("enhanced") then
        score = score + 6
    end

    if lang == "en" then
        local british = lower:find("united kingdom") or lower:find("great britain")
            or lower:find("british") or lower:find("en%-gb")
        if region == "GB" and british then score = score + 2 end
        if british then score = score + 1 end -- olde English sounds best in a British voice
    end
    return score
end

local function GameVoiceID()
    if C_TTSSettings and type(C_TTSSettings.GetVoiceOptionID) == "function"
        and Enum and Enum.TtsVoiceType then
        local id = SafeCall(C_TTSSettings.GetVoiceOptionID, Enum.TtsVoiceType.Standard)
        if type(id) == "number" then return id end
    end
end

-- Returns voiceID, name, why
function Speech.ChooseVoice()
    local voices = GetVoices()
    local settings = Settings()
    local mode = settings.voice or "auto"

    if mode == "game" then
        local id = GameVoiceID()
        if id then
            for _, v in ipairs(voices) do
                if v.voiceID == id then return id, v.name, "the game's Text to Speech setting" end
            end
            return id, "voice " .. id, "the game's Text to Speech setting"
        end
    elseif mode ~= "auto" then
        local want = mode:lower()
        for _, v in ipairs(voices) do
            if v.name:lower():find(want, 1, true) then return v.voiceID, v.name, "your choice" end
        end
        -- The chosen voice is gone (uninstalled?): fall through to automatic.
    end

    if #voices == 0 then
        local id = GameVoiceID()
        if id then return id, "voice " .. id, "the game's Text to Speech setting" end
        return nil
    end

    local locale = SafeCall(GetLocale) or "enUS"
    local lang, region = locale:sub(1, 2), locale:sub(3, 4)
    local wantSex = PlayerSex()
    local best, bestScore
    for _, v in ipairs(voices) do
        local s = Score(v, wantSex, lang, region)
        if not bestScore or s > bestScore then best, bestScore = v, s end
    end
    local why = "matched to " .. (wantSex and ("a " .. wantSex .. " ") or "") .. "character, " .. locale .. " client"
    return best.voiceID, best.name, why
end

function Speech.ListVoices()
    local voices = GetVoices()
    if #voices == 0 then
        Chronicle.Print("No speech voices found. Install one on your computer "
            .. "(on Windows: Settings > Time & language > Speech), then restart the game.")
        return
    end
    local chosenID, _, why = Speech.ChooseVoice()
    Chronicle.Print("Voices on this computer:")
    for _, v in ipairs(voices) do
        local sex = VoiceSex(v.name)
        Chronicle.Print(((v.voiceID == chosenID) and "  > " or "     ") .. v.name
            .. (sex and (" (" .. sex .. ")") or ""))
    end
    if why then Chronicle.Print("Reading with the one marked >, " .. why .. ".") end
    Chronicle.Print("/chronicle voice <part of a name> to choose, /chronicle voice auto to match your character, "
        .. "/chronicle voice game to use the game's own setting.")
end

-- name: "auto", "game", or part of a voice's name
function Speech.SetVoice(name)
    name = (name or ""):match("^%s*(.-)%s*$")
    if name == "" or name == "auto" then
        Settings().voice = nil
    elseif name == "game" then
        Settings().voice = "game"
    else
        local found
        for _, v in ipairs(GetVoices()) do
            if v.name:lower():find(name:lower(), 1, true) then found = v break end
        end
        if not found then
            Chronicle.Print("No installed voice is called \"" .. name .. "\". Type /chronicle voices to see them.")
            return
        end
        Settings().voice = name
    end
    local _, chosen, why = Speech.ChooseVoice()
    Chronicle.Print("The reader's voice: " .. (chosen or "none found") .. (why and (" (" .. why .. ")") or "") .. ".")
end

---------------------------------------------------------------------------
-- Rate, volume, speaking
---------------------------------------------------------------------------

local function GetRate()
    local s = ChronicleDB and ChronicleDB.settings
    if s and type(s.speechRate) == "number" then return s.speechRate end
    if C_TTSSettings and type(C_TTSSettings.GetSpeechRate) == "function" then
        local r = SafeCall(C_TTSSettings.GetSpeechRate)
        if type(r) == "number" then return r end
    end
    return 0 -- -10 (slow) .. 10 (fast)
end

local function GetVolume()
    if C_TTSSettings and type(C_TTSSettings.GetSpeechVolume) == "function" then
        local v = SafeCall(C_TTSSettings.GetSpeechVolume)
        if type(v) == "number" and v > 0 then return v end
    end
    return 100
end

local function Say(voiceID, text)
    local rate, volume = GetRate(), GetVolume()
    if Enum and Enum.VoiceTtsDestination then
        local dest = Enum.VoiceTtsDestination.LocalPlayback
            or Enum.VoiceTtsDestination.QueuedLocalPlayback
        return pcall(C_VoiceChat.SpeakText, voiceID, text, dest, rate, volume)
    end
    return pcall(C_VoiceChat.SpeakText, voiceID, text, rate, volume)
end

function Speech.SetRate(rate)
    Settings().speechRate = math.max(-10, math.min(10, rate))
end

---------------------------------------------------------------------------
-- Turning text into something worth hearing
---------------------------------------------------------------------------

function Speech.Clean(text)
    text = text or ""
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")
    text = text:gsub("^%d%d?:%d%d%s+", "")  -- the in-game time at the start of an entry
    text = text:gsub("[%[%]]", "")          -- item brackets
    text = text:gsub("\n", ". ")
    text = text:gsub("%s+", " ")
    return (text:match("^%s*(.-)%s*$"))
end

---------------------------------------------------------------------------
-- Spoken (the voiced-quest addon): take turns, never talk over it
---------------------------------------------------------------------------

local function HasSpoken()
    local S = _G.Spoken
    return type(S) == "table" and type(S.IsCompatible) == "function" and S:IsCompatible(1)
end

local function SpokenBusy()
    if not HasSpoken() or type(_G.Spoken.IsPlaying) ~= "function" then return false end
    local ok, playing = pcall(_G.Spoken.IsPlaying, _G.Spoken)
    return ok and playing == true
end

---------------------------------------------------------------------------
-- Queue
---------------------------------------------------------------------------

local SpeakNext

local function Finish()
    reading = false
    waitingForSpoken = false
    queue, position = {}, 0
    generation = generation + 1
    if ns.UI and ns.UI.SetReading then pcall(ns.UI.SetReading, false) end
end

-- Spoken is talking: hold our place and check back until it's quiet.
local function WaitForSpoken()
    waitingForSpoken = true
    generation = generation + 1
    local mine = generation
    local function check()
        if not reading or not waitingForSpoken or generation ~= mine then return end
        if SpokenBusy() then
            After(1, check)
        else
            waitingForSpoken = false
            After(0.6, SpeakNext)
        end
    end
    After(1, check)
end

SpeakNext = function()
    if not reading or waitingForSpoken then return end
    local item = queue[position + 1]
    if not item then
        Finish()
        return
    end
    if SpokenBusy() then
        WaitForSpoken()
        return
    end
    position = position + 1

    if item.spread and ns.UI and ns.UI.ShowSpread then
        pcall(ns.UI.ShowSpread, item.spread)
    end

    local voiceID = Speech.ChooseVoice()
    local ok = voiceID and Say(voiceID, item.text)
    if not ok then
        Chronicle.Print("The reader's voice failed. Check the game's Text to Speech options "
            .. "and that your computer has a speech voice installed.")
        Finish()
        return
    end

    -- Safety net: if the "finished" event never comes, move on after
    -- roughly as long as the line should take to say.
    generation = generation + 1
    local mine = generation
    local seconds = 2 + #item.text / 13 * (1 - GetRate() / 20)
    After(seconds + 4, function()
        if reading and not waitingForSpoken and generation == mine then SpeakNext() end
    end)
end

local function OnLineDone()
    if not reading or waitingForSpoken then return end
    generation = generation + 1 -- cancel this line's safety timer
    After(0.35, SpeakNext) -- a breath between paragraphs
end

for _, event in ipairs({ "VOICE_CHAT_TTS_PLAYBACK_FINISHED", "VOICE_CHAT_TTS_PLAYBACK_FAILED", "PLAYER_LOGIN" }) do
    pcall(frame.RegisterEvent, frame, event)
end

local function OnSpokenClipStarted()
    -- Spoken began a line while we were mid-paragraph: stop, and say that
    -- paragraph again from the start once Spoken is done.
    if not reading or waitingForSpoken then return end
    position = math.max(0, position - 1)
    WaitForSpoken() -- before stopping, so the "finished" event this causes is ignored
    if type(C_VoiceChat.StopSpeakingText) == "function" then pcall(C_VoiceChat.StopSpeakingText) end
end

local function HookSpoken()
    if not HasSpoken() or type(_G.Spoken.RegisterCallback) ~= "function" then return end
    pcall(_G.Spoken.RegisterCallback, _G.Spoken, "CLIP_STARTED", function()
        pcall(OnSpokenClipStarted)
    end)
end

frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        pcall(HookSpoken)
        return
    end
    local ok, err = pcall(OnLineDone)
    if not ok and type(geterrorhandler) == "function" then geterrorhandler()(err) end
end)

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

function Speech.IsReading()
    return reading
end

-- items: { { text = ..., spread = ... }, ... }
-- quiet: don't print to chat if speech isn't possible (used for live narration).
function Speech.Read(items, quiet)
    if not Speech.IsAvailable() then
        if not quiet then Chronicle.Print("This client has no text-to-speech, so the book cannot be read aloud.") end
        return false
    end
    if not Speech.ChooseVoice() then
        if quiet then return false end
        Chronicle.Print("No speech voice was found. Install one on your computer "
            .. "(on Windows: Settings > Time & language > Speech), then restart the game.")
        return false
    end
    Speech.Stop()

    queue, position = {}, 0
    for _, item in ipairs(items or {}) do
        local text = Speech.Clean(item.text)
        if text ~= "" then
            queue[#queue + 1] = { text = text, spread = item.spread }
        end
    end
    if #queue == 0 then return false end

    reading = true
    if ns.UI and ns.UI.SetReading then pcall(ns.UI.SetReading, true) end
    SpeakNext()
    return true
end

function Speech.Stop()
    local was = reading
    Finish()
    if was and type(C_VoiceChat and C_VoiceChat.StopSpeakingText) == "function" then
        pcall(C_VoiceChat.StopSpeakingText)
    end
end
