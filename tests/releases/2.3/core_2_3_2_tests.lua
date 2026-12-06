-- ======== 2.3.2 (Shweep, 6 Dec: "build production hotfix") ========
-- A player's report ("Bags are full, Loot Helper tried to delete an item but it failed": ADDON_ACTION_BLOCKED through
-- MakeRoom.lua and Popups.lua) and Shweep's test in the game: with Ask Before Destroying on, a white item's destroy was
-- blocked; with it off, the same destroy worked. The game refuses a delete run from BagSmith's Confirm pop-up's Yes;
-- from the Loot Helper's own button it works. So the Loot Helper asks on its own button now: the first click arms it
-- ("Click Again to Destroy <item>" for 5 seconds), the second destroys. Soul Shards' question stays a pop-up, but its Yes
-- only starts the batch: each shard goes with a click on Destroy Shards. A hotfix with no beta (as 1.12.2 and 1.12.3);
-- no What's New card. This set stands in for the game's block: a delete from inside a pop-up's Yes throws.
-- In the game: not seen. Not audited.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The fixture: a full pack, loot that won't fit, and a delete the game refuses from a pop-up's Yes
------------------------------------------------------------------------
local loot, deleted, blocked, clock = {}, {}, 0, 1000
local SHARD = 6265
local NAMES = { [9710] = "Shiny Ring", [9701] = "Broken Fang", [9702] = "Linen Belt", [9703] = "Linen Cloth",
	[9730] = "Elixir of Greater Water Breathing", [SHARD] = "Soul Shard" }
local PRICES = { [9710] = 500, [9701] = 3, [9702] = 22, [9703] = 1, [9730] = 30, [SHARD] = 0 }
local function boot(stock, profile, class)
	package.loaded.mock = nil
	local M = require("mock")
	_G.UnitClass = function() return class or "Warrior", (class or "Warrior"):upper() end
	M.sizes[0] = 4
	for b = 1, 5 do M.sizes[b] = 0 end
	stock(M)
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", makeRoom = true, makeRoomValue = "vendor", makeRoomAsk = true }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(id)
		local num = tonumber(tostring(id):match("item:(%d+)")) or id
		if NAMES[num] then return NAMES[num], nil, (num == 9710 and 2 or (num == 9701 and 0 or 1)), nil, nil, nil, nil, (num == 9703 and 20 or 1), nil, nil, PRICES[num] end
		return realInfo(id)
	end
	_G.GetNumLootItems = function() return #loot end
	_G.GetLootSlotType = function(i) return loot[i] and 1 or 0 end
	_G.GetLootSlotLink = function(i) return loot[i] and ("|Hitem:" .. loot[i].id .. ":0|h[" .. NAMES[loot[i].id] .. "]|h") end
	_G.GetLootSlotInfo = function(i) local l = loot[i]; if l then return "icon", NAMES[l.id], 1, nil, 2 end end
	_G.LootSlot = function() end
	C_Container.PickupContainerItem = function(bag, slot) local it = M.bags[bag] and M.bags[bag][slot]; M.cursorItem = it and it.id; M.cursorFrom = { bag, slot } end
	_G.ClearCursor = function() M.cursorItem = nil end
	deleted, blocked = {}, 0
	-- the game's block: a delete run from inside the pop-up's Yes is refused (ADDON_ACTION_BLOCKED), from a button works
	local inYes = false
	local realConfirm = n.Confirm
	n.Confirm = function(btn, text, fn, ...)
		return realConfirm(btn, text, function(...) inYes = true; local ok, err = pcall(fn, ...); inYes = false; if not ok then error(err) end end, ...)
	end
	_G.DeleteCursorItem = function()
		if inYes then blocked = blocked + 1; error("ADDON_ACTION_BLOCKED: BagSmith tried to call the protected function 'UNKNOWN()'") end
		if M.cursorItem and M.cursorFrom then M.bags[M.cursorFrom[1]][M.cursorFrom[2]] = nil end
		deleted[#deleted + 1] = M.cursorItem; M.cursorItem = nil
	end
	clock = 1000
	_G.GetTime = function() return clock end
	n:Scan()
	return n, M
end
local function fullPack(M)
	M.put(0, 1, { id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 })
	M.put(0, 2, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
	M.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 1 })
	M.put(0, 4, { id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 })
end
local function open(n, M)
	loot = { { id = 9710 } }
	M.fire("LOOT_OPENED"); M.runTimers()
	return n.MakeRoom, n.MakeRoom.frame
end
local function row(f, name) for _, r in ipairs(f.destroyRows) do if r:IsShown() and r.name.text == name then return r end end end
local function pick(f, name) local r = assert(row(f, name), "no row " .. name); r:GetScript("OnClick")(r) end
local function click(f) f.act:GetScript("OnClick")(f.act) end
local function popup(n) local c = n.Popups.confirm; return c and c:IsShown() or false end

------------------------------------------------------------------------
-- Ask Before Destroying on: click Destroy, it asks on the button; click again, it's destroyed
------------------------------------------------------------------------
do
	local n, M = boot(fullPack)
	local MR, f = open(n, M)
	check(f and f:IsShown(), "(setup) the Loot Helper is open for the ring")
	check(MR.ARM_TIME == 5, "the button waits 5 seconds for its second click, as the changelog says")
	pick(f, "Linen Belt")
	check(f.act.label.text == "Destroy Linen Belt" and f.act.tip == "Asks before destroying" and not f.act.armed, "the belt chosen: Destroy Linen Belt, which asks first")
	click(f)
	check(#deleted == 0 and not popup(n), "the first click destroys nothing and opens no pop-up")
	check(f.act.label.text == "Click Again to Destroy Linen Belt" and f.act.armed and f.act.tip:find("Click again to destroy Linen Belt", 1, true),
		"the button asks instead: Click Again to Destroy Linen Belt (" .. tostring(f.act.label.text) .. ")")
	click(f)
	check(#deleted == 1 and deleted[1] == 9702 and M.bags[0][2] == nil and blocked == 0, "the second click destroys the belt, from the button itself")
	check(not MR.armed and not popup(n), "and nothing is left waiting")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The wait ends: after 5 seconds, on another row, on new loot, on closing the Loot Helper
------------------------------------------------------------------------
do
	local n, M = boot(fullPack)
	local MR, f = open(n, M)
	pick(f, "Linen Belt"); click(f)
	M.runTimers()
	check(f.act.armed, "a timer that comes early doesn't end the wait")
	clock = clock + 5.1; M.runTimers()
	check(not f.act.armed and f.act.label.text == "Destroy Linen Belt", "after 5 seconds the button goes back to Destroy Linen Belt")
	click(f)
	check(#deleted == 0 and f.act.armed, "and the next click asks again, it doesn't destroy")
	clock = clock + 6
	click(f)
	check(#deleted == 0 and f.act.armed, "a second click after the 5 seconds is a first click again (even with no timer run)")

	pick(f, "Linen Belt"); click(f)
	check(f.act.armed or MR.armed, "(setup) waiting again")
	local other
	for _, r in ipairs(f.combineRows) do if r:IsShown() then other = r end end
	if other then other:GetScript("OnClick")(other) end
	check(other and not MR.armed, "choosing another row ends the wait")
	pick(f, "Linen Belt")
	check(f.act.label.text == "Destroy Linen Belt" and not f.act.armed, "back on the belt, it asks from the start")

	click(f)
	loot = { { id = 9710 }, { id = 9701 } }
	M.fire("LOOT_OPENED"); M.runTimers()
	check(not MR.armed, "new loot ends the wait")

	pick(f, "Linen Belt"); click(f)
	f:Hide()
	check(not MR.armed, "closing the Loot Helper ends the wait")
	check(#deleted == 0 and blocked == 0, "nothing was destroyed along the way")
end

------------------------------------------------------------------------
-- And on a profile switch, a new ranking, new prices: each on its own (one doesn't stand in for another)
------------------------------------------------------------------------
do
	local n, M = boot(fullPack)
	local MR, f = open(n, M)
	pick(f, "Linen Belt"); click(f)
	check(MR.armed and f.act.armed, "(setup) waiting for the second click")
	n.Profiles:Use("Twin")   -- a new profile, copied from this one: it ranks the same way
	check(not MR.armed and f.act.label.text ~= "Click Again to Destroy Linen Belt", "switching profile ends the wait, even to one that ranks the same")

	n, M = boot(fullPack)
	MR, f = open(n, M)
	pick(f, "Linen Belt"); click(f)
	n.db.makeRoomValue = "ah"; MR:Paint()   -- the ranking changed with no settings signal (a price addon, say)
	check(not MR.armed and not f.act.armed, "a new ranking ends the wait, whatever changed it")

	n, M = boot(fullPack)
	MR, f = open(n, M)
	pick(f, "Linen Belt"); click(f)
	n:Fire("PRICE_SOURCE_CHANGED")   -- new prices, the same ranking
	check(not MR.armed and not f.act.armed, "new prices end the wait: it was offered at the old values")
	check(#deleted == 0 and blocked == 0, "nothing was destroyed along the way")
end

------------------------------------------------------------------------
-- What doesn't ask: junk, and anything with Ask Before Destroying off
------------------------------------------------------------------------
do
	local n, M = boot(fullPack)
	local MR, f = open(n, M)
	pick(f, "Broken Fang")
	check(f.act.tip == "Junk: destroyed in one click", "junk says it goes in one click")
	click(f)
	check(#deleted == 1 and deleted[1] == 9701 and not MR.armed, "junk is destroyed in one click, as before")

	n, M = boot(fullPack, { makeRoomAsk = false })
	MR, f = open(n, M)
	pick(f, "Linen Belt")
	check(f.act.tip == "Destroyed at once", "Ask Before Destroying off: the belt goes at once")
	click(f)
	check(#deleted == 1 and deleted[1] == 9702 and not MR.armed and blocked == 0, "one click destroys it, as before")
end

------------------------------------------------------------------------
-- A long name: the words alone on the button
------------------------------------------------------------------------
do
	local n, M = boot(function(B)
		B.put(0, 1, { id = 9730, name = "Elixir of Greater Water Breathing", q = 1, class = 0, subclass = 1, price = 30 })
		B.put(0, 2, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
		B.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 20, stack = 20, class = 7, subclass = 5, price = 1 })
		B.put(0, 4, { id = 9703, name = "Linen Cloth", q = 1, count = 20, stack = 20, class = 7, subclass = 5, price = 1 })
	end)
	local MR, f = open(n, M)
	pick(f, "Elixir of Greater Water Breathing")
	click(f)
	check(f.act.armed and f.act.label.text == "Click Again to Destroy", "too long to fit: Click Again to Destroy, the row above shows which item (" .. tostring(f.act.label.text) .. ")")
	check(f.act.label:GetStringWidth() <= f.act:GetWidth() - 12, "and it fits the button")
	click(f)
	check(#deleted == 1 and deleted[1] == 9730, "the second click destroys it")
end

------------------------------------------------------------------------
-- The tooltip under the pointer says the same as the button
------------------------------------------------------------------------
do
	local n, M = boot(fullPack)
	local MR, f = open(n, M)
	pick(f, "Linen Belt")
	local enter, entered = f.act:GetScript("OnEnter"), 0
	f.act:SetScript("OnEnter", function(self) entered = entered + 1; enter(self) end)
	f.act:GetScript("OnEnter")(f.act); GameTooltip:SetOwner(f.act, "ANCHOR_TOP")
	click(f)
	check(entered == 2 and f.act.armed, "the click redraws the tooltip it's under, with the Click again words")
end

------------------------------------------------------------------------
-- Soul Shards: the pop-up's Yes starts the batch; each click on Destroy Shards destroys one
------------------------------------------------------------------------
do
	local n, M = boot(function(B) for s = 1, 3 do B.put(0, s, { id = SHARD, name = "Soul Shard", q = 1, class = 15, subclass = 0, price = 0 }) end end, nil, "Warlock")
	local MR = n.MakeRoom
	MR.shardQty = 2
	MR:ShowShards()
	local f = MR.frame
	local go = f.shard.go
	go:GetScript("OnClick")(go)
	check(popup(n) and #deleted == 0, "Destroy Shards asks first, with the pop-up")
	n.Popups.confirm.yes:GetScript("OnClick")(n.Popups.confirm.yes)
	check(#deleted == 0 and blocked == 0 and not popup(n), "Yes starts the batch and destroys nothing, so the game has nothing to block")
	check(go.label.text == "Destroy Next Shard (2 left)", "the button counts what's left (" .. tostring(go.label.text) .. ")")
	go:GetScript("OnClick")(go)
	check(#deleted == 1 and deleted[1] == SHARD and not popup(n) and blocked == 0, "the next click destroys the first shard, from the button")
	n:Scan()
	go:GetScript("OnClick")(go)
	check(#deleted == 2 and not popup(n), "and the next the second, without asking again")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The changelog's 2.3.2 section, as the release ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.3.2\n\n" or ((function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2003002 end)() and log:find("\n## 2.3.2\n\n", 1, true) ~= nil),
		"the changelog opens with 2.3.2, or with a later release above it")
	local top = ("\n" .. log):match("\n## 2%.3%.2\n(.-)\n## 2%.3%.1\n")
	check(top ~= nil, "the changelog has 2.3.2, right above 2.3.1")
	top = "\n" .. (top or "")
	check(top:find("\nFixed:\n") and not top:find("\nNew:\n") and not top:find("\nChanged:\n") and not top:find("Heads up"), "Fixed only")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	check(entries == 2, "two entries (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no em or en dashes")
	check(not log:find("## 2%.3%.2%-beta"), "one 2.3.2 section, no beta entries")
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- The Loot Helper couldn't destroy an item when it asked you first", 1, true)
		and flat:find("It now asks on its own button: click Destroy, and it reads Click Again to Destroy for 5 seconds.", 1, true)
		and flat:find("Junk still goes in one click.", 1, true)
		and flat:find("\n- Destroying Soul Shards with Ask Before Destroying on could fail the same way.", 1, true),
		"its entries: the Loot Helper asks on its own button; Soul Shards' Yes starts the batch")
end

------------------------------------------------------------------------
-- What's New: no 2.3.2 card; the 2.3 card still leads
------------------------------------------------------------------------
do
	local function wnBoot(seen)
		package.loaded.mock = nil
		local M = require("mock")
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = seen }
		_G.BagSmithWhatsNew = nil
		local n = M.loadAddon("BagSmith")
		n.version = "2.3.2"
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		return n
	end
	local n = wnBoot("2.3.0")
	check((n.WhatsNew:Latest()[1] or {}).v == "2.3.0", "no 2.3.2 card: the 2.3 card still leads")
	check(not n.WhatsNew:Pending(), "someone already on 2.3 gets no pop-up from 2.3.2")
	local n2 = wnBoot("2.2.1")
	check(n2.WhatsNew:Pending() and n2.WhatsNew:UnseenReleases()[1].v == "2.3.0", "someone coming from 2.2.1 gets the 2.3 card")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
	check(num >= 20302, "the TOC's version is 2.3.2 or later: " .. ver)
	check(not ver:find("^2%.3%.2%-"), "and 2.3.2 has no beta mark: " .. ver)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
end
