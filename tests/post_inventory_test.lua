-- auxForever tests: the Post tab's item list while the game is still loading item data, as after a
-- Full scan. Run by load_test.lua, in both looks.

return function(env)
  local G, check, try, addon, rawset = env.G, env.check, env.try, env.addon, env.rawset
  local function module(name)
    return loadstring("select(2, ...) '" .. name .. "'; return _M")('auxForever', addon)
  end

  try('post: items whose data arrives late appear by themselves', function()
    local a, post = module 'aux', module 'aux.tabs.post'
    local server = dofile(env.dir .. 'slow_server.lua')(env)
    server.items[2835] = {name = 'Rough Stone', commodity = true, vendor = 1}
    server.items[7001] = {name = 'Sword', commodity = false, vendor = 100}
    server.items[7002] = {name = 'Axe', commodity = false, vendor = 100}
    server.bag = {{id = 2835, count = 20}, {id = 7001, count = 1}, {id = 7002, count = 1}}
    server:install()
    local loading = {[7001] = true, [7002] = true}
    local saved = {}
    local function set(t, k, v) tinsert(saved, {t, k, rawget(t, k)}); rawset(t, k, v) end
    local asked = {}
    local real_info, real_valid = GetItemInfo, C_AuctionHouse.IsSellItemValid
    set(G, 'GetItemInfo', function(x)
      local id = tonumber(tostring(x):match('item:(%d+)') or x)
      if id == 7001 and loading[id] then return end -- no name yet
      return real_info(x)
    end)
    -- the Axe's name is known, but the auction house does not accept it before its data is there
    set(C_AuctionHouse, 'IsSellItemValid', function(location, ...)
      local s = server.bag[location.slot]
      return s and not loading[s.id] and real_valid(location, ...) or false
    end)
    set(C_Container, 'GetContainerItemID', function(b, i) local s = b == 0 and server.bag[i]; return s and s.id or nil end)
    set(C_Item, 'IsItemDataCachedByID', function(id) return not loading[id] end)
    set(module 'aux.util.info', 'auction_house_open', function() return true end)
    set(C_Item, 'RequestLoadItemDataByID', function(id) asked[id] = true end)

    local function listed()
      local names = {}
      for _, record in ipairs(post.visible_inventory()) do tinsert(names, record.name) end
      return table.concat(names, ', ')
    end
    a.set_tab(3)
    server:ticks(3)
    check('post list: only what is loaded at first', listed() == 'Rough Stone')
    check('post list: the missing items are asked for', asked[7001] and asked[7002] and not asked[2835])
    post.select_item('2835:0')
    loading[7001] = nil
    server:ticks(10)
    check('post list: an item appears once its data is in, without leaving the tab', listed() == 'Rough Stone, Sword')
    loading[7002] = nil
    server:ticks(10)
    check('post list: and the next one', listed() == 'Axe, Rough Stone, Sword')
    check('post list: the selected item stays selected', post.selected_item and post.selected_item.key == '2835:0')

    -- an item already listed must not vanish when its data is dropped and the bags change
    loading[7001] = true
    env.fire('BAG_UPDATE_DELAYED')
    server:ticks(1)
    check('post list: an item in the bags stays listed while its data reloads', listed() == 'Axe, Rough Stone, Sword')
    tremove(server.bag, 2)
    env.fire('BAG_UPDATE_DELAYED')
    server:ticks(1)
    check('post list: an item that left the bags goes', listed() == 'Axe, Rough Stone')

    a.set_tab(1)
    for i = #saved, 1, -1 do rawset(saved[i][1], saved[i][2], saved[i][3]) end
    server:restore()
  end)
end
