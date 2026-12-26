-- auxForever tests: the Stats tab of the History window (core/stats.lua, gui/stats_frame.lua) and
-- what the Ledger records for it. Run by load_test.lua, in both looks.

return function(env)
  local G, check, try, addon, fire, tick, rawset = env.G, env.check, env.try, env.addon, env.fire, env.tick, env.rawset

  local function module(name)
    return loadstring("select(2, ...) '" .. name .. "'; return _M")('auxForever', addon)
  end
  local req = loadstring("select(2, ...) 'aux.test.stats'; return require")('auxForever', addon)
  local a = module 'aux'
  local ledger, stats = req 'aux.core.ledger', req 'aux.core.stats'
  local hf, sf = req 'aux.gui.history_frame', req 'aux.gui.stats_frame'
  local st = module 'aux.gui.stats_frame'
  local gui = req 'aux.gui'

  local DAY = 86400
  -- the middle of today, so a trade some hours ago is never on another calendar day than meant
  local t = date('*t')
  local NOON = time{year = t.year, month = t.month, day = t.day, hour = 12}

  local function plain(s) return (tostring(s or ''):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('FONT_COLOR_CODE_CLOSE', '')) end

  -- trades as {age in days, 'B' or 'S', item, quantity, total, character}, dated back from now
  local function seed(trades, now, extra)
    local l = {tx = {}, counts = {}, hints = {}, pending_buys = {}, pending_cancels = {}}
    for _, x in ipairs(trades) do
      tinsert(l.tx, format('%.0f|%s|%s|%d|%d|%d|%s|', now - floor(x[1] * DAY), x[2], x[3], x[4], floor(x[5] / x[4] + .5), x[5], x[6] or 'Ann'))
    end
    for k, v in pairs(extra or {}) do l[k] = v end
    a.faction_data.ledger = l
    return l
  end
  local function by_key(items, key)
    for _, item in ipairs(items) do if item.item_key == key then return item end end
  end
  local function keys(list)
    local out = {}
    for _, item in ipairs(list) do tinsert(out, item.item_key) end
    return table.concat(out, ' ')
  end

  local before_ledger = a.faction_data.ledger
  local function finish()
    hf.close()
    a.faction_data.ledger = before_ledger
  end

  try('stats: totals, order and what profit in the Ledger covers', function()
    seed({
      {9, 'B', '1:0', 1, 100},
      {8, 'S', '1:0', 20, 4000}, -- 1 of 20 has a known cost: 200 - 100
      {7, 'S', '2:0', 10, 5000}, -- farmed
      {6, 'B', '3:0', 2, 1000},
      {5, 'S', '3:0', 2, 600}, -- sold at a loss
    }, NOON)
    local profit = {}
    for _, row in ipairs(ledger.rows()) do if row.kind == 'S' then profit[row.item_key] = row.profit end end
    check('ledger: selling 20 after buying 1 is profit on 1', profit['1:0'] == 100)
    check('ledger: a farmed item has no profit, never a guess', profit['2:0'] == nil)
    check('ledger: a loss is a negative profit', profit['3:0'] == -400)
    local r = stats.report{days = 30, now = NOON}
    check('stats: totals', r.total.earned == 9600 and r.total.spent == 1100 and r.total.sales == 3 and r.total.buys == 2)
    check('stats: earned per unit', by_key(r.items, '1:0').unit_earned == 200 and by_key(r.items, '2:0').unit_earned == 500)
    check('stats: best by earned', keys(stats.rank(r.items, 'earned')) == '2:0 1:0 3:0')
    check('stats: best by earned per unit', keys(stats.rank(r.items, 'unit')) == '2:0 3:0 1:0')
    check('stats: best by units', keys(stats.rank(r.items, 'units')) == '1:0 2:0 3:0')
    finish()
  end)

  try('stats: trades in the same second keep their order', function()
    local trades = {}
    for i = 1, 40 do
      tinsert(trades, {1, 'B', i .. ':0', 1, 100})
      tinsert(trades, {1, 'S', i .. ':0', 1, 150})
    end
    seed(trades, NOON)
    local profit = 0
    for _, row in ipairs(ledger.rows()) do profit = profit + (row.profit or 0) end
    check('ledger: every sale finds the purchase before it', profit == 40 * 50)
    finish()
  end)

  try('stats: range, comparison and characters', function()
    seed({
      {50, 'B', '1:0', 10, 1000, 'Bob'},
      {40, 'S', '1:0', 5, 1000, 'Bob'},
      {10, 'S', '1:0', 5, 2000, 'Ann'},
      {3, 'S', '2:0', 1, 300, 'Bob'},
    }, NOON, {since = NOON - 70 * DAY})
    local r = stats.report{days = 30, now = NOON}
    check('stats: the range leaves older trades out', r.total.earned == 2300 and r.total.spent == 0)
    check('stats: compared with the 30 days before', r.previous and r.previous.earned == 1000)
    check('stats: characters by income', #r.chars == 2 and r.chars[1].name == 'Ann' and r.chars[2].earned == 300)
    local bob = stats.report{days = 30, now = NOON, char = 'Bob'}
    check('stats: one character', bob.total.earned == 300 and #bob.items == 1 and #bob.chars == 2)
    check('stats: character names in ABC order', table.concat(stats.characters(), ' ') == 'Ann Bob')
    local all = stats.report{now = NOON}
    check('stats: All has everything and nothing to compare with', all.total.earned == 3300 and all.total.spent == 1000 and all.previous == nil)
    a.faction_data.ledger.since = NOON - 59 * DAY
    check('stats: no comparison with a time that was only partly recorded', stats.report{days = 30, now = NOON}.previous == nil)
    finish()
  end)

  try('stats: chart bars', function()
    seed({
      {20, 'B', '1:0', 10, 1000},
      {20, 'S', '1:0', 2, 400},
      {3, 'S', '1:0', 2, 100},
      {3, 'S', '2:0', 1, 90},
      {0, 'S', '1:0', 1, 300},
    }, NOON)
    local weekly = stats.report{days = 30, now = NOON}.series
    check('stats: weekly bars from the oldest trade, quiet weeks included', #weekly == 3 and weekly[1].earned == 400 and weekly[1].spent == 1000 and weekly[2].earned == 0 and weekly[3].earned == 490)
    check('stats: the running total adds up', weekly[1].running == 400 and weekly[2].running == 400 and weekly[3].running == 890)
    check('stats: a bar names its best item', weekly[3].top_key == '1:0' and weekly[2].top_key == nil)
    local daily = stats.report{days = 30, now = NOON, daily = true}.series
    check('stats: daily bars, one per calendar day', #daily == 21 and daily[21].earned == 300 and daily[18].earned == 190 and daily[1].spent == 1000)
    check('stats: a daily bar is dated on its day', date('%Y-%m-%d', daily[18].from) == date('%Y-%m-%d', NOON - 3 * DAY))
    check('stats: over everything there are only weekly bars', stats.report{now = NOON, daily = true}.daily == false)
    local bars = {{earned = 50, spent = 60, running = 500}}
    check('stats: the chart holds the running total only when it is shown', st.chart_top(bars, true) > 500 and st.chart_top(bars, false) > 60 and st.chart_top(bars, false) < 100)
    finish()
  end)

  try('stats: top three share', function()
    local function share(...)
      local items = {}
      local total = 0
      for _, v in ipairs{...} do tinsert(items, {earned = v}); total = total + v end
      return stats.top_share(items, total)
    end
    check('stats: top 3 of 4 items', share(10, 40, 30, 20) == .9)
    check('stats: not said with three items', share(10, 40, 30) == nil)
    finish()
  end)

  try('stats: what the Ledger records for it', function()
    -- a ledger from 0.10.1 with trades but no start date, as every player has on the first day
    seed({{12, 'B', '1:0', 1, 100}}, time())
    ledger.record_ah_buy('1:0', 1, 100)
    check('stats: tracking since the oldest trade of an older ledger', a.faction_data.ledger.since <= time() - 12 * DAY + 5)
    ledger.clear()
    check('stats: nothing recorded, no start', ledger.tracking_since() == nil)
    ledger.record_ah_buy('1:0', 1, 100)
    check('stats: a new ledger starts with its first trade', math.abs(ledger.tracking_since() - time()) < 5)

    ledger.record_ah_post('1:0', 5, 75)
    ledger.record_ah_cancel('1:0', 3)
    ledger.record_ah_cancel('1:0')
    local e = a.faction_data.ledger.events
    check('stats: a post is dated with its deposit', #e == 3 and e[1]:match('^%d+|P|1:0|5|75|.') ~= nil)
    check('stats: a cancel with its quantity', e[2]:match('^%d+|C|1:0|3|0|') ~= nil)
    check('stats: an unknown quantity stays empty', e[3]:match('^%d+|C|1:0||0|') ~= nil)
    tinsert(e, 1, format('%.0f|P|1:0|5|75|Ann', time() - 181 * DAY))
    ledger.trim(time())
    check('stats: events are trimmed after 180 days', #e == 3)
    ledger.clear()
    check('stats: clearing the Ledger clears the events', #a.faction_data.ledger.events == 0 and a.faction_data.ledger.since == nil)
    finish()
  end)

  try('stats: mail that comes back is recorded with its quantity', function()
    seed({}, time())
    local saved = {}
    local function set(k, v) tinsert(saved, {k, rawget(G, k)}); rawset(G, k, v) end
    local taken = false
    set('GetInboxNumItems', function() return taken and 0 or 1 end)
    set('GetInboxHeaderInfo', function() return nil, nil, 'Auction House', 'Auction expired: Linen Cloth (15)', 0, 0, 29, 2 end)
    set('GetInboxInvoiceInfo', function() end)
    set('GetInboxItem', function(_, i) local n = ({10, 5})[i]; if n then return 'Linen Cloth', 991002, nil, n, 1, true end end)
    set('GetInboxItemLink', function(_, i) return i <= 2 and '|cffffffff|Hitem:991002::::::0:0|h[Linen Cloth]|h|r' or nil end)
    fire('MAIL_SHOW')
    AutoLootMailItem(1); taken = true; fire('MAIL_SUCCESS')
    local e = a.faction_data.ledger.events
    check('stats: an expired auction counts all its stacks', #e == 1 and e[1]:match('^%d+|E|991002:0|15|0|') ~= nil)
    for i = #saved, 1, -1 do rawset(G, saved[i][1], saved[i][2]) end
    finish()
  end)

  try('stats: posting and cancelling write events', function()
    seed({}, time())
    local server = dofile(env.dir .. 'slow_server.lua')(env)
    local post = module 'aux.tabs.post'
    server.items[2835] = {name = 'Rough Stone', commodity = true, vendor = 1}
    server.listings[2835] = {{price = 7, quantity = 40}}
    server.bag = {{id = 2835, count = 20}}
    server:install()
    for _, box in ipairs{post.stack_size_input, post.stack_count_input} do
      local n = 1
      rawset(box, 'SetNumber', function(self, v) n = math.max(0, math.min(v, self.max_value or v)) end)
      rawset(box, 'GetNumber', function() return n end)
    end
    rawset(post.duration_dropdown, 'GetIndex', function() return 2 end)
    a.set_tab(3)
    post.select_item('2835:0')
    server:wait(function() return a.status_bar.done and post.selected_item and post.selected_item.key == '2835:0' end, 50)
    server:ticks(3)
    post.validate_parameters()
    post.post_button.__scripts.OnClick(post.post_button)
    server:ticks(20)
    local quantity = server.posts[1] and server.posts[1].quantity
    local e = a.faction_data.ledger.events or {}
    check('stats: a post is recorded with the deposit it paid', quantity and #e == 1
      and e[1]:match('^%d+|P|2835:0|(%d+)|(%d+)|') == tostring(quantity) and select(2, e[1]:match('^%d+|P|2835:0|(%d+)|(%d+)|')) == tostring(15 * quantity))
    a.set_tab(1)
    for _, box in ipairs{post.stack_size_input, post.stack_count_input} do
      rawset(box, 'SetNumber', nil); rawset(box, 'GetNumber', nil)
    end
    rawset(post.duration_dropdown, 'GetIndex', nil)
    server:restore()

    local auctions = module 'aux.tabs.auctions'
    auctions.cancelling[77001] = GetTime()
    auctions.cancelling_keys[77001] = '2835:0'
    auctions.cancelling_counts[77001] = 12
    fire('AUCTION_CANCELED', 77001)
    e = a.faction_data.ledger.events
    check('stats: a confirmed cancel is recorded with its quantity', e[#e]:match('^%d+|C|2835:0|12|0|') ~= nil and auctions.cancelling_counts[77001] == nil)
    finish()
  end)

  try('stats: the tab', function()
    local now = time()
    -- room for rows and widths, which the stubs do not have
    local host = sf.list
    for _, x in ipairs{{host, 'GetHeight', 150}, {host.contentFrame, 'GetLeft', 0}, {host.contentFrame, 'GetRight', 740}} do
      rawset(x[1], x[2], function() return x[3] end)
    end
    local tip = {}
    local tip_saved = {}
    for _, k in ipairs{'AddLine', 'AddDoubleLine', 'SetHyperlink'} do
      tip_saved[k] = rawget(GameTooltip, k)
      rawset(GameTooltip, k, function(_, l, r) tinsert(tip, plain(l) .. (type(r) == 'string' and ' ' .. plain(r) or '')) end)
    end
    local function tip_of(frame)
      tip = {}
      frame.__scripts.OnEnter(frame)
      if frame.__scripts.OnLeave then frame.__scripts.OnLeave(frame) end
      return table.concat(tip, '\n')
    end
    local function has(text, part) return plain(text):find(part, 1, true) ~= nil end

    local thumb_height
    rawset(host.thumb, 'SetHeight', function(_, h) thumb_height = h end)
    host:Update()
    check('stats tab: the scroll thumb fits a short list', thumb_height and thumb_height <= 150 - 27 - 4)
    rawset(host, 'GetHeight', function() return 400 end)
    host:Update()
    check('stats tab: and keeps its size in a tall one', thumb_height == 150)
    rawset(host, 'GetHeight', function() return 150 end)
    rawset(host.thumb, 'SetHeight', nil)

    seed({}, now)
    SlashCmdList.AUX('stats')
    check('stats tab: /aux stats opens it without the auction house', hf.is_shown() and sf.panel:IsShown() and not hf.ledger_panel:IsShown() and not hf.price_panel:IsShown() and hf.tab_stats.indicator:IsShown() == true)
    check('stats tab: an empty ledger draws', #sf.list.rowData == 0 and has(sf.cards.earned.value.__text, '0c') and sf.cards.profit == nil)

    seed({
      {50, 'B', '1:0', 40, 40000, 'Ann'},
      {40, 'S', '1:0', 10, 20000, 'Ann'},
      {12, 'S', '1:0', 10, 40000, 'Ann'},
      {5, 'S', '991002:0', 10, 5000, 'Bob'},
      {4, 'B', '3:0', 1, 9000, 'Bob'},
      {1, 'S', '3:0', 1, 4000, 'Bob'},
    }, now, {since = now - 70 * DAY})
    hf.refresh()
    check('stats tab: cards', has(sf.cards.earned.value.__text, '4g 90s') and has(sf.cards.spent.value.__text, '90s'))
    check('stats tab: the change against the 30 days before', sf.cards.earned.change.__text == 'up 145%')
    check('stats tab: best sellers first, with what one unit brings', #sf.list.rowData == 3 and sf.list.rowData[1].item.item_key == '1:0' and #sf.list.rowData[1].cols == 5 and has(sf.list.rowData[1].cols[4].value, '40s') and has(sf.list.rowData[1].cols[5].value, '4g'))
    check('stats tab: the Earned card explains itself', has(tip_of(sf.cards.earned), '3 sales'))

    local function drawn(part)
      local n = 0
      for _, s in ipairs(sf.slots) do if s[part]:IsShown() then n = n + 1 end end
      return n
    end
    check('stats tab: weekly bars, the running total off at first', drawn('earned') == 2 and drawn('spent') == 1 and drawn('line') == 0 and drawn('dot') == 0)
    check('stats tab: a bar tells its numbers', has(tip_of(sf.slots[1]), 'Earned 4g'))
    sf.running_button:Click()
    check('stats tab: the running total can be shown', drawn('line') == 1 and drawn('dot') == 2 and drawn('earned') == 2)
    sf.bar_buttons.Daily:Click()
    check('stats tab: daily bars', drawn('earned') == 3 and drawn('line') == 12)
    sf.range_buttons['7d']:Click()
    check('stats tab: 7 days are always daily', drawn('earned') == 2 and not sf.bar_buttons.Weekly:IsEnabled() and sf.bar_buttons.Daily:IsEnabled())
    sf.range_buttons.All:Click()
    check('stats tab: All is always weekly', not sf.bar_buttons.Daily:IsEnabled() and sf.bar_buttons.Weekly:IsEnabled() and has(sf.cards.earned.value.__text, '6g 90s') and sf.cards.earned.change.__text == '')
    sf.range_buttons['30d']:Click()
    sf.bar_buttons.Weekly:Click()

    sf.rank_buttons['Earned / unit']:Click()
    check('stats tab: rank by earned per unit, so one good sale is not last', sf.list.rowData[1].item.item_key == '1:0' and sf.list.rowData[2].item.item_key == '3:0')
    sf.rank_buttons.Units:Click()
    check('stats tab: rank by units', sf.list.rowData[3].item.item_key == '3:0')
    sf.rank_buttons.Earned:Click()
    sf.view_buttons.Characters:Click()
    check('stats tab: characters', #sf.list.rowData == 2 and sf.list.rowData[1].name == 'Ann' and not sf.rank_buttons.Earned:IsShown())
    local row = sf.list.rows[2]
    check('stats tab: a character row draws its cells and a tooltip', row and plain(row.cols[1].text.__text) == 'Bob' and has(tip_of(row), 'Click show only this character'))
    row.__scripts.OnClick(row, 'LeftButton')
    check('stats tab: a click shows one character', sf.char_button.__text == 'Bob' and has(sf.cards.earned.value.__text, '90s') and not has(sf.cards.earned.value.__text, 'g '))
    sf.char_button:Click()
    check('stats tab: the character menu opens', sf.char_menu:IsShown())
    sf.char_menu.__children[1]:Click()
    check('stats tab: and goes back to all characters', not sf.char_menu:IsShown() and sf.char_button.__text == 'All characters')

    sf.view_buttons.Items:Click()
    row = sf.list.rows[1]
    check('stats tab: an item row draws its cells', plain(row.cols[5].text.__text):find('4g', 1, true) ~= nil and plain(row.cols[1].text.__text) == '1')
    row.__scripts.OnClick(row, 'LeftButton')
    check('stats tab: an item opens its Price History', hf.price_panel:IsShown() and not sf.panel:IsShown() and hf.back_button.__text == '< Back to Stats')
    hf.back_button:Click()
    check('stats tab: and Back returns to Stats', sf.panel:IsShown() and not hf.back_button:IsShown())

    -- a new trade shows at once
    ledger.record_ah_buy('5:0', 1, 10000)
    check('stats tab: redraws when the Ledger records something', has(sf.cards.spent.value.__text, '1g 90s'))
    sf.running_button:Click()
    hf.tab_ledger:Click()
    check('stats tab: the Ledger tab still works', hf.ledger_panel:IsShown() and not sf.panel:IsShown())
    check('stats tab: no Classic theme error', gui.theme_error == nil)

    for k in pairs{AddLine = 1, AddDoubleLine = 1, SetHyperlink = 1} do rawset(GameTooltip, k, tip_saved[k]) end
    rawset(host, 'GetHeight', nil)
    rawset(host.contentFrame, 'GetLeft', nil); rawset(host.contentFrame, 'GetRight', nil)
    finish()
  end)
end
