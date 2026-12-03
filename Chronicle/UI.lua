-- Chronicle: UI
-- A parchment two-page book. Content is laid out as blocks (titles,
-- paragraphs), measured, and flowed onto pages; Prev/Next turns a spread.

local ADDON_NAME, ns = ...
local Chronicle = ns.Chronicle
local Narrator = ns.Narrator

local UI = {}
ns.UI = UI

---------------------------------------------------------------------------
-- Look and layout
---------------------------------------------------------------------------

local FRAME_W, FRAME_H = 780, 540
local PAGE_W, PAGE_H = 320, 400
local PAGE_TOP = -50          -- y offset of page text from the frame top
local PAGE_LEFT_X = 40        -- left page x offset
local PAGE_RIGHT_X = FRAME_W - 40 - PAGE_W

local FONT_TITLE = "Fonts\\MORPHEUS.TTF"
local FONT_BODY = "Fonts\\FRIZQT__.TTF"

local INK = { 0.22, 0.13, 0.05 }
local FADED = { 0.45, 0.33, 0.20 }

local STYLES = {
    bookTitle    = { font = FONT_TITLE, size = 26, color = INK,   justify = "CENTER", after = 10 },
    chapterLabel = { font = FONT_TITLE, size = 14, color = FADED, justify = "CENTER", after = 2 },
    chapterTitle = { font = FONT_TITLE, size = 21, color = INK,   justify = "CENTER", after = 6 },
    heading      = { font = FONT_TITLE, size = 17, color = INK,   justify = "LEFT",   after = 8 },
    meta         = { font = FONT_BODY,  size = 11, color = FADED, justify = "CENTER", after = 12 },
    metaLeft     = { font = FONT_BODY,  size = 11, color = FADED, justify = "LEFT",   after = 10 },
    body         = { font = FONT_BODY,  size = 13, color = INK,   justify = "LEFT",   after = 10 },
    contents     = { font = FONT_BODY,  size = 12, color = INK,   justify = "LEFT",   after = 5 },
    spacer       = { font = FONT_BODY,  size = 12, color = INK,   justify = "LEFT",   after = 14 },
}

local function ApplyStyle(fs, style)
    local s = STYLES[style] or STYLES.body
    -- Font object first as a fallback, in case the font file is ever missing.
    if GameFontHighlight then fs:SetFontObject(GameFontHighlight) end
    fs:SetFont(s.font, s.size, "")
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

local function FormatDate(t)
    return date("%A, %d %B %Y", t)
end

local function FormatDuration(seconds)
    seconds = math.max(0, seconds or 0)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    if h > 0 then return string.format("%dh %02dm", h, m) end
    return string.format("%dm", m)
end

local function ChapterMeta(chapter, isCurrent)
    local parts = { FormatDate(chapter.startTime or time()) }
    if chapter.endTime then
        table.insert(parts, FormatDuration(chapter.endTime - chapter.startTime))
    elseif isCurrent then
        table.insert(parts, "still being written")
    end
    return table.concat(parts, "  ·  ")
end

-- Returns a flat list of blocks: { style = ..., text = ... } or { pageBreak = true },
-- plus a map of chapter index -> block index where that chapter starts.
local function BuildBlocks()
    local blocks, chapterStarts = {}, {}
    local function add(style, text) blocks[#blocks + 1] = { style = style, text = text } end
    local function pageBreak() blocks[#blocks + 1] = { pageBreak = true } end

    local c = Chronicle.char
    local chapters = (c and c.chapters) or {}

    -- Title page
    add("bookTitle", "The Chronicle of " .. ((c and c.name) or "a Hero"))
    local who = {}
    local level = Chronicle.SafeCall(UnitLevel, "player")
    if level then who[#who + 1] = "Level " .. level end
    if c and c.race then who[#who + 1] = c.race end
    if c and c.class then who[#who + 1] = c.class end
    local line = table.concat(who, " ")
    if c and c.realm then line = line .. " of " .. c.realm end
    add("meta", line)

    local nonEmpty = 0
    for _, ch in ipairs(chapters) do
        if #(ch.entries or {}) > 0 then nonEmpty = nonEmpty + 1 end
    end

    if nonEmpty == 0 then
        add("body", "These pages are still blank. Go and do something worth writing down: "
            .. "visit somewhere new, find something shiny, or fall off something tall.")
        add("body", "You can also write your own lines with /diary <text>.")
        return blocks, chapterStarts
    end

    local first = chapters[1]
    add("body", "Being a faithful (and only slightly embellished) account of the travels of "
        .. ((c and c.name) or "our hero") .. ", begun on " .. FormatDate(first.startTime or time()) .. ".")
    add("spacer", " ")
    add("heading", "Contents")

    local titles = {}
    for i, ch in ipairs(chapters) do
        titles[i] = Narrator.ChapterTitle(ch)
        if #(ch.entries or {}) > 0 then
            add("contents", i .. ".  " .. titles[i] .. "  |cff7a5c3a(" .. date("%d %b", ch.startTime or time()) .. ")|r")
        end
    end

    -- Chapters
    for i, ch in ipairs(chapters) do
        local entries = ch.entries or {}
        if #entries > 0 then
            pageBreak()
            chapterStarts[i] = #blocks + 1
            add("chapterLabel", "Chapter " .. i)
            add("chapterTitle", titles[i])
            add("meta", ChapterMeta(ch, ch == Chronicle.currentChapter))
            add("body", Narrator.ChapterOpening(ch))
            for _, e in ipairs(entries) do
                local text = e.text or ""
                if e.type == "diary" then
                    text = "|cff7a5c3aFrom the diary:|r \"" .. text .. "\""
                end
                if e.gameTime then
                    text = "|cff8a6d4a" .. e.gameTime .. "|r   " .. text
                end
                add("body", text)
            end
            local tally = Narrator.TallyLine(ch)
            if tally then
                add("metaLeft", "In the margin, a tally: " .. tally .. ".")
            end
        end
    end

    return blocks, chapterStarts
end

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
-- Frame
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
        pageFrame.number:SetText(pageNumber)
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

    book.prev:SetEnabled(spread > 1)
    book.next:SetEnabled(spread < NumSpreads())
    book.status:SetText(string.format("Spread %d of %d", spread, NumSpreads()))
end

local function Rebuild()
    local ok, blocks, starts = pcall(BuildBlocks)
    if not ok then
        blocks = { { style = "body", text = "The ink smudged while writing this book. (Error: " .. tostring(blocks) .. ")" } }
        starts = {}
    end
    pages, chapterPage = Paginate(blocks, starts)
end

local function GoToLatest()
    local c = Chronicle.char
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

local function CreateButton(parent, text, width)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width or 90, 22)
    b:SetText(text)
    return b
end

local function CreateBook()
    local backdrop = BackdropTemplateMixin and "BackdropTemplate" or nil
    local f = CreateFrame("Frame", "ChronicleBookFrame", UIParent, backdrop)
    f:SetSize(FRAME_W, FRAME_H)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()

    -- Parchment
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", 8, -8)
    bg:SetPoint("BOTTOMRIGHT", -8, 8)
    SetColor(bg, 0.94, 0.86, 0.68)

    local inner = f:CreateTexture(nil, "BORDER")
    inner:SetPoint("TOPLEFT", 20, -20)
    inner:SetPoint("BOTTOMRIGHT", -20, 20)
    SetColor(inner, 0.97, 0.91, 0.76, 0.6)

    -- Spine
    local spine = f:CreateTexture(nil, "ARTWORK")
    spine:SetWidth(3)
    spine:SetPoint("TOP", f, "TOP", 0, -14)
    spine:SetPoint("BOTTOM", f, "BOTTOM", 0, 54) -- stop above the navigation row
    SetColor(spine, 0.55, 0.40, 0.22, 0.8)

    local spineShade = f:CreateTexture(nil, "BORDER")
    spineShade:SetWidth(24)
    spineShade:SetPoint("TOP", f, "TOP", 0, -14)
    spineShade:SetPoint("BOTTOM", f, "BOTTOM", 0, 54) -- stop above the navigation row
    SetColor(spineShade, 0.55, 0.40, 0.22, 0.15)

    if f.SetBackdrop then
        f:SetBackdrop({
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            edgeSize = 32,
            insets = { left = 8, right = 8, top = 8, bottom = 8 },
        })
        f:SetBackdropBorderColor(0.75, 0.55, 0.30)
    end

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    -- Pages
    local xs = { PAGE_LEFT_X, PAGE_RIGHT_X }
    for i = 1, 2 do
        local p = CreateFrame("Frame", nil, f)
        p:SetSize(PAGE_W, PAGE_H)
        p:SetPoint("TOPLEFT", f, "TOPLEFT", xs[i], PAGE_TOP)
        p.lines = {}
        p.number = p:CreateFontString(nil, "ARTWORK")
        ApplyStyle(p.number, "meta")
        p.number:SetPoint("TOP", p, "BOTTOM", 0, -8)
        p.number:SetWidth(PAGE_W)
        pageFrames[i] = p
    end

    -- Navigation
    f.prev = CreateButton(f, "< Prev")
    f.prev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 28, 22)
    f.prev:SetScript("OnClick", function() spread = spread - 1; Render() end)

    f.next = CreateButton(f, "Next >")
    f.next:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -28, 22)
    f.next:SetScript("OnClick", function() spread = spread + 1; Render() end)

    f.first = CreateButton(f, "Contents", 80)
    f.first:SetPoint("LEFT", f.prev, "RIGHT", 6, 0)
    f.first:SetScript("OnClick", function() spread = 1; Render() end)

    f.latest = CreateButton(f, "Latest", 80)
    f.latest:SetPoint("RIGHT", f.next, "LEFT", -6, 0)
    f.latest:SetScript("OnClick", function() GoToLatest(); Render() end)

    f.status = f:CreateFontString(nil, "ARTWORK")
    ApplyStyle(f.status, "meta")
    f.status:SetPoint("BOTTOM", f, "BOTTOM", 0, 28)
    f.status:SetWidth(200)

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
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_SPELLBOOK_CLOSE then
            pcall(PlaySound, SOUNDKIT.IG_SPELLBOOK_CLOSE)
        end
    end)

    book = f
    return f
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

function UI.Open(jumpToLatest)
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

-- Called by Core whenever a new entry is written.
function UI.OnEntryAdded()
    if book and book:IsShown() then
        Rebuild()
        Render()
    end
end
