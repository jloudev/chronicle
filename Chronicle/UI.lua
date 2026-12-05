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
local PAGE_TEXTURE = "Interface\\AddOns\\Chronicle\\Media\\BookPage"

-- Morpheus (the old carved letters) for titles; Friz Quadrata, the font of
-- WoW's own quest text, for everything meant to be read at length.
local FONT_OLD = "Fonts\\MORPHEUS.TTF"
local FONT_TEXT = "Fonts\\FRIZQT__.TTF"

local INK = { 0.20, 0.11, 0.04 }
local FADED = { 0.42, 0.28, 0.14 }
local HOVER = { 0.55, 0.12, 0.05 }

local STYLES = {
    bookTitle    = { size = 27, color = INK,   justify = "CENTER", after = 6 },
    subtitle     = { size = 12, color = FADED, justify = "CENTER", after = 14, font = FONT_TEXT },
    chapterLabel = { size = 14, color = FADED, justify = "CENTER", after = 2 },
    chapterTitle = { size = 21, color = INK,   justify = "CENTER", after = 6 },
    heading      = { size = 18, color = INK,   justify = "CENTER", after = 8 },
    meta         = { size = 11, color = FADED, justify = "CENTER", after = 12, font = FONT_TEXT },
    metaLeft     = { size = 11, color = FADED, justify = "LEFT",   after = 10, font = FONT_TEXT },
    body         = { size = 13, color = INK,   justify = "LEFT",   after = 10, font = FONT_TEXT },
    contents     = { size = 12, color = INK,   justify = "LEFT",   after = 5,  font = FONT_TEXT },
    spacer       = { size = 10, color = INK,   justify = "LEFT",   after = 10, font = FONT_TEXT },
    shelf        = { size = 11, color = FADED, justify = "CENTER", after = 8,  font = FONT_TEXT },
    rule         = { size = 10, color = FADED, justify = "CENTER", after = 8 },
    button       = { size = 15, color = INK,   justify = "CENTER", after = 0 },
}

local function ApplyStyle(fs, style)
    local s = STYLES[style] or STYLES.body
    -- Font object first as a fallback, in case the font file is ever missing.
    if GameFontHighlight then fs:SetFontObject(GameFontHighlight) end
    fs:SetFont(s.font or FONT_OLD, s.size, "")
    if fs.SetSpacing then fs:SetSpacing(s.font and 2 or 0) end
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
    if Chronicle.KnowsRealm(c) then desc = desc .. " of " .. c.realm end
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
    local shelf, shelfParts = UI.ShelfLine()
    if shelf then
        -- Set off between two ruled lines, with each journal's name underlined.
        add("rule", "")
        blocks[#blocks + 1] = { style = "shelf", text = shelf, parts = shelfParts }
        add("rule", "")
    end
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

local function TextWidth(style, text)
    if not measurer then Measure(style, " ") end
    ApplyStyle(measurer, style)
    measurer:SetWidth(2000)
    measurer:SetText(text)
    local w = (measurer.GetUnboundedStringWidth and measurer:GetUnboundedStringWidth())
        or measurer:GetStringWidth()
    return (w and w > 0) and math.ceil(w) or (#text * 6)
end

local UNDERLINE_ROOM = 3 -- extra height under each row for the dotted underline

-- Lay out a line made of parts (plain words and whole names) by hand, so the
-- names can be underlined and clicked. Returns rows of positioned tokens.
local function FlowParts(style, parts)
    local tokens = {}
    for _, part in ipairs(parts) do
        if part.key then
            tokens[#tokens + 1] = { text = part.text, key = part.key, glue = part.glue }
        else
            local firstWord = true
            for word in part.text:gmatch("%S+") do
                tokens[#tokens + 1] = { text = word, glue = part.glue and firstWord }
                firstWord = false
            end
        end
    end
    local space = TextWidth(style, "x x") - TextWidth(style, "xx")
    if space <= 0 then space = 4 end
    local lineH = Measure(style, "Ay") + UNDERLINE_ROOM

    local rows, row = {}, nil
    for _, t in ipairs(tokens) do
        t.w = TextWidth(style, t.text)
        local gap = (row and #row.tokens > 0 and not t.glue) and space or 0
        if not row or (row.width + gap + t.w > PAGE_W and #row.tokens > 0 and not t.glue) then
            row = { tokens = {}, width = 0 }
            rows[#rows + 1] = row
            gap = 0
        end
        t.x = row.width + gap
        row.width = t.x + t.w
        table.insert(row.tokens, t)
    end
    return { rows = rows, lineH = lineH, height = #rows * lineH }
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
            local layout, h
            if b.style == "rule" then
                h = 1
            elseif b.parts then
                layout = FlowParts(b.style, b.parts)
                h = layout.height
            else
                h = Measure(b.style, b.text)
            end
            local after = (STYLES[b.style] or STYLES.body).after
            if y + h > PAGE_H and #pages[#pages] > 0 then
                pages[#pages + 1] = {}
                y = 0
            end
            table.insert(pages[#pages], { style = b.style, text = b.text, y = y, h = h, layout = layout })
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
    fs:SetText(text)
    b.label = fs
    b:SetSize(math.max(40, (fs:GetStringWidth() or 60) + 14), 22)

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

local function Pooled(pool, make)
    pool.used = pool.used + 1
    local obj = pool[pool.used]
    if not obj then
        obj = make()
        pool[pool.used] = obj
    end
    obj:Show()
    return obj
end

local function ResetPool(pool)
    for _, obj in ipairs(pool) do obj:Hide() end
    pool.used = 0
end

local function DrawRule(pageFrame, y)
    local t = Pooled(pageFrame.rules, function() return pageFrame:CreateTexture(nil, "ARTWORK") end)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", pageFrame, "TOPLEFT", 0, -y)
    t:SetSize(PAGE_W, 1)
    SetColor(t, FADED[1], FADED[2], FADED[3], 0.35)
end

local function MakeToken(pageFrame)
    local b = CreateFrame("Button", nil, pageFrame)
    b.fs = b:CreateFontString(nil, "ARTWORK")
    b.fs:SetPoint("TOPLEFT")
    b:SetScript("OnEnter", function(self)
        if self.key then self.fs:SetTextColor(HOVER[1], HOVER[2], HOVER[3]) end
    end)
    b:SetScript("OnLeave", function(self) self:Paint() end)
    b:SetScript("OnClick", function(self)
        if self.key then UI.OpenBook(self.key) end
    end)
    b.Paint = function(self)
        local c = self.key and INK or FADED
        self.fs:SetTextColor(c[1], c[2], c[3])
    end
    return b
end

-- A line laid out by FlowParts: words in faded ink, names in dark ink with a
-- dotted underline, and each name opens that journal when clicked.
local function DrawFlow(pageFrame, line)
    local layout = line.layout
    for r, row in ipairs(layout.rows) do
        local left = math.floor((PAGE_W - row.width) / 2)
        local top = line.y + (r - 1) * layout.lineH
        for _, t in ipairs(row.tokens) do
            local b = Pooled(pageFrame.tokens, function() return MakeToken(pageFrame) end)
            ApplyStyle(b.fs, line.style)
            b.fs:SetWidth(t.w + 2)
            b.fs:SetText(t.text)
            b.key = t.key
            b:Paint()
            b:EnableMouse(t.key ~= nil)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", pageFrame, "TOPLEFT", left + t.x, -top)
            b:SetSize(t.w + 2, layout.lineH)
            if t.key then
                local underY = top + layout.lineH - UNDERLINE_ROOM + 1
                for x = 0, t.w - 2, 4 do
                    local d = Pooled(pageFrame.dots, function() return pageFrame:CreateTexture(nil, "ARTWORK") end)
                    d:ClearAllPoints()
                    d:SetPoint("TOPLEFT", pageFrame, "TOPLEFT", left + t.x + x, -underY)
                    d:SetSize(2, 1)
                    SetColor(d, FADED[1], FADED[2], FADED[3], 0.7)
                end
            end
        end
    end
end

local function RenderPage(pageFrame, page, pageNumber)
    for _, fs in ipairs(pageFrame.lines) do fs:Hide() end
    ResetPool(pageFrame.rules)
    ResetPool(pageFrame.tokens)
    ResetPool(pageFrame.dots)
    if page then
        for i, line in ipairs(page) do
            if line.style == "rule" then
                DrawRule(pageFrame, line.y)
            elseif line.layout then
                DrawFlow(pageFrame, line)
            else
                local fs = GetLine(pageFrame, i)
                ApplyStyle(fs, line.style)
                fs:ClearAllPoints()
                fs:SetPoint("TOPLEFT", pageFrame, "TOPLEFT", 0, -line.y)
                fs:SetWidth(PAGE_W)
                fs:SetText(line.text)
                fs:Show()
            end
        end
        pageFrame.number:SetText("~ " .. Narrator.Roman(pageNumber) .. " ~")
    else
        pageFrame.number:SetText("")
    end
end

local function Render()
    if not book then return end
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

-- The art reaches ART_MARGIN past the frame on every side: that strip holds
-- the soft shadow the book casts, so it fades into the world instead of
-- ending in a hard rectangle.
local ART_MARGIN = 24

local function AddBookArt(f, texture)
    -- Plain parchment color under the pages, in case the texture fails to load.
    local fallback = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    fallback:SetPoint("TOPLEFT", 22, -18)
    fallback:SetPoint("BOTTOMRIGHT", -22, 18)
    SetColor(fallback, 0.85, 0.75, 0.55)

    -- The aged book: leather cover, ragged burned pages, stains, spine.
    local art = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    art:SetPoint("TOPLEFT", -ART_MARGIN, ART_MARGIN)
    art:SetPoint("BOTTOMRIGHT", ART_MARGIN, -ART_MARGIN)
    art:SetTexture(texture or BOOK_TEXTURE)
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

    -- Pages
    local xs = { PAGE_LEFT_X, PAGE_RIGHT_X }
    for i = 1, 2 do
        local p = CreateFrame("Frame", nil, f)
        p:SetSize(PAGE_W, PAGE_H)
        p:SetPoint("TOPLEFT", f, "TOPLEFT", xs[i], PAGE_TOP)
        p.lines = {}
        p.rules, p.tokens, p.dots = { used = 0 }, { used = 0 }, { used = 0 }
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

    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta)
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
        elseif b.style ~= "spacer" and b.style ~= "rule" then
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

    AddBookArt(f, PAGE_TEXTURE) -- a single loose page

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
    edit:SetFont(FONT_TEXT, 12, "")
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
    if Chronicle.char and Chronicle.KnowsRealm(c) and c.realm ~= Chronicle.char.realm then label = label .. " of " .. c.realm end
    if c.class then label = label .. " (" .. c.class .. ")" end
    return label
end

-- "Also upon this shelf: the journals of Bob (Warrior) and Ann (Priest)."
function UI.ShelfLine()
    local others = OtherBooks()
    if #others == 0 then return nil end
    local names = {}
    for i, o in ipairs(others) do
        if i > 5 then names[#names + 1] = { text = (#others - 5) .. " more" }; break end
        names[#names + 1] = { text = BookLabel(o.char), key = o.key }
    end
    local hint = IsOwnBook() and "Click a name to read that journal."
        or "/chronicle book me to return to thine own."

    -- The same sentence as plain text (for export and reading aloud) and as
    -- parts, so the page can underline the names and make them clickable.
    local parts = { { text = "Also upon this shelf: the journals of" } }
    local plain = {}
    for i, n in ipairs(names) do
        if i > 1 and i == #names then
            parts[#parts + 1] = { text = "and" }
        end
        parts[#parts + 1] = n
        plain[#plain + 1] = n.text
        if i < #names - 1 then parts[#parts + 1] = { text = ",", glue = true } end
    end
    parts[#parts + 1] = { text = ".", glue = true }
    parts[#parts + 1] = { text = hint }
    local list = #plain == 1 and plain[1]
        or (table.concat(plain, ", ", 1, #plain - 1) .. " and " .. plain[#plain])
    return "Also upon this shelf: the journals of " .. list .. ". " .. hint, parts
end

function UI.ListShelf()
    local others = OtherBooks()
    if #others == 0 then
        Chronicle.Print("Thine is the only journal upon the shelf. Each of thy characters keeps their own once they have played with Chronicle.")
        return
    end
    Chronicle.Print("Journals upon the shelf:")
    for _, o in ipairs(others) do Chronicle.Print("  " .. BookLabel(o.char)) end
    Chronicle.Print("/chronicle book <name> to read one, /chronicle book me for thine own.")
end

-- Open another character's journal by (part of) their name.
function UI.OpenBook(name)
    name = (name or ""):lower()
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
        Chronicle.Print("No journal for \"" .. name .. "\" is upon the shelf. Type /chronicle book to see them all.")
        return
    end
    if ns.Speech and ns.Speech.IsReading() then ns.Speech.Stop() end
    viewKey = (found ~= Chronicle.charKey) and found or nil
    UI.Open(true, true)
end

function UI.Open(jumpToLatest, keepView)
    if not keepView and viewKey then
        viewKey = nil -- /chronicle always opens thine own book
        jumpToLatest = true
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
local SKIP_ALOUD = { contents = true, heading = true, spacer = true, rule = true }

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
    if not book or not book:IsShown() or n == spread then return end
    spread = n
    Render()
end

function UI.SetReading(isReading)
    if not book then return end
    book.read.label:SetText(isReading and "Hush" or "Read aloud")
end

-- Read from wherever the book is open (or today's chapter if it's closed).
function UI.ReadAloud()
    if not book or not book:IsShown() then UI.Open(true) end
    return ns.Speech.Read(UI.GetReadQueue(spread))
end

-- Called by Core whenever a new entry is written.
function UI.OnEntryAdded()
    if book and book:IsShown() then
        Rebuild()
        Render()
    end
end
