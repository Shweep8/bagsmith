--[[
	BagSmith - Frames/Window.lua
	Creates the views and coordinates them: which windows exist for the
	current layout, refreshing everything, lane/tab reordering, sheets,
	bank open/close and login initialization.
--]]

local ADDON, ns = ...
local View = ns.View

local Window = {}
ns.Window = Window

function Window:Create()
	if self.main then return end
	self.main = View.New("BagSmithFrame", { kind = "main", title = "Bags" })
	self.bank = View.New("BagSmithBankFrame", { kind = "bank", title = "Bank" })
	-- Clean Up Bags When Opened: once per opening, never in combat, at the
	-- bank, or while viewing another character's bags.
	-- (1.9.7-beta1, Shweep: "we prob should not auto-cleanup bags when you visit a vendor and are selling junk
	-- automatically"; "any vendor makes sense") Nor at a vendor: the bags open by themselves there, and a Clean Up
	-- would move items under the pointer while you sell, and under Sell Junk Automatically, which skips an item that
	-- is on the move (it checks each slot right before selling) and so left junk unsold.
	-- 1.2.0: a window that comes up with items in the bags and nothing placed (seen once on the first open
	-- after a character switch, in Icons view) gets one forced rebuild a moment later.
	self.main.frame:HookScript("OnShow", function()
		C_Timer.After(0.3, function()
			local m = self.main
			if not (m and m:IsShown()) then return end
			if (#(ns.items or {}) > 0) and (not m.used or #m.used == 0) and not m:CombatLocked() then   -- (2.3.0-beta5)
				ns:Debug("main window shown with %d items and nothing placed: rebuilding", #ns.items)
				m:Refresh(true, "first-open-guard")
			end
		end)
	end)
	-- (2.6.1-beta1) BagSmith's bags never show beside a visit to Blizzard's bags: however they opened (/bs, the minimap
	-- button, a key of BagSmith's own, the bank, Quick Setup), the visit is over (Core/Hooks.lua). The bag key never
	-- comes this way during a visit: it is Blizzard's then.
	self.main.frame:HookScript("OnShow", function()
		if ns.Hooks and ns.Hooks.visiting then ns.Hooks:EndVisit() end
	end)
	-- (2.6.1-beta3) BagSmith's bags closed while it stood ready for Blizzard's (a gamepad on the button): no more
	self.main.frame:HookScript("OnHide", function()
		if ns.Hooks and ns.Hooks.armed then ns.Hooks:Disarm() end
	end)
	self.main.frame:HookScript("OnShow", function()
		if not (ns.db and ns.db.cleanOnOpen) then return end
		C_Timer.After(0.1, function()
			local m = self.main
			if m:IsShown() and not InCombatLockdown() and not ns.atBank and not ns.ui.atVendor and not ns.ui.owner and not UnitIsDead("player") and m.st.sheet ~= "Bank" then
				ns.cleanedOnOpen = (ns.cleanedOnOpen or 0) + 1
				m:CleanUp()
			end
		end)
	end)
	-- (1.6.2-beta1) Each bag's own window, and each bank bag's ("Bank: ..."), is built the first time it opens, not at
	-- login: most sessions open few of them or none. They hold plain cells, never secure buttons, so one can be built at
	-- any time, in combat too. Indexing the table gets a window, building it if needed (only for a bag that has one);
	-- rawget asks whether it exists, for code that only looks.
	local function listed(list, bag)
		for _, b in ipairs(list or {}) do if b == bag then return true end end
		return false
	end
	local function id(bag) return bag < 0 and (100 - bag) or bag end
	self.bagViews = setmetatable({}, { __index = function(t, bag)
		if type(bag) ~= "number" or bag == ns.KEYRING or not listed(ns.BAGS, bag) then return nil end
		local v = View.New("BagSmithBag" .. id(bag), { kind = "bag", title = ns:BagName(bag), bags = { bag },
			width = bag == ns.BACKPACK and 306 or 264, anchor = function() return self.main.frame end })
		rawset(t, bag, v)
		if ns.Controller and ns.Controller.AddView then ns.Controller:AddView(v) end   -- (2.5.0-beta14) with a controller
		return v
	end })
	self.bankBagViews = setmetatable({}, { __index = function(t, bag)
		if type(bag) ~= "number" or not listed(ns.BANK_BAGS, bag) then return nil end
		local v = View.New("BagSmithBankBag" .. id(bag), { kind = "bag", bank = true, title = "Bank", bags = { bag },
			anchor = function() return self.bank.frame end })
		rawset(t, bag, v)
		if ns.Controller and ns.Controller.AddView then ns.Controller:AddView(v) end   -- (2.5.0-beta14) with a controller
		return v
	end })
	self.bagWhy = {}
end

-- Which auxiliary windows should be open right now.
function ns:ApplyLayout()
	local W = Window
	if not W.main then return end
	local mainShown = W.main:IsShown()
	local db = ns.db
	local anyNew = false
	W.bagWhy = W.bagWhy or {}
	for _, bag in ipairs(ns.BAGS) do
		if bag ~= ns.KEYRING then
			local sb, sr = ns.SessionWindows()
			local toggled = ns:IsReagentBag(bag) and sr or (not ns:IsReagentBag(bag) and sb and not (ns.ui.closedBags and ns.ui.closedBags[bag]))
			local size = ns.bagInfo[bag] and ns.bagInfo[bag].size or 0
			local want = mainShown and toggled and ns.ui.sheet ~= "Bank" and not ns.ui.owner and size > 0
			-- /bs debug: why a bag window that's switched on isn't showing (logged when it changes).
			local why
			if toggled and not want then
				why = (not mainShown and "the bags window is closed") or (ns.ui.sheet == "Bank" and "the Bank tab is showing")
					or (ns.ui.owner and "browsing another character") or (size == 0 and "the game hasn't reported the bag's size yet") or "unknown"
			end
			if why ~= W.bagWhy[bag] then
				if why then ns:Debug("Bag window %s not shown: %s", ns:BagName(bag), why) end
				W.bagWhy[bag] = why
			end
			local v = rawget(W.bagViews, bag)   -- (1.6.2-beta1) built only when it's wanted
			if want then
				v = v or W.bagViews[bag]
				v.opts.title = ns.bagInfo[bag] and ns.bagInfo[bag].name or ns:BagName(bag)
				if not v:IsShown() and not db.bagPoints[tostring(bag)] then anyNew = true end
				v:Show()
			elseif v then v:Hide() end
		end
	end
	-- Bank bag windows: only at a banker, with the bank window open, and only
	-- while the bank window's footer icon has them turned on.
	local bankOpen = W.bank and W.bank:IsShown() and ns.atBank and not W.bank:Owner()   -- (2.6.0-beta4) its own while unlinked
	local anyNewBank = false
	for _, bag in ipairs(W.bankBagViews and ns.BANK_BAGS or {}) do
		local want = bankOpen and ns.ui.bankBagWindows and not (ns.ui.closedBankBags and ns.ui.closedBankBags[bag])
			and (ns.bagInfo[bag] and ns.bagInfo[bag].size or 0) > 0
		local v = rawget(W.bankBagViews, bag)   -- (1.6.2-beta1) built only when it's wanted
		if want then
			v = v or W.bankBagViews[bag]
			v.opts.title = "Bank: " .. (ns.bagInfo[bag] and ns.bagInfo[bag].name or ns:BagName(bag))
			if not v:IsShown() and not db.bagPoints[tostring(bag)] then anyNewBank = true end
			v:Show()
		elseif v then v:Hide() end
	end
	if anyNewBank then
		-- First time: a row to the right of the bank window, wrapping under it.
		local bank = W.bank.frame
		local x0 = (bank:GetRight() or 700) + 8
		local x, top = x0, bank:GetTop() or 700
		local rowH = 0
		local screenW = UIParent:GetWidth()
		for _, bag in ipairs(ns.BANK_BAGS) do
			local v = rawget(W.bankBagViews, bag)
			if v and v:IsShown() and not db.bagPoints[tostring(bag)] then
				local w, h = v.frame:GetWidth(), v.frame:GetHeight()
				if x + w > screenW then x = x0; top = top - rowH - 8; rowH = 0 end
				v.frame:ClearAllPoints()
				v.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, top)
				v.positioned = true
				x = x + w + 8; rowH = math.max(rowH, h)
			end
		end
	end
	-- First-time placement: a row of windows to the left of the main window,
	-- each anchored to the screen so they can be moved independently.
	if anyNew then
		local main = W.main.frame
		-- (2.0.0-beta10) left of the main window's tabs too, when they stand on its left edge
		local right = (main:GetLeft() or 400) - 8 - W.main:TabsPast("left")
		local bottom = main:GetBottom() or 200
		for i = #ns.BAGS, 1, -1 do
			local bag = ns.BAGS[i]
			local v = rawget(W.bagViews, bag)
			if v and v:IsShown() and not db.bagPoints[tostring(bag)] then
				local w = v.frame:GetWidth()
				v.frame:ClearAllPoints()
				v.frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", right - w, bottom)
				v.positioned = true
				right = right - w - 8
			end
		end
	end
end

-- Is any window in the set still open (ignoring the ones closed by hand)?
-- Close one bag's own window: from its X or from the bag strip. Once every
-- window in a set is closed the set is off, so the footer opens it in one click.
function ns:CloseBagWindow(bag, bank)
	if bank then
		ns.ui.closedBankBags = ns.ui.closedBankBags or {}
		ns.ui.closedBankBags[bag] = true
		if not ns:AnyBagWindowOpen(true) then ns.ui.bankBagWindows = false; ns.ui.closedBankBags = {} end
	elseif ns:IsReagentBag(bag) then
		ns.ui.reagentWindow = false
	else
		ns.ui.closedBags = ns.ui.closedBags or {}
		ns.ui.closedBags[bag] = true
		if not ns:AnyBagWindowOpen(false) then ns.ui.bagWindows = false; ns.ui.closedBags = {} end
	end
end

function ns:AnyBagWindowOpen(bank)
	local list, closed = bank and ns.BANK_BAGS or ns.BAGS, bank and ns.ui.closedBankBags or ns.ui.closedBags
	for _, bag in ipairs(list) do
		if (ns.bagInfo[bag] and ns.bagInfo[bag].size or 0) > 0 and not (closed and closed[bag])
			and bag ~= ns.KEYRING and not (not bank and ns:IsReagentBag(bag)) then
			return true
		end
	end
	return false
end

function ns:RepositionPanels()
	if ns.Drawer and ns.Drawer.frame and ns.Drawer.frame:IsShown() then ns.Drawer:Position() end
end

-- While a mouse button is held over a BagSmith window, rebuilding could move
-- the row being clicked; wait until the button is released.
local function mouseHeldOverWindow()
	if not (IsMouseButtonDown and (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton"))) then return false end
	for _, v in pairs(ns.views) do if v:IsShown() and v.frame:IsMouseOver() then return true end end
	return false
end
local waiter, waiting   -- one frame, reused
local function waitTick(self)
	if mouseHeldOverWindow() then return end
	self:SetScript("OnUpdate", nil); waiting = false
	local f, r = ns.pendingForce, ns.pendingReason; ns.pendingForce, ns.pendingReason = nil, nil
	-- If every update that waited was an item change, keep rows holding still.
	ns:RefreshViews(f, r == "items" and "items" or nil)
end
local function waitForRelease(force, reason)
	ns.pendingForce = ns.pendingForce or force
	if ns.pendingReason == nil then ns.pendingReason = reason or "full"
	elseif reason ~= "items" then ns.pendingReason = "full" end
	if waiting then return end
	waiter = waiter or CreateFrame("Frame")
	waiting = true
	waiter:SetScript("OnUpdate", waitTick)
end

function ns:RefreshViews(force, reason)
	local W = Window
	if not W.main then return end
	if mouseHeldOverWindow() then waitForRelease(force, reason); return end
	-- Shielded: a failure in one window is recorded (/bs errors) and the other
	-- windows still draw.
	ns:Guard("Window layout", ns.ApplyLayout, ns)
	for _, v in pairs(ns.views) do if v:IsShown() then ns:Guard("Refresh " .. (v.name or "window"), v.Refresh, v, force, reason) end end
	if ns.Drawer and ns.Drawer.frame and ns.Drawer.frame:IsShown() then ns.Drawer:Refresh() end
end

-- Travel Mode (see View:ApplyTravel). Auto Travel Mode holds it off while
-- the bank, the auction house or a vendor is open (each its own setting) and
-- lets go when that window closes.
ns.ui.travelHold = ns.ui.travelHold or {}
function ns:TravelHeld() return next(ns.ui.travelHold) ~= nil end
function ns:ApplyTravel()
	local m = ns.Window and ns.Window.main
	if m then m:ApplyTravel() end
end
-- The signpost: on or off. While Auto Travel Mode has it held off (at a
-- vendor, say), clicking it turns it on right away.
function ns:ToggleTravel()
	-- (1.9.0-beta4) the signpost in Global Inventory leaves it first (Travel Mode can't show inside it)
	-- and turns Travel Mode on (it was off, or held off by Global Inventory)
	local m = ns.Window and ns.Window.main
	if ns.ui.global and m and m.SetGlobal then
		m:SetGlobal(false)
		ns.ui.travelHold = ns.ui.travelHold or {}
		wipe(ns.ui.travelHold)
		if not ns.db.travelMode then ns:Set("travelMode", true, true) end
		ns:ApplyTravel(); ns:RelayoutByClick(m)
		return
	end
	if ns.db.travelMode and ns:TravelHeld() then
		wipe(ns.ui.travelHold)
	else
		ns:Set("travelMode", not ns.db.travelMode, true)
	end
	ns:ApplyTravel()
	ns:RelayoutByClick(m)
end
-- (2.3.0-beta7) The signpost is clicked on the window, so the pointer is over it: the redraws this starts (this one and
-- the ones the window asks for itself after it, until the next real change) don't hold the scrollbar's lane for the
-- pointer (View:UpdateBarSpace), since the click has just moved everything anyway.
function ns:RelayoutByClick(m)
	if m then m.relayoutAsked = true end
	ns:RefreshViews(true)
	if m then m.relayoutAsked = nil; m.noHoldGen = m.layoutGen end
end
local TRAVEL_HOLDS = {
	{ "bank", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "travelLeaveBank" },
	{ "guildbank", nil, nil, "travelLeaveGuildBank" },   -- (1.8.0-beta23) its window, followed in Hooks: see below
	{ "ah", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "travelLeaveAH" },
	{ "vendor", "MERCHANT_SHOW", "MERCHANT_CLOSED", "travelLeaveVendor" },
	{ "taxi", nil, nil, "travelLeaveTaxi" },   -- flight paths: see checkTaxi below
	{ "trade", "TRADE_SHOW", "TRADE_CLOSED", "travelLeaveTrade" },
}
local TRAVEL_WHERE = { bank = "at the bank", guildbank = "at the guild bank", ah = "at the auction house", vendor = "at the vendor", taxi = "on a flight path", trade = "trading" }
-- The signpost's tooltip: what Travel Mode is, or why Auto Travel Mode has it off.
function ns:TravelTip()
	for _, h in ipairs(TRAVEL_HOLDS) do
		if ns.ui.travelHold[h[1]] and ns.db.travelMode then return ("Off while you're %s. Click to turn it back on now."):format(TRAVEL_WHERE[h[1]]) end
	end
	return "A compact view for adventuring. Click again anytime for your full inventory tools."
end

-- Flight paths: the game says whether you're on one; takeoff and landing
-- fire control events. Checked on those events, at login (a /reload
-- mid-flight), and every few seconds while flying in case a landing event
-- is missed.
local TAXI_RECHECK = 3
local function onTaxi() return UnitOnTaxi and UnitOnTaxi("player") and true or false end
local checkTaxi
local function taxiPoll()
	if ns.ui.travelHold.taxi then checkTaxi(); if ns.ui.travelHold.taxi then C_Timer.After(TAXI_RECHECK, taxiPoll) end end
end
checkTaxi = function()
	if not ns.db then return end
	local flying = onTaxi()
	if flying and ns.db.travelMode and ns.db.travelLeaveTaxi and not ns.ui.travelHold.taxi then
		ns.ui.travelHold.taxi = true
		ns:Debug("Travel Mode: flight path started, Travel Mode off until you land")
		ns:ApplyTravel(); ns:RefreshViews(true)
		C_Timer.After(TAXI_RECHECK, taxiPoll)
	elseif not flying and ns.ui.travelHold.taxi then
		ns.ui.travelHold.taxi = nil
		ns:Debug("Travel Mode: landed, Travel Mode back on")
		ns:ApplyTravel(); ns:RefreshViews(true)
	end
end
ns.CheckTaxi = checkTaxi
for _, event in ipairs({ "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "TAXIMAP_CLOSED", "PLAYER_ENTERING_WORLD" }) do
	ns:On(event, function()
		checkTaxi()
		C_Timer.After(0.5, checkTaxi)   -- the game can report the flight a moment after the event
	end)
end

for _, h in ipairs(TRAVEL_HOLDS) do if h[2] then
	ns:On(h[2], function()
		if ns.db and ns.db.travelMode and ns.db[h[4]] and not ns.ui.travelHold[h[1]] then
			ns.ui.travelHold[h[1]] = true; ns:ApplyTravel(); ns:RefreshViews(true)
		end
	end)
	ns:On(h[3], function()
		if ns.ui.travelHold[h[1]] then ns.ui.travelHold[h[1]] = nil; ns:ApplyTravel(); ns:RefreshViews(true) end
	end)
end end
-- (1.8.0-beta23) The guild bank has no event BagSmith relies on: Hooks follows its window and signals these.
ns:OnSignal("GUILD_BANK_OPENED", function()
	if ns.db and ns.db.travelMode and ns.db.travelLeaveGuildBank and not ns.ui.travelHold.guildbank then
		ns.ui.travelHold.guildbank = true; ns:ApplyTravel(); ns:RefreshViews(true)
	end
end)
ns:OnSignal("GUILD_BANK_CLOSED", function()
	if ns.ui.travelHold.guildbank then ns.ui.travelHold.guildbank = nil; ns:ApplyTravel(); ns:RefreshViews(true) end
end)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	-- Turning an Auto Travel Mode setting off while it's holding lets go.
	for _, h in ipairs(TRAVEL_HOLDS) do
		if (key == nil or key == h[4]) and not ns.db[h[4]] and ns.ui.travelHold[h[1]] then ns.ui.travelHold[h[1]] = nil end
	end
	if key == "travelLeaveTaxi" or key == "travelMode" then checkTaxi() end   -- turned on mid-flight: off now
	if key == nil or key == "travelMode" or key == "travelLeaveBank" or key == "travelLeaveGuildBank" or key == "travelLeaveAH" or key == "travelLeaveVendor" or key == "travelLeaveTaxi" or key == "travelLeaveTrade" or key == "skin" then ns:ApplyTravel() end
end)

-- After a profile change (switch, reset, copy, delete): a window whose
-- selected sheet doesn't exist in the profile goes back to All, with that
-- sheet's filters and search cleared (else everything is filtered out).
function ns:ReconcileSheets()
	for _, pair in ipairs({ { ns.ui, false, "main" }, { ns.uiBank, true, "bank" } }) do
		local st, bank = pair[1], pair[2]
		local name = st.sheet
		if name and name ~= "All" and not bank and ns.OPTIONAL_TABS and ns.OPTIONAL_TABS[name] then
			if not self:OptionalTabShown(name) then
				local v = ns.Window and ns.Window[pair[3]]
				st.sheet, st.filters, st.search = "All", ns.EmptyFilters(), ""
				if v and v.search then v.search:SetText("") end
			end
		elseif name and name ~= "All" and not ns.TAB_LABEL[name] then
			local found
			for _, s in ipairs((bank and ns.db.bankSheets or ns.db.sheets) or {}) do if s.n == name then found = s end end
			local v = ns.Window and ns.Window[pair[3]]
			if not found then
				st.sheet, st.filters, st.search = "All", ns.EmptyFilters(), ""
				if v and v.search then v.search:SetText("") end
			else
				-- Same name in this profile: its own filters and search, not the old profile's.
				st.filters = ns.CleanFilters(found.f)
				st.search = st.filters.text or ""
				if v and v.search then v.search:SetText(st.filters.text or "") end
			end
		end
	end
end

function ns:OnMainHidden()
	local W = Window
	ns.ui.owner = nil
	ns.ui.bagWindows, ns.ui.reagentWindow = nil, nil
	ns.ui.closedBags = {}
	if ns.ui.sheet == "Bank" and not ns.atBank then ns.ui.sheet = "All" end
	for _, v in pairs(W.bagViews) do v:Hide() end
	if ns.Drawer then ns.Drawer:Hide() end
	if ns.Popups then ns.Popups:HideAll() end
	ns:Fire("MAIN_HIDDEN")   -- (1.10.1-beta2) the bags closed, however they closed (Hooks.lua)
end

------------------------------------------------------------------------
-- Lanes, tabs, sheets
------------------------------------------------------------------------
local function reorder(list, from, to)
	local fi, ti = ns.IndexOf(list, from), ns.IndexOf(list, to)
	if not fi or not ti or fi == ti then return false end
	table.remove(list, fi)
	table.insert(list, ns.IndexOf(list, to) + (fi < ti and 1 or 0), from)
	return true
end
function ns:ReorderLane(from, to)
	-- Every gear set shares Gear Sets' one place in Section Order.
	if ns.GearSets then from, to = ns.GearSets.OrderId(from), ns.GearSets.OrderId(to) end
	if from == to then return end
	if reorder(ns.db.laneOrder, from, to) then Window.main.animate = true; ns:RefreshViews(true) end
end
-- (1.10.0-beta10) All Items' title dropped on another section's, with Sections: All: All Items goes to that section's
-- other side. Section Order also holds the sections All view doesn't show, and pinned sections are drawn ahead of the
-- others whatever their place, so moving All Items itself through the order would carry sections along that the
-- player never touched. Instead the sections on screen between the two change sides: they move to just past All
-- Items in Section Order, keeping their own order, and nothing else moves.
function ns:MoveAllItems(target, view)
	local ids = view and view.laneIds
	local order = ns.db and ns.db.laneOrder
	if type(ids) ~= "table" or type(order) ~= "table" or not ns.IndexOf(order, "~all") then return end
	local orderId = ns.GearSets and ns.GearSets.OrderId or function(id) return id end
	local a, t
	for i, id in ipairs(ids) do
		if id == "~all" and not a then a = i end
		if id == target and not t then t = i end
	end
	if not (a and t) or a == t then return end
	local passed, seen = {}, {}
	for i = math.min(a, t), math.max(a, t) do
		local id = orderId(ids[i])
		if i ~= a and id ~= "~all" and id ~= "" and not seen[id] and ns.IndexOf(order, id) then seen[id] = true; passed[#passed + 1] = id end
	end
	if #passed == 0 then return end
	for _, id in ipairs(passed) do table.remove(order, ns.IndexOf(order, id)) end
	local at = ns.IndexOf(order, "~all")
	-- they were above All Items: now right after it; they were below: now right before it
	for k, id in ipairs(passed) do table.insert(order, t < a and (at + k) or (at + k - 1), id) end
	Window.main.animate = true; ns:RefreshViews(true)
end
function ns:ReorderTab(from, to, view)
	local order = (view and view.isBank) and ns.db.bankTabOrder or ns.db.tabOrder
	if reorder(order, from, to) then ns:RefreshViews(true) end
end
-- Sheets belong to a window: the main window's live in db.sheets, the bank's in db.bankSheets.
function ns:SaveSheet(name, view)
	view = view or Window.main
	local list, order = view.isBank and ns.db.bankSheets or ns.db.sheets, view.isBank and ns.db.bankTabOrder or ns.db.tabOrder
	name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then return false, "Enter a tab name first." end
	if ns.TAB_LABEL[name] then return false, "That name is taken." end
	for _, s in ipairs(list) do if s.n == name then return false, "That name is taken." end end
	-- (1.10.0-beta4) saved the way an older version reads it, wherever the filters only use what it knows
	table.insert(list, { n = name, f = ns.UnfoldFilters(view.st.filters) })
	table.insert(order, name)
	-- (2.0.0-beta16, Shweep, of Save as Tab with the tabs hidden: "the saved tab waits until tabs are shown") the
	-- window goes to its new tab only when there are tabs to go to; hidden, it stays where it is, its filters as set
	if not ns.db.tabsHidden then view.st.sheet = name end
	ns:RefreshViews(true)
	return true
end
-- Rename and/or replace a sheet's filters with the window's current ones.
function ns:UpdateSheet(oldName, newName, view)
	view = view or Window.main
	local list, order = view.isBank and ns.db.bankSheets or ns.db.sheets, view.isBank and ns.db.bankTabOrder or ns.db.tabOrder
	newName = tostring(newName or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if newName == "" then return false, "Enter a tab name first." end
	if newName ~= oldName then
		if ns.TAB_LABEL[newName] then return false, "That name is taken." end
		for _, s in ipairs(list) do if s.n == newName then return false, "That name is taken." end end
	end
	for _, s in ipairs(list) do
		if s.n == oldName then
			s.n, s.f = newName, ns.UnfoldFilters(view.st.filters)
			local oi = ns.IndexOf(order, oldName); if oi then order[oi] = newName end
			local hidden = view.isBank and ns.db.bankHiddenTabs or ns.db.hiddenTabs
			local hi = ns.IndexOf(hidden, oldName); if hi then hidden[hi] = newName end
			-- Its remembered view (Sheets Remember Their View) moves with it.
			local prefs = ns.db.sheetPrefs and ns.db.sheetPrefs[view.isBank and "bank" or "bags"]
			if prefs and oldName ~= newName then prefs[newName], prefs[oldName] = prefs[oldName], nil end
			if view.st.sheet == oldName then view.st.sheet = newName end
			-- (1.10.0-beta5) sections set to show on this sheet follow its new name
			if ns.Sections and ns.Sections.SheetRenamed then ns.Sections:SheetRenamed(oldName, newName) end
			ns:RefreshViews(true)
			return true
		end
	end
	return false, "No tab named " .. oldName .. "."
end

function ns:DeleteSheet(name, view)
	view = view or Window.main
	local list, order = view.isBank and ns.db.bankSheets or ns.db.sheets, view.isBank and ns.db.bankTabOrder or ns.db.tabOrder
	for i, s in ipairs(list) do if s.n == name then table.remove(list, i) end end
	local ti = ns.IndexOf(order, name); if ti then table.remove(order, ti) end
	local hidden = view.isBank and ns.db.bankHiddenTabs or ns.db.hiddenTabs
	local hi = ns.IndexOf(hidden, name); if hi then table.remove(hidden, hi) end
	-- Forget its remembered view, so a new sheet with the same name starts fresh.
	local prefs = ns.db.sheetPrefs and ns.db.sheetPrefs[view.isBank and "bank" or "bags"]
	if prefs then prefs[name] = nil end
	if view.st.sheet == name then view.st.sheet = "All"; view.st.filters = ns.EmptyFilters(); if view.search then view.search:SetText("") end end
	-- (1.10.0-beta5) sections set to show on this sheet let go of it
	if ns.Sections and ns.Sections.SheetDeleted then ns.Sections:SheetDeleted(name) end
	ns:RefreshViews(true)
end

------------------------------------------------------------------------
-- Combat fade: alpha is not a protected property, so every window can dim
-- the moment combat starts and come back when it ends.
------------------------------------------------------------------------
local function combatFrames()
	local out = {}
	for _, v in pairs(ns.views) do out[#out + 1] = v.frame end
	if ns.Drawer and ns.Drawer.frame then out[#out + 1] = ns.Drawer.frame end
	if ns.Popups then
		if ns.Popups.filter then out[#out + 1] = ns.Popups.filter end
		if ns.Popups.chars then out[#out + 1] = ns.Popups.chars end
	end
	for _, f in ipairs(ns.combatWindows or {}) do out[#out + 1] = f end   -- (1.5.6) every other BagSmith window
	return out
end
-- An invisible shield over each window swallows clicks, drags and wheel
-- input during combat. It is BagSmith's own frame, so showing and hiding
-- it in combat is allowed, unlike touching the secure buttons beneath.
local function shieldFor(f)
	if not f.bsShield then
		local s = CreateFrame("Frame", nil, f)
		s:SetAllPoints(f)
		s:SetFrameLevel((f:GetFrameLevel() or 1) + 500)
		s:EnableMouse(true)
		s:EnableMouseWheel(true)
		s:SetScript("OnMouseWheel", function() end)
		s:Hide()
		f.bsShield = s
	end
	return f.bsShield
end

-- (1.6.0) Opacity, for the bag windows (views) and every other BagSmith window:
--   always       Background Opacity fades the bag windows' frame and background (ApplyBgOpacity); with Whole Window on,
--                it's their whole window instead (items, text and buttons too).
--   while moving Fade While Moving dims the bag windows (only) to Opacity While Moving while the character moves.
--   in combat    the combat fade dims every BagSmith window, helpers included (and can ignore clicks).
-- A fade never makes a window brighter than its normal opacity. (beta3: pointing at a window no longer brings it back
-- while moving: Shweep found it unhelpful; it comes back when the character stops.)
-- (2.2.0-beta4, Shweep: "a sub-setting to allow opacity to revert on mouse over while moving") Brighten on Mouseover, off
-- by default: while the character moves, the bag window the pointer is over shows at its normal opacity again, and fades
-- when the pointer leaves. A window is many frames, so its own OnEnter and OnLeave can't tell when the pointer is over
-- it; a small check (ns.HOVER_STEP seconds apart) asks the window, and runs only while the character moves with both
-- settings on (ns:FollowHover, below): standing still, nothing runs.
ns.HOVER_STEP = 0.1
local function hoverWanted(inCombat)
	local db = ns.db
	if not db then return false end
	-- (2.4.1, Shweep: "can we also add a mouseover for the combat as a new setting") in combat, Brighten on Mouseover
	-- under Fade in Combat: every window that fades in combat, helpers too
	if inCombat then return (db.combatFade and db.combatHover) and true or false end
	return (db.fadeMoving and db.movingHover and ns.moving) and true or false
end
local function pointedAt(f)
	if not (f.IsShown and f:IsShown()) then return false end
	-- (2.5.0-beta4) a window with the controller's focus counts as pointed at
	if ns.Controller and ns.Controller.HasFocus and ns.Controller:HasFocus(f) then return true end
	return (f.IsMouseOver and f:IsMouseOver()) and true or false
end
function ns:ApplyCombatFade(inCombat)
	local db = ns.db
	local fade = inCombat and db.combatFade
	-- (2.4.1, Shweep: "Can't they work independently from each other?") Prevent Accidental Clicks in Combat works on its
	-- own, faded or not (before, only while faded: with the fade off its box sat greyed and ticked, doing nothing)
	local lock = inCombat and db.combatLock
	local moving = not inCombat and ns.moving and db.fadeMoving and true or false
	local hover = hoverWanted(inCombat)
	local whole = db.bgWhole and (tonumber(db.bgOpacity) or 1) or 1
	for _, f in ipairs(combatFrames()) do
		if not f.bsSoftClosed then   -- (1.5.6) a window closed as far as the player can tell stays that way
			local base = f.view and whole or 1
			local a = base
			f.bsHoverBright = nil
			if fade then
				if hover and pointedAt(f) then f.bsHoverBright = true   -- (2.4.1) pointed at in combat: its normal opacity
				else a = math.min(base, db.combatAlpha or 1) end
			elseif moving and f.view then
				if hover and pointedAt(f) then f.bsHoverBright = true   -- (2.2.0-beta4) pointed at: its normal opacity
				else a = math.min(base, db.movingAlpha or 0.5) end
			end
			f:SetAlpha(a)
			shieldFor(f):SetShown(lock and true or false)
		end
	end
	ns.combatFaded = fade or false
	ns:FollowHover(inCombat)
end
-- (2.2.0-beta4) The check for Brighten on Mouseover: on while it's wanted, off otherwise. Each step it looks for a bag
-- window whose pointed-at state changed since the fade was applied, and applies it again only then.
local hoverFrame
local function hoverStep(self, elapsed)
	self.wait = (self.wait or 0) - (elapsed or 0)
	if self.wait > 0 then return end
	self.wait = ns.HOVER_STEP
	-- (2.4.1) a fight as the fade has it (from the game's combat events: PLAYER_REGEN_DISABLED comes just before the lock)
	local inCombat = ns.fightFaded or (InCombatLockdown and InCombatLockdown()) or false
	if not hoverWanted(inCombat) then self:SetScript("OnUpdate", nil); return end
	-- (2.4.1) in combat, every window that fades then; moving, the bag windows
	if inCombat then
		for _, f in ipairs(combatFrames()) do
			if f and not f.bsSoftClosed and pointedAt(f) ~= (f.bsHoverBright or false) then ns:ApplyCombatFade(inCombat); return end
		end
		return
	end
	for _, v in pairs(ns.views or {}) do
		local f = v.frame
		if f and not f.bsSoftClosed and pointedAt(f) ~= (f.bsHoverBright or false) then ns:ApplyCombatFade(inCombat); return end
	end
end
function ns:FollowHover(inCombat)
	if not hoverWanted(inCombat) then
		if hoverFrame then hoverFrame:SetScript("OnUpdate", nil) end
		return
	end
	hoverFrame = hoverFrame or CreateFrame("Frame")
	if not hoverFrame:GetScript("OnUpdate") then hoverFrame.wait = ns.HOVER_STEP; hoverFrame:SetScript("OnUpdate", hoverStep) end
end
function ns:HoverFollowing() return (hoverFrame and hoverFrame:GetScript("OnUpdate")) and true or false end   -- (for the tests)
-- (1.6.0) Background Opacity: the bag windows' frame and background only (with Whole Window on, they stay full and the
-- whole window fades instead, in ApplyCombatFade). Modern: the backdrop's own colours. Classic: the game frame's background
-- pieces and BagSmith's own layers over them (the stone tile, the shade, the corner filigree: beta3, Shweep found Classic
-- unchanged because only the pieces underneath were faded); the portrait, title and buttons are untouched.
-- Each layer keeps its own designed opacity (Classic's corner filigree is drawn at 40%): Background Opacity scales from it,
-- so at 100% the window looks exactly as before.
local function scaleAlpha(r, a)
	if not (r and r.SetAlpha) then return end
	if r.bsBaseAlpha == nil then r.bsBaseAlpha = (r.GetAlpha and r:GetAlpha()) or 1 end
	r:SetAlpha(r.bsBaseAlpha * a)
end
function ns:ApplyBgOpacity()
	local db = ns.db or {}
	local a = db.bgWhole and 1 or ((tonumber(db.bgOpacity)) or 1)
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	for _, v in pairs(ns.views or {}) do
		local f = v.frame
		if classic then
			local ch = v.classicChrome
			if ch then for _, k in ipairs({ "Bg", "TopTileStreaks", "NineSlice" }) do scaleAlpha(ch[k], a) end end
			for _, k in ipairs({ "classicStone", "classicTile", "classicShade" }) do scaleAlpha(v[k], a) end
			for _, r in ipairs(v.classicCorners or {}) do scaleAlpha(r, a) end
		elseif f and f.SetBackdropColor and ns.Skins and ns.Skins.Current then
			local s = ns.Skins:Current()
			f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], (s.bg[4] or 1) * a)
			f:SetBackdropBorderColor(s.border[1], s.border[2], s.border[3], (s.border[4] or 1) * a)
		end
	end
end
-- the movement events (checked natively: PLAYER_STARTED_MOVING exists on this client); registered defensively
pcall(ns.On, ns, "PLAYER_STARTED_MOVING", function() ns.moving = true; ns:ApplyCombatFade(InCombatLockdown()) end)
pcall(ns.On, ns, "PLAYER_STOPPED_MOVING", function() ns.moving = false; ns:ApplyCombatFade(InCombatLockdown()) end)
-- (1.5.6) Every BagSmith window fades in combat like the bags window (Shweep). Windows outside the bag windows register
-- here when they're built: their click shield is made then (before any combat: a protected window's parts are best made
-- outside it), and a window opened during combat fades at once.
ns.combatWindows = ns.combatWindows or {}
function ns:CombatWindow(f)
	if not f or f.bsCombatWindow then return end
	f.bsCombatWindow = true
	ns.combatWindows[#ns.combatWindows + 1] = f
	shieldFor(f)
	f:HookScript("OnShow", function() if InCombatLockdown() and not f.bsSoftClosed then ns:ApplyCombatFade(true) end end)
end
ns:OnSignal("COMBAT_STARTED", function()
	ns.fightFaded = true   -- (2.4.1) for Brighten on Mouseover's check in a fight
	ns:ApplyCombatFade(true)
	-- (2.4.1) faded, or not taking the pointer (Prevent Accidental Clicks now works on its own): a tooltip of theirs goes
	if (ns.db.combatFade or ns.db.combatLock) and GameTooltip:IsShown() then
		local owner = GameTooltip:GetOwner()
		local f = owner
		while f do
			if f.view or f == ns.Drawer.frame or f == ns.Popups.filter then GameTooltip:Hide(); break end
			f = f.GetParent and f:GetParent()
		end
	end
end)
ns:OnSignal("COMBAT_ENDED", function() ns.fightFaded = false; ns:ApplyCombatFade(false) end)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key == nil or key == "combatFade" or key == "combatAlpha" or key == "combatLock" or key == "fadeMoving" or key == "movingAlpha"
		or key == "movingHover" or key == "combatHover" or key == "bgOpacity" or key == "bgWhole" then ns:ApplyCombatFade(InCombatLockdown()) end
	-- (1.6.0) Background Opacity, now and after a skin change re-dresses the windows
	if key == nil or key == "bgOpacity" or key == "bgWhole" then ns:ApplyBgOpacity() end
	if key == "skin" and ns.NextFrame then ns:NextFrame("bgOpacity:skin", function() ns:ApplyBgOpacity() end) end
end)

------------------------------------------------------------------------
-- Public toggles used by hooks, slash and minimap
------------------------------------------------------------------------
function Window:Show() self.main:Show() end
function Window:Hide() self.main:Hide() end
function Window:Toggle() self.main:Toggle() end
function Window:IsShown() return self.main and self.main:IsShown() end

------------------------------------------------------------------------
-- Wiring
------------------------------------------------------------------------
ns:OnSignal("ADDON_READY", function() Window:Create() end)

local initialized = false
ns:On("PLAYER_ENTERING_WORLD", function(isInitialLogin)
	if initialized then return end
	initialized = true
	ns.loginTime = time()
	Window:Create()
	ns.Buttons:Create(Window.main.child)
	ns:Scan()
	-- The Recent section's session starts here, after the first scan (a
	-- /reload keeps the session that's already running).
	ns:StartRecentSession(isInitialLogin)
	Window.main.frame:Show()
	C_Timer.After(0, function()
		Window.main.frame:Hide()
		ns.ready = true
		if not ns.db.quiet then
			ns:Print("v%s loaded. %d items in %d bags, %d buttons ready. Press B or type /bs.",
				ns.version, #ns.items, #ns.BAGS, #ns.Buttons.all)
			-- (2.3.0-beta1, the plain-words pass, batch 2 #8)
			ns:Print("Type |cfffac775/bs quiet|r to stop showing this line.")
		end
	end)
end)

ns:OnSignal("ITEMS_CHANGED", function() ns:RefreshViews(nil, "items") end)
-- Money and currency changes only touch footers; no relayout.
local function refreshFooters()
	for _, v in pairs(ns.views) do if v:IsShown() and v.big then v:UpdateFooter() end end
	if ns.Drawer and ns.Drawer.frame and ns.Drawer.frame:IsShown() then ns.Drawer:Refresh() end
end
ns:OnSignal("CURRENCY_CHANGED", refreshFooters)
ns:OnSignal("MONEY_CHANGED", refreshFooters)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if not Window.main then return end
	if key == nil or key == "scale" or key == "sizeMode" or key == "fixW" or key == "fixH" or key == "maxW" or key == "maxH" or key == "globalResize" or key == "point"
		or key == "bagCols" or key == "bagScale" or key == "bagMaxH" or key == "iconSize"
		or key == "autoWidth" or key == "autoHeight" or key == "iconsAcross" then   -- (2.3.0-beta2) Fit to Items' Auto Width and Auto Height
		-- A profile change: small windows go to that profile's saved spots.
		if key == nil then
			-- Windows with a saved spot in this profile go there; others stay where they are.
			for _, v in pairs(ns.views) do
				if v.kind == "bag" and v.opts and v.opts.bags and ns.db.bagPoints[tostring(v.opts.bags[1])] then v.positioned = false end
			end
		end
		for _, v in pairs(ns.views) do v:ApplySize() end
		-- Once the client has applied the new scale or size: each window's
		-- canvas laid out again (see View:RefreshCanvas), next frame and a
		-- moment later with one more rebuild.
		if key ~= "point" then
			local why = key or "profile"
			ns:NextFrame("canvas", function()
				for _, v in pairs(ns.views) do if v.frame:IsShown() then v:RefreshCanvas(why) end end
			end)
			C_Timer.After(0.2, function()
				for _, v in pairs(ns.views) do
					if v.frame:IsShown() then v:RefreshCanvas(why); ns:Guard("Refresh " .. (v.name or "window"), v.Refresh, v, true, "canvas") end
				end
			end)
		end
	end
	ns:RefreshViews(true)
end)
-- (1.6.0-beta7, the beta6 audit's R3) which columns are shown or may be set aside, or whether AH Price can show: the
-- bags and bank windows' narrowest width follows (View.MinWidthFor)
local MINW_KEYS = { cols = true, colAside = true, bankCols = true, bankColAside = true, footerTextScale = true, fontName = true }   -- (beta8) the footer's text too
local function minWidths() for _, v in pairs(ns.views) do if v.big then v:ApplyMinWidth() end end end
ns:OnSignal("SETTINGS_CHANGED", function(key) if MINW_KEYS[key] then minWidths() end end)
ns:OnSignal("PRICE_SOURCE_CHANGED", minWidths)
-- At a banker the dedicated bank window opens beside the main window.
ns:OnSignal("BANK_OPENED", function()
	if ns.Bank and ns.Bank:Replacing() then Window.bank:Show() end
	local wasShut = not Window.main:IsShown()
	-- (1.11.0-beta2) Auto-Open at the Bank: off, the bank's own window opens and the bags stay as they are
	local opens = ns.db.autoOpenBank ~= false
	if opens then Window.main:Show() end
	-- (1.10.1-beta2) open for the bank: the game's own bag calls in this frame are not presses of the bag key
	if ns.Hooks and ns.Hooks.OpenedFor then ns.Hooks.OpenedFor(wasShut, opens) end
end)
ns:OnSignal("BANK_CLOSED", function()
	-- (2.6.0-beta7, found on the way through the self-audit; not new in 2.6) The bank window holds a secure button, so the
	-- game protects it in combat and refuses to hide it there: walking away from the bank in a fight left it open, with
	-- "Interface action failed". There it closes when the fight ends, unless you're back at the bank by then.
	local bank = Window.bank
	ns:SafelyIf(bank:CombatLocked(), "bankClosed", function() if not ns.atBank then bank:Hide() end end)
	ns.ui.bankBagWindows = false
	ns.ui.closedBankBags = {}
	ns:ApplyLayout()
end)
-- Flipping "Replace the bank window" while at a banker swaps windows live.
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if (key == nil or key == "replaceBank") and ns.atBank then
		if ns.Bank:Replacing() then Window.bank:Show() else Window.bank.frame:Hide() end
	end
end)

------------------------------------------------------------------------
-- The game's loot window stays in front of BagSmith's windows (2.7.0-beta2)
------------------------------------------------------------------------
-- (Shweep: "can we make sure the loot window is always on top of Bagsmith so if its placement happens to be in the same
-- rough area of screen as bagsmtih it will show up in plain view (if auto loot is off)")
-- Read in the game's own UI code: its loot window is on the same layer as BagSmith's bags, bank and Currency Drawer
-- (HIGH), and like them comes to the front when clicked. The game brings it forward itself only when it opens at the
-- pointer ('Open Loot Window at Mouse', or the Controller UI); at its own fixed place nothing does, and a click in
-- BagSmith's bags leaves them over it. So while loot is open (LOOT_OPENED to LOOT_CLOSED) BagSmith looks a few times a
-- second, and when one of its own windows on that layer has come in front of the loot window it brings the loot window
-- forward again: one call on the game's frame, Raise, the one the game makes itself. Nothing is written on that frame
-- and none of its code is hooked or replaced. The game's loot window is not a protected frame; were it ever one, it is
-- left alone in combat. BagSmith's own dialogs (Settings, a menu) are on a higher layer, as the game's dialogs are, and
-- still open over it.
local LootFront = { EVERY = 0.1 }
ns.LootFront = LootFront
-- the game's loot window, if this client has one that can be asked
function LootFront:Frame()
	local f = rawget(_G, "LootFrame")
	if type(f) ~= "table" or type(f.IsShown) ~= "function" or type(f.Raise) ~= "function"
		or type(f.GetFrameLevel) ~= "function" or type(f.GetFrameStrata) ~= "function" then return nil end
	return f
end
-- BagSmith's windows that share its layer: the bags, the bank, a bag's own window, the Currency Drawer
function LootFront:Windows()
	local out = {}
	for _, v in pairs(ns.views or {}) do if v.frame then out[#out + 1] = v.frame end end
	local D = ns.Drawer and ns.Drawer.frame
	if D then out[#out + 1] = D end
	return out
end
-- The highest of BagSmith's windows showing on the loot window's layer, or nil when none is in front of it
function LootFront:InFront(loot)
	local okS, strata = pcall(loot.GetFrameStrata, loot)
	local okL, level = pcall(loot.GetFrameLevel, loot)
	if not (okS and okL and strata and type(level) == "number") then return nil end
	local top
	for _, f in ipairs(self:Windows()) do
		if f:IsShown() and f:GetFrameStrata() == strata then
			local l = f:GetFrameLevel() or 0
			if l >= level and (top == nil or l > top) then top = l end
		end
	end
	return top, level
end
-- One look: true when the loot window was brought forward
function LootFront:Check()
	local loot = self:Frame()
	if not loot then return false end
	local ok, shown = pcall(loot.IsShown, loot)
	if not (ok and shown) then self.tried = nil; return false end
	local top, level = self:InFront(loot)
	if not top then self.tried = nil; return false end
	-- a raise that changed nothing the last time (a client whose loot window can't be brought forward): not again and
	-- again, until something moves
	local now = level .. ":" .. top
	if self.tried == now then return false end
	if InCombatLockdown() and type(loot.IsProtected) == "function" then
		local okP, protected = pcall(loot.IsProtected, loot)
		if not okP or protected then return false end
	end
	pcall(loot.Raise, loot)
	local okL, after = pcall(loot.GetFrameLevel, loot)
	self.tried = (okL and after or level) .. ":" .. top
	ns:Debug("the loot window brought in front of BagSmith's windows")
	return true
end
------------------------------------------------------------------------
-- Any other loot window, in front of BagSmith's windows too (2.7.0-beta6; beta5's way is gone)
------------------------------------------------------------------------
-- (Shweep on beta5 in the game: "FlareUI Loot window is still behind the Bag window"; "games is still working fine and
-- coming up in front"; "and again ideally want any loot window to show above") beta5 brought another addon's loot
-- window forward with its own Raise and, at need, set its level. In the game FlareUI's stayed behind the bags all the
-- same, for a reason that can't be read from here. So nothing is done to another addon's window any more: BagSmith
-- steps its OWN windows back instead, which it can always do.
-- While loot is open in a window that isn't the game's own, BagSmith's windows on the bags' layer (HIGH: the bags, the
-- bank, a bag's own window, the Currency Drawer) go down one layer (MEDIUM), to the front of that layer, and come back
-- to their own layer and level when loot closes. Anything on the bags' layer or above is then in front of them,
-- whatever its level is and whatever its addon does with it. FlareUI's loot window is on that layer (his game said
-- so: "FlareUI_LootWindow HIGH 1 false").
--   when   at once, when a loot window known by name (LootFront.KNOWN: a name a tester read in the game, never
--          another addon's code) or found by its name (a window right under UIParent with "loot" in its name that
--          another addon made; the game says who made a named frame, issecurevariable) is on the screen; otherwise
--          once loot has been open for a moment (LootFront.STEP_AFTER) with the game's own loot window nowhere to be
--          seen. Loot taken at once (auto loot) is over before that, and nothing moves; while the game says it is
--          taking the loot by itself the moment is a longer one (LootFront.STEP_AFTER_AUTO), so a slow auto loot
--          moves nothing either, and only loot left open (full bags) does.
--   where  one layer down, to the front of it (so the bags stay over the game's bars and frames there). A loot window
--          found by name that is itself on a lower layer than the bags' takes them one layer under its own.
--   never  while the game's own loot window is the one showing (it is brought forward as before: LootFront:Check);
--          never a window the game protects while in combat (it waits, and is put back once combat is over).
-- Nothing of another addon's is called, set, hooked or raised: its window is only asked whether it shows and which
-- layer it is on.
LootFront.KNOWN = { "FlareUI_LootWindow" }
LootFront.WORD = "loot"
LootFront.STEP_AFTER = 0.2             -- seconds of loot open, with no loot window of the game's to be seen, before the bags step back
LootFront.STEP_AFTER_AUTO = 1          -- the same while the game is taking the loot by itself (auto loot): only if it is still open then (bags full)
LootFront.RESCAN = { [5] = true, [10] = true, [20] = true }   -- looks while loot is open at which it searches again (a window made late)
LootFront.LAYERS = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local LAYER_AT = {}
for at, name in ipairs(LootFront.LAYERS) do LAYER_AT[name] = at end
LootFront.STEP_TO = LAYER_AT.MEDIUM    -- where the bags go when nothing says otherwise: one under their own
-- all that is ever asked of another addon's window
local function askable(f)
	return type(f) == "table" and type(f.IsShown) == "function" and type(f.GetFrameStrata) == "function"
end
-- Whether another addon made the frame of this name: true, false (the game's, or BagSmith's), nil (the client can't say)
function LootFront:MadeByAddon(name)
	local says = rawget(_G, "issecurevariable")
	if type(says) ~= "function" then return nil end
	local ok, secure, by = pcall(says, name)
	if not ok then return nil end
	if secure then return false end
	return by ~= ADDON
end
-- The other loot windows there may be: the named ones, and those found by their name. Kept for as long as loot is open.
function LootFront:Scan()
	local found = self.others or {}
	local game = rawget(_G, "LootFrame")
	for _, name in ipairs(LootFront.KNOWN) do
		local f = rawget(_G, name)
		if askable(f) and f ~= game and not found[f] then found[f] = "known" end
	end
	if UIParent and type(UIParent.GetChildren) == "function" and type(rawget(_G, "issecurevariable")) == "function" then
		for _, c in ipairs({ UIParent:GetChildren() }) do
			if not found[c] and c ~= game then
				local ok, name = pcall(function()
					if c.IsForbidden and c:IsForbidden() then return nil end
					local nm = c.GetName and c:GetName()
					if type(nm) ~= "string" or not nm:lower():find(LootFront.WORD, 1, true) then return nil end
					if nm:find("^" .. ADDON) or rawget(_G, nm) ~= c then return nil end
					return nm
				end)
				if ok and name and askable(c) and self:MadeByAddon(name) == true then found[c] = "named" end
			end
		end
	end
	self.others = found
	return found
end
-- One of them on the screen now: the lowest layer any of them is on (a place in LootFront.LAYERS), or nil when none shows
function LootFront:OtherShown()
	local low
	for f in pairs(self.others or {}) do
		local ok, at = pcall(function()
			if not f:IsShown() then return nil end
			if f.IsVisible and not f:IsVisible() then return nil end
			return LAYER_AT[f:GetFrameStrata()]
		end)
		if ok and at and (low == nil or at < low) then low = at end
	end
	return low
end
-- The game's own loot window, where the player can see it (an addon that shows the loot itself puts it away, or leaves
-- it shown and unseen)
function LootFront:GameSeen()
	local loot = self:Frame()
	if not loot then return false end
	local ok, yes = pcall(function()
		if not loot:IsShown() then return false end
		if loot.IsVisible and not loot:IsVisible() then return false end
		if loot.GetEffectiveAlpha and (loot:GetEffectiveAlpha() or 1) < 0.05 then return false end
		return true
	end)
	return (ok and yes) and true or false
end
-- A window of BagSmith's may be moved between layers now: always out of combat; in combat only one the game doesn't protect
function LootFront:CanMove(w)
	if not InCombatLockdown() then return true end
	if type(w.IsProtected) ~= "function" then return false end
	local ok, protected = pcall(w.IsProtected, w)
	return (ok and not protected) and true or false
end
-- The gamepad's glow and trigger pictures are on their window's layer: they follow it (Core/Controller.lua)
function LootFront:FocusArt(w)
	local C, view = ns.Controller, w.view
	if C and C.RaiseFocusArt and view and view.ctlSetup then pcall(C.RaiseFocusArt, C, view) end
end
-- BagSmith's windows showing above layer `to` go down to it, to the front of it, in their own order; each one's own
-- layer and level are remembered. True when one moved.
function LootFront:StepBack(to)
	local list = {}
	for _, w in ipairs(self:Windows()) do
		local at = w:IsShown() and LAYER_AT[w:GetFrameStrata()] or nil
		if at and at > to then list[#list + 1] = w end
	end
	if #list == 0 then return false end
	table.sort(list, function(a, b) return (a:GetFrameLevel() or 0) < (b:GetFrameLevel() or 0) end)
	self.stepped = self.stepped or {}
	local did = false
	for _, w in ipairs(list) do
		if self:CanMove(w) then
			if not self.stepped[w] then self.stepped[w] = { strata = w:GetFrameStrata(), level = w:GetFrameLevel() } end
			w:SetFrameStrata(LootFront.LAYERS[to])
			if type(w.Raise) == "function" then w:Raise() end
			self:FocusArt(w)
			did = true
		end
	end
	if did then ns:Debug("loot is open in another window: BagSmith's windows step back a layer (%s)", LootFront.LAYERS[to]) end
	return did
end
-- Loot closed: each window back on its own layer, at its own level. One the game protects waits for combat's end.
function LootFront:StepForward()
	local stepped = self.stepped
	if not stepped then return false end
	local left = false
	for w, was in pairs(stepped) do
		if self:CanMove(w) then
			w:SetFrameStrata(was.strata)
			if type(was.level) == "number" and type(w.SetFrameLevel) == "function" then w:SetFrameLevel(was.level) end
			self:FocusArt(w)
			stepped[w] = nil
		else
			left = true
		end
	end
	if not left then self.stepped = nil end
	return true
end
-- One look for a loot window that isn't the game's: true when BagSmith's windows stepped back
function LootFront:LookOthers()
	if self:GameSeen() then return false end   -- the game's own has the loot: brought forward as ever (Check)
	local low = self:OtherShown()
	local to
	if low then
		if low <= LAYER_AT.HIGH and low > 1 then to = low - 1 end   -- (one on a layer above the bags' is in front already)
	elseif (self.looks or 0) * LootFront.EVERY >= (self.auto and LootFront.STEP_AFTER_AUTO or LootFront.STEP_AFTER) - 0.001 then
		to = LootFront.STEP_TO
	end
	if not to then return false end
	return self:StepBack(to)
end
-- Looking while loot is open, and not otherwise
function LootFront:Watch(on)
	if on then
		if not self.ticker then self.ticker = CreateFrame("Frame") end
		self.since, self.tried = 0, nil
		self.looks, self.others = 0, nil   -- (2.7.0-beta5)
		self.ticker:SetScript("OnUpdate", function(_, elapsed)
			self.since = (self.since or 0) + (elapsed or 0)
			if self.since < LootFront.EVERY then return end
			self.since = 0
			self:Check()
			-- (2.7.0-beta6) a loot window that isn't the game's; one made a moment after loot opened is searched for again
			self.looks = (self.looks or 0) + 1
			if LootFront.RESCAN[self.looks] then self:Scan() end
			self:LookOthers()
		end)
		self.watching = true
	else
		if self.ticker then self.ticker:SetScript("OnUpdate", nil) end
		self.watching, self.tried = false, nil
		self.others = nil
		self:StepForward()   -- (2.7.0-beta6) BagSmith's windows back on their own layer
	end
end
ns:On("LOOT_OPENED", function(autoLoot)
	LootFront:Watch(true)
	LootFront.auto = (autoLoot == true or autoLoot == 1) and true or false   -- (2.7.0-beta6) the game's own word that it is auto looting
	LootFront:Scan()
	-- (once the game, or another addon, has put its window up)
	C_Timer.After(0, function() if LootFront.watching then LootFront:Check(); LootFront:Scan(); LootFront:LookOthers() end end)
end)
ns:On("LOOT_CLOSED", function() LootFront:Watch(false) end)
-- a window that couldn't be put back in combat is put back when it ends (unless loot is open again)
ns:OnSignal("COMBAT_ENDED", function() if LootFront.stepped and not LootFront.watching then LootFront:StepForward() end end)
