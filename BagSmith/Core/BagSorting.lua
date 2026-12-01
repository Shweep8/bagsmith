local ADDON, ns = ...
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
	{ key = "equipment", flag = "ClassEquipment", global = "BAG_FILTER_EQUIPMENT", ours = "Equipment", atlas = "bags-icon-equipment" },
	{ key = "consumables", flag = "ClassConsumables", global = "BAG_FILTER_CONSUMABLES", ours = "Consumables", atlas = "bags-icon-consumables" },
	{ key = "profession", flag = "ClassProfessionGoods", global = "BAG_FILTER_PROFESSION_GOODS", ours = "Profession Goods", atlas = "bags-icon-profession-goods" },
	{ key = "junk", flag = "ClassJunk", global = "BAG_FILTER_JUNK", ours = "Junk", atlas = "bags-icon-junk" },
	{ key = "quest", flag = "ClassQuestItems", global = "BAG_FILTER_QUEST_ITEMS", ours = "Quest Items", atlas = "bags-icon-questitem" },
	{ key = "reagents", flag = "ClassReagents", global = "BAG_FILTER_REAGENTS", ours = "Reagents", atlas = "bags-icon-reagents" },
}
BS.SEVERAL_ATLAS = "bags-icon-multiple"
function BS.Words()
	return {
		title = word("BAG_FILTER_TITLE_SORTING", "Sorting"),
		assign = word("BAG_FILTER_ASSIGN_TO", "Assign to Bag:"),
		ignore = word("BAG_FILTER_IGNORE", "Ignore this bag"),
		cleanup = word("BAG_FILTER_CLEANUP", "Cleanup"),
		sellJunk = word("SELL_ALL_JUNK_ITEMS_EXCLUDE_FLAG", "Sell Junk"),
		assignedTo = word("BAG_FILTER_ASSIGNED_TO", "Assigned To: %s"),
	}
end
function BS.KindLabel(kind) return word(kind.global, kind.ours) end
-- BagSmith's own words around the game's
BS.BACK = "Back"
BS.TIP_BROOM = "Right-click to choose what goes in each bag"
BS.TIP_ICON = "Click to choose what goes in this bag"
BS.TIP_ICON_IGNORE = "Click for this bag's sorting choices"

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
BS.BAG_N = "Bag %d"
function BS:BagLabel(bag)
	local name = ns:BagName(bag)
	if bag == ns.BACKPACK or ns:IsReagentBag(bag) or type(bag) ~= "number" then return name or BS.BAG_N:format(tonumber(bag) or 0) end
	local place = BS.BAG_N:format(bag)
	if not name or name == "" or name == place then return place end
	return place .. ": " .. name
end

local function kindOf(key) for _, k in ipairs(BS.KINDS) do if k.key == key then return k end end end
-- Is a choice on for a bag: a kind's key, "cleanup" (the bag is left alone by Cleanup) or "sellJunk" (its junk is
-- not sold). Asked of the game each time; false where the game cannot say.
function BS:Has(bag, what)
	if not self:Available() or type(bag) ~= "number" then return false end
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
-- Turn a choice on or off. Says whether the game now has it as asked.
function BS:Set(bag, what, on)
	if not self:Covers(bag) then return false end
	on = on and true or false
	if what == "cleanup" then
		if bag == ns.BACKPACK then local s = fn("SetBackpackAutosortDisabled"); if s then pcall(s, on) end
		else local f = flag("DisableAutoSort"); if f then pcall(C_Container.SetBagSlotFlag, bag, f, on) end end
	elseif what == "sellJunk" then
		if bag == ns.BACKPACK then local s = fn("SetBackpackSellJunkDisabled"); if s then pcall(s, on) end
		else local f = flag("ExcludeJunkSell"); if f then pcall(C_Container.SetBagSlotFlag, bag, f, on) end end
	else
		local k = kindOf(what)
		local f = k and flag(k.flag)
		if not f or not self:CanAssign(bag) then return false end
		pcall(C_Container.SetBagSlotFlag, bag, f, on)
	end
	ns:Fire("BAG_SORTING_CHANGED", bag)
	return self:Has(bag, what) == on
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
function BS:KeepsJunk(bag) return self:Available() and self:Has(bag, "sellJunk") end

------------------------------------------------------------------------
-- The menus
------------------------------------------------------------------------
-- A bag's choices. fromList: opened from the Sorting list, so it has a Back row. A tick stays where it is: the menu
-- opens again in place with what the game now says, so several can be set one after another.
function BS:Menu(bag, anchor, fromList, keepPlace)
	if not ns.ShowMenu or not self:Covers(bag) then return false end
	local W = BS.Words()
	local items = { { text = self:BagLabel(bag), title = true, gap = true } }
	local function again() if BS:Covers(bag) then BS:Menu(bag, anchor, fromList, true) end end
	local function tick(text, what, last)
		items[#items + 1] = { text = text, checked = self:Has(bag, what), gap = last, sorting = what,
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
	self.open = { bag = bag, anchor = anchor, fromList = fromList and true or false }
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
	self.open = { list = true, anchor = anchor }
	return ns.ShowMenu(items, anchor, keepPlace) and true or false
end

-- The game says a bag's choices changed (set here, or anywhere else): whatever shows them catches up.
local function changed(bag)
	if ns.Window and ns.Window.main and ns.RefreshViews then ns:RefreshViews(true, "bag sorting") end
end
ns:OnSignal("BAG_SORTING_CHANGED", changed)
ns:On("BAG_SLOT_FLAGS_UPDATED", function(bag) changed(bag) end)
