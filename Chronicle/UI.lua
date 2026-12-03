-- Chronicle: UI
-- An aged, leather-bound two-page book. Content is laid out as blocks
-- (titles, paragraphs), measured, and flowed onto pages; turning the page
-- moves a whole spread. Also the export ("copy out") window.

local ADDON_NAME, ns = ...
local Chronicle = ns.Chronicle
local Narrator = ns.Narrator

local UI = {}
ns.UI = UI

-- Whose book is open: nil for the logged-in character, or another
-- character's key ("Name-Realm") taken down from the bookshelf.
local viewKey

function UI.ViewedChar()
    if viewKey and ChronicleDB and ChronicleDB.chars and ChronicleDB.chars[viewKey] then
        return ChronicleDB.chars[viewKey]
    end
    return Chronicle.char
end

local function IsOwnBook()
    return UI.ViewedChar() == Chronicle.char
end

---------------------------------------------------------------------------
-- Look and layout
---------------------------------------------------------------------------

local FRAME_W, FRAME_H = 780, 540
local PAGE_W, PAGE_H = 296, 378
local PAGE_TOP = -56            -- y offset of page text from the frame top
local PAGE_LEFT_X = 52          -- left page x offset
local PAGE_RIGHT_X = FRAME_W - 52 - PAGE_W

local BOOK_TEXTURE = "Interface\\AddOns\\Chronicle\\Media\\BookSpread"

local FONT_OLD = "Fonts\\MORPHEUS.TTF"

local INK = { 0.20, 0.11, 0.04 }
local FADED = { 0.42, 0.28, 0.14 }
local HOVER = { 0.55, 0.12, 0.05 }

local STYLES = {
    bookTitle    = { size = 27, color = INK,   justify = "CENTER", after = 6 },
    subtitle     = { size = 13, color = FADED, justify = "CENTER", after = 14 },
    chapterLabel = { size = 14, color = FADED, justify = "CENTER", after = 2 },
    chapterTitle = { size = 21, color = INK,   justify = "CENTER", after = 6 },
    heading      = { size = 18, color = INK,   justify = "CENTER", after = 8 },
    meta         = { size = 12, color = FADED, justify = "CENTER", after = 12 },
    metaLeft     = { size = 12, color = FADED, justify = "LEFT",   after = 10 },
    body         = { size = 14, color = INK,   justify = "LEFT",   after = 10 },
    contents     = { size = 13, color = INK,   justify = "LEFT",   after = 5 },
    spacer       = { size = 10, color = INK,   justify = "LEFT",   after = 10 },
    button       = { size = 15, color = INK,   justify = "CENTER", after = 0 },
}

local function ApplyStyle(fs, style)
    local s = STYLES[style] or STYLES.body
    -- Font object first as a fallback, in case the font file is ever missing.
    if GameFontHighlight then fs:SetFontObject(GameFontHighlight) end
    fs:SetFont(FONT_OLD, s.size, "")
    fs:SetTextColor(s.color[1], s.color[2], s.color[3])
    fs:SetJustifyH(s.justify)
    fs:SetJustifyV("TOP")
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
    fs:SetShadowOffset(0, 0)
end

local function SetColor(tex, r, g, b, a)
    if tex.SetColorTexture then
        tex:SetColorTexture(r, g, b, a or 1)
    else
        tex:SetTexture(r, g, b, a or 1)
    end
end

---------------------------------------------------------------------------
-- Building the book's content
---------------------------------------------------------------------------

local function FormatDuration(seconds)
    seconds = math.max(0, seconds or 0)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    if h > 0 and m == 0 then
        return string.format("%d hour%s", h, h == 1 and "" or "s")
    elseif h > 0 then
        return string.format("%d hour%s and %d minute%s", h, h == 1 and "" or "s", m, m == 1 and "" or "s")
    end
    return string.format("%d minute%s", m, m == 1 and "" or "s")
end

local function ChapterMeta(chapter, isCurrent)
    local text = Narrator.OldDate(chapter.startTime or time())
    if chapter.endTime then
        text = text .. "\nsome " .. FormatDuration(chapter.endTime - chapter.startTime) .. " upon the road"
    elseif isCurrent then
        text = text .. "\nthe ink is yet wet"
    end
    return text
end

-- Returns a flat list of blocks: { style = ..., text = ... } or { pageBreak = true },
-- plus a map of chapter index -> block index where that chapter starts.
local function BuildBlocks()
    local blocks, chapterStarts = {}, {}
    local function add(style, text) blocks[#blocks + 1] = { style = style, text = text } end
    local function pageBreak() blocks[#blocks + 1] = { pageBreak = true } end

    local c = UI.ViewedChar()
    local chapters = (c and c.chapters) or {}
    local name = (c and c.name) or "a Hero"

    -- Title page
    local epithet = Narrator.Epithet()
    add("bookTitle", "The Chronicle of " .. name .. (epithet and (" " .. epithet) or ""))
    local desc = "Being the true & faithful journal of " .. name
    local who = {}
    if c and c.race then who[#who + 1] = c.race end
    if c and c.class then who[#who + 1] = c.class end
    if #who > 0 then desc = desc .. ", " .. table.concat(who, " ") end
    if c and c.realm then desc = desc .. " of " .. c.realm end
    local level = IsOwnBook() and Chronicle.SafeCall(UnitLevel, "player") or (c and c.level)
    if level then desc = desc .. ", now of level " .. level end
    add("subtitle", desc)

    local nonEmpty = 0
    for _, ch in ipairs(chapters) do
        if #(ch.entries or {}) > 0 then nonEmpty = nonEmpty + 1 end
    end

    if nonEmpty == 0 then
        add("body", "These pages yet lie blank. I must go forth and do some deed worth the ink: "
            .. "see some new land, find some shining thing, or fall from some great height.")
        add("body", "I may also set down mine own words with /diary, followed by whatsoever I wish to say.")
        return blocks, chapterStarts
    end

    local first = chapters[1]
    add("body", "Herein I set down mine adventures as they befell me, faithfully and with only "
        .. "the smallest embellishment. Begun upon " .. Narrator.OldDate(first.startTime or time()) .. ".")
    local journey = Narrator.JourneyLine()
    if journey then add("meta", journey) end
    local shelf = UI.ShelfLine()
    if shelf then add("meta", shelf) end
    add("spacer", " ")
    add("heading", "Contents")

    local titles = {}
    for i, ch in ipairs(chapters) do
        titles[i] = Narrator.ChapterTitle(ch)
        if #(ch.entries or {}) > 0 then
            add("contents", Narrator.Roman(i):upper() .. ".  " .. titles[i]
                .. "  |cff6b4724(" .. date("%d %b", ch.startTime or time()) .. ")|r")
        end
    end

    -- Chapters, narrated in order with a running memory for callbacks.
    local ctx = Narrator.NewContext()
    for i, ch in ipairs(chapters) do
        local entries = ch.entries or {}
        if #entries > 0 then
            pageBreak()
            chapterStarts[i] = #blocks + 1
            add("chapterLabel", Narrator.ChapterLabel(i))
            add("chapterTitle", titles[i])
            add("meta", ChapterMeta(ch, ch == Chronicle.currentChapter))
            add("body", Narrator.ChapterOpening(ch, i, chapters))
            for _, e in ipairs(entries) do
                local text = Narrator.EntryText(e, ctx)
                Narrator.Advance(ctx, e)
                if e.type == "diary" then
                    text = "|cff6b4724Writ in mine own hand:|r \"" .. text .. "\""
                end
                if e.gameTime then
                    text = "|cff7a5530" .. e.gameTime .. "|r   " .. text
                end
                add("body", text)
            end
            local epilogue = Narrator.ChapterEpilogue(ch, ch == Chronicle.currentChapter)
            if epilogue then add("body", epilogue) end
            local tally = Narrator.TallyLine(ch)
            if tally then
                add("metaLeft", "Reckoned in the margin: " .. tally .. ".")
            end
        end
    end

    return blocks, chapterStarts
end
UI.BuildBlocks = BuildBlocks

---------------------------------------------------------------------------
-- Pagination
---------------------------------------------------------------------------

local measurer

local function Measure(style, text)
    if not measurer then
        measurer = UIParent:CreateFontString(nil, "BACKGROUND")
        measurer:SetAlpha(0)
        measurer:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 100, -100) -- off screen
    end
    ApplyStyle(measurer, style)
    measurer:SetWidth(PAGE_W)
    measurer:SetText(text)
    return math.ceil(measurer:GetStringHeight() or 14)
end

-- pages[n] = { { style, text, y, h }, ... }
local function Paginate(blocks, chapterStarts)
    local pages = { {} }
    local y = 0
    local blockPage = {}

    for bi, b in ipairs(blocks) do
        if b.pageBreak then
            if #pages[#pages] > 0 then
                pages[#pages + 1] = {}
                y = 0
            end
        else
            local h = Measure(b.style, b.text)
            local after = (STYLES[b.style] or STYLES.body).after
            if y + h > PAGE_H and #pages[#pages] > 0 then
                pages[#pages + 1] = {}
                y = 0
            end
            table.insert(pages[#pages], { style = b.style, text = b.text, y = y, h = h })
            y = y + h + after
        end
        blockPage[bi] = #pages
    end

    local chapterPage = {}
    for ci, bi in pairs(chapterStarts) do
        chapterPage[ci] = blockPage[bi]
    end
    return pages, chapterPage
end

---------------------------------------------------------------------------
-- Old-style text buttons (inked words instead of modern red buttons)
---------------------------------------------------------------------------

local function CreateTextButton(parent, text, size)
    local b = CreateFrame("Button", nil, parent)
    local fs = b:CreateFontString(nil, "ARTWORK")
    ApplyStyle(fs, "button")
    if size then fs:SetFont(FONT_OLD, size, "") end
    fs:SetPoint("CENTER")
    b.label = fs
    b.SetLabel = function(self, t)
        fs:SetText(t)
        self:SetSize(math.max(40, (fs:GetStringWidth() or 60) + 14), 22)
    end
    b:SetLabel(text)

    local function paint(color) fs:SetTextColor(color[1], color[2], color[3]) end
    b:SetScript("OnEnter", function(self) if self:IsEnabled() then paint(HOVER) end end)
    b:SetScript("OnLeave", function() paint(INK) end)
    b.SetActive = function(self, active)
        self:SetEnabled(active)
        self:SetAlpha(active and 1 or 0.3)
        if not active then paint(INK) end
    end
    return b
end

---------------------------------------------------------------------------
-- Book frame
---------------------------------------------------------------------------

local book          -- main frame
local mode = "book" -- "book" (the pages) or "shelf" (the bookshelf)
local pageFrames = {}
local pages, chapterPage = {}, {}
local spread = 1    -- spread n shows pages 2n-1 and 2n

local function NumSpreads()
    return math.max(1, math.ceil(#pages / 2))
end

local function GetLine(pageFrame, i)
    local fs = pageFrame.lines[i]
    if not fs then
        fs = pageFrame:CreateFontString(nil, "ARTWORK")
        pageFrame.lines[i] = fs
    end
    return fs
end

local function RenderPage(pageFrame, page, pageNumber)
    for _, fs in ipairs(pageFrame.lines) do fs:Hide() end
    if page then
        for i, line in ipairs(page) do
            local fs = GetLine(pageFrame, i)
            ApplyStyle(fs, line.style)
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", pageFrame, "TOPLEFT", 0, -line.y)
            fs:SetWidth(PAGE_W)
            fs:SetText(line.text)
            fs:Show()
        end
        pageFrame.number:SetText("~ " .. Narrator.Roman(pageNumber) .. " ~")
    else
        pageFrame.number:SetText("")
    end
end

local RenderShelf -- defined with the bookshelf below

local function Render()
    if not book then return end
    local onShelf = mode == "shelf"
    for _, p in ipairs(pageFrames) do p:SetShown(not onShelf) end
    for _, b in ipairs(book.navButtons) do b:SetShown(not onShelf) end
    if book.read and not ns.Speech.IsAvailable() then book.read:Hide() end
    book.shelf:SetShown(onShelf)
    book.shelfButton:SetLabel(onShelf and "Back to the book" or "Bookshelf")
    if onShelf then
        RenderShelf()
        return
    end

    spread = math.max(1, math.min(spread, NumSpreads()))
    local left = spread * 2 - 1
    RenderPage(pageFrames[1], pages[left], left)
    RenderPage(pageFrames[2], pages[left + 1], left + 1)

    book.prev:SetActive(spread > 1)
    book.next:SetActive(spread < NumSpreads())
end

local function Rebuild()
    Narrator.subject = UI.ViewedChar()
    local ok, blocks, starts = pcall(BuildBlocks)
    Narrator.subject = nil
    if not ok then
        blocks = { { style = "body", text = "The ink hath smudged and this book cannot be read. (Error: " .. tostring(blocks) .. ")" } }
        starts = {}
    end
    pages, chapterPage = Paginate(blocks, starts)
end

local function GoToLatest()
    local c = UI.ViewedChar()
    local chapters = (c and c.chapters) or {}
    for i = #chapters, 1, -1 do
        local p = chapterPage[i]
        if p then
            spread = math.ceil(p / 2)
            return
        end
    end
    spread = 1
end

local function AddBookArt(f, texCoords)
    -- Plain parchment color underneath, in case the texture fails to load.
    local fallback = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    fallback:SetAllPoints()
    SetColor(fallback, 0.85, 0.75, 0.55)

    -- The aged book: leather cover, ragged burned pages, stains, spine.
    local art = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    art:SetAllPoints()
    art:SetTexture(BOOK_TEXTURE)
    if texCoords then art:SetTexCoord(unpack(texCoords)) end
end

local function MakeMovable(f)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
end

local function CreateBook()
    local f = CreateFrame("Frame", "ChronicleBookFrame", UIParent)
    f:SetSize(FRAME_W, FRAME_H)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    MakeMovable(f)
    f:Hide()

    AddBookArt(f)

    -- Close: a small inked mark in the corner of the right page.
    local close = CreateTextButton(f, "x", 20)
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -34, -30)
    close:SetScript("OnClick", function() f:Hide() end)

    -- The bookshelf, in the opposite corner.
    f.shelfButton = CreateTextButton(f, "Bookshelf")
    f.shelfButton:SetPoint("TOPLEFT", f, "TOPLEFT", 34, -30)
    f.shelfButton:SetScript("OnClick", function()
        if mode == "shelf" then UI.CloseShelf() else UI.OpenShelf() end
    end)
    f.shelf = UI.CreateShelf(f)

    -- Pages
    local xs = { PAGE_LEFT_X, PAGE_RIGHT_X }
    for i = 1, 2 do
        local p = CreateFrame("Frame", nil, f)
        p:SetSize(PAGE_W, PAGE_H)
        p:SetPoint("TOPLEFT", f, "TOPLEFT", xs[i], PAGE_TOP)
        p.lines = {}
        p.number = p:CreateFontString(nil, "ARTWORK")
        ApplyStyle(p.number, "meta")
        p.number:SetPoint("TOP", p, "BOTTOM", 0, -6)
        p.number:SetWidth(PAGE_W)
        pageFrames[i] = p
    end

    -- Navigation, inked along the foot of the pages.
    f.prev = CreateTextButton(f, "<< Turn back")
    f.prev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 48, 42)
    f.prev:SetScript("OnClick", function() spread = spread - 1; Render() end)

    f.contents = CreateTextButton(f, "Contents")
    f.contents:SetPoint("LEFT", f.prev, "RIGHT", 10, 0)
    f.contents:SetScript("OnClick", function() spread = 1; Render() end)

    f.next = CreateTextButton(f, "Turn forth >>")
    f.next:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -48, 42)
    f.next:SetScript("OnClick", function() spread = spread + 1; Render() end)

    f.latest = CreateTextButton(f, "Latest")
    f.latest:SetPoint("RIGHT", f.next, "LEFT", -10, 0)
    f.latest:SetScript("OnClick", function() GoToLatest(); Render() end)

    f.read = CreateTextButton(f, "Read aloud")
    f.read:SetPoint("LEFT", f.contents, "RIGHT", 10, 0)
    f.read:SetScript("OnClick", function()
        if ns.Speech.IsReading() then
            ns.Speech.Stop()
        else
            ns.Speech.Read(UI.GetReadQueue(spread))
        end
    end)
    if not ns.Speech.IsAvailable() then f.read:Hide() end

    f.export = CreateTextButton(f, "Export")
    f.export:SetPoint("RIGHT", f.latest, "LEFT", -10, 0)
    f.export:SetScript("OnClick", function() UI.OpenExport() end)

    f.navButtons = { f.prev, f.contents, f.next, f.latest, f.read, f.export }

    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta)
        if mode ~= "book" then return end
        local target = spread - delta
        if target >= 1 and target <= NumSpreads() then
            spread = target
            Render()
        end
    end)

    -- Escape closes the book.
    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, "ChronicleBookFrame")
    end

    f:SetScript("OnShow", function()
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_SPELLBOOK_OPEN then
            pcall(PlaySound, SOUNDKIT.IG_SPELLBOOK_OPEN)
        end
    end)
    f:SetScript("OnHide", function()
        if ns.Speech and ns.Speech.IsReading() then ns.Speech.Stop() end
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_SPELLBOOK_CLOSE then
            pcall(PlaySound, SOUNDKIT.IG_SPELLBOOK_CLOSE)
        end
    end)

    book = f
    return f
end

---------------------------------------------------------------------------
-- Export
-- Addons cannot write files themselves, so the book is offered as
-- selectable plain text (copy and paste it anywhere), and the same text is
-- stored in ChronicleDB.exports, which the game writes to disk on logout.
---------------------------------------------------------------------------

-- Strip color codes and link escapes for plain text.
local function PlainText(s)
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    s = s:gsub("|H.-|h(.-)|h", "%1")
    s = s:gsub("||", "|")
    return s
end

-- The whole book as plain text, ready to paste into a file.
function UI.BuildExportText()
    Narrator.subject = UI.ViewedChar()
    local ok, blocks = pcall(BuildBlocks)
    Narrator.subject = nil
    if not ok then error(blocks, 0) end
    local out = {}
    for _, b in ipairs(blocks) do
        if b.pageBreak then
            out[#out + 1] = "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
            out[#out + 1] = ""
        elseif b.style ~= "spacer" then
            local text = PlainText(b.text or "")
            if b.style == "bookTitle" or b.style == "chapterTitle" then
                text = text:upper()
            end
            out[#out + 1] = text
            if b.style ~= "chapterLabel" then out[#out + 1] = "" end
        end
    end
    out[#out + 1] = "(Copied out of Chronicle on " .. date("%Y-%m-%d %H:%M") .. ")"
    return table.concat(out, "\n")
end

local exportFrame

local function CreateExportFrame()
    local f = CreateFrame("Frame", "ChronicleExportFrame", UIParent)
    f:SetSize(520, 460)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    MakeMovable(f)
    f:Hide()

    AddBookArt(f, { 0.5, 1, 0, 1 }) -- just the right-hand page

    local title = f:CreateFontString(nil, "ARTWORK")
    ApplyStyle(title, "chapterTitle")
    title:SetPoint("TOP", 0, -34)
    title:SetWidth(420)
    title:SetText("A Fair Copy")

    local help = f:CreateFontString(nil, "ARTWORK")
    ApplyStyle(help, "meta")
    help:SetPoint("TOP", title, "BOTTOM", 0, -4)
    help:SetWidth(400)
    help:SetText("Press Ctrl+C to copy the whole book, then paste it into any text file. "
        .. "A copy is also saved to your SavedVariables when you log out or /reload.")

    local scroll = CreateFrame("ScrollFrame", "ChronicleExportScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 52, -112)
    scroll:SetPoint("BOTTOMRIGHT", -70, 70)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    if edit.SetMaxLetters then edit:SetMaxLetters(0) end
    edit:SetFontObject(ChatFontNormal or GameFontHighlight)
    edit:SetFont(FONT_OLD, 13, "")
    edit:SetTextColor(INK[1], INK[2], INK[3])
    edit:SetWidth(380)
    edit:SetScript("OnEscapePressed", function() f:Hide() end)
    -- Read-only: put the text back if someone types into it.
    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput and f.text then
            self:SetText(f.text)
            self:HighlightText()
        end
    end)
    scroll:SetScrollChild(edit)
    f.edit = edit

    local selectAll = CreateTextButton(f, "Select all")
    selectAll:SetPoint("BOTTOMLEFT", 48, 38)
    selectAll:SetScript("OnClick", function()
        edit:SetFocus()
        edit:HighlightText()
    end)

    local closeBtn = CreateTextButton(f, "Close")
    closeBtn:SetPoint("BOTTOMRIGHT", -48, 38)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, "ChronicleExportFrame")
    end

    exportFrame = f
    return f
end

function UI.OpenExport()
    local ok, text = pcall(UI.BuildExportText)
    if not ok then
        Chronicle.Print("The copy could not be made: " .. tostring(text))
        return
    end

    -- Keep a copy in SavedVariables, written to disk on logout or /reload.
    if ChronicleDB and Chronicle.charKey then
        ChronicleDB.exports = ChronicleDB.exports or {}
        ChronicleDB.exports[viewKey or Chronicle.charKey] = { time = time(), text = text }
    end

    local f = exportFrame or CreateExportFrame()
    f.text = text
    f.edit:SetText(text)
    f.edit:SetCursorPosition(0)
    f:Show()
    f.edit:SetFocus()
    f.edit:HighlightText()
    Chronicle.Print("Book copied out. Press Ctrl+C, then paste it into a text file. It is also saved to "
        .. "WTF\\Account\\<account>\\SavedVariables\\Chronicle.lua when you log out or /reload.")
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- The bookshelf: every character's journal on this account
---------------------------------------------------------------------------

local function HasEntries(c)
    for _, ch in ipairs((c and c.chapters) or {}) do
        if #(ch.entries or {}) > 0 then return true end
    end
    return false
end

-- Other characters with journals, sorted by name: { { key, char }, ... }
local function OtherBooks()
    local list = {}
    local shown = UI.ViewedChar()
    for key, c in pairs((ChronicleDB and ChronicleDB.chars) or {}) do
        if c ~= shown and HasEntries(c) then list[#list + 1] = { key = key, char = c } end
    end
    table.sort(list, function(a, b) return a.key < b.key end)
    return list
end

local function BookLabel(c)
    local label = c.name or "?"
    if Chronicle.char and c.realm ~= Chronicle.char.realm then label = label .. " of " .. (c.realm or "?") end
    if c.class then label = label .. " (" .. c.class .. ")" end
    return label
end

-- "Also upon this shelf: the journals of Bob (Warrior) and Ann (Priest)."
function UI.ShelfLine()
    local others = OtherBooks()
    if #others == 0 then return nil end
    local names = {}
    for i, o in ipairs(others) do
        if i > 5 then names[#names + 1] = (#others - 5) .. " more"; break end
        names[#names + 1] = BookLabel(o.char)
    end
    local list = #names == 1 and names[1]
        or (table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names])
    local hint = IsOwnBook() and "Take one down from the Bookshelf above."
        or "Thine own waiteth upon the Bookshelf above."
    return "Also upon this shelf: the journals of " .. list .. ". " .. hint
end

-- All journals for the shelf: thine own first, then the rest by name.
local function ShelfBooks()
    local list = {}
    if Chronicle.char then list[1] = { key = Chronicle.charKey, char = Chronicle.char } end
    local rest = {}
    for key, c in pairs((ChronicleDB and ChronicleDB.chars) or {}) do
        if c ~= Chronicle.char and HasEntries(c) then rest[#rest + 1] = { key = key, char = c } end
    end
    table.sort(rest, function(a, b) return a.key < b.key end)
    for _, o in ipairs(rest) do list[#list + 1] = o end
    return list
end

local function OpenKey(key)
    if ns.Speech and ns.Speech.IsReading() then ns.Speech.Stop() end
    viewKey = (key ~= Chronicle.charKey) and key or nil
    mode = "book"
    UI.Open(true, true)
end

-- Open another character's journal by (part of) their name.
function UI.OpenBook(name)
    name = (name or ""):lower()
    if name == "me" or name == "mine" then return OpenKey(Chronicle.charKey) end
    local found
    for key, c in pairs((ChronicleDB and ChronicleDB.chars) or {}) do
        local n = (c.name or ""):lower()
        if HasEntries(c) and (n == name or key:lower() == name) then found = key break end
    end
    if not found then
        for key, c in pairs((ChronicleDB and ChronicleDB.chars) or {}) do
            if HasEntries(c) and (c.name or ""):lower():find(name, 1, true) then found = key break end
        end
    end
    if not found then
        Chronicle.Print("No journal for \"" .. name .. "\" is upon the shelf. Type /chronicle shelf to see them all.")
        return
    end
    OpenKey(found)
end

-- Shelf layout, in frame coordinates: the top of each plank, and which page it is on.
local PLANKS = {
    { x = PAGE_LEFT_X,  y = -300 },
    { x = PAGE_LEFT_X,  y = -460 },
    { x = PAGE_RIGHT_X, y = -235 },
    { x = PAGE_RIGHT_X, y = -460 },
}
local SPINE_W, SPINE_GAP, SPINE_INSET = 34, 6, 8
local SPINES_PER_PLANK = math.floor((PAGE_W - 2 * SPINE_INSET + SPINE_GAP) / (SPINE_W + SPINE_GAP))
local NAME_TOP, NAME_FOOT = 19, 17 -- room kept clear of the gilt bands
local LIFT = 6
local PARCHMENT = { 0.93, 0.85, 0.66 }
local GOLD = { 0.78, 0.62, 0.28 }

local function SpineHeight(c)
    local n = 0
    for _, ch in ipairs((c and c.chapters) or {}) do
        if #(ch.entries or {}) > 0 then n = n + 1 end
    end
    -- A thicker journal stands a little taller (from 118 to 148).
    return 118 + math.min(n, 15) * 2, n
end

local function SpineColor(c)
    local cc = c and c.classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.classFile]
    if cc and cc.r then
        -- Class colors are bright; age them into dyed leather.
        return cc.r * 0.55 + 0.06, cc.g * 0.55 + 0.04, cc.b * 0.55 + 0.02
    end
    return 0.40, 0.24, 0.12
end

local function LastWritten(c)
    local last
    for _, ch in ipairs((c and c.chapters) or {}) do
        for _, e in ipairs(ch.entries or {}) do
            if e.time and (not last or e.time > last) then last = e.time end
        end
    end
    return last
end

local function SpineTooltip(spine)
    if not GameTooltip then return end
    local c = spine.char
    GameTooltip:SetOwner(spine, "ANCHOR_RIGHT")
    local prev = Narrator.subject
    Narrator.subject = c
    local ok, epithet = pcall(Narrator.Epithet)
    Narrator.subject = prev
    GameTooltip:AddLine((c.name or "?") .. ((ok and epithet) and (" " .. epithet) or ""), 1, 0.82, 0)
    local who = {}
    if c.level then who[#who + 1] = "Level " .. c.level end
    if c.race then who[#who + 1] = c.race end
    if c.class then who[#who + 1] = c.class end
    if #who > 0 then GameTooltip:AddLine(table.concat(who, " "), 1, 1, 1) end
    if c.realm then GameTooltip:AddLine(c.realm, 0.7, 0.7, 0.7) end
    local _, chapters = SpineHeight(c)
    if chapters > 0 then
        GameTooltip:AddLine(chapters .. " chapter" .. (chapters == 1 and "" or "s"), 0.9, 0.8, 0.6)
    else
        GameTooltip:AddLine("Not a word written yet", 0.9, 0.8, 0.6)
    end
    local last = LastWritten(c)
    if last then GameTooltip:AddLine("Last written " .. Narrator.OldDate(last), 0.9, 0.8, 0.6) end
    if spine.key == Chronicle.charKey then GameTooltip:AddLine("Thine own journal", 0.85, 0.3, 0.25) end
    GameTooltip:AddLine("Click to read", 0.5, 0.9, 0.5)
    GameTooltip:Show()
end

local function CreateSpine(shelf)
    local b = CreateFrame("Button", nil, shelf)
    b:SetWidth(SPINE_W)

    b.leather = b:CreateTexture(nil, "ARTWORK", nil, 0)
    b.leather:SetAllPoints()
    -- Rounded edges: darker strips down either side.
    b.edgeL = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.edgeL:SetPoint("TOPLEFT"); b.edgeL:SetPoint("BOTTOMLEFT"); b.edgeL:SetWidth(4)
    SetColor(b.edgeL, 0, 0, 0, 0.35)
    b.edgeR = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.edgeR:SetPoint("TOPRIGHT"); b.edgeR:SetPoint("BOTTOMRIGHT"); b.edgeR:SetWidth(5)
    SetColor(b.edgeR, 0, 0, 0, 0.45)
    b.shine = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.shine:SetPoint("TOPLEFT", 7, 0); b.shine:SetPoint("BOTTOMLEFT", 7, 0); b.shine:SetWidth(3)
    SetColor(b.shine, 1, 1, 1, 0.10)

    -- Gilt bands near the head and foot of the spine.
    b.bands = {}
    for i, y in ipairs({ 8, 14 }) do
        local top = b:CreateTexture(nil, "ARTWORK", nil, 2)
        top:SetPoint("TOPLEFT", 2, -y); top:SetPoint("TOPRIGHT", -2, -y); top:SetHeight(i == 1 and 3 or 1)
        SetColor(top, GOLD[1], GOLD[2], GOLD[3], 0.9)
        local foot = b:CreateTexture(nil, "ARTWORK", nil, 2)
        foot:SetPoint("BOTTOMLEFT", 2, y); foot:SetPoint("BOTTOMRIGHT", -2, y); foot:SetHeight(i == 1 and 3 or 1)
        SetColor(foot, GOLD[1], GOLD[2], GOLD[3], 0.9)
    end

    -- The name, one letter beneath another.
    b.name = b:CreateFontString(nil, "OVERLAY")
    if GameFontHighlight then b.name:SetFontObject(GameFontHighlight) end
    b.name:SetFont(FONT_OLD, 10, "")
    b.name:SetTextColor(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
    b.name:SetJustifyH("CENTER")
    b.name:SetJustifyV("TOP")
    if b.name.SetSpacing then b.name:SetSpacing(0) end
    b.name:SetPoint("TOP", 0, -NAME_TOP)
    b.name:SetWidth(SPINE_W)
    b.name:SetShadowOffset(1, -1)

    -- A red ribbon marks thine own journal.
    b.ribbon = b:CreateTexture(nil, "OVERLAY")
    b.ribbon:SetSize(5, 16)
    b.ribbon:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", -9, -6)
    SetColor(b.ribbon, 0.62, 0.08, 0.07)

    b:SetScript("OnEnter", function(self)
        self:SetPoint("BOTTOMLEFT", shelf, "TOPLEFT", self.x, self.y + LIFT)
        SpineTooltip(self)
    end)
    b:SetScript("OnLeave", function(self)
        self:SetPoint("BOTTOMLEFT", shelf, "TOPLEFT", self.x, self.y)
        if GameTooltip then GameTooltip:Hide() end
    end)
    b:SetScript("OnClick", function(self)
        if GameTooltip then GameTooltip:Hide() end
        OpenKey(self.key)
    end)
    return b
end

-- Write a name down the spine, one letter beneath another. A long name is
-- lettered smaller, and cut short with a dot only if it still won't fit.
local SPINE_FONT_SIZES = { 10, 9, 8 }

local function SetSpineName(fs, name, height)
    local letters = {}
    for ch in (name or "?"):gmatch("[%z\1-\127\194-\244][\128-\191]*") do letters[#letters + 1] = ch:upper() end
    local room = height - NAME_TOP - NAME_FOOT
    local function fits()
        local h = fs:GetStringHeight()
        return not h or h <= room
    end
    fs:SetText(table.concat(letters, "\n"))
    for _, size in ipairs(SPINE_FONT_SIZES) do
        fs:SetFont(FONT_OLD, size, "")
        if fits() then return end
    end
    for n = #letters - 1, 2, -1 do
        local shown = {}
        for i = 1, n - 1 do shown[i] = letters[i] end
        shown[n] = "."
        fs:SetText(table.concat(shown, "\n"))
        if fits() then return end
    end
end

function UI.CreateShelf(f)
    local shelf = CreateFrame("Frame", nil, f)
    shelf:SetAllPoints()
    shelf:Hide()
    shelf.spines = {}

    local title = shelf:CreateFontString(nil, "ARTWORK")
    ApplyStyle(title, "chapterTitle")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", PAGE_LEFT_X, PAGE_TOP - 4)
    title:SetWidth(PAGE_W)
    title:SetText("The Bookshelf")

    shelf.subtitle = shelf:CreateFontString(nil, "ARTWORK")
    ApplyStyle(shelf.subtitle, "meta")
    shelf.subtitle:SetPoint("TOP", title, "BOTTOM", 0, -4)
    shelf.subtitle:SetWidth(PAGE_W)

    shelf.note = shelf:CreateFontString(nil, "ARTWORK")
    ApplyStyle(shelf.note, "meta")
    shelf.note:SetPoint("BOTTOM", f, "TOPLEFT", PAGE_RIGHT_X + PAGE_W / 2, PLANKS[3].y + 40)
    shelf.note:SetWidth(PAGE_W - 30)

    -- Wooden planks: a shadow on the wall, the board, a lit top edge, a dark lip.
    for _, plank in ipairs(PLANKS) do
        local x, w = plank.x - 6, PAGE_W + 12
        local function strip(layer, dy, h, r, g, b, a)
            local t = shelf:CreateTexture(nil, "BACKGROUND", nil, layer)
            t:SetPoint("TOPLEFT", f, "TOPLEFT", x, plank.y + dy)
            t:SetSize(w, h)
            SetColor(t, r, g, b, a)
            return t
        end
        strip(-4, 0, 22, 0.25, 0.14, 0.05, 0.18)        -- shadow beneath
        strip(-3, 0, 11, 0.38, 0.22, 0.10, 1)           -- board
        strip(-2, 0, 2, 0.55, 0.36, 0.18, 1)            -- lit top edge
        strip(-2, -9, 3, 0.20, 0.11, 0.04, 1)           -- dark front lip
        strip(-2, -4, 1, 0.30, 0.17, 0.07, 0.6)         -- wood grain
    end

    return shelf
end

RenderShelf = function()
    local shelf = book.shelf
    local books = ShelfBooks()
    local capacity = SPINES_PER_PLANK * #PLANKS

    for _, s in ipairs(shelf.spines) do s:Hide() end
    for i, o in ipairs(books) do
        if i > capacity then break end
        local plank = PLANKS[math.floor((i - 1) / SPINES_PER_PLANK) + 1]
        local slot = (i - 1) % SPINES_PER_PLANK
        local spine = shelf.spines[i] or CreateSpine(shelf)
        shelf.spines[i] = spine
        local h = SpineHeight(o.char)
        spine.key, spine.char = o.key, o.char
        spine.x = plank.x + SPINE_INSET + slot * (SPINE_W + SPINE_GAP)
        spine.y = plank.y
        spine:SetHeight(h)
        spine:ClearAllPoints()
        spine:SetPoint("BOTTOMLEFT", shelf, "TOPLEFT", spine.x, spine.y)
        SetColor(spine.leather, SpineColor(o.char))
        SetSpineName(spine.name, o.char.name, h)
        spine.ribbon:SetShown(o.key == Chronicle.charKey)
        spine:Show()
    end

    local sub = #books <= 1 and "One journal upon the shelf, and it is thine."
        or ("Here stand " .. Narrator.Cardinal(#books) .. " journals, one for each of thy characters. "
        .. "Take one down to read it.")
    if #books > capacity then
        sub = sub .. " The shelf holdeth but " .. capacity .. "; /chronicle book <name> reacheth the rest."
    end
    shelf.subtitle:SetText(sub)
    shelf.note:SetText(#books <= 1 and ("The rest of this shelf standeth empty. When thine other characters "
        .. "take up the road with Chronicle, their journals shall appear here beside thine.") or "")
end

function UI.OpenShelf()
    if ns.Speech and ns.Speech.IsReading() then ns.Speech.Stop() end
    if not book then
        CreateBook()
        Rebuild()
        GoToLatest()
    end
    mode = "shelf"
    book:Show()
    Render()
end

function UI.CloseShelf()
    mode = "book"
    Rebuild()
    Render()
end

function UI.Open(jumpToLatest, keepView)
    if not keepView then
        if viewKey then
            viewKey = nil -- /chronicle always opens thine own book
            jumpToLatest = true
        end
        mode = "book"
    end
    if not book then
        CreateBook()
        jumpToLatest = true -- first open of the session: start at today's chapter
    end
    Rebuild()
    if jumpToLatest then GoToLatest() end
    book:Show()
    Render()
end

function UI.Toggle()
    if book and book:IsShown() then
        book:Hide()
    else
        UI.Open(false)
    end
end

-- The text of the book from a given spread to the end, paragraph by
-- paragraph, tagged with the spread each one is on (for reading aloud).
local SKIP_ALOUD = { contents = true, heading = true, spacer = true }

function UI.GetReadQueue(fromSpread)
    if not book then UI.Open(false) end
    local items = {}
    for p = (fromSpread or 1) * 2 - 1, #pages do
        for _, line in ipairs(pages[p]) do
            if not SKIP_ALOUD[line.style] then
                items[#items + 1] = { text = line.text, spread = math.ceil(p / 2) }
            end
        end
    end
    return items
end

-- Turn to a spread (used while reading aloud so the book follows along).
function UI.ShowSpread(n)
    if not book or not book:IsShown() or mode ~= "book" or n == spread then return end
    spread = n
    Render()
end

function UI.SetReading(isReading)
    if not book then return end
    book.read.label:SetText(isReading and "Hush" or "Read aloud")
end

-- Read from wherever the book is open (or today's chapter if it's closed).
function UI.ReadAloud()
    if not book or not book:IsShown() then
        UI.Open(true)
    elseif mode ~= "book" then
        mode = "book"
        Render()
    end
    return ns.Speech.Read(UI.GetReadQueue(spread))
end

-- Called by Core whenever a new entry is written.
function UI.OnEntryAdded()
    if book and book:IsShown() then
        Rebuild()
        Render()
    end
end
