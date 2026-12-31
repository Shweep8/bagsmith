--[[
	Core/Sections.lua

	Custom sections, and moving items between sections (per profile).

	An item's section, first match wins:
	  1. marked as junk: Junk (so junk always sells);
	  2. a favorite, while the Favorites section is on: Favorites;
	  3. the section you moved it to;
	  4. (1.10.0-beta1) the first custom section, in your Custom Sections order, whose rules it fits (Core/Rules.lua);
	     grey items are left to Junk;
	  5. its default section by type (Core/Classify.lua).

	Moves are by item ID (every copy). Custom sections have ids "c1", "c2"...
	and sit in Section Order with the built-in ones. Each section can be
	hidden at vendors and/or the auction house; hidden items drop out of every
	view only while one is open, and the footer offers to show them.
--]]
local ADDON, ns = ...
local L = ns.L
local S = {}
ns.Sections = S

-- Built-in sections an item can be moved into (Junk is by marking; Keys has its own setting).
S.BUILTIN = { "Gear", "Consumables", "Reagents", "LibraryBooks", "TradeGoods", "Recipes", "Quest", "Tokens", "Other" }   -- (2.5.0-beta22: Library Books)
-- (1.5.0-beta9) Split Consumables' sections are built-in sections too (listed in Section Order only while split)
for _, k in ipairs(ns.CONS_KINDS) do S.BUILTIN[#S.BUILTIN + 1] = ns.CONS_ID[k] end
-- (1.7.0-beta6) and Split Gear by Binding's
for _, k in ipairs(ns.GEAR_KINDS) do S.BUILTIN[#S.BUILTIN + 1] = ns.GEAR_ID[k] end
local BUILTIN_SET = {}
for _, id in ipairs(S.BUILTIN) do BUILTIN_SET[id] = true end
S.BUILTIN_SET = BUILTIN_SET
local SPECIAL_LABEL = { ["~recent"] = L["Recent Items"], ["~fav"] = L["Favorites"], ["~gs"] = L["Gear Sets"], ["~ky"] = L["Keys"], ["~rb"] = L["Reagent Bag Slot"], Junk = L["Junk"],
	["~all"] = L["All Items"] }   -- (1.10.0-beta10) All Items has a place in Section Order

function S:Customs() return (ns.db and ns.db.customSections) or {} end
-- (1.10.0-beta11) Sections to start from (Settings > Custom Sections): each opens the editor with its name and rules
-- filled in, for the player to look over and create. Types by the game's own numbers (Trade Goods 7: Cloth 5, Herb
-- 9, as Shweep's game lists them), so they read in the player's language.
S.EXAMPLES = {
	{ name = L["Cloth"], rules = { mode = "all", rows = { { k = "type", v = { "7:5" } } } } },
	{ name = L["Herbs"], rules = { mode = "all", rows = { { k = "type", v = { "7:9" } } } } },
	{ name = L["Gear to Sell"], rules = { mode = "all", rows = { { k = "bind", v = { "boe" } }, { k = "usable", v = { "yes" }, n = true } } } },
	{ name = L["Food and Drink"], rules = { mode = "all", rows = { { k = "cons", v = { "Food", "Drink" } } } } },
}
-- Pinned sections (1.4.0): item sections (built-in or custom) shown at the top, after Recent; in All view their
-- items leave the main list for their own section. By Bag ignores pins.
-- (1.10.0-beta10) In All view, All Items keeps its own place in Section Order: a pinned section that comes after it
-- there shows below it. The menu entry is Pin Section / Unpin Section (it was Pin to Top).
function S:Pinnable(id) return type(id) == "string" and id ~= "" and id:sub(1, 1) ~= "~" and not id:match("^gs:") end
function S:PinnedSet() return (ns.db and type(ns.db.pinnedSections) == "table") and ns.db.pinnedSections or {} end
function S:Pinned(id) return self:PinnedSet()[id] == true end
function S:SetPinned(id, on)
	if not (ns.db and self:Pinnable(id)) then return end
	if type(ns.db.pinnedSections) ~= "table" then ns.db.pinnedSections = {} end
	ns.db.pinnedSections[id] = on and true or nil
	ns:Fire("SETTINGS_CHANGED", "pinnedSections")
	ns:RefreshViews(true)
end
function S:Custom(id)
	for _, c in ipairs(self:Customs()) do if c.id == id then return c end end
end
function S:IsCustom(id) return type(id) == "string" and id:match("^c%d+$") ~= nil and self:Custom(id) ~= nil end
-- Somewhere an item can be moved to.
-- (1.5.0-beta9) Is this split consumable section in use (Split Consumables on, and its type split out)?
-- (1.7.0-beta6) Split Gear by Binding's sections likewise (one question for both splits; the name is from 1.5.0).
function S:ConsSplitActive(id)
	local db = ns.db
	if not (db and ns.PARENT_CAT[id]) then return false end
	for k, cid in pairs(ns.CONS_ID) do if cid == id then return (db.splitCons and (db.splitConsTypes or {})[k] ~= false) and true or false end end
	for k, gid in pairs(ns.GEAR_ID) do if gid == id then return (db.splitGear and (db.splitGearTypes or {})[k] ~= false) and true or false end end
	return false
end
S.SplitActive = S.ConsSplitActive
-- The split sections join Section Order right after Consumables (once; you can move them from there).
-- (1.7.0-beta7) True when it added any (so Settings can draw them).
function S:EnsureConsOrder()
	local order = ns.db and ns.db.laneOrder
	if type(order) ~= "table" then return false end
	local have, added = {}, false
	for _, id in ipairs(order) do have[id] = true end
	local at = (ns.IndexOf(order, "Consumables") or #order) + 1
	for _, k in ipairs(ns.CONS_KINDS) do
		local id = ns.CONS_ID[k]
		if not have[id] then table.insert(order, at, id); at = at + 1; added = true end
	end
	return added
end
-- (1.7.0-beta6) Split Gear by Binding's sections join Section Order right after Gear, the same way
function S:EnsureGearOrder()
	local order = ns.db and ns.db.laneOrder
	if type(order) ~= "table" then return false end
	local have, added = {}, false
	for _, id in ipairs(order) do have[id] = true end
	local at = (ns.IndexOf(order, "Gear") or #order) + 1
	for _, k in ipairs(ns.GEAR_KINDS) do
		local id = ns.GEAR_ID[k]
		if not have[id] then table.insert(order, at, id); at = at + 1; added = true end
	end
	return added
end
function S:CanTake(id) return BUILTIN_SET[id] or self:IsCustom(id) or false end
-- (1.7.0-beta10, Shweep) While Split Gear by Binding splits anything out, Gear holds what's left and reads "Gear: Other",
-- beside Gear: Soulbound and Gear: BoE. (The Gear tab and the category filter keep "Gear": they cover all of it.)
S.GEAR_OTHER = L["Gear: Other"]
function S:GearSplitOn()
	for _, id in pairs(ns.GEAR_ID) do if self:ConsSplitActive(id) then return true end end
	return false
end
function S:Label(id)
	local c = self:Custom(id)
	if c then return c.name end
	if ns.GearSets and ns.GearSets.IsLane(id) then return ns.GearSets.NameOf(id) end
	if id == "Gear" and self:GearSplitOn() then return S.GEAR_OTHER end
	return SPECIAL_LABEL[id] or ns.CAT_LABEL[id] or id
end
-- Every section you can move items to, in Section Order.
-- (1.5.0-beta9) Split Consumables' sections are targets only while in use.
function S:Targets()
	local out, seen = {}, {}
	local function usable(id) return not ns.PARENT_CAT[id] or self:ConsSplitActive(id) end
	for _, id in ipairs(ns.db.laneOrder or {}) do if self:CanTake(id) and usable(id) and not seen[id] then seen[id] = true; out[#out + 1] = id end end
	for _, id in ipairs(S.BUILTIN) do if usable(id) and not seen[id] then seen[id] = true; out[#out + 1] = id end end
	for _, c in ipairs(self:Customs()) do if not seen[c.id] then seen[c.id] = true; out[#out + 1] = c.id end end
	return out
end

------------------------------------------------------------------------
-- Moves
------------------------------------------------------------------------
function S:Moves() return (ns.db and ns.db.sectionMoves) or {} end
function S:MovedTo(itemID)
	local to = itemID and self:Moves()[itemID]
	if not (to and self:CanTake(to)) then return nil end
	-- (1.6.3-beta1, Shweep's choice) an item moved to a Split Consumables section that isn't in use (the split off, or
	-- that type unticked) shows in Consumables meanwhile, and goes back to its section when it's in use again: the
	-- move is kept. (Before, a lone section appeared for it.)
	if ns.PARENT_CAT[to] and not self:ConsSplitActive(to) then return ns.PARENT_CAT[to] end
	return to
end
-- An item's own category. Live records carry it. Older saved records (from
-- 0.14.0-beta1 and before) don't, and their saved category may have come from
-- a move, so they're classified from the item itself (ID, class, binding),
-- never from any profile's moves. The one exception: two categories depend on
-- flags those saves didn't keep (quest item, crafting reagent), so when the
-- item alone only says Other and the save said Quest or Trade Goods, the
-- saved one is kept.
local FLAG_ONLY = { Quest = true, TradeGoods = true }
function S:OwnCategory(rec)
	if ns:IsKey(rec) then return "Keys" end   -- (2.4.1) a key's own section is Keys, whatever an older save says
	-- (1.5.0-beta9) a consumable's own section follows this profile's Split Consumables (other characters' saved bags too)
	-- (1.7.0-beta6) and a piece of gear's follows its Split Gear by Binding
	if rec.ownCat and (rec.ownCat == "Consumables" or rec.ownCat == "Gear" or ns.PARENT_CAT[rec.ownCat]) and rec.classID ~= nil then return ns:Categorize(rec) end
	if rec.ownCat then return rec.ownCat end
	local own = ns:Categorize(rec)
	if own == "Other" and FLAG_ONLY[rec.cat] and rec.isQuest == nil and rec.isCraftingReagent == nil then return rec.cat end
	return own
end

-- (1.10.0-beta1) The first custom section whose rules the item fits, in Custom Sections order (its priority: the
-- higher section gets an item first). Grey items never: they stay in Junk unless you move one yourself.
-- sheet (1.10.0-beta5): the tab asked about; nil for "everywhere", where only the sections shown on every sheet
-- count; S.ANY for "on any tab at all".
function S:RuleSection(rec, own, skip, sheet)
	if (own or rec.ownCat) == "Junk" or rec.quality == 0 then return nil end
	local Rules = ns.Rules
	if not Rules then return nil end
	for _, c in ipairs(self:Customs()) do
		if c.rules and c.id ~= skip and self:OnSheet(c, sheet) and Rules:Fits(c.rules, rec) then return c.id end
	end
	return nil
end
-- The section a record goes to, before junk marks (the scanner applies those). With no sheet this is its section
-- everywhere, the one a record carries as rec.cat; with one, its section on that tab (see S:CatOn).
function S:Apply(rec, own, sheet)
	own = own or rec.ownCat or ns:Categorize(rec)
	-- (2.4.1, Shweep: "you can swap keys into other sections which makes no sense") keys always stay in Keys: a move
	-- saved for one, or a section whose rules it fits, is passed by
	if own == "Keys" then return own end
	local moved = self:MovedTo(rec.itemID)
	if moved then
		local c = self:Custom(moved)
		if not c or self:OnSheet(c, sheet) then return moved end
		-- (moved by hand into a section that isn't shown here: here it goes where it otherwise would)
	end
	return self:RuleSection(rec, own, nil, sheet) or own
end

------------------------------------------------------------------------
-- Sections on sheets (1.10.0-beta5)
--
-- A custom section shows on every sheet, or only on some: c.sheets, a list of tab ids ("All", "TradeGoods", "Bank")
-- and names of your own sheets; nil means every sheet. On a tab where it isn't shown, the section isn't there at all:
-- its items go where they otherwise would (the next of your sections that fits and is shown there, else their usual
-- section), whether a rule or your own hand put them in it.
--
-- A record's saved section, rec.cat, is its section EVERYWHERE: the sections that only show on some sheets are left
-- out of it, so anything that reads rec.cat without knowing a tab sees the plain answer. S:CatOn(rec, sheet) is the
-- section on one tab; the views ask it for the tab they're showing.
------------------------------------------------------------------------
S.ANY = true
function S:OnSheet(c, sheet)
	local list = c and c.sheets
	if not list or sheet == S.ANY then return true end
	if not sheet then return false end
	for _, name in ipairs(list) do if name == sheet then return true end end
	return false
end
-- Saved or typed sheets, made sound: unique names, at most 24; nil when none are left (every sheet).
function S.CleanSheets(v)
	if type(v) ~= "table" then return nil end
	local out, seen = {}, {}
	for _, name in ipairs(v) do
		if #out >= 24 then break end
		if type(name) == "string" and name ~= "" and #name <= 40 and not seen[name] then seen[name] = true; out[#out + 1] = name end
	end
	if #out == 0 then return nil end
	return out
end
function S:Sheets(id) local c = self:Custom(id); return c and c.sheets or nil end
function S:SetSheets(id, sheets)
	local c = self:Custom(id)
	if not c then return false end
	c.sheets = S.CleanSheets(sheets)
	ns:Fire("SETTINGS_CHANGED", "customSections")
	self:Reapply(); self:RefreshManager()
	return true
end
function S:AnyScoped()
	for _, c in ipairs(self:Customs()) do if c.sheets then return true end end
	return false
end
-- (1.11.0-beta2, left out of 1.10 and taken for 1.11 by Shweep: "a way to set several sections to a sheet at once")
-- The same setting from the sheet's side: is this sheet one of the sheets a section is set to show on, and put it on
-- that list or take it off. A section that shows on every sheet has no list, so adding a sheet makes it show there
-- only; taking the last sheet off makes it show on every sheet again. Returns true, or false and why not.
S.MAX_SHEETS = 24
function S:SetToSheet(id, sheet)
	for _, name in ipairs(self:Sheets(id) or {}) do if name == sheet then return true end end
	return false
end
function S:SetOnSheet(id, sheet, on)
	local c = self:Custom(id)
	if not c or type(sheet) ~= "string" or sheet == "" then return false end
	local list, at = {}, nil
	for i, name in ipairs(c.sheets or {}) do list[i] = name; if name == sheet then at = i end end
	if on and not at then
		-- (1.11.0-beta5, the beta4 audit's B4-1) only onto a sheet there is: a window left open on one that was since
		-- renamed or deleted writes nothing (taking a name off a list is always allowed)
		if not self:IsTabChoice(sheet) then return false, L["That tab isn't there any more, so nothing was changed."] end
		if #list >= S.MAX_SHEETS then return false, L["A section can be set to %d tabs at most."]:format(S.MAX_SHEETS) end
		list[#list + 1] = sheet
	elseif not on and at then
		table.remove(list, at)
	else
		return true
	end
	return self:SetSheets(id, list)
end
-- Where a section shows, said from one sheet: "every sheet", "only here", "here and Gear", "only on Gear and Bank".
function S:SheetNote(id, sheet)
	local list = self:Sheets(id)
	if not list then return L["every tab"] end
	local others, here = {}, false
	for _, name in ipairs(list) do if name == sheet then here = true else others[#others + 1] = name end end
	if here and #others == 0 then return L["only here"] end
	if here then return L["here and %s"]:format(self:SheetsText(others)) end
	return L["only on %s"]:format(self:SheetsText(others))
end
-- The section a record is in on one tab. The same as rec.cat unless one of your sections only shows on some sheets.
function S:CatOn(rec, sheet)
	local cat = rec.cat
	if not sheet or cat == "Junk" or cat == "Keys" or rec.empty or not rec.itemID or rec.global or rec.display or not self:AnyScoped() then return cat end
	-- where you put it, when that section is shown here
	local moved = self:MovedTo(rec.itemID)
	if moved then
		local c = self:Custom(moved)
		if not c or self:OnSheet(c, sheet) then return moved end
	end
	-- else the first of your sections shown here that it fits; else its saved section (which already is its usual one,
	-- or the first section on every sheet that it fits)
	return self:RuleSection(rec, rec.ownCat, nil, sheet) or cat
end
-- The kind of item a built-in tab goes by: junk is Junk; an item in one of BagSmith's own sections (its usual one, or
-- one you moved it to) is that; an item in one of YOUR sections is still its usual kind, so it stays on its kind's
-- tab, grouped under your section there.
function S:KindOf(rec)
	local cat = rec.cat
	if cat and not self:IsCustom(cat) then return cat end
	return rec.ownCat or (rec.itemID and ns:Categorize(rec)) or cat
end
-- The tabs a section can be set to show on, for the editor: BagSmith's own (but Gear Sets, which lists sets, not
-- sections), then your sheets (the bags' and the bank's, a name once). { { id, label }, ... }
function S:TabChoices()
	local out, seen = {}, {}
	local function add(id, label) if not seen[id] then seen[id] = true; out[#out + 1] = { id = id, label = label } end end
	-- (2.5.0-beta18) never the Recent tab (Teozard's, Shweep8/bagsmith#40): it lists recent items in your sections, and a
	-- section shown only there would go nowhere once the tab is turned off
	for _, id in ipairs(ns.db.tabOrder or {}) do if ns.TAB_LABEL[id] and id ~= "GearSets" and not (ns.OPTIONAL_TABS and ns.OPTIONAL_TABS[id]) then add(id, ns.TAB_LABEL[id]) end end
	for _, id in ipairs({ "All", "Gear", "Consumables", "TradeGoods", "Quest", "Junk", "Bank" }) do add(id, ns.TAB_LABEL[id]) end
	for _, key in ipairs({ "sheets", "bankSheets" }) do
		for _, sh in ipairs(ns.db[key] or {}) do if type(sh) == "table" and type(sh.n) == "string" then add(sh.n, sh.n) end end
	end
	return out
end
function S:IsTabChoice(sheet)
	for _, t in ipairs(self:TabChoices()) do if t.id == sheet then return true end end
	return false
end
function S:TabLabel(id) return ns.TAB_LABEL[id] or tostring(id) end
-- "Trade Goods", "All and Trade Goods": where a section shows, in words; "" for every sheet.
function S:SheetsText(sheets)
	if type(sheets) ~= "table" or #sheets == 0 then return "" end
	local names = {}
	for i, id in ipairs(sheets) do names[i] = self:TabLabel(id) end
	return ns.AndList(names)
end
-- Is this item on that tab at all, before a search or the Filter button? bank: the record is in the bank. memo: a
-- table a caller keeps while it asks about many items, so a sheet's filters are read once.
function S:OnTab(rec, sheet, bank, memo)
	if not sheet or sheet == S.ANY or sheet == "All" then return true end
	if sheet == "Recent" then return not bank end   -- (issue #35) as All; which items are recent is decided as the tab draws
	if sheet == "Bank" then return bank and true or false end
	if sheet == "GearSets" then return false end
	if ns.TAB_LABEL[sheet] then
		local kind = self:KindOf(rec)
		return kind == sheet or ns.PARENT_CAT[kind] == sheet
	end
	-- one of your sheets: its own saved filters decide (the bags' sheets for your bags, the bank's for the bank)
	local key = (bank and "b:" or "m:") .. sheet
	local pred = memo and memo[key]
	if pred == nil then
		pred = false
		for _, sh in ipairs(ns.db[bank and "bankSheets" or "sheets"] or {}) do
			if sh.n == sheet then pred = ns:FilterPredicate(ns.CleanFilters(sh.f), sheet); break end
		end
		if memo then memo[key] = pred end
	end
	return pred and pred(rec) and true or false
end
-- One of your sheets was renamed or deleted: the sections set to show on it follow. (The bags and the bank each have
-- their own sheets, and a name can be in both: the name is only dropped when neither has it any more.)
local function sheetExists(name)
	for _, key in ipairs({ "sheets", "bankSheets" }) do
		for _, sh in ipairs(ns.db[key] or {}) do if sh.n == name then return true end end
	end
	return false
end
-- (1.11.0-beta5, the beta4 audit's B4-1) Whatever the sections did, the windows that name a sheet are told when a
-- name changes or stops being a sheet: Sections on a Sheet and a section being edited (Frames/SectionsUI.lua,
-- S:SheetListChanged). Before, they only heard when a section's own list changed, so a window open on a sheet no
-- section was set to kept its old name and the next tick saved it. Told before the signal below, whose listeners
-- redraw from the sheet they are on.
local function tellWindows(old, new) if S.SheetListChanged then S:SheetListChanged(old, new) end end
function S:SheetRenamed(old, new)
	if old == new then return end
	local changed = false
	for _, c in ipairs(self:Customs()) do
		if c.sheets then
			for i, name in ipairs(c.sheets) do
				if name == old then
					if sheetExists(old) then table.insert(c.sheets, i + 1, new) else c.sheets[i] = new end
					c.sheets = S.CleanSheets(c.sheets)
					changed = true
					break
				end
			end
		end
	end
	tellWindows(old, new)
	if changed then ns:Fire("SETTINGS_CHANGED", "customSections"); self:Reapply(); self:RefreshManager() end
end
function S:SheetDeleted(name)
	if ns.TAB_LABEL[name] or sheetExists(name) then return end   -- (still a sheet, the bank's or the bags': nothing to tell)
	local changed = false
	for _, c in ipairs(self:Customs()) do
		if c.sheets then
			for i = #c.sheets, 1, -1 do if c.sheets[i] == name then table.remove(c.sheets, i); changed = true end end
			if #c.sheets == 0 then
				c.sheets = nil
				-- (2.3.0-beta1, the plain-words pass, batch 2 #11)
				ns:Print(L["The section \"%s\" was only shown on the tab %s. It now shows on every tab."], c.name, name)
			end
		end
	end
	tellWindows(name)
	if changed then ns:Fire("SETTINGS_CHANGED", "customSections"); self:Reapply(); self:RefreshManager() end
end
-- Re-sort what's already scanned after a move, without a rescan.
-- (1.5.0-beta9) Split Consumables changed: every consumable works out its own section again.
-- (1.7.0-beta6) Split Gear by Binding changed: every piece of gear too.
-- (1.7.0-beta7, Shweep) Settings redraws on the same change before this runs, so a split's sections, added to Section
-- Order here the first time it's turned on, weren't in its table until the next redraw: draw it again when they're new.
function S:ReclassifyConsumables()
	ns:ConsSplitChanged()
	local added = false
	if ns.db and ns.db.splitCons and self:EnsureConsOrder() then added = true end
	if ns.db and ns.db.splitGear and self:EnsureGearOrder() then added = true end
	for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
		for _, rec in ipairs(list) do
			if rec.itemID and (rec.ownCat == "Consumables" or rec.ownCat == "Gear" or ns.PARENT_CAT[rec.ownCat]) then rec.ownCat = ns:Categorize(rec) end
		end
	end
	self:Reapply()
	local P = ns.SettingsPanel
	if added and P and P.frame and P.frame:IsShown() then P:Refresh() end
end
function S:Reapply()
	for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
		for _, rec in ipairs(list) do
			if rec.itemID then
				rec.ownCat = rec.ownCat or ns:Categorize(rec)
				rec.cat = self:Apply(rec)
				if ns.Junk and ns.Junk:Marked(rec.itemID) then rec.cat = "Junk" end
			end
		end
	end
	ns:RefreshViews(true)
end
function S:Move(itemID, to)
	if not (itemID and self:CanTake(to)) then return false end
	local moves = ns.db.sectionMoves
	-- Moving an item to its own section just undoes the move.
	-- (1.10.0-beta1) Unless a rule would take it: then the move back is kept, or the rule would take it straight back.
	local own, found
	for _, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
		for _, rec in ipairs(list) do if rec.itemID == itemID then own = rec.ownCat or ns:Categorize(rec); found = rec; break end end
		if own then break end
	end
	-- (1.10.0-beta5: on any tab, so a section that only shows on some sheets doesn't take it back there either)
	if own and own == to and not (found and self:RuleSection(found, own, nil, S.ANY)) then moves[itemID] = nil else moves[itemID] = to end
	self:Reapply()
	self:RefreshManager()
	return true
end
function S:Clear(itemID)
	if itemID and ns.db.sectionMoves[itemID] then ns.db.sectionMoves[itemID] = nil; self:Reapply(); self:RefreshManager() end
end
function S:ClearAll()
	local moves = ns.db.sectionMoves
	for id in pairs(moves) do moves[id] = nil end
	self:Reapply(); self:RefreshManager()
end
-- (2.4.1) a move saved for a key before 2.4.1 is passed by (keys stay in Keys), so it isn't counted or listed
function S:MoveCount() local n = 0; for id, to in pairs(self:Moves()) do if self:CanTake(to) and not (self.IsKeyItem and self:IsKeyItem(id)) then n = n + 1 end end; return n end

------------------------------------------------------------------------
-- Custom sections
------------------------------------------------------------------------
local function cleanName(name)
	name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then return nil end
	return name:sub(1, 40)
end
function S:NameTaken(name, except)
	local low = ns.Lower(name)
	-- (1.5.0-beta9: Split Consumables' names count only while in use, so a section of your own can be called "Potions")
	for _, id in ipairs(S.BUILTIN) do if (not ns.PARENT_CAT[id] or self:ConsSplitActive(id)) and ns.Lower(ns.CAT_LABEL[id] or id) == low then return true end end
	for _, l in pairs(SPECIAL_LABEL) do if ns.Lower(l) == low then return true end end
	if self:GearSplitOn() and ns.Lower(S.GEAR_OTHER) == low then return true end   -- (1.7.0-beta10)
	for _, c in ipairs(self:Customs()) do if c.id ~= except and ns.Lower(c.name) == low then return true end end
	return false
end
-- Returns the new section's id, or nil and why not.
function S:Create(name)
	name = cleanName(name)
	if not name then return nil, L["Enter a name first."] end
	if self:NameTaken(name) then return nil, L["There's already a section with that name."] end
	-- Never reuse an id: old sheets, filters and collapse state may still name it.
	local n = (ns.db.sectionNextId or 1) - 1
	for _, c in ipairs(self:Customs()) do local k = tonumber(c.id:match("^c(%d+)$")); if k and k > n then n = k end end
	n = math.floor(n)
	if n < 0 or n >= (ns.MAX_SECTION_ID or 999999) then return nil, L["No more sections can be made in this profile."] end
	local id = ("c%d"):format(n + 1)
	ns.db.sectionNextId = n + 2
	table.insert(ns.db.customSections, { id = id, name = name })
	-- Into Section Order just before Other (or at the end).
	-- (1.10.0-beta10) with no Other in the order, just before All Items, so a new section starts above it once pinned
	local order, at = ns.db.laneOrder, nil
	for i, x in ipairs(order) do if x == "Other" then at = i; break end end
	if not at then at = ns.IndexOf(order, "~all") end
	table.insert(order, at or (#order + 1), id)
	ns:Fire("SETTINGS_CHANGED", "customSections")
	return id
end
-- (1.10.0-beta1) A section's rules (Core/Rules.lua), cleaned before they're kept; nil or nothing usable removes them.
function S:SetRules(id, rules)
	local c = self:Custom(id)
	if not c then return false end
	c.rules = ns.Rules and ns.Rules.Clean(rules) or nil
	ns:Fire("SETTINGS_CHANGED", "customSections")
	self:Reapply(); self:RefreshManager()
	return true
end
function S:Rules(id) local c = self:Custom(id); return c and c.rules or nil end
-- A new section with rules, last in priority.
function S:CreateWithRules(name, rules)
	local clean = ns.Rules and ns.Rules.Clean(rules)
	-- (2.3.0-beta1, the plain-words pass, batch 5 #8 and audit #14)
	if not clean then return nil, L["Check at least one thing for the items to have in common."] end
	local id, why = self:Create(name)
	if not id then return nil, why end
	self:SetRules(id, clean)
	return id
end
-- Its place in your Custom Sections list (1 = first, the highest priority), and moving it up or down.
function S:Priority(id) for i, c in ipairs(self:Customs()) do if c.id == id then return i end end end
function S:Reorder(id, delta)
	local list, i = ns.db.customSections, self:Priority(id)
	local j = i and (i + delta)
	if not (i and j and j >= 1 and j <= #list) then return false end
	list[i], list[j] = list[j], list[i]
	ns:Fire("SETTINGS_CHANGED", "customSections")
	self:Reapply(); self:RefreshManager()
	return true
end
-- What a set of rules would do right now, over your bags and bank (each item once): here, the items that would land in
-- the section; elsewhere, the ones that fit but are decided first, as { rec, why }. skip: the section being edited (its
-- own rules don't count against it); a new section is last in priority, so every other rule section comes first.
-- sheets (1.10.0-beta5): the tabs the section is set to show on (nil: every sheet). An item counts where it is on one
-- of those tabs at all, and only the sections shown there can come first.
function S:PreviewRules(rules, skip, sheets)
	local here, elsewhere, seen = {}, {}, {}
	local Rules = ns.Rules
	if not (Rules and Rules:HasRules(rules)) then return here, elsewhere end
	sheets = S.CleanSheets(sheets)
	local order, at = self:Customs(), nil
	for i, c in ipairs(order) do if c.id == skip then at = i end end
	local bank = ns.bankScanned and ns.bankItems or (ns.SavedBank and ns:SavedBank()) or ns.bankItems or {}
	local memo = {}
	-- why the item doesn't land in the section on one tab (nil: it does)
	local function whyNot(rec, sheet)
		local own = rec.ownCat or ns:Categorize(rec)
		if ns.Junk and ns.Junk:Marked(rec.itemID) then return L["You marked it as junk"] end
		if own == "Junk" or rec.quality == 0 then return L["Grey items always go to Junk"] end
		if own == "Keys" then return L["Keys always stay in Keys"] end   -- (2.4.1)
		if ns.db.favSection and ns.Marks and ns.Marks:IsFavorite(rec.itemID) then return L["You starred it, so it stays in Favorites"] end
		if ns.GearSets and ns.GearSets:Showing() and ns.GearSets:SetsOf(rec) then return L["It's in a gear set"] end
		local moved = self:MovedTo(rec.itemID)
		if moved and moved ~= skip then
			-- (a section you put it in only keeps it where that section is shown)
			local c = self:Custom(moved)
			if not c or self:OnSheet(c, sheet) then return L["You put it in %s yourself"]:format(self:Label(moved)) end
		elseif moved then
			return nil
		end
		-- a rule section above this one (every one, for a new section) that is shown here gets it first
		for i, c in ipairs(order) do
			if at and i >= at then break end
			if c.rules and c.id ~= skip and self:OnSheet(c, sheet) and Rules:Fits(c.rules, rec) then return L["%s is higher on your list"]:format(c.name) end
		end
		return nil
	end
	for listIndex, list in ipairs({ ns.items or {}, bank }) do
		for _, rec in ipairs(list) do
			if rec.itemID and not rec.empty and not seen[rec.itemID] and Rules:Fits(rules, rec) then
				local lands, why, onAny = false, nil, false
				for _, sheet in ipairs(sheets or { false }) do
					sheet = sheet or nil
					if self:OnTab(rec, sheet, listIndex == 2, memo) then
						onAny = true
						local w = whyNot(rec, sheet)
						if not w then lands = true; break end
						why = why or w
					end
				end
				if onAny then
					seen[rec.itemID] = true
					if lands then here[#here + 1] = rec else elsewhere[#elsewhere + 1] = { rec = rec, why = why } end
				end
			end
		end
	end
	return here, elsewhere
end
-- How many different items are in a section: the ones you put there, and the ones in your bags and bank right now.
-- (1.10.0-beta5: a section that only shows on some sheets counts what it holds on those.)
function S:SectionCount(id)
	local seen, n = {}, 0
	for item, to in pairs(self:Moves()) do if to == id and not seen[item] then seen[item] = true; n = n + 1 end end
	local c = self:Custom(id)
	local tabs = c and c.sheets
	local memo = {}
	for listIndex, list in ipairs({ ns.items or {}, ns.bankItems or {} }) do
		for _, rec in ipairs(list) do
			if rec.itemID and not seen[rec.itemID] then
				local inIt = false
				if tabs then
					for _, sheet in ipairs(tabs) do
						if self:OnTab(rec, sheet, listIndex == 2, memo) and self:CatOn(rec, sheet) == id then inIt = true; break end
					end
				else
					inIt = rec.cat == id
				end
				if inIt then seen[rec.itemID] = true; n = n + 1 end
			end
		end
	end
	return n
end
function S:Rename(id, name)
	local c = self:Custom(id)
	name = cleanName(name)
	if not c then return nil, L["That section is gone."] end
	if not name then return nil, L["Enter a name first."] end
	if self:NameTaken(name, id) then return nil, L["There's already a section with that name."] end
	c.name = name
	ns:Fire("SETTINGS_CHANGED", "customSections")
	return true
end
-- Deleting sends its items back to their own sections.
function S:Delete(id)
	local deleted = self:Custom(id)
	local list = ns.db.customSections
	for i, c in ipairs(list) do if c.id == id then table.remove(list, i); break end end
	for item, to in pairs(ns.db.sectionMoves) do if to == id then ns.db.sectionMoves[item] = nil end end
	for i = #ns.db.laneOrder, 1, -1 do if ns.db.laneOrder[i] == id then table.remove(ns.db.laneOrder, i) end end
	ns.db.sectionHide[id] = nil
	-- Its collapse state and the windows' current category filters go too.
	-- Saved and session collapse lists (Remember Which Sections Are Collapsed off uses the session ones).
	local lists = { ns.db.collapsed or {}, ns.db.bankCollapsed or {}, (ns.ui and ns.ui.collapsed) or {}, (ns.uiBank and ns.uiBank.collapsed) or {} }
	-- Each sheet's own collapse list too (Sheet-Specific Views).
	for _, win in ipairs({ "bags", "bank" }) do
		for _, p in pairs((ns.db.sheetPrefs or {})[win] or {}) do
			if type(p) == "table" and type(p.collapsed) == "table" then lists[#lists + 1] = p.collapsed end
		end
	end
	for _, list in ipairs(lists) do
		for i = #list, 1, -1 do if list[i] == id then table.remove(list, i) end end
	end
	-- (1.10.0-beta4: in either form, the older box or a Section rule)
	for _, v in pairs(ns.views or {}) do
		local f = v.st and v.st.filters
		if f then ns.DropFilterSection(f, id) end
	end
	-- Saved sheets filtered on it lose it too; one filtered only by it now
	-- shows every category, and chat says so.
	local label = (deleted and deleted.name) or id
	for _, key in ipairs({ "sheets", "bankSheets" }) do
		for _, sh in ipairs(ns.db[key] or {}) do
			if type(sh.f) == "table" and ns.DropFilterSection(sh.f, id) then
				-- (2.3.0-beta1, the plain-words pass, batch 2 #11 and audit #23)
				ns:Print(L["The tab \"%s\" was filtered by the section %s. It now shows every section."], sh.n or "?", label)
			end
		end
	end
	ns:Fire("SETTINGS_CHANGED", "customSections")
	self:Reapply(); self:RefreshManager()
end
-- Show When Empty: the overall setting is the master switch; while it's on,
-- each custom section follows its own choice (on unless turned off).
function S:ShowsEmpty(id)
	local c = self:Custom(id)
	return (ns.db.showEmptySections and c and c.showEmpty ~= false) and true or false
end
-- (2.3.0-beta1, Shweep: "we need to make sure pinned sections is understood and that under Pinned Sections we offer a
-- way to change that behavior") A pinned section always showed while empty. Now Show Empty Pinned Sections (on, as
-- before) is its master switch, as Show Empty Custom Sections is the others'; each section's own choice counts for both.
function S:ShowsEmptyPinned(id)
	local c = self:Custom(id)
	return (ns.db.showEmptyPinned ~= false and c and c.showEmpty ~= false) and true or false
end
function S:SetShowEmpty(id, on)
	local c = self:Custom(id)
	if not c then return end
	-- (only "false" is stored; on means the key is absent)
	if on then c.showEmpty = nil else c.showEmpty = false end
	ns:Fire("SETTINGS_CHANGED", "customSections")
	ns:RefreshViews(true)
end
function S:ItemCount(id)
	local n = 0
	for _, to in pairs(self:Moves()) do if to == id then n = n + 1 end end
	return n
end

------------------------------------------------------------------------
-- Show at Vendor / Show at AH
------------------------------------------------------------------------
function S:Shown(id, where)
	local h = ns.db.sectionHide and ns.db.sectionHide[id]
	return not (h and h[where])
end
function S:SetShown(id, where, show)
	local all = ns.db.sectionHide
	local h = all[id] or {}
	h[where] = (not show) or nil
	all[id] = next(h) and h or nil
	ns:RefreshViews(true)
end
-- "vendor", "ah" or nil: where you are right now.
function S:Where()
	if ns.ui.atVendor then return "vendor" elseif ns.ui.atAH then return "ah" end
end
-- The section a record shows under for hiding (gear sets, all together as
-- "~gs", then Favorites, count as their own).
-- sheet (1.10.0-beta5): the tab the record is shown on, where a section that only shows on some sheets counts.
function S:EffectiveSection(rec, sheet)
	local GS = ns.GearSets
	if GS and GS:Showing() and GS:SetsOf(rec) then return "~gs" end
	-- (2.4.1) a key starred before 2.4.1 is in Keys, not Favorites, so Favorites' hiding doesn't hide it
	if rec.cat ~= "Junk" and rec.cat ~= "Keys" and ns.db.favSection and ns.Marks and rec.itemID and ns.Marks:IsFavorite(rec.itemID) then return "~fav" end
	return self:CatOn(rec, sheet)
end
-- In a section hidden where you are (whether or not Show Them is on).
function S:WouldHide(rec, sheet)
	local where = self:Where()
	if not where or not rec or rec.empty then return false end
	return not self:Shown(self:EffectiveSection(rec, sheet), where)
end
function S:HiddenNow(rec, sheet)
	if ns.ui.showHidden then return false end
	return self:WouldHide(rec, sheet)
end
function S:HidingAny()
	local where = self:Where()
	if not where then return false end
	for _, h in pairs(ns.db.sectionHide or {}) do if h[where] then return true end end
	return false
end

-- The moved-items window refreshes itself if it's open (Frames/SectionsUI.lua).
function S:RefreshManager() if self.RefreshMovedWindow then self:RefreshMovedWindow() end end

ns:OnSignal("ADDON_READY", function()
	local function at(flag, on) return function()
		ns.ui[flag] = on
		ns.ui.showHidden = false   -- each visit starts with your hidden sections hidden
		ns:RefreshViews(true)
	end end
	ns:On("MERCHANT_SHOW", at("atVendor", true)); ns:On("MERCHANT_CLOSED", at("atVendor", false))
	ns:On("AUCTION_HOUSE_SHOW", at("atAH", true)); ns:On("AUCTION_HOUSE_CLOSED", at("atAH", false))
	-- A profile switch brings its own moves and sections, and closes anything
	-- open that was acting on the old profile's sections.
	-- (1.5.0-beta9) Split Consumables: on, off, a type ticked or unticked, or another profile
	ns:OnSignal("SETTINGS_CHANGED", function(key)
		if key == "splitCons" or key == "splitConsTypes" or key == "splitGear" or key == "splitGearTypes" or key == nil then S:ReclassifyConsumables() end
	end)
	if ns.db and ns.db.splitCons then S:EnsureConsOrder(); ns:ConsSplitChanged() end
	if ns.db and ns.db.splitGear then S:EnsureGearOrder(); ns:ConsSplitChanged() end
	ns:OnSignal("SETTINGS_CHANGED", function(key)
		if key ~= nil then return end
		-- (each one on its own: any of them may never have been opened)
		-- Session collapse state belongs to the old profile's sections: reset
		-- only when the active profile was really switched, reset or replaced
		-- (deleting another profile re-activates this one and keeps it).
		if ns.ui and ns.ui.collapseReset then
			ns.ui.collapseReset = nil
			if ns.ui.collapsed then wipe(ns.ui.collapsed) end
			if ns.uiBank and ns.uiBank.collapsed then wipe(ns.uiBank.collapsed) end
		end
		-- A window's live filters may name a section this profile doesn't have
		-- (a choice made on All or a built-in tab): it would hide every row.
		for _, v in pairs(ns.views or {}) do
			if v.st and v.st.filters and ns.PruneFilterCategories then ns.PruneFilterCategories(v.st.filters, S:Customs()) end
		end
		if ns.promptFrame and ns.promptFrame:IsShown() then ns.promptFrame:Hide() end
		if ns.menuFrame and ns.menuFrame:IsShown() then ns.menuFrame:Hide() end
		if S.movedFrame and S.movedFrame:IsShown() then S.movedFrame:Hide() end
		local c = ns.Popups and ns.Popups.confirm
		if c and c:IsShown() and c.sections then c:Hide() end
		S:Reapply()
	end)
end)
