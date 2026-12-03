-- Chronicle: Speech
-- Reads the book aloud with the game's built-in text-to-speech
-- (C_VoiceChat.SpeakText), which uses the voices installed on your computer.
--
-- Paragraphs are spoken one at a time, moving on when the game reports the
-- line has finished (with a timer as a safety net), so they never play out
-- of order. The book turns its own pages to follow along.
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
local generation = 0   -- bumps on every line, so stale safety timers do nothing

local frame = CreateFrame("Frame")

---------------------------------------------------------------------------
-- Availability and settings
---------------------------------------------------------------------------

function Speech.IsAvailable()
    return C_VoiceChat ~= nil and type(C_VoiceChat.SpeakText) == "function"
end

local function GetVoiceID()
    -- The voice chosen in the game's own text-to-speech options, if any.
    if C_TTSSettings and type(C_TTSSettings.GetVoiceOptionID) == "function"
        and Enum and Enum.TtsVoiceType then
        local id = SafeCall(C_TTSSettings.GetVoiceOptionID, Enum.TtsVoiceType.Standard)
        if type(id) == "number" then return id end
    end
    -- Otherwise the first installed voice.
    local voices = SafeCall(C_VoiceChat.GetTtsVoices)
    if type(voices) == "table" and voices[1] and voices[1].voiceID then
        return voices[1].voiceID
    end
end

local function GetRate()
    local db = ChronicleDB and ChronicleDB.settings
    if db and type(db.speechRate) == "number" then return db.speechRate end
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
-- Queue
---------------------------------------------------------------------------

local SpeakNext

local function Finish()
    reading = false
    queue, position = {}, 0
    generation = generation + 1
    if ns.UI and ns.UI.SetReading then pcall(ns.UI.SetReading, false) end
end

SpeakNext = function()
    if not reading then return end
    position = position + 1
    local item = queue[position]
    if not item then
        Finish()
        return
    end

    if item.spread and ns.UI and ns.UI.ShowSpread then
        pcall(ns.UI.ShowSpread, item.spread)
    end

    local voiceID = GetVoiceID()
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
    if C_Timer and C_Timer.After then
        local seconds = 2 + #item.text / 13 * (1 - GetRate() / 20)
        C_Timer.After(seconds + 4, function()
            if reading and generation == mine then SpeakNext() end
        end)
    end
end

local function OnLineDone()
    if not reading then return end
    generation = generation + 1 -- cancel this line's safety timer
    if C_Timer and C_Timer.After then
        C_Timer.After(0.35, SpeakNext) -- a breath between paragraphs
    else
        SpeakNext()
    end
end

for _, event in ipairs({ "VOICE_CHAT_TTS_PLAYBACK_FINISHED", "VOICE_CHAT_TTS_PLAYBACK_FAILED" }) do
    pcall(frame.RegisterEvent, frame, event)
end
frame:SetScript("OnEvent", function()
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
    if not GetVoiceID() then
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

function Speech.SetRate(rate)
    ChronicleDB.settings = ChronicleDB.settings or {}
    ChronicleDB.settings.speechRate = math.max(-10, math.min(10, rate))
end
