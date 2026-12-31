--[[
	BagSmith - Core/TabIcons.lua (2.0.0-beta2)
	An icon for each tab (Shweep, 29 Nov: "Want to allow you to optionally set an icon for each tab (pull from same
	library as a macro can)"), and what the icon picker has to choose from.

	Where an icon is kept. One of BagSmith's own tabs (All, Gear, ...): ns.db.tabIcons[tab]. A sheet of the player's
	own: on its record, i (ns.db.sheets or ns.db.bankSheets), so it follows a rename and goes with the sheet. An icon
	is the game's file number for it. A tab with none chosen shows its default (Shweep's, below), and a sheet with
	none shows the game's question mark.

	What the picker offers, without a list of icon names (the game gives numbers, not names; checked on Forever):
	  Suggested   the icons of the items that sheet shows now, the ones picked lately, BagSmith's own tabs' icons
	  By Kind     the game's own item table read live: every item's icon and kind come at once, with no name
	  Search      spell names (every spell's name and icon come at once), the names of items BagSmith has seen on
	              any character, an icon's number, a pasted icon name or Wowhead link (2.0.0-beta3: a link to an
	              item's or a spell's page too, which gives that item's or that spell's icon)
	  All Icons   the whole library the macro window offers
	The item and spell tables are read a slice a frame, the first time they are wanted, and kept for the session.
	Every call into the game here is guarded: a function this client lacks leaves that part empty, never an error.
--]]
local ADDON, ns = ...
ns.filesRead = ns.filesRead or {}; ns.filesRead["Core/TabIcons.lua"] = true   -- (2.0.0-beta17) this file was read: Core/Init.lua's load check
local L = ns.L
local T = {}
ns.TabIcons = T

T.FALLBACK = 134400   -- the game's question mark (Shweep, 29 Nov: "icon id: 134400")
-- BagSmith's own tabs' icons, Shweep's (29 Nov)
T.DEFAULTS = { All = 133652, Recent = 134376, Gear = 132686, Consumables = 3615514, TradeGoods = 4624660, Quest = 134331, Junk = 133788, GearSets = 1398087, Bank = 901746 }
T.RECENT_MAX = 12
T.recent = {}   -- picked this session, newest first

local function sheetRecord(id, view)
	local list = (view and view.isBank) and ns.db.bankSheets or ns.db.sheets
	for _, s in ipairs(list or {}) do if s.n == id then return s end end
end

-- The icon chosen for a tab, or nil when it shows its default.
function T:Chosen(id, view)
	if ns.TAB_LABEL[id] then
		local v = ns.db.tabIcons and ns.db.tabIcons[id]
		return ns.IconOK(v) and v or nil
	end
	local s = sheetRecord(id, view)
	return s and ns.IconOK(s.i) and s.i or nil
end
-- (2.0.0-beta23, the beta22 audit's BS20-03) Where a tab's icon would be saved, as a token to compare later: the
-- profile's settings, and the tab's own record (a tab you saved) or the table built-in tabs' icons are kept in. A
-- profile switch, a part swapped in for this character, or a tab deleted and made again under its name gives another.
function T:Target(id, view)
	if ns.TAB_LABEL[id] then return { db = ns.db, builtin = true, icons = ns.db.tabIcons or false } end
	return { db = ns.db, record = sheetRecord(id, view) or false }
end
function T:SameTarget(a, id, view)
	local b = self:Target(id, view)
	if not (a and b.db == a.db and b.builtin == a.builtin) then return false end
	if b.builtin then return b.icons == a.icons end
	return b.record ~= false and b.record == a.record
end
-- The icon a tab shows.
function T:Default(id) return T.DEFAULTS[id] or T.FALLBACK end
function T:For(id, view) return self:Chosen(id, view) or self:Default(id) end

-- Choose a tab's icon; nil puts it back to its default. Returns true, or false and why.
function T:Set(id, icon, view)
	if icon ~= nil and not ns.IconOK(icon) then return false, L["That isn't an icon."] end
	if ns.TAB_LABEL[id] then
		ns.db.tabIcons = ns.db.tabIcons or {}
		ns.db.tabIcons[id] = icon
	else
		local s = sheetRecord(id, view)
		if not s then return false, L["No tab named %s."]:format(tostring(id)) end
		s.i = icon
	end
	if icon then
		for i = #T.recent, 1, -1 do if T.recent[i] == icon then table.remove(T.recent, i) end end
		table.insert(T.recent, 1, icon)
		while #T.recent > T.RECENT_MAX do table.remove(T.recent) end
	end
	ns:Fire("SETTINGS_CHANGED", "tabIcons")   -- (the windows redraw on any settings change: Frames/Window.lua)
	return true
end

------------------------------------------------------------------------
-- Suggested
------------------------------------------------------------------------
local function add(list, seen, icon, name)
	if not ns.IconOK(icon) then return end
	local at = seen[icon]
	if at then
		if name and name ~= "" and not list[at].names[name] and list[at].count < 4 then list[at].names[name] = true; list[at].count = list[at].count + 1 end
		return
	end
	list[#list + 1] = { icon = icon, names = {}, count = 0 }
	seen[icon] = #list
	if name and name ~= "" then list[#list].names[name] = true; list[#list].count = 1 end
end
T.Add = add

-- { { icon, names = { [name] = true } }, ... }: the tab's own first, then what its sheet shows now, then the ones
-- picked lately, then BagSmith's own tabs'.
function T:Suggested(id, view)
	local list, seen = {}, {}
	add(list, seen, self:For(id, view), ns.TAB_LABEL[id] or id)
	if view and view.SheetItems then
		local ok, items = pcall(view.SheetItems, view, id)
		for _, r in ipairs(ok and items or {}) do add(list, seen, r.icon, r.name) end
	end
	for _, icon in ipairs(T.recent) do add(list, seen, icon) end
	for _, tab in ipairs(ns.BASE_TABS) do add(list, seen, T.DEFAULTS[tab], ns.TAB_LABEL[tab]) end
	add(list, seen, T.FALLBACK)
	return list
end

------------------------------------------------------------------------
-- The game's item and spell tables, read a slice a frame
------------------------------------------------------------------------
-- Forever's numbers are sparse and run high (Shweep's client, 29 Nov: 30,994 items up to 291,874 and 17,090 spells up
-- to 399,986, both just under the ceilings those two counts used), so a pass does not stop at a fixed number: it runs
-- on until GAP numbers in a row have answered nothing, and never past CEILING.
-- A frame's share of a pass is measured, not guessed: SLICE numbers at a time until BUDGET milliseconds of the frame
-- are spent (the game's own stopwatch, debugprofilestop). On a client without that stopwatch, NO_CLOCK_SLICES a frame.
T.SLICE, T.GAP, T.CEILING = 1000, 100000, 3000000
T.BUDGET, T.NO_CLOCK_SLICES = 6, 4
local itemScan, spellScan   -- (the two passes, made on first use below)
-- can: whether this client has the function the pass reads with (a pass with nothing to read ends at once, empty)
local function newScan(read, can)
	return { read = read, can = can, at = 0, last = 0, done = false, running = false }
end
-- (2.0.0-beta24, the beta23 re-audit's BS20-05 residual) A number the game errors on stops the pass there, as far as
-- it got and marked failed: the pass does not count as whole, and the picker says so. It is tried again from that
-- number only when the player asks again (T:RetryScans, from the picker). Until beta24 an error ended the pass as if
-- it were whole, and nothing after that number was ever read.
local function step(scan, slice)
	local stop = math.min(scan.at + slice, T.CEILING)
	for id = scan.at + 1, stop do
		local ok, found = pcall(scan.read, id)
		if not ok then scan.at = id - 1; scan.failed = true; return end
		if found then scan.last = id end
		if id - scan.last >= T.GAP then scan.at = id; scan.done = true; return end
	end
	scan.at = stop
	if stop >= T.CEILING then scan.done = true end
end
-- (2.0.0-beta23, the beta22 audit's BS20-05) The passes pause when the picker closes (T:PauseScans) and pick up where
-- they were the next time something asks for them; they ran on in the background until they ended.
T.paused = false
function T:PauseScans() T.paused = true end
local function run(scan, whenDone)
	T.paused = false
	if not scan.done and not scan.running and scan.can and not scan.can() then scan.done = true end
	if scan.done or scan.failed then if whenDone then whenDone() end return end   -- (beta24) a failed pass waits for a retry
	scan.waiting = scan.waiting or {}
	if whenDone then scan.waiting[#scan.waiting + 1] = whenDone end
	if scan.running then return end
	scan.running = true
	local function tick()
		if T.paused then scan.running = false; return end   -- (beta23) kept as far as it got, and what waits for it
		local clock = type(debugprofilestop) == "function" and debugprofilestop or nil
		local okClock, t0 = pcall(function() return clock and clock() end)
		if not okClock or type(t0) ~= "number" then clock, t0 = nil, nil end
		local slices = 0
		repeat
			local ok = pcall(step, scan, T.SLICE)
			if not ok then scan.failed = true end   -- (beta24: failed, not whole; only step's own sums are left here)
			slices = slices + 1
			local spent = clock and (clock() - t0) or nil
		until scan.done or scan.failed or (spent and spent >= T.BUDGET) or (not spent and slices >= T.NO_CLOCK_SLICES)
		if scan.done or scan.failed then
			scan.running = false
			local w = scan.waiting; scan.waiting = nil
			for _, fn in ipairs(w or {}) do pcall(fn) end
		elseif C_Timer and C_Timer.After then
			C_Timer.After(0, tick)
		else
			tick()
		end
		if T.onProgress then pcall(T.onProgress) end
	end
	tick()
end
-- (beta24) A failed pass is tried again from where it stopped. Says whether one was.
function T:RetryScans()
	local any = false
	for _, scan in ipairs({ itemScan or false, spellScan or false }) do
		if scan and scan.failed then scan.failed = nil; any = true end
	end
	return any
end
-- how far a pass has got, for the picker's "Reading..." line: a number from 0 to 1 (a guess until it ends)
local function progress(scan)
	if scan.done then return 1 end
	return math.min(0.99, scan.at / math.max(scan.last + T.GAP, 1))
end

-- Items by kind: kinds[i] = { label, class, sub, icons = { icon, ... } }, in the order the game numbers its kinds.
T.kinds, T.kindAt = {}, {}
local function readItem(id)
	local get = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	if not get then return false end
	local itemID, itemType, itemSub, _, icon, class, sub = get(id)
	if not itemID then return false end
	if ns.IconOK(icon) and class and sub then
		local key = class * 1000 + sub
		local k = T.kindAt[key]
		if not k then
			-- "Weapon: Daggers"; a kind whose two names are one ("Quest", "Key") says it once
			local a, b = tostring(itemType or L["Other"]), tostring(itemSub or L["Other"])
			k = { class = class, sub = sub, label = (a == b) and a or (a .. ": " .. b), icons = {}, seen = {} }
			T.kindAt[key] = k
			T.kinds[#T.kinds + 1] = k
			T.kindsSorted = false
		end
		if not k.seen[icon] then k.seen[icon] = true; k.icons[#k.icons + 1] = icon end
	end
	return true
end
function T:Kinds(whenDone)
	itemScan = itemScan or newScan(readItem, function() return (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant) ~= nil end)
	run(itemScan, whenDone)
	if not T.kindsSorted then
		table.sort(T.kinds, function(a, b) if a.class ~= b.class then return a.class < b.class end return a.sub < b.sub end)
		T.kindsSorted = true
	end
	return T.kinds, itemScan.done, progress(itemScan), itemScan.failed and true or false
end

-- Spells by name: spellNames[icon] = "lowercased names, one per line" (as many as fit SPELL_NAMES_MAX)
T.spellIcons, T.spellNames, T.SPELL_NAMES_MAX = {}, {}, 240
local function readSpell(id)
	local name
	if C_Spell and C_Spell.GetSpellName then name = C_Spell.GetSpellName(id) elseif GetSpellInfo then name = GetSpellInfo(id) end
	if not name or name == "" then return false end
	local icon
	if C_Spell and C_Spell.GetSpellTexture then icon = C_Spell.GetSpellTexture(id) elseif GetSpellTexture then icon = GetSpellTexture(id) elseif GetSpellInfo then icon = select(3, GetSpellInfo(id)) end
	if ns.IconOK(icon) then
		local low = ns.Lower(tostring(name))
		local had = T.spellNames[icon]
		if not had then
			T.spellNames[icon] = low
			T.spellIcons[#T.spellIcons + 1] = icon
		elseif #had < T.SPELL_NAMES_MAX and not ("\n" .. had .. "\n"):find("\n" .. low .. "\n", 1, true) then
			T.spellNames[icon] = had .. "\n" .. low
		end
	end
	return true
end
function T:Spells(whenDone)
	spellScan = spellScan or newScan(readSpell, function() return (C_Spell and C_Spell.GetSpellName or GetSpellInfo) ~= nil end)
	run(spellScan, whenDone)
	return spellScan.done, progress(spellScan), spellScan.failed and true or false
end

------------------------------------------------------------------------
-- Search
------------------------------------------------------------------------
-- (2.0.0-beta3, Shweep on 2.0.0-beta2: Search should say where a link comes from, and how) What he approved with it: a
-- link to an item's page or a spell's gives that item's or that spell's icon. These two give an item's and a spell's
-- icon by its number, or nil. Each asks the game two ways, the newer function first, and every call is guarded: a
-- function this client lacks, or one that errors, is passed over.
local function itemIcon(id)
	if C_Item and C_Item.GetItemIconByID then
		local ok, icon = pcall(C_Item.GetItemIconByID, id)
		if ok and ns.IconOK(icon) then return icon end
	end
	local get = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	if get then
		local ok, _, _, _, _, icon = pcall(get, id)   -- (the icon is its fifth answer)
		if ok and ns.IconOK(icon) then return icon end
	end
	return nil
end
local function spellIcon(id)
	if C_Spell and C_Spell.GetSpellTexture then
		local ok, icon = pcall(C_Spell.GetSpellTexture, id)
		if ok and ns.IconOK(icon) then return icon end
	end
	if GetSpellTexture then
		local ok, icon = pcall(GetSpellTexture, id)
		if ok and ns.IconOK(icon) then return icon end
	end
	return nil
end
-- An icon's number from what was typed or pasted: a number, a Wowhead link ("...icon=134400/..."), or an icon's file
-- name ("inv_misc_questionmark", with or without its folder).
-- (2.0.0-beta3) Also a Wowhead link to an item's page ("...item=2589/linen-cloth") or a spell's ("...spell=133/..."):
-- that item's or that spell's icon, when the game knows it. Whatever gives no sound icon gives nil.
function T:Typed(text)
	text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then return nil end
	local n = tonumber(text) or tonumber(text:match("icon=(%d+)"))
	if n then return ns.IconOK(n) and n or nil end
	local item = tonumber(text:match("item=(%d+)"))
	if item then return itemIcon(item) end
	local spell = tonumber(text:match("spell=(%d+)"))
	if spell then return spellIcon(spell) end
	if GetFileIDFromPath and not text:find("%s") then
		local name = text:gsub("/", "\\")
		if not name:lower():find("^interface\\") then name = "Interface\\Icons\\" .. name end
		local ok, id = pcall(GetFileIDFromPath, name)
		if ok and ns.IconOK(id) then return id end
	end
	return nil
end
-- The items BagSmith knows by name: this character's bags and bank, and what it has saved of the others.
function T:KnownItems()
	local list, seen = {}, {}
	local function take(recs)
		for _, r in ipairs(recs or {}) do
			if r and not r.empty and r.name and r.name ~= "" then
				local icon = r.icon
				if not ns.IconOK(icon) and r.itemID and C_Item and C_Item.GetItemIconByID then local ok, v = pcall(C_Item.GetItemIconByID, r.itemID); icon = ok and v or nil end
				add(list, seen, icon, r.name)
			end
		end
	end
	take(ns.items); take(ns.bankItems)
	if ns.Inventory and ns.Inventory.GlobalRecords then
		local ok, recs = pcall(ns.Inventory.GlobalRecords, ns.Inventory, true)
		if ok then take(recs) end
	end
	return list
end
-- Every word typed has to be in one of an icon's names. Returns the list, whether the spell names are all read, how far
-- the reading has got, and (beta24) whether the game errored partway, so not all of them were.
T.SEARCH_MAX = 600
function T:Search(text, whenDone)
	local list, seen = {}, {}
	local typed = self:Typed(text)
	if typed then add(list, seen, typed) end
	local words = {}
	for w in ns.Lower(tostring(text or "")):gmatch("%S+") do words[#words + 1] = w end
	if #words == 0 then return list, true, 1, false end
	local function has(hay)
		for _, w in ipairs(words) do if not hay:find(w, 1, true) then return false end end
		return true
	end
	for _, it in ipairs(self:KnownItems()) do
		for name in pairs(it.names) do
			if has(ns.Lower(name)) then add(list, seen, it.icon, name) end
		end
	end
	local done, at, failed = self:Spells(whenDone)
	for _, icon in ipairs(T.spellIcons) do
		if #list >= T.SEARCH_MAX then break end
		local names = T.spellNames[icon]
		if names:find(words[1], 1, true) then
			for name in names:gmatch("[^\n]+") do
				if has(name) then add(list, seen, icon, name) end
			end
		end
	end
	return list, done, at, failed
end

------------------------------------------------------------------------
-- All Icons: the library the macro window offers
------------------------------------------------------------------------
function T:All()
	if T.all then return T.all end
	local out = {}
	local ok = pcall(function()
		if IconDataProviderMixin and CreateAndInitFromMixin then
			local provider = CreateAndInitFromMixin(IconDataProviderMixin, IconDataProviderExtraType and IconDataProviderExtraType.None or nil)
			local n = provider:GetNumIcons()
			for i = 1, n do
				local icon = provider:GetIconByIndex(i)
				if ns.IconOK(icon) then out[#out + 1] = icon end
			end
			if provider.Release then provider:Release() end
		end
	end)
	if (not ok or #out == 0) and GetMacroIcons then
		out = {}
		pcall(function()
			local t = {}
			GetMacroIcons(t)
			if GetMacroItemIcons then GetMacroItemIcons(t) end
			for _, icon in ipairs(t) do if ns.IconOK(icon) then out[#out + 1] = icon end end
		end)
	end
	T.all = out
	return out
end
