local ADDON, ns = ...
ns.filesRead = ns.filesRead or {}; ns.filesRead["Core/BagSorting.lua"] = true   -- (2.0.0-beta17) this file was read: Core/Init.lua's load check
local L = ns.L
--[[ (2.0.0-beta12) The game's own sorting choices for a bag, set from BagSmith.

	A player's ask (Shweep's suggestions channel, 30 Nov): "i want some thing to help keep what items i want in each
	bag". The game already does this: each bag can be assigned to kinds of item, and told to be left alone by
	Cleanup and by Sell Junk. What a player sets on the game's own bags carries over to BagSmith (the game does the
	placing, and BagSmith's Clean Up is the game's own sort), but BagSmith gave no way to change it. This file reads
	and sets those choices through the game's own calls, and shows them as menus in the game's own words:

	    Sorting                    (the Clean Up button's right-click: every bag)
	      Backpack                 Ignore this bag: Cleanup, Sell Junk
	      a bag in slots 1 to 4    Assign to Bag: Equipment, Consumables, Profession Goods, Junk, Quest Items,
	                               Reagents; Ignore this bag: Cleanup, Sell Junk
	      the reagent bag slot,    Ignore this bag: Cleanup, Sell Junk (the game offers them no kinds)
	      a profession bag

	Reached three ways (Shweep: "right click of broom or a right or left click of the bag icon on the indiv bag
	window. not the bar. and also yes the bag section header menus"). BagSmith saves nothing: the game keeps a
	character's choices. A bag may hold several kinds at once, as in the game.

	Client facts (Shweep, in game on Forever, 30 Nov): Enum.BagSlotFlags has DisableAutoSort 1, ClassEquipment 2,
	ClassConsumables 4, ClassProfessionGoods 8, ClassJunk 16, ClassQuestItems 32, ExcludeJunkSell 64,
	ClassReagents 128; C_Container.SetBagSlotFlag, SetBackpackAutosortDisabled and SetBackpackSellJunkDisabled
	exist. Which bags take what follows the game's own bag menu.
]]
local BS = {}
ns.BagSorting = BS

-- The game's own words where the client has them (so they match its menu, in its language), ours where it has not.
local function word(global, ours)
	local v = _G[global]
	if type(v) == "string" and v ~= "" then return v end
	return ours
end
-- The six kinds, in the game's order.
BS.KINDS = {
	{ key = "equipment", flag = "ClassEquipment", global = "BAG_FILTER_EQUIPMENT", ours = L["Equipment"], atlas = "bags-icon-equipment" },
	{ key = "consumables", flag = "ClassConsumables", global = "BAG_FILTER_CONSUMABLES", ours = L["Consumables"], atlas = "bags-icon-consumables" },
	{ key = "profession", flag = "ClassProfessionGoods", global = "BAG_FILTER_PROFESSION_GOODS", ours = L["Profession Goods"], atlas = "bags-icon-profession-goods" },
	{ key = "junk", flag = "ClassJunk", global = "BAG_FILTER_JUNK", ours = L["Junk"], atlas = "bags-icon-junk" },
	{ key = "quest", flag = "ClassQuestItems", global = "BAG_FILTER_QUEST_ITEMS", ours = L["Quest Items"], atlas = "bags-icon-questitem" },
	{ key = "reagents", flag = "ClassReagents", global = "BAG_FILTER_REAGENTS", ours = L["Reagents"], atlas = "bags-icon-reagents" },
}
BS.SEVERAL_ATLAS = "bags-icon-multiple"
function BS.Words()
	return {
		title = word("BAG_FILTER_TITLE_SORTING", L["Sorting"]),
		assign = word("BAG_FILTER_ASSIGN_TO", L["Assign to Bag:"]),
		ignore = word("BAG_FILTER_IGNORE", L["Ignore this bag"]),
		cleanup = word("BAG_FILTER_CLEANUP", L["Cleanup"]),
		sellJunk = word("SELL_ALL_JUNK_ITEMS_EXCLUDE_FLAG", L["Sell Junk"]),
		assignedTo = word("BAG_FILTER_ASSIGNED_TO", L["Assigned To: %s"]),
	}
end
function BS.KindLabel(kind) return word(kind.global, kind.ours) end
-- BagSmith's own words around the game's
BS.BACK = L["Back"]
BS.TIP_BROOM = L["Right-click to choose what goes in each bag"]
BS.TIP_ICON = L["Click to choose what goes in this bag"]
BS.TIP_ICON_IGNORE = L["Click for this bag's sorting choices"]

local function fn(name) local f = type(C_Container) == "table" and C_Container[name]; return type(f) == "function" and f or nil end
-- Has this client what it takes?
function BS:Available()
	return fn("GetBagSlotFlag") ~= nil and fn("SetBagSlotFlag") ~= nil and type(Enum) == "table" and type(Enum.BagSlotFlags) == "table"
end
local function flag(name) return type(Enum) == "table" and type(Enum.BagSlotFlags) == "table" and Enum.BagSlotFlags[name] or nil end
local function slots() return NUM_BAG_SLOTS or 4 end   -- the ordinary bag slots: 1 to this

-- Is this one of the bags the game gives sorting choices: the backpack, a bag slot that holds a bag, the reagent bag
-- slot when it holds one. Never the bank's, and never while another character's bags are shown.
function BS:Covers(bag)
	if not self:Available() or type(bag) ~= "number" or ns.ui.owner or ns.ui.global then return false end
	if bag == ns.BACKPACK then return true end
	if bag < 1 or not ((bag <= slots()) or ns:IsReagentBag(bag)) then return false end
	return ((ns.bagInfo[bag] and ns.bagInfo[bag].size) or 0) > 0
end
-- Can it be assigned kinds of item: an ordinary bag in slots 1 to 4 (as in the game: not the backpack, not the
-- reagent bag slot, not a profession bag, quiver or the like, which only takes its own kind anyway).
function BS:CanAssign(bag)
	if not self:Covers(bag) or bag == ns.BACKPACK or ns:IsReagentBag(bag) then return false end
	return ((ns.bagInfo[bag] and ns.bagInfo[bag].family) or 0) == 0
end
-- The bags with choices, the backpack first.
function BS:Bags()
	local out = {}
	if not self:Available() then return out end
	for bag = 0, slots() do if self:Covers(bag) then out[#out + 1] = bag end end
	if ns.HAS_REAGENT_SLOT and self:Covers(ns.REAGENT_BAG) then out[#out + 1] = ns.REAGENT_BAG end
	return out
end
-- A bag by its place and its name, "Bag 2: Linen Bag", since two bags often share a name (the game's own menu says
-- only "Bag 2"); the backpack and the reagent bag slot by their names alone.
BS.BAG_N = L["Bag %d"]
function BS:BagLabel(bag)
	local name = ns:BagName(bag)
	if bag == ns.BACKPACK or ns:IsReagentBag(bag) or type(bag) ~= "number" then return name or BS.BAG_N:format(tonumber(bag) or 0) end
	local place = BS.BAG_N:format(bag)
	if not name or name == "" or name == place then return place end
	return place .. ": " .. name
end

local function kindOf(key) for _, k in ipairs(BS.KINDS) do if k.key == key then return k end end end
-- What the game says of a choice, asked of it now: a kind's key, "cleanup" (the bag is left alone by Cleanup) or
-- "sellJunk" (its junk is not sold). False where the game cannot say.
local function fromGame(bag, what)
	local ok, v
	if what == "cleanup" then
		if bag == ns.BACKPACK then local g = fn("GetBackpackAutosortDisabled"); if not g then return false end; ok, v = pcall(g)
		else local f = flag("DisableAutoSort"); if not f then return false end; ok, v = pcall(C_Container.GetBagSlotFlag, bag, f) end
	elseif what == "sellJunk" then
		if bag == ns.BACKPACK then local g = fn("GetBackpackSellJunkDisabled"); if not g then return false end; ok, v = pcall(g)
		else local f = flag("ExcludeJunkSell"); if not f then return false end; ok, v = pcall(C_Container.GetBagSlotFlag, bag, f) end
	else
		local k = kindOf(what)
		local f = k and flag(k.flag)
		if not f or bag == ns.BACKPACK then return false end
		ok, v = pcall(C_Container.GetBagSlotFlag, bag, f)
	end
	return ok and v and true or false
end

--[[ (2.0.0-beta13) The game answers late.
	Shweep, of beta12 in the game: "if I set an assignment to a bag and then uncheck that - it seems to be there when
	I go back and look". Asked there to flip a flag and read it back, the game said: "was true right after true / a
	second later false". Setting a choice only asks the server; until its reply comes (BAG_SLOT_FLAGS_UPDATED with
	it) the game still gives the old answer. beta12 drew the menu again at once from that old answer, so the menu
	was one step behind on every click, and the click that followed put back what had just been taken off.
	So what is asked here is remembered, and counts as the answer wherever a bag's choices are read, until the game
	says the same or a short wait ends (a choice the game does not take then shows as it really is). The game's own
	bag menu does likewise: it keeps its own copy of what was asked until the game reports the bag's flags.
	A choice clicked on and off again before any answer has two answers on their way, on and then off: the game's
	word is waited for through both, in the order asked, so the first answer is not taken for the last. ]]
BS.WAIT = 2   -- seconds an answer is waited for
-- [bag][what] = { on = what was asked last, path = what was asked and is not yet the game's answer, oldest first,
-- timer = the wait's end }
local asked = {}
local settle       -- (below, with the menus) what is shown catches up
local function forget(bag, what)
	local a = asked[bag] and asked[bag][what]
	if not a then return end
	if a.timer then a.timer:Cancel() end
	asked[bag][what] = nil
	if next(asked[bag]) == nil then asked[bag] = nil end
end
local function wait(bag, what, on)
	if not (C_Timer and C_Timer.NewTimer) then return end   -- nothing could end the wait: the game's word as it stands
	asked[bag] = asked[bag] or {}
	local a = asked[bag][what]
	if not a then a = { path = {} }; asked[bag][what] = a end
	a.on = on
	a.path[#a.path + 1] = on
	if a.timer then a.timer:Cancel() end   -- (a newer ask: the wait starts again)
	a.timer = C_Timer.NewTimer(BS.WAIT, function()
		a.timer = nil
		forget(bag, what)   -- no such answer came: the game's own word again, whatever it is
		settle()
	end)
end
-- Is anything asked of the game for this bag still unanswered?
function BS:Waiting(bag) return asked[bag] ~= nil end
-- Is a choice on for a bag: a kind's key, "cleanup" or "sellJunk". What was just asked here counts until the game
-- answers; otherwise it is the game's word, asked each time.
function BS:Has(bag, what)
	if not self:Available() or type(bag) ~= "number" then return false end
	-- (2.0.0-beta25, the beta24 re-audit's BS24-01) a bag whose junk the sale holds, since the player asked to ignore it
	-- and the game doesn't read it so yet, shows ticked however long that lasts: unticking it is the way out
	if what == "sellJunk" and ns.Junk and ns.Junk.Unanswered and ns.Junk:Unanswered(bag) then return true end
	local real = fromGame(bag, what)
	local a = asked[bag] and asked[bag][what]
	if a then
		if real == a.path[1] then table.remove(a.path, 1) end   -- the game has come as far as this answer
		if #a.path > 0 then return a.on end
		forget(bag, what)   -- the game says what was asked last
	end
	return real
end
-- Turn a choice on or off. Says whether the game was asked (its answer comes a moment later).
function BS:Set(bag, what, on)
	if not self:Covers(bag) then return false end
	on = on and true or false
	local ok
	if what == "cleanup" or what == "sellJunk" then
		if bag == ns.BACKPACK then
			local s = fn(what == "cleanup" and "SetBackpackAutosortDisabled" or "SetBackpackSellJunkDisabled")
			ok = s and pcall(s, on)
		else
			local f = flag(what == "cleanup" and "DisableAutoSort" or "ExcludeJunkSell")
			if not f then return false end
			ok = pcall(C_Container.SetBagSlotFlag, bag, f, on)
		end
	else
		local k = kindOf(what)
		local f = k and flag(k.flag)
		if not f or not self:CanAssign(bag) then return false end
		ok = pcall(C_Container.SetBagSlotFlag, bag, f, on)
	end
	if not ok then return false end
	-- (beta25) the sale hears of it from here as well as from the setter's watch (Core/Junk.lua, J:Asked), so a request
	-- from this menu counts where the setter can't be watched
	if what == "sellJunk" and ns.Junk and ns.Junk.Asked then ns.Junk:Asked(bag, on) end
	wait(bag, what, on)
	self:Has(bag, what)   -- (a game that answers at once has answered: nothing is waited for)
	ns:Fire("BAG_SORTING_CHANGED", bag)
	return true
end
-- The kinds a bag is assigned to, in the game's order: their labels, and the kinds themselves.
function BS:Kinds(bag)
	local labels, kinds = {}, {}
	if self:CanAssign(bag) then
		for _, k in ipairs(BS.KINDS) do
			if self:Has(bag, k.key) then labels[#labels + 1] = BS.KindLabel(k); kinds[#kinds + 1] = k end
		end
	end
	return labels, kinds
end
-- What Cleanup and Sell Junk leave alone in a bag, in the game's words ("Cleanup", "Sell Junk").
function BS:Ignores(bag)
	local W, out = BS.Words(), {}
	if self:Covers(bag) then
		if self:Has(bag, "cleanup") then out[#out + 1] = W.cleanup end
		if self:Has(bag, "sellJunk") then out[#out + 1] = W.sellJunk end
	end
	return out
end
-- Lines for a tooltip about a bag: "Assigned To: Equipment, Junk" and "Ignore this bag: Cleanup".
function BS:TipLines(bag)
	local W, out = BS.Words(), {}
	local labels = self:Kinds(bag)
	if #labels > 0 then out[#out + 1] = W.assignedTo:format(table.concat(labels, ", ")) end
	local ignores = self:Ignores(bag)
	if #ignores > 0 then out[#out + 1] = W.ignore .. ": " .. table.concat(ignores, ", ") end
	return out
end
-- The small picture for what a bag is assigned to: the kind's own, the game's "several" for more than one, nil for
-- none or where this client has no such picture.
function BS:Atlas(bag)
	local _, kinds = self:Kinds(bag)
	local name = (#kinds == 1 and kinds[1].atlas) or (#kinds > 1 and BS.SEVERAL_ATLAS) or nil
	if not name or type(C_Texture) ~= "table" or type(C_Texture.GetAtlasInfo) ~= "function" then return nil end
	local ok, info = pcall(C_Texture.GetAtlasInfo, name)
	return ok and info and name or nil
end
-- Does Sell Junk leave this bag alone? (BagSmith sells junk with its own loop, which asks here.)
-- (2.0.0-beta23, the beta22 audit's BS20-01) Is a request to ignore this bag for Sell Junk still in flight? True when
-- the last choice asked, or any choice asked since the game's last answer, was "ignore". Reads only (unlike BS:Has, it
-- moves no wait along). (2.0.0-beta25, the beta24 re-audit: one rule for both menus) The sale no longer asks this: the
-- player's last choice (Core/Junk.lua, J:Unanswered) holds a bag whichever menu it came from; until beta25 a quick
-- on-then-off in this menu was also held for its two-second wait, one in the game's own menu was not.
function BS:AskedToKeep(bag)
	local a = asked[bag] and asked[bag].sellJunk
	if not a then return false end
	if a.on then return true end
	for _, on in ipairs(a.path) do if on then return true end end
	return false
end
-- Does a bag keep its junk out of BagSmith's sales? (2.0.0-beta23) The sale's own answer (J:SaleState), not the menu's
-- hopeful one: it said what the menu showed, and an unreadable answer counted as "no".
function BS:KeepsJunk(bag) return ns.Junk and ns.Junk:SaleState(bag) ~= "sell" or false end

------------------------------------------------------------------------
-- The menus
------------------------------------------------------------------------
-- A bag's choices. fromList: opened from the Sorting list, so it has a Back row. A tick stays where it is: the menu
-- opens again in place, so several can be set one after another. Each choice has a box to tick (2.0.0-beta13,
-- Shweep: "we could use some boxes to check in those menus for this, otherwise it's not a good UX").
function BS:Menu(bag, anchor, fromList, keepPlace)
	if not ns.ShowMenu or not self:Covers(bag) then return false end
	local W = BS.Words()
	local items = { { text = self:BagLabel(bag), title = true, gap = true } }
	local function again() if BS:Covers(bag) then BS:Menu(bag, anchor, fromList, true) end end
	local function tick(text, what, last)
		items[#items + 1] = { text = text, checked = self:Has(bag, what), box = true, gap = last, sorting = what,
			onClick = function() BS:Set(bag, what, not BS:Has(bag, what)); again() end }
	end
	if self:CanAssign(bag) then
		items[#items + 1] = { text = W.assign, title = true }
		local shown = {}
		for _, k in ipairs(BS.KINDS) do if flag(k.flag) then shown[#shown + 1] = k end end
		for i, k in ipairs(shown) do tick(BS.KindLabel(k), k.key, i == #shown) end
	end
	items[#items + 1] = { text = W.ignore, title = true }
	tick(W.cleanup, "cleanup")
	tick(W.sellJunk, "sellJunk", fromList and true or nil)
	if fromList then items[#items + 1] = { text = BS.BACK, sorting = "back", onClick = function() BS:ListMenu(anchor, true) end } end
	self.open = { bag = bag, anchor = anchor, fromList = fromList and true or false, items = items }
	return ns.ShowMenu(items, anchor, keepPlace) and true or false
end
-- "Sorting": every bag with choices, each opening its own; beside a bag's name, what it is set to.
function BS:ListMenu(anchor, keepPlace)
	if not ns.ShowMenu or not self:Available() then return false end
	local bags = self:Bags()
	if #bags == 0 then return false end   -- (another character's bags or Global Inventory shown: no bag has choices)
	local W = BS.Words()
	local items = { { text = W.title, title = true, gap = true } }
	for _, bag in ipairs(bags) do
		local set = self:Kinds(bag)
		for _, w in ipairs(self:Ignores(bag)) do set[#set + 1] = W.ignore .. ": " .. w end
		items[#items + 1] = { text = self:BagLabel(bag) .. (#set > 0 and ("  (" .. table.concat(set, ", ") .. ")") or ""), sorting = bag,
			onClick = function() BS:Menu(bag, anchor, true, true) end }
	end
	self.open = { list = true, anchor = anchor, items = items }
	return ns.ShowMenu(items, anchor, keepPlace) and true or false
end

-- The Sorting menu, if it is the menu that is open, drawn again where it is with what is now known.
local function redraw()
	local o, m = BS.open, ns.menuFrame
	if not (o and m and m.IsShown and m:IsShown() and m.items == o.items) then return end
	if o.list then
		if not BS:ListMenu(o.anchor, true) then m:Hide() end
	elseif not BS:Menu(o.bag, o.anchor, o.fromList, true) then
		m:Hide()   -- the bag has no choices any more (another character's bags are shown)
	end
end
-- A bag's choices changed: the windows that show them catch up.
local function changed(bag)
	if ns.Window and ns.Window.main and ns.RefreshViews then ns:RefreshViews(true, "bag sorting") end
end
-- (2.0.0-beta24, the beta23 re-audit's BS23-02) and says so: the vendor window's pouch follows (Core/Junk.lua)
settle = function() changed(); redraw(); ns:Fire("BAG_SORTING_SETTLED") end
ns:OnSignal("BAG_SORTING_CHANGED", changed)
-- The game reports a bag's choices (its answer to what was asked here, or a change made in its own bag menu or by
-- another addon): what was asked and is now so is no longer waited for, and whatever shows the choices catches up.
ns:On("BAG_SLOT_FLAGS_UPDATED", function(bag)
	for b, whats in pairs(asked) do
		if bag == nil or b == bag then
			local names = {}
			for what in pairs(whats) do names[#names + 1] = what end
			for _, what in ipairs(names) do BS:Has(b, what) end
		end
	end
	settle()
end)
