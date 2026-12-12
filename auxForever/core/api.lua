select(2, ...) 'aux.core.api'

local aux = require 'aux'
local info = require 'aux.util.info'
local history = require 'aux.core.history'
local disenchant = require 'aux.core.disenchant'

-- auxForever (0.7, FB-012, asked by MDHippie): prices for other addons, in the
-- global AuxForeverAPI. Everything else in aux stays private to its modules. These names and what
-- they return are a promise to other addons: add new functions, never change or remove these.
-- Described for addon authors in docs/api.md. It only works when called: nothing runs per frame.

local api = {}

-- raises when a new function is added, so a caller can check for it
api.version = 1

-- an item link, an item string ("item:2589::::::"), or an item ID (number or digits) as aux's
-- price key ("2589:0"); nil if it is none of these
local function item_key(item)
    if type(item) == 'number' then
        return item > 0 and floor(item) .. ':0' or nil
    elseif type(item) ~= 'string' then
        return
    elseif strmatch(item, '^%d+$') then
        return item .. ':0'
    elseif strfind(item, 'item:%d') then
        return info.link_price_key(item)
    end
end

local function ready(item)
    local key = item_key(item)
    return key and history.loaded() and key or nil
end

-- The market price of the latest complete look at the item, in copper per item, and how many days
-- ago that look was (0: today). The same price aux shows as "Value" in tooltips. nil if aux has no
-- price for it.
function api.GetLatestPrice(item)
    local key = ready(item)
    if not key then return end
    local price, age = history.latest(key)
    if price then
        return price, age
    end
end

-- The usual price over the last days (newer days count more), in copper per item, and how many
-- days ago aux last saw the item. aux uses it to find deals. nil if aux has no price for it.
function api.GetUsualPrice(item)
    local key = ready(item)
    if not key then return end
    local price, age = history.value_and_age(key)
    if price then
        return price, age
    end
end

-- Whether the price history has loaded (it loads with the saved variables, at login)
function api.IsReady()
    return history.loaded()
end

_G.AuxForeverAPI = api

-- 0.10.2 (FB-078): Opt-in Auctionator.API.v1 compatibility bridge for addons such as BagPad
-- Forever or TSM that only look for Auctionator. Off by default, and never overwrites a real
-- installed Auctionator addon.
local db_update_callbacks = {}

function M.has_real_auctionator()
    local existing = _G.Auctionator
    if existing and not existing.__auxForeverBridge then
        return true
    end
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, 'Auctionator')
        if ok and loaded == true and not (existing and existing.__auxForeverBridge) then
            return true
        end
    end
    return false
end

local function vendor_price_of(item_id, suffix_id)
    if not item_id or item_id <= 0 then return end
    local item_info = info.item(item_id, suffix_id)
    if item_info and item_info.sell_price and item_info.sell_price > 0 then
        return item_info.sell_price
    end
end

local function disenchant_price_of(item_id, suffix_id)
    if not item_id or item_id <= 0 then return end
    local item_info = info.item(item_id, suffix_id)
    if not item_info then return end
    local value = disenchant.value(item_info.slot, item_info.quality, item_info.level)
    if value and value > 0 then
        return floor(value + .5)
    end
end

local v1 = {
    GetAuctionPriceByItemID = function(_, itemID)
        local id = tonumber(itemID)
        if not id or id <= 0 then return end
        local price = api.GetLatestPrice(id)
        return price
    end,
    GetAuctionPriceByItemLink = function(_, itemLink)
        local price = api.GetLatestPrice(itemLink)
        return price
    end,
    GetExactAuctionPriceByItemLink = function(_, itemLink)
        local price = api.GetLatestPrice(itemLink)
        return price
    end,
    GetAuctionAgeByItemID = function(_, itemID)
        local id = tonumber(itemID)
        if not id or id <= 0 then return end
        local _, age = api.GetLatestPrice(id)
        return age
    end,
    GetAuctionAgeByItemLink = function(_, itemLink)
        local _, age = api.GetLatestPrice(itemLink)
        return age
    end,
    GetExactAuctionAgeByItemLink = function(_, itemLink)
        local _, age = api.GetLatestPrice(itemLink)
        return age
    end,
    GetVendorPriceByItemID = function(_, itemID)
        return vendor_price_of(tonumber(itemID), 0)
    end,
    GetVendorPriceByItemLink = function(_, itemLink)
        if type(itemLink) ~= 'string' then return end
        local item_id, suffix_id = info.parse_link(itemLink)
        return vendor_price_of(item_id, suffix_id)
    end,
    GetDisenchantPriceByItemID = function(_, itemID)
        return disenchant_price_of(tonumber(itemID), 0)
    end,
    GetDisenchantPriceByItemLink = function(_, itemLink)
        if type(itemLink) ~= 'string' then return end
        local item_id, suffix_id = info.parse_link(itemLink)
        return disenchant_price_of(item_id, suffix_id)
    end,
    RegisterForDBUpdate = function(callerID, callback)
        if type(callerID) == 'string' and type(callback) == 'function' then
            db_update_callbacks[callerID] = callback
        end
    end,
    ConvertToSearchString = function(_, searchObject)
        return type(searchObject) == 'table' and tostring(searchObject.searchString or '') or ''
    end,
}

function M.notify_db_update()
    local existing = _G.Auctionator
    if not (existing and existing.__auxForeverBridge) then
        return
    end
    for _, callback in pairs(db_update_callbacks) do
        pcall(callback)
    end
end

function M.apply_auctionator_bridge(enabled)
    local on = enabled and true or false
    if aux.account_data then
        aux.account_data.auctionator_bridge = on
    end
    if on then
        if has_real_auctionator() then
            return false, 'real_loaded'
        end
        _G.Auctionator = {
            API = { v1 = v1 },
            __auxForeverBridge = true,
        }
        return true, 'active'
    else
        if _G.Auctionator and _G.Auctionator.__auxForeverBridge then
            _G.Auctionator = nil
        end
        return false, 'off'
    end
end

function aux.event.AUX_LOADED()
    apply_auctionator_bridge(aux.account_data and aux.account_data.auctionator_bridge)
end
