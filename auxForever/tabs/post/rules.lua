select(2, ...) 'aux.tabs.post'

local aux = require 'aux'

-- 0.10.2 (FB-031): Optional Posting Rules (Floor / Normal / Ceiling as % of usual price).
-- Off by default so the Post tab keeps zero visual clutter for players who do not use rules.

local BELOW_FLOOR_ACTIONS = { floor = true, normal = true, skip = true }
local ABOVE_CEILING_ACTIONS = { ceiling = true, normal = true, market = true }

local DEFAULT_PRESETS = {
    all = { floor = 80, normal = 120, ceiling = 200, below_floor = 'floor', above_ceiling = 'ceiling', vendor_safe = true },
    trade = { enabled = true, floor = 80, normal = 120, ceiling = 200, below_floor = 'floor', above_ceiling = 'ceiling', vendor_safe = true },
    gear = { enabled = true, floor = 60, normal = 110, ceiling = 180, below_floor = 'normal', above_ceiling = 'ceiling', vendor_safe = true },
}

local function clamp_pct(v, fallback)
    local n = tonumber(v)
    if not n then return fallback end
    return max(1, min(999, floor(n + .5)))
end

local function normalize_preset(tbl, defaults, has_enabled)
    if type(tbl) ~= 'table' then tbl = {} end
    if has_enabled then
        if tbl.enabled == nil then tbl.enabled = defaults.enabled end
        tbl.enabled = tbl.enabled and true or false
    end
    tbl.floor = clamp_pct(tbl.floor, defaults.floor)
    tbl.normal = clamp_pct(tbl.normal, defaults.normal)
    tbl.ceiling = clamp_pct(tbl.ceiling, defaults.ceiling)
    if not BELOW_FLOOR_ACTIONS[tbl.below_floor] then tbl.below_floor = defaults.below_floor end
    if not ABOVE_CEILING_ACTIONS[tbl.above_ceiling] then tbl.above_ceiling = defaults.above_ceiling end
    if tbl.vendor_safe == nil then tbl.vendor_safe = defaults.vendor_safe end
    tbl.vendor_safe = tbl.vendor_safe and true or false
    return tbl
end

function M.ensure_post_rules()
    local acct = aux.account_data
    if type(acct) ~= 'table' then
        return {
            enabled = false,
            scope = 'all',
            all = aux.copy(DEFAULT_PRESETS.all),
            trade = aux.copy(DEFAULT_PRESETS.trade),
            gear = aux.copy(DEFAULT_PRESETS.gear),
        }
    end
    if type(acct.post_rules) ~= 'table' then
        acct.post_rules = {}
    end
    local r = acct.post_rules
    r.enabled = r.enabled and true or false
    r.scope = r.scope == 'split' and 'split' or 'all'
    r.all = normalize_preset(r.all, DEFAULT_PRESETS.all, false)
    r.trade = normalize_preset(r.trade, DEFAULT_PRESETS.trade, true)
    r.gear = normalize_preset(r.gear, DEFAULT_PRESETS.gear, true)
    return r
end

function M.active_posting_rule(item)
    local root = ensure_post_rules()
    if not root.enabled then
        return nil, root
    end
    if root.scope == 'split' then
        local is_trade = item and (item.commodity or item.is_commodity) and true or false
        local cfg = is_trade and root.trade or root.gear
        if cfg and cfg.enabled == false then
            return nil, root
        end
        return cfg, root
    end
    return root.all, root
end

function M.rules_enabled_for(item)
    local cfg = active_posting_rule(item)
    return cfg ~= nil
end

function M.vendor_break_even(vendor, step)
    if not vendor or vendor <= 0 then
        return 0
    end
    step = max(1, step or 1)
    local keep = 1 - aux.AUCTION_CUT
    local min_price = ceil(vendor / keep)
    if min_price > 1 and floor((min_price - 1) * keep) >= vendor then
        min_price = min_price - 1
    end
    while floor(min_price * keep) < vendor do
        min_price = min_price + 1
    end
    if step > 1 then
        min_price = ceil(min_price / step) * step
    end
    return max(step, min_price)
end

function M.evaluate_posting_rule(params)
    local cfg = params.cfg or active_posting_rule(params.item)
    if not cfg then
        return nil
    end
    local step = max(1, params.step or (price_step and price_step()) or 1)
    local function snap(v)
        return max(step, floor(floor(v + .5) / step) * step)
    end
    local vendor = params.vendor or 0
    local vendor_safe_min = cfg.vendor_safe and vendor_break_even(vendor, step) or 0
    local usual = params.usual
    if not usual or usual <= 0 then
        return {
            active = true,
            no_usual = true,
            cfg = cfg,
            vendor_safe_min = vendor_safe_min,
        }
    end
    local raw_floor = snap(usual * cfg.floor / 100)
    local raw_normal = snap(usual * cfg.normal / 100)
    local raw_ceiling = snap(usual * cfg.ceiling / 100)

    local floor_price = max(raw_floor, vendor_safe_min)
    local normal_price = cfg.vendor_safe and max(raw_normal, vendor_safe_min) or raw_normal
    local ceiling_price = max(floor_price, cfg.vendor_safe and max(raw_ceiling, vendor_safe_min) or raw_ceiling)
    local vendor_lifted_floor = cfg.vendor_safe and vendor_safe_min > raw_floor
    local vendor_lifted_normal = cfg.vendor_safe and vendor_safe_min > raw_normal

    local lowest = params.lowest
    local lowest_is_own = params.lowest_is_own and true or false
    local undercut_on = params.undercut_on and true or false
    local lowest_snapped = lowest and lowest > 0 and max(step, floor(lowest / step) * step) or nil

    local price, reason, marker, warn_skip
    if not lowest_snapped then
        price = normal_price
        reason = vendor_lifted_normal and 'empty_vendor_normal' or 'empty_normal'
        marker = 'normal'
    else
        local market_price = (undercut_on and not lowest_is_own) and max(step, lowest_snapped - step) or lowest_snapped
        if lowest_snapped < floor_price or market_price < floor_price then
            if cfg.below_floor == 'floor' then
                price = floor_price
                reason = vendor_lifted_floor and 'vendor_floor' or 'below_floor'
                marker = 'floor'
            elseif cfg.below_floor == 'normal' then
                price = normal_price
                reason = 'below_normal'
                marker = 'normal'
            else
                price = floor_price
                reason = 'below_skip'
                marker = 'floor'
                warn_skip = true
            end
        elseif lowest_snapped > ceiling_price then
            if cfg.above_ceiling == 'ceiling' then
                price = ceiling_price
                reason = 'above_ceiling'
                marker = 'ceiling'
            elseif cfg.above_ceiling == 'normal' then
                price = normal_price
                reason = 'above_normal'
                marker = 'normal'
            else
                price = market_price
                reason = 'above_market'
                marker = nil
            end
        else
            price = market_price
            reason = 'inside_market'
            marker = nil
        end
    end

    return {
        active = true,
        cfg = cfg,
        floor_price = floor_price,
        normal_price = normal_price,
        ceiling_price = ceiling_price,
        vendor_safe_min = vendor_safe_min,
        vendor_lifted_floor = vendor_lifted_floor,
        vendor_lifted_normal = vendor_lifted_normal,
        lowest_price = lowest_snapped,
        lowest_is_own = lowest_is_own,
        price = price,
        reason = reason,
        marker = marker,
        warn_skip = warn_skip and true or false,
    }
end

function M.reset_post_rules()
    local r = ensure_post_rules()
    for name, defaults in pairs(DEFAULT_PRESETS) do
        r[name] = aux.copy(defaults)
    end
    if reapply_posting_rule then
        reapply_posting_rule()
    end
    if refresh_rules_ui then
        refresh_rules_ui()
    end
    return r
end

function M.set_post_rules_enabled(on)
    local r = ensure_post_rules()
    r.enabled = on and true or false
    if reapply_posting_rule then
        reapply_posting_rule()
    end
    if refresh_rules_ui then
        refresh_rules_ui()
    end
    refresh = true
    return r.enabled
end
