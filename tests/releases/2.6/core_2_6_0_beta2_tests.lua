-- ======== 2.6.0-beta2: a picker on the bank window, bank bags for every character, Recent Items and bags, /bs perf ========
-- Shweep, on beta1: "add the bank window's strip for other characters too ( we could have a dropdown like main bag to change
-- to another alt?", then "build beta2 - I think a picker for both and just have both window's dropdown follow each other -
-- meaning update as each one updates, just ot make it more clear"; "#3 yes let's include that" (Recent Items: a bag taken
-- off its slot showed as new); "#4 sure" (a timing command), after his "slightly worried about what you mentioned w/ AH
-- data and load times, how bad is that really?".
-- (1) Frames/View.lua: View:MakePicker (the bags window's and the bank window's), the bank's picker shown and labeled in
-- View:UpdateChrome; Frames/Popups.lua: the list under the picker clicked; Frames/Classic.lua: the bank's title row kept.
-- (2) Frames/BagBar.lua: BB:FillAltStrip, BB:FillBankAlt, BB:BankStripBags, the Bank tab's strip in BB:FillBar; Frames/
-- Bank.lua: Bank:FillBar with another character picked; Frames/View.lua: the strip's button on the Bank tab.
-- (3) Core/Scanner.lua: ns.WornGuids reads the bag slots (and the bank's at the bank).
-- (4) Core/Slash.lua: /bs perf (ns:PerfProbe).
-- (5) The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function settle(M) for _ = 1, 6 do M.runTimers() end end
local function deep(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = deep(v) end return o end
local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function tipLines() return plain(table.concat(GameTooltip.lines or {}, " // ")) end
-- a hover's words, as BagSmith writes them (its title and lines)
local function hover(n, frame)
	local t = {}
	local rt, rl = n.TipText, n.TipLine
	n.TipText = function(_, text) t[#t + 1] = plain(text) end
	n.TipLine = function(_, text) t[#t + 1] = plain(text) end
	GameTooltip.lines = {}
	frame:GetScript("OnEnter")(frame)
	n.TipText, n.TipLine = rt, rl
	for _, l in ipairs(GameTooltip.lines or {}) do t[#t + 1] = plain(l) end
	return table.concat(t, " // ")
end

local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs(o.sizes or { [0] = 16, [1] = 6, [2] = 6, [3] = 6, [4] = 0, [5] = 0, [6] = 10, [7] = 12 }) do M.sizes[b] = size end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	M.put(6, 1, { id = 2592, name = "Wool Cloth", q = 1, count = 4, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 33 })
	if o.stock then o.stock(M) end
	_G.GetInventoryItemID = function(_, inv) if inv == 20 then return 4245 end return nil end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type", bagBar = true, replaceBank = true } }, whatsNewSeen = "2.5.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); settle(M)
	n.Window:Show(); settle(M)
	return n, M
end
-- another character: a copy of this one's save, with bags and bank bags of its own
local function addAlt(n, name, guid)
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	local alt = deep(mine)
	alt.name, alt.guid = name, guid
	alt.bags = { ["0"] = { size = 16, free = 2, name = "Backpack" }, ["1"] = { size = 14, free = 3, name = "Runecloth Bag", id = 14046 } }
	alt.bankBags = { ["6"] = { size = 10, free = 4, name = "Runecloth Bag", id = 14046 }, ["7"] = { size = 12, free = 12, name = "Default" } }
	local key = name .. " - " .. mine.realm
	BagSmithDB.cache[key] = alt
	return key, alt
end
local function shownIn(list, bag) for _, b in ipairs(list or {}) do if b:IsShown() and b.bag == bag then return b end end end
local function rowFor(n, key) for _, r in ipairs(n.Popups.chars and n.Popups.chars.rows or {}) do if r:IsShown() and r.key == key then return r end end end

------------------------------------------------------------------------
-- 1. A picker on the bank window too; both follow one choice
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ skin = skin })
	M.fire("BANKFRAME_OPENED"); settle(M)
	local V, B = n.Window.main, n.Window.bank
	check(B and B.frame:IsShown(), skin .. ": (setup) the bank window is open, at the bank")
	check(B.charBtn and B.charBtn:IsShown() and B.charReset and not B.charReset:IsShown(), skin .. ": the bank window has a character picker, no X while it's you")
	local me = V.charBtn.fullName
	check(me and B.charBtn.fullName == me, skin .. ": both pickers show you (" .. tostring(me) .. ", " .. tostring(B.charBtn.fullName) .. ")")
	check(B.charReset.tip == "Back to Your Own Bank" and V.charReset.tip == "Back to Your Own Bags", skin .. ": each X says where it goes back to")
	local key = addAlt(n, "Altrin", "Player-1-ALT00000")
	-- the bank's picker: its list opens under it, in the bank window
	n.Popups:ToggleCharacters(B); settle(M)
	local f = n.Popups.chars
	check(f:IsShown() and f:GetParent() == B.frame and n.Popups.charsView == B, skin .. ": the bank's picker opens the list in the bank window")
	local p = { f:GetPoint(1) }
	check(p[2] == B.charBtn, skin .. ": under the bank's picker")
	-- the bags' picker while it's open: the list moves there
	n.Popups:ToggleCharacters(V); settle(M)
	check(f:IsShown() and f:GetParent() == V.frame and n.Popups.charsView == V, skin .. ": the bags' picker while it's open: the list moves under it, still open")
	n.Popups:ToggleCharacters(V); settle(M)
	check(not f:IsShown(), skin .. ": the same picker again: closed")
	-- picking Altrin from the bank's list: both windows show Altrin
	n.Popups:ToggleCharacters(B); settle(M)
	local r = rowFor(n, key)
	check(r ~= nil, skin .. ": (setup) Altrin in the list")
	if r then r:GetScript("OnClick")(r); settle(M) end
	check(n.ui.owner == key, skin .. ": picked from the bank window: Altrin")
	check(V.charBtn.fullName == "Altrin" and B.charBtn.fullName == "Altrin", skin .. ": both pickers show Altrin (" .. tostring(V.charBtn.fullName) .. ", " .. tostring(B.charBtn.fullName) .. ")")
	check(V.charReset:IsShown() and B.charReset:IsShown(), skin .. ": both show their X")
	-- the bank's X: both back to you
	B.charReset:GetScript("OnClick")(B.charReset); settle(M)
	check(n.ui.owner == nil and V.charBtn.fullName == me and B.charBtn.fullName == me, skin .. ": the bank's X: both back to you")
	check(not V.charReset:IsShown() and not B.charReset:IsShown(), skin .. ": no X on either")
	-- and the bags' picker picks for the bank too
	V:SetOwner(key); settle(M)
	check(B.charBtn.fullName == "Altrin", skin .. ": picked in the bags window: the bank's picker follows")
	V:SetOwner(nil); settle(M)
	if skin == "classic" then
		check(B.title:GetHeight() > 1 and B.title:GetHeight() == V.title:GetHeight(), "classic: the bank's title row keeps its height for the picker, as the bags' (" .. tostring(B.title:GetHeight()) .. ")")
		check(B.classicDropdown ~= nil, "classic: the bank's picker wears the game's dropdown look")
	end
	-- Travel Mode (the bags only show yours): the bank's picker steps aside
	n.db.travelMode = true; n:ApplyTravel(); n:RefreshViews(true); settle(M)
	check(not B.charBtn:IsShown(), skin .. ": the bags in Travel Mode: no picker on the bank window")
	n.db.travelMode = false; n:ApplyTravel(); n:RefreshViews(true); settle(M)
	check(B.charBtn:IsShown(), skin .. ": Travel Mode off: back")
	check((n.errors or 0) == 0, skin .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. Bank bags, as saved: the bank window with another character, and the bags' Bank tab
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ skin = skin })
	_G.GetItemIcon = function(id) if id == 14046 then return 133654 end return nil end
	M.fire("BANKFRAME_OPENED"); settle(M)
	local V, B = n.Window.main, n.Window.bank
	local bar = B.bankBar
	check(bar and bar.hint and plain(bar.hint.text):find("2 of 8 slots", 1, true) and bar.slots[1] and bar.slots[1]:IsShown(), skin .. ": (setup) your bank strip: the live slots")
	local key = addAlt(n, "Altrin", "Player-1-ALT00000")
	V:SetOwner(key); settle(M)
	check(bar.altKey == key and plain(bar.label.text) == "Bank Bags" and plain(bar.hint.text) == "16 of 22 slots free",
		skin .. ": Altrin's bank bags, as saved (" .. plain(bar.hint and bar.hint.text) .. ")")
	local own = 0
	for _, b in ipairs(bar.slots or {}) do if b:IsShown() then own = own + 1 end end
	check(own == 0, skin .. ": your live slots hidden meanwhile (" .. own .. ")")
	local s6, s7, s8 = shownIn(bar.altSlots, 6), shownIn(bar.altSlots, 7), shownIn(bar.altSlots, 8)
	local shownAlt, first = 0, nil
	for _, b in ipairs(bar.altSlots or {}) do if b:IsShown() then shownAlt = shownAlt + 1; first = first or b.bag end end
	check(shownAlt == n.NUM_BANK_BAGS and first == n.NUM_BAGS + 1 and not shownIn(bar.altSlots, n.NUM_BAGS), skin .. ": one slot for each of the bank's bag slots, from the first (" .. shownAlt .. ", " .. tostring(first) .. ")")
	check(s6 and s6.icon.texture == 133654 and s6.freeCount and s6.freeCount.text == "4", skin .. ": a bag in their bank: its picture by ID, its free slots")
	check(s7 and s7.icon.texture == n.BagBar.EMPTY and s7.freeCount and s7.freeCount.text == "12", skin .. ": a bank tab's own slots: the empty slot's picture, its free slots")
	check(s8 and s8.icon.texture == n.BagBar.EMPTY and s8.altInfo == nil, skin .. ": nothing saved there: an empty slot")
	check(s6 and s6.bsBagSlot == nil, skin .. ": not a bag slot for the gamepad's menu")
	local h7, h6, h8 = hover(n, s7), hover(n, s6), hover(n, s8)
	check(h7 == "Bank Tab // 12 of 12 slots free // As of the last visit to the bank", skin .. ": a bank tab's hover (" .. h7 .. ")")
	check(h6 == "Runecloth Bag // 4 of 10 slots free // As of the last visit to the bank", skin .. ": a bag's hover (" .. h6 .. ")")
	check(h8 == "Empty Bank Bag Slot // As of the last visit to the bank", skin .. ": an empty one's (" .. h8 .. ")")
	GameTooltip.lines = {}; bar.freeHover:GetScript("OnEnter")(bar.freeHover)
	check(tipLines():find("Bank", 1, true) and tipLines():find("16 / 22", 1, true) and tipLines():find("As of the last visit to the bank", 1, true), skin .. ": the words' hover: their bank's free slots (" .. tipLines() .. ")")
	-- read only
	M.pickedBag, M.putInBag = nil, nil
	s6.inv = 47
	s6:GetScript("OnDragStart")(s6)
	M.cursorItem = 4245
	s6:GetScript("OnReceiveDrag")(s6); s6:GetScript("OnClick")(s6, "LeftButton")
	M.cursorItem = nil
	s6.inv = nil
	check(M.pickedBag == nil and M.putInBag == nil, skin .. ": their bank bags: nothing to drag, drop or equip")
	-- back to yours: the live slots again
	V:SetOwner(nil); settle(M)
	check(bar.altKey == nil and bar.slots[1]:IsShown() and not shownIn(bar.altSlots, 6) and plain(bar.hint.text):find("2 of 8 slots", 1, true), skin .. ": back to you: your live bank slots")
	GameTooltip.lines = {}; bar.freeHover:GetScript("OnEnter")(bar.freeHover)
	check(tipLines():find("Bank", 1, true) and not tipLines():find("As of", 1, true), skin .. ": and the words' hover is your bank's, live")
	-- the bags window's Bank tab: whoever's shown, as last saved
	M.fire("BANKFRAME_CLOSED"); settle(M)
	n:SaveCache()
	n.Window:Show(); settle(M)   -- (leaving the bank closed your bags)
	V:SetSheet("Bank"); settle(M)
	local bb = V.bagBar
	check(V.btnBagBar:IsShown(), skin .. ": the Bank tab: the strip's button shows")
	check(bb.altKey == n:CharKey() and plain(bb.label.text) == "Bank Bags" and shownIn(bb.slots, 6), skin .. ": the Bank tab: your bank bags, as saved")
	local m6 = shownIn(bb.slots, 6)
	check(m6 and hover(n, m6):find("As of the last visit to the bank", 1, true), skin .. ": with when they're from")
	V:SetOwner(key); settle(M)
	check(bb.altKey == key and shownIn(bb.slots, 6) and shownIn(bb.slots, 6).icon.texture == 133654 and plain(bb.hint.text) == "16 of 22 slots free", skin .. ": Altrin picked: Altrin's bank bags on the Bank tab")
	V:SetOwner(nil); V:SetSheet("All"); settle(M)
	check(bb.altKey == nil and shownIn(bb.slots, 1) and shownIn(bb.slots, 1).bsBagSlot == true, skin .. ": the All tab again: your own bags strip, live")
	_G.GetItemIcon = nil
	check((n.errors or 0) == 0, skin .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 3. Recent Items: a bag taken off its slot was yours already
------------------------------------------------------------------------
do
	local BAG = { id = 4245, name = "Silk Bag", q = 1, count = 1, class = 1, subclass = 0, type = "Container", sub = "Bag", guid = "guidSILKBAG" }
	local worn = { [20] = BAG }
	local n, M = boot({ stock = function()
		_G.ItemLocation.CreateFromEquipmentSlot = function(_, slot) return { item = worn[slot] } end
	end })
	_G.GetInventoryItemID = function(_, inv) return worn[inv] and worn[inv].id or nil end
	settle(M)
	local guids = {}
	for _, g in ipairs(n.WornGuids()) do guids[g] = true end
	check(guids.guidSILKBAG, "a bag in a bag slot counts as worn")
	n:Scan(); settle(M)
	local first = BagSmithCharDB.firstSeen.guidSILKBAG
	check(first ~= nil and first <= (BagSmithCharDB.recentSince or 0), "it has a time, from before this session's Recent Items")
	-- an hour on, it comes off its slot into the backpack
	M.now = M.now + 3600
	worn[20] = nil
	M.put(0, 9, BAG)
	M.fire("BAG_UPDATE", 0); settle(M); n:Scan(); settle(M)
	local rec
	for _, r in ipairs(n.items or {}) do if r.guid == "guidSILKBAG" then rec = r end end
	check(rec and rec.firstSeen == first, "taken off: it keeps its time")
	local recent = false
	for _, r in ipairs(n:RecentRecords(n.items) or {}) do if r.guid == "guidSILKBAG" then recent = true end end
	check(not recent, "so it isn't in Recent Items")
	-- something really new still is
	M.now = M.now + 60
	M.put(0, 10, { id = 2770, name = "Copper Ore", q = 1, count = 2, class = 7, subclass = 7, type = "Trade Goods", sub = "Metal & Stone" })
	M.fire("BAG_UPDATE", 0); settle(M); n:Scan(); settle(M)
	local ore = false
	for _, r in ipairs(n:RecentRecords(n.items) or {}) do if r.itemID == 2770 then ore = true end end
	check(ore, "new loot still shows in Recent Items")
	local src = slurp("BagSmith/Core/Scanner.lua")
	local wg = src:match("function ns%.WornGuids%(%).-\nend") or ""
	check(wg:find("ns.BAGS", 1, true) and wg:find("ns.atBank", 1, true) and wg:find("for slot = 1, 19", 1, true), "the gear, the bag slots, and the bank's at the bank")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 4. /bs perf
------------------------------------------------------------------------
do
	local n, M = boot()
	local ms = 0
	_G.debugprofilestop = function() ms = ms + 1; return ms end
	local function said(fromAt) local t = {}; for i = fromAt, #M.log do t[#t + 1] = plain(M.log[i]) end; return table.concat(t, " // ") end
	-- the bags closed
	n.Window:Hide(); settle(M)
	local at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	check(said(at):find("Open your bags first, then type /bs perf again.", 1, true), "bags closed: it says to open them")
	n.Window:Show(); settle(M)
	-- a price addon in use: its time and how many items it was asked about, apart
	local AH = n.AH
	local saved = { Available = AH.Available, Source = AH.Source, SourceName = AH.SourceName, Price = AH.Price, PriceFrom = AH.PriceFrom }
	local calls = 0
	local stub = function(_, rec) calls = calls + 1; return 100 end
	AH.Available = function() return true end
	AH.Source = function() return "fake" end
	AH.SourceName = function() return "Fake Prices" end
	AH.Price = stub
	at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	local out = said(at)
	check(out:find("Reading your bags: [%d%.]+ ms %(%d+ items%)%."), "it times reading your bags (" .. out .. ")")
	check(out:find("Drawing your bags window in full: [%d%.]+ ms on average, [%d%.]+ ms at most %(5 times%)%."), "and drawing the window, five times")   -- (by design since 2.6.0-beta5: "in full", beside the redraw when nothing moves)
	check(out:find("Auction prices from Fake Prices: [%d%.]+ ms of each drawing, %d+ items asked each time%."), "and the auction prices apart, with the addon's name")
	check(calls > 0, "(the price addon was asked: " .. calls .. ")")
	check(AH.Price == stub and AH.PriceFrom == saved.PriceFrom, "afterwards the price lookups are as they were (nothing left wrapped)")
	for k, v in pairs(saved) do AH[k] = v end
	-- no price addon
	at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	check(said(at):find("Auction prices: none asked (no price addon in use).", 1, true), "no price addon: it says so")
	-- in combat
	M.inCombat = true
	local realLock = _G.InCombatLockdown
	_G.InCombatLockdown = function() return true end
	at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	_G.InCombatLockdown = realLock
	check(said(at):find("Not in combat. Try again once combat ends.", 1, true), "in combat: not now")
	-- a client with no timer
	_G.debugprofilestop = nil
	at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	check(said(at):find("This version of the game has no timer, so /bs perf can't measure.", 1, true), "no timer: it says so")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 5. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.0%-beta2\n") or toc:find("\n## Version: 2%.6%.0%-beta[3-9]") or toc:find("\n## Version: 2%.6%.%d+\n") or toc:find("\n## Version: 2%.6%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.0-beta2 or later")   -- (by design since 2.6.1-beta1: a patch's own betas (2.6.1-beta1) are later too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.0\n") or ""
	check(sec:find("bank", 1, true) and sec:find("Recent Items", 1, true) and sec:find("/bs perf", 1, true), "the changelog tells of the bank's picker and bags, Recent Items and /bs perf")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
