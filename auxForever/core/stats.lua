select(2, ...) 'aux.core.stats'

local aux = require 'aux'
local ledger = require 'aux.core.ledger'
local history = require 'aux.core.history'

-- Statistics over the Ledger's trades for the History window's Stats tab. Nothing here draws or saves.
-- It counts what sales brought in and purchases took; estimated profit is in the Ledger tab.

M.DAY = 86400
M.WEEK = 7 * 86400
M.MAX_DAILY = 90 -- longest range that can be drawn in days

local function new_totals()
    return {earned = 0, spent = 0, sales = 0, buys = 0, sold_qty = 0}
end

local function add(t, row)
    if row.kind == 'S' then
        t.earned = t.earned + row.total
        t.sales = t.sales + 1
        t.sold_qty = t.sold_qty + row.qty
    else
        t.spent = t.spent + row.total
        t.buys = t.buys + 1
    end
end

-- opts: days (nil for everything), char (nil for all characters), daily (bars per day, not per week),
-- now (for tests). The range is the last days * 24 hours, the same as the Ledger tab, so both agree.
function M.report(opts)
    opts = opts or empty
    local now = opts.now or time()
    local days = opts.days
    local min_ts = days and now - days * DAY or 0
    local prev_ts = days and now - 2 * days * DAY
    local daily = opts.daily and days and days <= MAX_DAILY or false
    local today = daily and history.day_of_time(now)

    local total, previous = new_totals(), new_totals()
    local items, item_list = {}, {}
    local chars, char_list = {}, {}
    local buckets, oldest = {}, nil

    for _, row in ipairs(ledger.rows()) do
        local mine = not opts.char or row.char == opts.char
        if row.ts >= min_ts then
            local char = chars[row.char]
            if not char then
                char = new_totals()
                char.name = row.char
                chars[row.char] = char
                tinsert(char_list, char)
            end
            add(char, row)
            if mine then
                add(total, row)
                local item = items[row.item_key]
                if not item then
                    item = new_totals()
                    item.item_key, item.item_id = row.item_key, row.item_id
                    items[row.item_key] = item
                    tinsert(item_list, item)
                end
                add(item, row)

                -- age 0 is the newest bar: a calendar day, or 7 x 24 hours ending now
                local age = max(0, daily and today - history.day_of_time(row.ts) or floor((now - row.ts) / WEEK))
                local bucket = buckets[age]
                if not bucket then
                    bucket = new_totals()
                    bucket.by_item = {}
                    buckets[age] = bucket
                end
                add(bucket, row)
                if row.kind == 'S' then
                    bucket.by_item[row.item_key] = (bucket.by_item[row.item_key] or 0) + row.total
                end
                oldest = max(oldest or 0, age)
            end
        elseif mine and prev_ts and row.ts >= prev_ts then
            add(previous, row)
        end
    end

    for _, item in ipairs(item_list) do
        if item.sold_qty > 0 then
            item.unit_earned = item.earned / item.sold_qty
        end
    end
    sort(char_list, function(a, b)
        if a.earned ~= b.earned then return a.earned > b.earned end
        return a.name < b.name
    end)

    -- oldest bar first, with empty bars for quiet days or weeks
    local series, running = {}, 0
    if oldest then
        for age = oldest, 0, -1 do
            local bucket = buckets[age] or new_totals()
            running = running + bucket.earned
            bucket.running = running
            bucket.age = age
            if daily then
                local t = date('*t', now)
                bucket.from = time{year = t.year, month = t.month, day = t.day - age, hour = 12}
                bucket.to = bucket.from
            else
                bucket.from = max(min_ts, now - (age + 1) * WEEK + 1)
                bucket.to = now - age * WEEK
            end
            local best
            for key, earned in pairs(bucket.by_item or empty) do
                if not best or earned > best or earned == best and key < bucket.top_key then
                    best, bucket.top_key = earned, key
                end
            end
            bucket.by_item = nil
            tinsert(series, bucket)
        end
    end

    -- comparing with the time before only means something when all of it was recorded
    local since = ledger.tracking_since()
    local comparable = prev_ts and since and since <= prev_ts or false

    return {
        total = total,
        previous = comparable and previous or nil,
        items = item_list,
        chars = char_list,
        series = series,
        daily = daily,
        since = since,
        top_share = top_share(item_list, total.earned),
    }
end

-- how much of the income the three best earning items bring, 0 to 1; nil with too few items to say
function M.top_share(items, earned)
    local list = {}
    for _, item in ipairs(items) do
        if item.earned > 0 then
            tinsert(list, item.earned)
        end
    end
    if #list < 4 or earned <= 0 then return nil end
    sort(list, function(a, b) return a > b end)
    return (list[1] + list[2] + list[3]) / earned
end

local RANK_FIELDS = {earned = 'earned', unit = 'unit_earned', units = 'sold_qty'}

-- The sold items, highest first, by 'earned', 'unit' (earned per unit) or 'units' (how many sold)
function M.rank(items, by)
    local list = {}
    for _, item in ipairs(items) do
        if item.sales > 0 then
            tinsert(list, item)
        end
    end
    local field = RANK_FIELDS[by] or 'earned'
    sort(list, function(a, b)
        local x, y = a[field], b[field]
        if x ~= y then return x > y end
        if a.earned ~= b.earned then return a.earned > b.earned end
        return a.item_key < b.item_key
    end)
    return list
end

-- the characters with trades in the Ledger, in ABC order
function M.characters()
    local seen, list = {}, {}
    for _, row in ipairs(ledger.rows()) do
        if row.char ~= '' and not seen[row.char] then
            seen[row.char] = true
            tinsert(list, row.char)
        end
    end
    sort(list)
    return list
end
