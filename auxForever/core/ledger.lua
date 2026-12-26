select(2, ...) 'aux.core.ledger'

local aux = require 'aux'
local info = require 'aux.util.info'
local inventory = require 'aux.core.inventory'

-- auxForever (0.10.1, FB-069, slobbylimulator6900): Passive auction house ledger and Smart Avg Buy.
-- Saves transactions per realm + faction under aux.faction_data.ledger and auto-trims after 180 days.

M.TRIM_DAYS = 180
M.MAX_TX = 10000
M.MAX_EVENTS = 10000
M.HINT_DAYS = 33
M.PENDING_DAYS = 31

local function is_secret(value)
    return issecretvalue and issecretvalue(value)
end

local function sanitize(str)
    if type(str) ~= 'string' then
        return ''
    end
    local s = gsub(str, '[|\r\n]', ' ')
    return aux.trim(s)
end

local function store()
    if not aux.faction_data then
        return nil
    end
    local l = aux.faction_data.ledger
    if type(l) ~= 'table' then
        l = {}
        aux.faction_data.ledger = l
    end
    l.tx = type(l.tx) == 'table' and l.tx or {}
    l.counts = type(l.counts) == 'table' and l.counts or {}
    l.hints = type(l.hints) == 'table' and l.hints or {}
    l.pending_buys = type(l.pending_buys) == 'table' and l.pending_buys or {}
    l.pending_cancels = type(l.pending_cancels) == 'table' and l.pending_cancels or {}
    l.started_mails = type(l.started_mails) == 'table' and l.started_mails or {}
    -- dated posts, expiries and cancels (l.counts only keeps undated totals)
    l.events = type(l.events) == 'table' and l.events or {}
    return l
end

local function item_id_of(item_key)
    if type(item_key) ~= 'string' then
        return nil
    end
    local id = tonumber(strmatch(item_key, '^(%d+):'))
    return id and id > 0 and id or nil
end

local function player_name()
    local full = aux.player_name and aux.player_name() or (UnitName and UnitName('player'))
    return sanitize(type(full) == 'string' and full ~= '' and full or 'Unknown')
end

local function pack_tx(ts, kind, item_key, qty, unit, total, char_name, other)
    -- Use %.0f instead of %d: WoW Lua 5.1 overflows %d above 2^31-1 (~214,748g).
    return format('%.0f|%s|%s|%.0f|%.0f|%.0f|%s|%s',
        tonumber(ts) or time(),
        kind == 'S' and 'S' or 'B',
        sanitize(item_key),
        max(1, tonumber(qty) or 1),
        max(0, tonumber(unit) or 0),
        max(0, tonumber(total) or 0),
        sanitize(char_name),
        sanitize(other)
    )
end

local function unpack_tx(line)
    if type(line) ~= 'string' then
        return nil
    end
    local ts, kind, item_key, qty, unit, total, char_name, other = strmatch(line, '^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|?(.*)$')
    ts = tonumber(ts)
    qty = tonumber(qty)
    unit = tonumber(unit)
    total = tonumber(total)
    if not ts or (kind ~= 'S' and kind ~= 'B') or not item_key or item_key == '' or not qty or qty <= 0 then
        return nil
    end
    return {
        ts = ts,
        kind = kind,
        item_key = item_key,
        item_id = item_id_of(item_key),
        qty = qty,
        unit = unit or 0,
        total = total or 0,
        char = char_name or '',
        other = other or '',
    }
end

local function unpack_counts(str)
    if type(str) ~= 'string' then
        return 0, 0, nil
    end
    local exp, canc, last_sale = strmatch(str, '^(%d*)#(%d*)#?(%d*)$')
    return tonumber(exp) or 0, tonumber(canc) or 0, tonumber(last_sale)
end

local function pack_counts(exp, canc, last_sale)
    return format('%.0f#%.0f#%s',
        max(0, tonumber(exp) or 0),
        max(0, tonumber(canc) or 0),
        last_sale and format('%.0f', tonumber(last_sale) or 0) or ''
    )
end

local revision = 0
local cached_rev, cached_tx, cached_rev_data
local change_callbacks = {}

local function bump_revision()
    revision = revision + 1
    for _, fn in ipairs(change_callbacks) do
        fn()
    end
end

function M.on_change(fn)
    if type(fn) == 'function' then
        tinsert(change_callbacks, fn)
    end
end

local function build_subject_pattern(global_str, fallback)
    local tmpl = type(global_str) == 'string' and strfind(global_str, '%s', 1, true) and global_str or fallback
    local escaped = gsub(tmpl, '([%(%)%.%%%+%-%*%?%[%]%^%$])', '%%%1')
    return '^' .. gsub(escaped, '%%%%s', '(.+)') .. '$'
end

local expired_pat, cancelled_pat

local function match_expired_subject(subject)
    if type(subject) ~= 'string' or subject == '' then return nil end
    expired_pat = expired_pat or build_subject_pattern(_G.AUCTION_EXPIRED_MAIL_SUBJECT, 'Auction expired: %s')
    return strmatch(subject, expired_pat)
end

local function match_cancelled_subject(subject)
    if type(subject) ~= 'string' or subject == '' then return nil end
    cancelled_pat = cancelled_pat or build_subject_pattern(_G.AUCTION_REMOVED_MAIL_SUBJECT, 'Auction canceled: %s')
    return strmatch(subject, cancelled_pat)
end

local function resolve_display(item_key)
    local item_id = item_id_of(item_key)
    if not item_id then
        local raw = strmatch(item_key or '', '^name:(.+)$') or item_key or '?'
        return raw, 1, nil, ''
    end
    local ending = strmatch(item_key, '^%d+:(.+)$')
    local item_info = info.item(item_id)
    local name = item_info and item_info.name or ('item:' .. item_id)
    if ending and ending ~= '0' and item_info and item_info.name then
        name = item_info.name .. ' ' .. ending
    end
    local category = ''
    if item_info and item_info.class and item_info.class ~= '' then
        if item_info.subclass and item_info.subclass ~= '' and item_info.subclass ~= item_info.class then
            category = item_info.class .. ' - ' .. item_info.subclass
        else
            category = item_info.class
        end
    end
    return name, item_info and item_info.quality or 1, item_info and item_info.texture or nil, category
end
M.resolve_display = resolve_display

function M.add_sale_hint(item_name, item_key, unit_price)
    if type(item_name) ~= 'string' or item_name == '' or type(item_key) ~= 'string' or item_key == '' then
        return
    end
    local l = store()
    if not l then return end
    local lname = strlower(aux.trim(item_name))
    if lname == '' then return end
    local bucket = l.hints[lname]
    if type(bucket) ~= 'table' then
        bucket = {}
        l.hints[lname] = bucket
    end
    local now = time()
    for _, h in ipairs(bucket) do
        if type(h) == 'table' and h.key == item_key and h.unit == (unit_price or 0) then
            h.ts = now
            return
        end
    end
    tinsert(bucket, 1, {key = item_key, unit = tonumber(unit_price) or 0, ts = now})
    while #bucket > 4 do
        tremove(bucket)
    end
end

function M.record_owned_hints()
    if not (C_AuctionHouse and C_AuctionHouse.GetNumOwnedAuctions and C_AuctionHouse.GetOwnedAuctionInfo) then
        return
    end
    local n = C_AuctionHouse.GetNumOwnedAuctions() or 0
    for i = 1, n do
        local owned = C_AuctionHouse.GetOwnedAuctionInfo(i)
        if type(owned) == 'table' and owned.itemKey and (owned.itemKey.itemID or 0) > 0 then
            local key = info.item_key_price_key(owned.itemKey)
            local qty = max(1, owned.quantity or 1)
            local unit = (owned.buyoutAmount and owned.buyoutAmount > 0 and floor(owned.buyoutAmount / qty + .5))
                or (owned.bidAmount and owned.bidAmount > 0 and floor(owned.bidAmount / qty + .5)) or 0
            local name = owned.itemLink and strmatch(owned.itemLink, '|h%[(.-)%]|h')
            if not name then
                local ki = C_AuctionHouse.GetItemKeyInfo and C_AuctionHouse.GetItemKeyInfo(owned.itemKey)
                name = type(ki) == 'table' and ki.itemName or nil
            end
            if not name then
                local ii = info.item(owned.itemKey.itemID)
                name = ii and ii.name or nil
            end
            if name and key then
                add_sale_hint(name, key, unit)
            end
        end
    end
end

local function resolve_key_from_name(item_name, unit_hint)
    if type(item_name) ~= 'string' or item_name == '' then
        return 'name:Unknown'
    end
    local clean = aux.trim(item_name)
    local l = store()
    local hints = l and l.hints and l.hints[strlower(clean)]
    if type(hints) == 'table' and #hints > 0 then
        if unit_hint and unit_hint > 0 then
            local best_key, best_diff
            for _, h in ipairs(hints) do
                if type(h) == 'table' and type(h.key) == 'string' and h.unit and h.unit > 0 then
                    local diff = abs(h.unit - unit_hint)
                    if not best_diff or diff < best_diff then
                        best_diff = diff
                        best_key = h.key
                    end
                end
            end
            if best_key then
                return best_key
            end
        end
        if type(hints[1]) == 'table' and type(hints[1].key) == 'string' then
            return hints[1].key
        end
    end
    local item_id = info.split_ending(clean)
    if item_id and item_id > 0 then
        return info.price_key(item_id, clean)
    end
    return 'name:' .. clean
end

-- A dated listing event: 'P' posted (with its deposit), 'E' expired, 'C' cancelled. The quantity is
-- left empty when the game did not say how many, so later statistics never guess.
local function append_event(kind, item_key, qty, deposit)
    local l = store()
    if not l or type(item_key) ~= 'string' or item_key == '' then
        return false
    end
    qty = tonumber(qty)
    tinsert(l.events, format('%.0f|%s|%s|%s|%.0f|%s',
        time(),
        kind,
        sanitize(item_key),
        qty and qty > 0 and format('%.0f', qty) or '',
        max(0, tonumber(deposit) or 0),
        player_name()
    ))
    while #l.events > MAX_EVENTS do
        tremove(l.events, 1)
    end
    return true
end

function M.record_ah_post(item_key, qty, deposit)
    return append_event('P', item_key, qty, deposit)
end

local function append_tx(kind, item_key, qty, total, other, ts)
    local l = store()
    if not l or type(item_key) ~= 'string' or item_key == '' then
        return false
    end
    local now = ts or time()
    qty = max(1, floor(tonumber(qty) or 1))
    total = max(0, floor(tonumber(total) or 0))
    local unit = floor(total / qty + .5)
    -- a ledger from before this was saved starts at its oldest trade, not at this one
    l.since = l.since or tracking_since() or now
    tinsert(l.tx, pack_tx(now, kind, item_key, qty, unit, total, player_name(), other or ''))
    if kind == 'S' then
        local exp, canc, last_sale = unpack_counts(l.counts[item_key])
        if not last_sale or now > last_sale then
            last_sale = now
        end
        l.counts[item_key] = pack_counts(exp, canc, last_sale)
    end
    while #l.tx > MAX_TX do
        tremove(l.tx, 1)
    end
    bump_revision()
    return true
end

function M.record_ah_buy(item_key, qty, total, other)
    local l = store()
    if not l or type(item_key) ~= 'string' or item_key == '' then
        return false
    end
    local now = time()
    qty = max(1, floor(tonumber(qty) or 1))
    total = max(0, floor(tonumber(total) or 0))
    append_tx('B', item_key, qty, total, other, now)
    tinsert(l.pending_buys, {
        ts = now,
        item_id = item_id_of(item_key) or 0,
        item_key = item_key,
        qty = qty,
        total = total,
        char = player_name(),
    })
    return true
end

function M.record_ah_cancel(item_key, qty)
    local l = store()
    if not l or type(item_key) ~= 'string' or item_key == '' then
        return false
    end
    local exp, canc, last_sale = unpack_counts(l.counts[item_key])
    l.counts[item_key] = pack_counts(exp, canc + 1, last_sale)
    tinsert(l.pending_cancels, {
        ts = time(),
        item_id = item_id_of(item_key) or 0,
        item_key = item_key,
    })
    append_event('C', item_key, qty)
    bump_revision()
    return true
end

local function record_expired(item_key, qty)
    local l = store()
    if not l or type(item_key) ~= 'string' or item_key == '' then
        return false
    end
    local exp, canc, last_sale = unpack_counts(l.counts[item_key])
    l.counts[item_key] = pack_counts(exp + 1, canc, last_sale)
    append_event('E', item_key, qty)
    bump_revision()
    return true
end

local function record_mail_cancel(item_key, qty)
    local l = store()
    if not l or type(item_key) ~= 'string' or item_key == '' then
        return false
    end
    local exp, canc, last_sale = unpack_counts(l.counts[item_key])
    l.counts[item_key] = pack_counts(exp, canc + 1, last_sale)
    append_event('C', item_key, qty)
    bump_revision()
    return true
end

-- Whether a won-auction mail is a purchase aux wrote down when it was made. 0.10.2 build 3 (review
-- 2026-12-22, N-03): only when the units, the price and the character agree. Any purchase of the item
-- used to do, so a mail from Blizzard's window used up aux's own purchase: the first was never written
-- down and the second twice. (0 is a price that is not known; purchases waiting since before build 3
-- have no character.)
local function consume_pending_buy(item_key, qty, total, who)
    local l = store()
    if not l then return false end
    local target_id = item_id_of(item_key) or 0
    local by_id
    for i, p in ipairs(l.pending_buys) do
        if type(p) == 'table' and p.qty == qty and (total == 0 or p.total == 0 or p.total == total)
                and (not p.char or p.char == who) then
            if p.item_key == item_key then
                tremove(l.pending_buys, i)
                return true
            elseif not by_id and target_id > 0 and p.item_id == target_id then
                by_id = i
            end
        end
    end
    if by_id then
        tremove(l.pending_buys, by_id)
        return true
    end
    return false
end

local function consume_pending_cancel(item_key)
    local l = store()
    if not l then return false end
    local target_id = item_id_of(item_key) or 0
    for i, p in ipairs(l.pending_cancels) do
        if type(p) == 'table' and (p.item_key == item_key or (target_id > 0 and p.item_id == target_id)) then
            tremove(l.pending_cancels, i)
            return true
        end
    end
    return false
end

function M.item_counts(item_key)
    local l = store()
    if not l or type(item_key) ~= 'string' then
        return 0, 0, nil
    end
    return unpack_counts(l.counts[item_key])
end

-- Unpacks transactions once per revision in chronological order, computing running estimated profit on sales.
local function ensure_cache()
    local l = store()
    if not l then
        return empty
    end
    if cached_rev == revision and cached_tx and cached_rev_data == l.tx then
        return cached_tx
    end
    local rows = {}
    for _, line in ipairs(l.tx) do
        local row = unpack_tx(line)
        if row then
            row.seq = #rows
            tinsert(rows, row)
        end
    end
    -- trades in the same second keep the order they were recorded in (sort alone does not promise it)
    sort(rows, function(a, b)
        if a.ts ~= b.ts then return a.ts < b.ts end
        return a.seq < b.seq
    end)

    -- Chronological weighted inventory cost basis per item_key for honest Est. Profit on sales.
    -- Only the units covered by recorded buys count: selling 20 after buying 1 is profit on 1, the
    -- other 19 have no known cost.
    local stock_qty, stock_cost = {}, {}
    for _, row in ipairs(rows) do
        local k = row.item_key
        if row.kind == 'B' then
            stock_qty[k] = (stock_qty[k] or 0) + row.qty
            stock_cost[k] = (stock_cost[k] or 0) + row.total
        else
            local sq = stock_qty[k] or 0
            local sc = stock_cost[k] or 0
            if sq > 0 and sc > 0 then
                local avg = sc / sq
                local matched = min(row.qty, sq)
                row.profit = floor(row.total * matched / row.qty + .5) - floor(avg * matched + .5)
                stock_qty[k] = max(0, sq - matched)
                stock_cost[k] = max(0, sc - avg * matched)
            end
        end
    end

    cached_tx = rows
    cached_rev = revision
    cached_rev_data = l.tx
    return cached_tx
end

-- Every trade, oldest first, for core/stats.lua. Shared with the cache: read only.
function M.rows()
    return ensure_cache()
end

-- When this ledger started recording (kept after old trades are trimmed); nil when it is empty.
function M.tracking_since()
    local l = store()
    if not l then return nil end
    if not l.since then
        local first = ensure_cache()[1]
        l.since = first and first.ts or nil
    end
    return l.since
end

function M.transactions(opts)
    opts = opts or empty
    local all = ensure_cache()
    local days = tonumber(opts.days)
    local min_ts = days and (time() - days * 86400) or 0
    local kind_filter = opts.kind
    local item_filter = opts.item_key
    local q = opts.query and strlower(aux.trim(opts.query)) or ''
    if q == '' then q = nil end

    local out = {}
    local earned, spent, sales_n, buys_n = 0, 0, 0, 0
    -- Walk newest first so UI lists show most recent activity at the top.
    for i = #all, 1, -1 do
        local src = all[i]
        if src.ts >= min_ts
                and (not kind_filter or src.kind == kind_filter)
                and (not item_filter or src.item_key == item_filter) then
            local name, quality, icon = resolve_display(src.item_key)
            local ok_q = true
            if q then
                ok_q = strfind(strlower(name), q, 1, true) ~= nil
                    or strfind(strlower(src.char), q, 1, true) ~= nil
                    or (src.other ~= '' and strfind(strlower(src.other), q, 1, true) ~= nil)
            end
            if ok_q then
                if src.kind == 'S' then
                    earned = earned + src.total
                    sales_n = sales_n + 1
                else
                    spent = spent + src.total
                    buys_n = buys_n + 1
                end
                tinsert(out, {
                    ts = src.ts,
                    kind = src.kind,
                    item_key = src.item_key,
                    item_id = src.item_id,
                    name = name,
                    quality = quality,
                    icon = icon,
                    qty = src.qty,
                    unit = src.unit,
                    total = src.total,
                    char = src.char,
                    other = src.other,
                    profit = src.profit,
                })
            end
        end
    end
    return out, {
        earned = earned,
        spent = spent,
        net = earned - spent,
        sales_count = sales_n,
        buys_count = buys_n,
    }
end

function M.by_item(opts)
    local rows, summary = transactions(opts)
    local map, list = {}, {}
    for _, tx in ipairs(rows) do
        local entry = map[tx.item_key]
        if not entry then
            local exp, canc = item_counts(tx.item_key)
            entry = {
                item_key = tx.item_key,
                item_id = tx.item_id,
                name = tx.name,
                quality = tx.quality,
                icon = tx.icon,
                bought_qty = 0,
                bought_total = 0,
                sold_qty = 0,
                sold_total = 0,
                expired = exp,
                cancelled = canc,
                profit = nil,
                last_ts = tx.ts,
            }
            map[tx.item_key] = entry
            tinsert(list, entry)
        end
        if tx.ts > entry.last_ts then
            entry.last_ts = tx.ts
        end
        if tx.kind == 'B' then
            entry.bought_qty = entry.bought_qty + tx.qty
            entry.bought_total = entry.bought_total + tx.total
        else
            entry.sold_qty = entry.sold_qty + tx.qty
            entry.sold_total = entry.sold_total + tx.total
            if tx.profit ~= nil then
                entry.profit = (entry.profit or 0) + tx.profit
            end
        end
    end
    for _, entry in ipairs(list) do
        entry.avg_buy = entry.bought_qty > 0 and floor(entry.bought_total / entry.bought_qty + .5) or nil
        entry.avg_sell = entry.sold_qty > 0 and floor(entry.sold_total / entry.sold_qty + .5) or nil
    end
    sort(list, function(a, b) return a.last_ts > b.last_ts end)
    return list, summary
end

-- Owned quantity for Smart Avg Buy (cross-character when opt-in tracking is on, else current bags).
function M.owned_quantity(item_key)
    local item_id = item_id_of(item_key)
    if not item_id then
        return 0
    end
    if inventory.is_enabled and inventory.is_enabled() then
        local total = inventory.item_breakdown(item_id)
        return total or 0
    end
    return inventory.live_bag_count and inventory.live_bag_count(item_id) or 0
end

-- TSM-inspired Smart Avg Buy: averages only your newest purchased units matching current stock
-- (falls back to all recorded buys when owned stock is 0). Returns avg_buy, owned_qty, matched_qty.
function M.smart_avg_buy(item_key)
    if type(item_key) ~= 'string' or item_key == '' then
        return nil, 0, 0
    end
    local all = ensure_cache()
    local owned = owned_quantity(item_key)
    local target = owned > 0 and owned or math.huge
    local remaining = target
    local sum_cost, sum_qty = 0, 0
    for i = #all, 1, -1 do
        local tx = all[i]
        if tx.item_key == item_key and tx.kind == 'B' and tx.qty > 0 then
            local take = min(tx.qty, remaining)
            sum_qty = sum_qty + take
            sum_cost = sum_cost + take * tx.unit
            remaining = remaining - take
            if remaining <= 0 then
                break
            end
        end
    end
    if sum_qty <= 0 then
        return nil, owned, 0
    end
    return floor(sum_cost / sum_qty + .5), owned, sum_qty
end

function M.recent_items(limit)
    limit = limit or 4
    local all = ensure_cache()
    local seen, out = {}, {}
    for i = #all, 1, -1 do
        local k = all[i].item_key
        if not seen[k] then
            seen[k] = true
            local name, quality, icon = resolve_display(k)
            tinsert(out, {
                item_key = k,
                item_id = all[i].item_id,
                name = name,
                quality = quality,
                icon = icon,
            })
            if #out >= limit then
                break
            end
        end
    end
    return out
end

function M.trim(now)
    now = now or time()
    local l = store()
    if not l then return 0 end
    local removed = 0
    local tx_cutoff = now - TRIM_DAYS * 86400
    for i = #l.tx, 1, -1 do
        local ts = tonumber(strmatch(l.tx[i], '^([^|]*)'))
        if not ts or ts < tx_cutoff then
            tremove(l.tx, i)
            removed = removed + 1
        end
    end
    while #l.tx > MAX_TX do
        tremove(l.tx, 1)
        removed = removed + 1
    end
    for i = #l.events, 1, -1 do
        local ts = tonumber(strmatch(l.events[i], '^([^|]*)'))
        if not ts or ts < tx_cutoff then
            tremove(l.events, i)
        end
    end
    local hint_cutoff = now - HINT_DAYS * 86400
    for lname, bucket in pairs(l.hints) do
        if type(bucket) ~= 'table' then
            l.hints[lname] = nil
        else
            for i = #bucket, 1, -1 do
                if type(bucket[i]) ~= 'table' or (bucket[i].ts or 0) < hint_cutoff then
                    tremove(bucket, i)
                end
            end
            if #bucket == 0 then
                l.hints[lname] = nil
            end
        end
    end
    local pend_cutoff = now - PENDING_DAYS * 86400
    for _, list in ipairs{l.pending_buys, l.pending_cancels} do
        for i = #list, 1, -1 do
            if type(list[i]) ~= 'table' or (list[i].ts or 0) < pend_cutoff then
                tremove(list, i)
            end
        end
    end
    for i = #l.started_mails, 1, -1 do
        if type(l.started_mails[i]) ~= 'table' or (l.started_mails[i].expires or 0) < now then
            tremove(l.started_mails, i)
        end
    end
    if removed > 0 then
        bump_revision()
    end
    return removed
end

function M.clear()
    local l = store()
    if not l then return end
    aux.wipe(l.tx)
    aux.wipe(l.counts)
    aux.wipe(l.hints)
    aux.wipe(l.pending_buys)
    aux.wipe(l.pending_cancels)
    aux.wipe(l.events)
    l.since = nil
    -- started_mails stays: the rest of a half-emptied mail is not a new purchase
    bump_revision()
end

function M.memory_counts()
    local l = store()
    if not l then return 0, 0 end
    local counts_n = 0
    for _ in pairs(l.counts) do counts_n = counts_n + 1 end
    return #l.tx, counts_n
end

-- Mailbox capture (Verified against Blizzard_MailFrame/MailFrame.lua on Forever)
local pending_take
local last_recorded

-- 0.10.2 build 2 (FB-098, katimi, GitHub #55): the game takes one stack at a time out of a mail, while
-- its invoice keeps the price of the whole purchase. So a mail is recorded once, at its first take, and
-- remembered in l.started_mails until it expires, also when the mailbox is closed in between. Mails have
-- no ID. What tells them apart: a mail only gets smaller, so fewer units than at its first take is the
-- rest of a started mail, and as many units is another mail with the same subject and price.
local MAIL_SLACK = 600 -- seconds two readings of one mail's expiry may differ

local function same_mail(a, b)
    return a.id == b.id and a.who == b.who and abs(a.expires - b.expires) <= MAIL_SLACK
end

local function find_started_mail(snap)
    local l = store()
    for _, m in ipairs(l and l.started_mails or empty) do
        if type(m) == 'table' and same_mail(m, snap) and snap.units < m.units then
            return m
        end
    end
end

-- units and slots still attached, and the first item's ID and link
local function mail_attachments(index)
    local units, slots, first_id, first_link = 0, 0, nil, nil
    if GetInboxItem then
        for a = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
            local _, item_id, _, att_count, _, _, is_currency = GetInboxItem(index, a)
            if not is_currency and type(item_id) == 'number' and item_id > 0
                    and not is_secret(item_id) and not is_secret(att_count) then
                units = units + (type(att_count) == 'number' and att_count > 0 and att_count or 1)
                slots = slots + 1
                if not first_id then
                    first_id = item_id
                    first_link = GetInboxItemLink and GetInboxItemLink(index, a) or nil
                    if is_secret(first_link) then first_link = nil end
                end
            end
        end
    end
    return units, slots, first_id, first_link
end

local function snapshot_mail(index, mode)
    if not (GetInboxHeaderInfo and GetInboxInvoiceInfo) or type(index) ~= 'number' or index <= 0 then
        return nil
    end
    local _, _, _, subject, money, cod, daysLeft = GetInboxHeaderInfo(index)
    if is_secret(subject) or is_secret(money) or is_secret(cod) then
        return nil
    end
    if (cod or 0) > 0 then
        return nil
    end
    local invoiceType, itemName, playerName, bid, buyout, deposit, consignment, _, _, _, count = GetInboxInvoiceInfo(index)
    if is_secret(invoiceType) or is_secret(itemName) or is_secret(playerName) then
        return nil
    end
    if invoiceType == 'seller_temp_invoice' then
        return nil
    end

    local who = player_name()
    local expires = floor(time() + (tonumber(daysLeft) or 0) * 86400)
    local num_mail = GetInboxNumItems and (GetInboxNumItems() or 0) or 0

    if invoiceType == 'seller' then
        if mode == 'item' or (tonumber(money) or 0) <= 0 then
            return nil
        end
        local qty = max(1, tonumber(count) or 1)
        local net_total
        if type(bid) == 'number' and bid > 0 then
            net_total = max(0, floor(bid - (tonumber(consignment) or 0) + .5))
        else
            net_total = max(0, floor(tonumber(money) or 0))
        end
        local unit = floor(net_total / qty + .5)
        local item_key = resolve_key_from_name(itemName or '', unit)
        return {
            id = 'S|' .. tostring(subject or '') .. '|' .. tostring(money),
            who = who,
            expires = expires,
            units = 0,
            slots = 0,
            kind = 'S',
            item_key = item_key,
            qty = qty,
            total = net_total,
            other = type(playerName) == 'string' and playerName or '',
            index = index,
            money = tonumber(money) or 0,
            num_mail = num_mail,
        }
    elseif invoiceType == 'buyer' then
        if mode == 'money' then
            return nil
        end
        local units, slots, first_id, first_link = mail_attachments(index)
        if units == 0 then
            return nil
        end
        -- the invoice counts the units bought (MailFrame.lua, Code); attached units when it says less
        local qty = max(1, units, tonumber(count) or 1)
        local total = (type(bid) == 'number' and bid > 0) and bid or (tonumber(buyout) or 0)
        local item_key
        if type(first_link) == 'string' and strfind(first_link, 'item:', 1, true) then
            item_key = info.link_price_key(first_link)
        elseif first_id and first_id > 0 then
            item_key = first_id .. ':0'
        else
            item_key = resolve_key_from_name(itemName or '', qty > 0 and floor(total / qty + .5) or nil)
        end
        return {
            id = 'B|' .. tostring(subject or '') .. '|' .. tostring(total),
            who = who,
            expires = expires,
            units = units,
            slots = slots,
            kind = 'B',
            item_key = item_key,
            qty = qty,
            total = total,
            other = type(playerName) == 'string' and playerName or '',
            index = index,
            num_mail = num_mail,
        }
    else
        if mode == 'money' then
            return nil
        end
        local exp_name = match_expired_subject(subject)
        local canc_name = not exp_name and match_cancelled_subject(subject) or nil
        if not exp_name and not canc_name then
            return nil
        end
        local units, slots, first_id, first_link = mail_attachments(index)
        if units == 0 then
            return nil
        end
        local item_key
        if type(first_link) == 'string' and strfind(first_link, 'item:', 1, true) then
            item_key = info.link_price_key(first_link)
        elseif first_id and first_id > 0 then
            item_key = first_id .. ':0'
        else
            local raw = exp_name or canc_name
            local stripped = strmatch(raw, '^(.-)%s+%(%d+%)$') or raw
            item_key = resolve_key_from_name(stripped)
        end
        local kind = exp_name and 'E' or 'C'
        return {
            id = kind .. '|' .. tostring(subject),
            who = who,
            expires = expires,
            units = units,
            slots = slots,
            kind = kind,
            item_key = item_key,
            qty = units,
            index = index,
            num_mail = num_mail,
        }
    end
end

-- the same mail in the same state: the game has not taken anything out of it yet
local function unchanged(a, b)
    return a.index == b.index and a.num_mail == b.num_mail and a.units == b.units and same_mail(a, b)
end

local function commit_pending_take()
    local snap = pending_take
    if not snap then return false end
    pending_take = nil
    last_recorded = snap
    if snap.slots > 1 then
        local l = store()
        if l then
            tinsert(l.started_mails, {id = snap.id, who = snap.who, expires = snap.expires, units = snap.units})
        end
    end
    if snap.kind == 'S' then
        return append_tx('S', snap.item_key, snap.qty, snap.total, snap.other)
    elseif snap.kind == 'B' then
        if consume_pending_buy(snap.item_key, snap.qty, snap.total, snap.who) then
            return false
        end
        return append_tx('B', snap.item_key, snap.qty, snap.total, snap.other)
    elseif snap.kind == 'E' then
        return record_expired(snap.item_key, snap.qty)
    elseif snap.kind == 'C' then
        if consume_pending_cancel(snap.item_key) then
            return false
        end
        return record_mail_cancel(snap.item_key, snap.qty)
    end
    return false
end

local function on_take_mail(index, mode)
    local snap = snapshot_mail(index, mode)
    if not snap then
        return
    end
    -- a second stack already on its way: the first one arrived
    if pending_take and same_mail(pending_take, snap) and snap.units < pending_take.units then
        commit_pending_take()
    end
    local started = find_started_mail(snap)
    if started then
        started.expires = snap.expires
        return
    end
    if last_recorded and unchanged(last_recorded, snap) then
        return
    end
    pending_take = snap
end

local hooks_installed = false

function aux.event.AUX_LOADED()
    if not hooks_installed and hooksecurefunc then
        hooks_installed = true
        if TakeInboxMoney then
            hooksecurefunc('TakeInboxMoney', function(index) on_take_mail(index, 'money') end)
        end
        if TakeInboxItem then
            hooksecurefunc('TakeInboxItem', function(index) on_take_mail(index, 'item') end)
        end
        if AutoLootMailItem then
            hooksecurefunc('AutoLootMailItem', function(index) on_take_mail(index, 'auto') end)
        end
    end
end

function aux.event.PLAYER_LOGIN()
    store()
    local today_day = require('aux.core.history').today()
    if aux.faction_data and aux.faction_data.ledger_trimmed ~= today_day then
        aux.faction_data.ledger_trimmed = today_day
        trim()
    end
    aux.event_listener('MAIL_SHOW', function()
        pending_take = nil
        last_recorded = nil
    end)
    aux.event_listener('MAIL_CLOSED', function()
        pending_take = nil
        last_recorded = nil
    end)
    aux.event_listener('MAIL_FAILED', function()
        pending_take = nil
    end)
    aux.event_listener('MAIL_SUCCESS', function()
        commit_pending_take()
    end)
    aux.event_listener('MAIL_INBOX_UPDATE', function()
        if not pending_take then return end
        local cur_count = GetInboxNumItems and (GetInboxNumItems() or 0) or 0
        if cur_count < pending_take.num_mail then
            commit_pending_take()
            return
        end
        local cur = snapshot_mail(pending_take.index, pending_take.kind == 'S' and 'money' or 'item')
        if not cur or not unchanged(cur, pending_take) then
            commit_pending_take()
        end
    end)
    aux.event_listener('OWNED_AUCTIONS_UPDATED', function()
        record_owned_hints()
    end)
end
