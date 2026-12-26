select(2, ...) 'aux.gui.stats_frame'

local aux = require 'aux'
local gui = require 'aux.gui'
local listing = require 'aux.gui.listing'
local ledger = require 'aux.core.ledger'
local stats = require 'aux.core.stats'
local window = require 'aux.gui.history_frame'

-- The Stats tab of the History window (gui/history_frame.lua): totals, income over time, and which
-- items and characters bring it in. Works anywhere, not only at the auction house (/aux stats).
-- Redrawn only on open, on a click and when the Ledger records something; no OnUpdate handler.

local fmt_money, fmt_short, fmt_count = window.fmt_money, window.fmt_short, window.fmt_count
local quality_text, set_shown, create_pill = window.quality_text, window.set_shown, window.create_pill
local W, H = window.BODY_W, window.BODY_H
local WHITE = [[Interface\Buttons\WHITE8X8]]
local MAX_MENU = 14

local range, char = 30, nil
-- the running total soon dwarfs the bars (they share one scale), so it starts off
local daily, show_running = false, false
local view, rank_by = 'items', 'earned'

local panel = CreateFrame('Frame', nil, window.body)
panel:SetAllPoints()
panel:Hide()
M.panel = panel

local function changed()
    window.refresh()
end

local function day_text(ts)
    return (gsub(date('%b %d', ts), ' 0', ' '))
end

local function range_text()
    return range and format('the last %d days', range) or 'all recorded trades'
end

----------------------------------------------------------------------
-- Character picker and range
----------------------------------------------------------------------

local char_button = create_pill(panel, 'All characters', 24)
char_button:SetWidth(180)
char_button:SetPoint('TOPLEFT', 0, 0)
M.char_button = char_button

local char_menu = gui.panel(panel)
char_menu:SetFrameStrata('FULLSCREEN_DIALOG')
char_menu:SetWidth(200)
char_menu:SetPoint('TOPLEFT', char_button, 'BOTTOMLEFT', 0, -2)
char_menu:Hide()
pcall(char_menu.RegisterEvent, char_menu, 'GLOBAL_MOUSE_DOWN')
char_menu:SetScript('OnEvent', function(self)
    if self:IsShown() and not self:IsMouseOver() and not char_button:IsMouseOver() then
        self:Hide()
    end
end)
panel:SetScript('OnHide', function() char_menu:Hide() end)
M.char_menu = char_menu

local menu_rows = {}
local function open_char_menu()
    local names = stats.characters()
    -- a long list is cut here; the Characters list below always has everyone
    local shown = min(#names + 1, MAX_MENU)
    for i = 1, max(shown, #menu_rows) do
        local b = menu_rows[i]
        if not b then
            b = gui.button(char_menu, gui.font_size.small)
            gui.apply_look(b, 'menu')
            b.label:SetJustifyH('LEFT')
            b:SetWidth(192)
            b:SetHeight(22)
            b:SetPoint('TOPLEFT', 4, -4 - (i - 1) * 23)
            menu_rows[i] = b
        end
        if i <= shown then
            local name = names[i - 1]
            b:SetText(' ' .. (name or 'All characters'))
            b:SetScript('OnClick', function()
                char = name
                char_menu:Hide()
                changed()
            end)
            b:Show()
        else
            b:Hide()
        end
    end
    char_menu:SetHeight(8 + shown * 23)
    char_menu:Show()
end
char_button:SetScript('OnClick', function()
    if char_menu:IsShown() then char_menu:Hide() else open_char_menu() end
end)

-- a row of choice buttons from right to left; returns them by label
local function choices(specs, place, pick)
    local buttons, previous = {}, nil
    for _, spec in ipairs(specs) do
        local b = create_pill(panel, spec.label, 24)
        b:SetWidth(spec.width)
        if previous then
            b:SetPoint('RIGHT', previous, 'LEFT', -4, 0)
        else
            place(b)
        end
        b:SetScript('OnClick', function()
            pick(spec.value)
            changed()
        end)
        b.choice = spec.value
        buttons[spec.label] = b
        previous = b
    end
    return buttons
end

local function light(buttons, value)
    for _, b in pairs(buttons) do
        gui.style_choice(b, b.choice == value)
    end
end

local range_buttons = choices({
    {label = 'All', width = 34},
    {label = '90d', width = 36, value = 90},
    {label = '30d', width = 36, value = 30},
    {label = '7d', width = 30, value = 7},
}, function(b) b:SetPoint('TOPRIGHT', 0, 0) end, function(value) range = value end)
M.range_buttons = range_buttons

----------------------------------------------------------------------
-- Totals
----------------------------------------------------------------------

local cards = {}
do
    local cw = floor((W - 8) / 2)
    local previous
    for i, spec in ipairs{{'earned', 'Earned'}, {'spent', 'Spent'}} do
        local card = window.make_kpi(panel, i == 2 and W - cw - 8 or cw, 48)
        if previous then
            card:SetPoint('LEFT', previous, 'RIGHT', 8, 0)
        else
            card:SetPoint('TOPLEFT', 0, -32)
        end
        card.title:SetText(spec[2])
        local change = gui.label(card, gui.font_size.small)
        change:SetPoint('TOPRIGHT', -10, -7)
        card.change = change
        card:EnableMouse(true)
        card:SetScript('OnEnter', function(self)
            GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
            GameTooltip:AddLine(spec[2])
            for _, line in ipairs(self.lines or empty) do
                GameTooltip:AddLine(line, 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        card:SetScript('OnLeave', function() GameTooltip:Hide() end)
        cards[spec[1]] = card
        previous = card
    end
end
M.cards = cards

-- "up 18%" against the same time before; good says whether more is better
local function set_change(card, now_value, before, good)
    if not before or before <= 0 or not now_value then
        card.change:SetText('')
        return
    end
    local pct = aux.round((now_value - before) / before * 100)
    if pct == 0 then
        card.change:SetText('same')
        gui.text_color(card.change, aux.color.label.enabled)
        return
    end
    card.change:SetText(format('%s %d%%', pct > 0 and 'up' or 'down', min(999, abs(pct))))
    local color = aux.color.label.enabled
    if good then
        color = pct > 0 and aux.color.positive or aux.color.negative
    end
    gui.text_color(card.change, color)
end

local function draw_cards(report)
    local t, before = report.total, report.previous or empty
    local versus = report.previous and format('Compared with the %d days before.', range)
        or range and 'A comparison appears once two full periods are recorded.' or nil

    cards.earned.value:SetText(fmt_money(t.earned))
    gui.text_color(cards.earned.value, aux.color.positive)
    set_change(cards.earned, t.earned, before.earned, true)
    cards.earned.lines = {
        format('%s %s, after the auction house cut. A sale counts when you take its gold from the mailbox.', fmt_count(t.sales), t.sales == 1 and 'sale' or 'sales'),
    }
    tinsert(cards.earned.lines, versus)

    cards.spent.value:SetText(fmt_money(t.spent))
    gui.text_color(cards.spent.value, aux.color.negative)
    set_change(cards.spent, t.spent, before.spent, false)
    cards.spent.lines = {
        format('%s auction house %s, including items you have not sold yet.', fmt_count(t.buys), t.buys == 1 and 'purchase' or 'purchases'),
    }
    tinsert(cards.spent.lines, versus)
end

----------------------------------------------------------------------
-- Income chart
----------------------------------------------------------------------

local CHART_Y, CHART_H = -88, 170
local box = CreateFrame('Frame', nil, panel, 'BackdropTemplate')
gui.set_well_style(box)
box:SetPoint('TOPLEFT', 0, CHART_Y)
box:SetSize(W, CHART_H)

local plot = CreateFrame('Frame', nil, box)
local PLOT_W, PLOT_H = W - 68, CHART_H - 34 - 22
plot:SetPoint('TOPLEFT', 54, -34)
plot:SetSize(PLOT_W, PLOT_H)
M.plot = plot

-- the legend: a colored mark beside plain text. Running total is also the switch for its line.
do
    local previous
    for _, spec in ipairs{{'Earned', aux.color.positive, 9}, {'Spent', aux.color.negative, 9}} do
        local mark = box:CreateTexture(nil, 'ARTWORK')
        mark:SetTexture(WHITE)
        mark:SetSize(9, spec[3])
        gui.vertex_color(mark, spec[2])
        if previous then
            mark:SetPoint('LEFT', previous, 'RIGHT', 14, 0)
        else
            mark:SetPoint('TOPLEFT', 12, -12)
        end
        local text = gui.label(box, gui.font_size.small)
        text:SetPoint('LEFT', mark, 'RIGHT', 5, 0)
        text:SetText(spec[1])
        previous = text
    end
    local line = box:CreateTexture(nil, 'ARTWORK')
    line:SetTexture(WHITE)
    line:SetSize(14, 2)
    gui.vertex_color(line, aux.color.accent.background)
    line:SetPoint('LEFT', previous, 'RIGHT', 14, 0)
    M.running_button = create_pill(box, 'Running total', 20)
    running_button:SetWidth(100)
    running_button:SetPoint('LEFT', line, 'RIGHT', 5, 0)
    running_button:SetScript('OnClick', function()
        show_running = not show_running
        changed()
    end)
end

local bar_buttons = choices({
    {label = 'Daily', width = 46, value = true},
    {label = 'Weekly', width = 56, value = false},
}, function(b) b:SetPoint('TOPRIGHT', box, 'TOPRIGHT', -8, -6) end, function(value) daily = value end)
for _, b in pairs(bar_buttons) do
    b:SetHeight(20)
    b:SetFrameLevel(box:GetFrameLevel() + 5)
end
M.bar_buttons = bar_buttons

local grid, y_labels, x_labels = {}, {}, {}
for i = 1, 3 do
    local g = plot:CreateTexture(nil, 'BACKGROUND', nil, 1)
    g:SetTexture(WHITE)
    g:SetVertexColor(1, 1, 1, .08)
    g:SetSize(PLOT_W, 1)
    grid[i] = g
    y_labels[i] = gui.label(box, gui.font_size.small)
    y_labels[i]:SetWidth(46)
    y_labels[i]:SetJustifyH('RIGHT')
    x_labels[i] = gui.label(box, gui.font_size.small)
end
x_labels[1]:SetPoint('TOPLEFT', plot, 'BOTTOMLEFT', 0, -5)
x_labels[2]:SetPoint('TOP', plot, 'BOTTOM', 0, -5)
x_labels[3]:SetPoint('TOPRIGHT', plot, 'BOTTOMRIGHT', 0, -5)

local empty_text = gui.label(plot, gui.font_size.small)
empty_text:SetPoint('CENTER')

local marker = plot:CreateTexture(nil, 'BACKGROUND', nil, 2)
marker:SetTexture(WHITE)
marker:SetVertexColor(1, 1, 1, .06)
marker:Hide()

-- one slot per bar pair, made as longer ranges need them
local slots = {}
local points = {}
M.slots = slots

local function show_point(self)
    local p = points[self.index]
    if not p then return end
    marker:ClearAllPoints()
    marker:SetAllPoints(self)
    marker:Show()
    GameTooltip:SetOwner(self, 'ANCHOR_TOP')
    GameTooltip:AddLine(day_text(p.from) == day_text(p.to) and day_text(p.to) or day_text(p.from) .. ' - ' .. day_text(p.to))
    GameTooltip:AddDoubleLine('Earned', fmt_money(p.earned), 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine('Spent', fmt_money(p.spent), 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine('Running total', fmt_money(p.running), 1, 1, 1, 1, 1, 1)
    if p.top_key then
        local name, quality = ledger.resolve_display(p.top_key)
        GameTooltip:AddDoubleLine('Top item', quality_text(name, quality), 1, 1, 1, 1, 1, 1)
    end
    GameTooltip:Show()
end

local function slot(i)
    local s = slots[i]
    if s then return s end
    s = CreateFrame('Frame', nil, plot)
    s.index = i
    s:EnableMouse(true)
    s:SetScript('OnEnter', show_point)
    s:SetScript('OnLeave', function()
        marker:Hide()
        GameTooltip:Hide()
    end)
    s.earned = plot:CreateTexture(nil, 'BORDER')
    s.earned:SetTexture(WHITE)
    gui.vertex_color(s.earned, aux.color.positive)
    s.spent = plot:CreateTexture(nil, 'BORDER')
    s.spent:SetTexture(WHITE)
    gui.vertex_color(s.spent, aux.color.negative)
    -- the line's piece from the bar before to this one
    s.line = plot:CreateLine(nil, 'ARTWORK')
    s.line:SetThickness(2)
    gui.themed(function() s.line:SetColorTexture(aux.color.accent.background()) end)
    s.dot = plot:CreateTexture(nil, 'ARTWORK', nil, 2)
    s.dot:SetTexture(WHITE)
    s.dot:SetSize(5, 5)
    gui.vertex_color(s.dot, aux.color.accent.background)
    for _, part in ipairs{s.earned, s.spent, s.line, s.dot} do
        part:Hide()
    end
    slots[i] = s
    return s
end

-- The highest amount the chart must hold (one scale for bars and line, from zero up)
function M.chart_top(series, running)
    local high = 0
    for _, p in ipairs(series) do
        high = max(high, p.earned, p.spent, running and p.running or 0)
    end
    return max(1, high) * 1.06
end

local function draw_chart(report)
    points = report.series
    local n = #points
    marker:Hide()
    for _, s in ipairs(slots) do
        s:Hide()
        s.earned:Hide()
        s.spent:Hide()
        s.line:Hide()
        s.dot:Hide()
    end
    for i = 1, 3 do
        set_shown(grid[i], n > 0)
        y_labels[i]:SetText('')
        x_labels[i]:SetText('')
    end
    set_shown(empty_text, n == 0)
    empty_text:SetText(report.since and 'No trades in this period.'
        or 'No trades yet. Buys are recorded at the auction house, sales when you take their gold from the mailbox.')
    light(bar_buttons, report.daily)
    gui.style_choice(running_button, show_running)
    -- days would be too thin over everything
    if range then bar_buttons.Daily:Enable() else bar_buttons.Daily:Disable() end
    -- and one week is a single weekly bar
    if range ~= 7 then bar_buttons.Weekly:Enable() else bar_buttons.Weekly:Disable() end
    if n == 0 then return end

    local high = chart_top(points, show_running)
    local function y_of(value)
        return value / high * PLOT_H
    end
    for i, value in ipairs{0, high / 2, high} do
        local y = y_of(value)
        grid[i]:ClearAllPoints()
        grid[i]:SetPoint('BOTTOMLEFT', plot, 'BOTTOMLEFT', 0, y)
        y_labels[i]:ClearAllPoints()
        y_labels[i]:SetPoint('RIGHT', plot, 'BOTTOMLEFT', -6, y)
        y_labels[i]:SetText(fmt_short(value))
    end

    local slot_w = PLOT_W / n
    local bar_w = min(22, max(1, floor((slot_w - 4) / 2)))
    local gap = bar_w >= 4 and 1 or 0
    local dots = slot_w >= 14
    local last_x, last_y
    for i, p in ipairs(points) do
        local s = slot(i)
        local x = (i - .5) * slot_w
        s:ClearAllPoints()
        s:SetPoint('BOTTOMLEFT', plot, 'BOTTOMLEFT', (i - 1) * slot_w, 0)
        s:SetSize(slot_w, PLOT_H)
        s:Show()
        if p.earned > 0 then
            s.earned:ClearAllPoints()
            s.earned:SetPoint('BOTTOMRIGHT', plot, 'BOTTOMLEFT', x - gap, 0)
            s.earned:SetSize(bar_w, max(1, y_of(p.earned)))
            s.earned:Show()
        end
        if p.spent > 0 then
            s.spent:ClearAllPoints()
            s.spent:SetPoint('BOTTOMLEFT', plot, 'BOTTOMLEFT', x + gap, 0)
            s.spent:SetSize(bar_w, max(1, y_of(p.spent)))
            s.spent:Show()
        end
        if show_running then
            local y = y_of(p.running)
            if last_x then
                s.line:SetStartPoint('BOTTOMLEFT', plot, last_x, last_y)
                s.line:SetEndPoint('BOTTOMLEFT', plot, x, y)
                s.line:Show()
            end
            if dots or n == 1 then
                s.dot:ClearAllPoints()
                s.dot:SetPoint('CENTER', plot, 'BOTTOMLEFT', x, y)
                s.dot:Show()
            end
            last_x, last_y = x, y
        end
    end
    if n == 1 then
        x_labels[2]:SetText(day_text(points[1].to))
    else
        x_labels[1]:SetText(day_text(points[1].from))
        x_labels[3]:SetText('Today')
    end
end

----------------------------------------------------------------------
-- Items and characters
----------------------------------------------------------------------

local LIST_Y = CHART_Y - CHART_H - 8

local rank_buttons = choices({
    {label = 'Units', width = 48, value = 'units'},
    {label = 'Earned / unit', width = 88, value = 'unit'},
    {label = 'Earned', width = 58, value = 'earned'},
}, function(b) b:SetPoint('TOPRIGHT', 0, LIST_Y) end, function(value) rank_by = value end)
M.rank_buttons = rank_buttons
local rank_label = gui.label(panel, gui.font_size.small)
rank_label:SetPoint('RIGHT', rank_buttons.Earned, 'LEFT', -8, 0)
rank_label:SetText('Rank by')

local view_buttons = choices({
    {label = 'Characters', width = 82, value = 'chars'},
    {label = 'Items', width = 52, value = 'items'},
}, function(b) b:SetPoint('TOPLEFT', 56, LIST_Y) end, function(value) view = value end)
M.view_buttons = view_buttons

local LIST_TOP = LIST_Y - 30
local LIST_H = H + LIST_TOP - 22
local well = CreateFrame('Frame', nil, panel, 'BackdropTemplate')
gui.set_well_style(well)
well:SetPoint('TOPLEFT', 0, LIST_TOP)
well:SetSize(W, LIST_H)
local list_body = CreateFrame('Frame', nil, well)
list_body:SetPoint('TOPLEFT', 1, -1)
list_body:SetSize(W - 2, LIST_H - 2)

local list = listing.new(list_body, 20)
M.list = list
local list_empty = gui.label(list_body, gui.font_size.small)
list_empty:SetPoint('CENTER', 0, -12)

local function column(name, width, align)
    return {name = name, width = width, align = align or 'RIGHT', headAlign = align or 'RIGHT'}
end
local ITEM_COLS = {
    column('#', .05), column('Item', .43, 'LEFT'), column('Sold', .12), column('Earned / unit', .20), column('Earned', .20),
}
local CHAR_COLS = {
    column('Character', .40, 'LEFT'), column('Sales', .14), column('Earned', .23), column('Spent', .23),
}
list:SetColInfo(ITEM_COLS)

list:SetSelection(function(row) return row.name ~= nil and row.name == char end)
list:SetHandler('OnClick', function(_, row)
    if row.item then
        window.open_item(row.item.item_key, 'stats')
    elseif row.name then
        char = row.name ~= char and row.name or nil
        changed()
    end
end)
list:SetHandler('OnEnter', function(_, row, frame)
    GameTooltip:SetOwner(frame, 'ANCHOR_TOP')
    local item = row.item
    if not item then
        GameTooltip:AddLine(row.name)
        GameTooltip:AddLine('A sale belongs to the character that took its gold from the mailbox.', 1, 1, 1, true)
        gui.add_click_hint(GameTooltip, row.name == char and 'Click: show all characters' or 'Click: show only this character')
    else
        if item.item_id then
            GameTooltip:SetHyperlink('item:' .. item.item_id)
        else
            GameTooltip:AddLine((ledger.resolve_display(item.item_key)))
        end
        gui.add_click_hint(GameTooltip, 'Click: open Price History')
    end
    GameTooltip:Show()
end)
list:SetHandler('OnLeave', function() GameTooltip:Hide() end)

local foot_left = gui.label(panel, gui.font_size.small)
foot_left:SetPoint('BOTTOMLEFT', 2, 0)

local function draw_list(report)
    local rows = {}
    light(view_buttons, view)
    light(rank_buttons, rank_by)
    set_shown(rank_label, view ~= 'chars')
    for _, b in pairs(rank_buttons) do
        set_shown(b, view ~= 'chars')
    end
    if view == 'chars' then
        for _, c in ipairs(report.chars) do
            tinsert(rows, {name = c.name, cols = {
                {value = c.name},
                {value = fmt_count(c.sales)},
                {value = fmt_money(c.earned)},
                {value = fmt_money(c.spent)},
            }})
        end
        list_empty:SetText('No trades in this period.')
    else
        for i, item in ipairs(stats.rank(report.items, rank_by)) do
            local name, quality = ledger.resolve_display(item.item_key)
            tinsert(rows, {item = item, cols = {
                {value = aux.color.label.enabled(i)},
                {value = quality_text(name, quality)},
                {value = fmt_count(item.sold_qty)},
                {value = fmt_money(item.unit_earned)},
                {value = fmt_money(item.earned)},
            }})
        end
        list_empty:SetText('No sales in this period.')
    end
    local columns = view == 'chars' and CHAR_COLS or ITEM_COLS
    if list.colInfo ~= columns or list.shown_view ~= view .. rank_by then
        -- old rows have other columns, and a new list starts at its top
        list.rowData = nil
        list.shown_view = view .. rank_by
        FauxScrollFrame_SetOffset(list.scrollFrame, 0)
        list.scrollFrame:SetVerticalScroll(0)
        list:SetColInfo(columns)
    end
    list:SetData(rows)
    set_shown(list_empty, #rows == 0)
end

function M.refresh()
    local report = stats.report{days = range, char = char, daily = daily or range == 7}
    char_button:SetText(char or 'All characters')
    gui.style_choice(char_button, char ~= nil)
    light(range_buttons, range)
    draw_cards(report)
    draw_chart(report)
    draw_list(report)

    foot_left:SetText(report.top_share and format('Top 3 items: %d%% of income', aux.round(report.top_share * 100)) or '')
    return report
end

-- the History window's footer: what a click does, and how far back the records go
function M.footer()
    local since = ledger.tracking_since()
    return view == 'chars' and 'Click a character to see only its trades.' or "Click an item to open its Price History.",
        since and 'Tracking since ' .. day_text(since) or ''
end
