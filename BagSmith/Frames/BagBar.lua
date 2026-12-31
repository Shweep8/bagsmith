--[[
	Frames/BagBar.lua

	The bag strip in the bags window, like the bank window's Bank Bags strip
	and in the same place (just under the toolbar): the backpack, the four bag
	slots and the reagent bag slot, after a narrow Keys slot (Forever has no
	keyring: hover lists your keys, click shows only them), in Blizzard's bag
	bar order (backpack at the far right). Hover a bag for its
	name and free slots;
	drag a bag on to equip or swap it,
	drag it off to take it out; click to open or close that bag's own window.
	(No highlight of the bag's items on hover for now, by Shweep's call.)
	A wide button left of the footer counts shows or hides the strip; the
	choice is remembered. It works in Travel Mode too (the strip sits under
	the title row there).

	Optional (Settings > General): hide Blizzard's own bag bar. It's faded out
	and made click-through rather than removed, so Edit Mode isn't disturbed
	and turning the setting off brings it back at once.
--]]
local ADDON, ns = ...
local L = ns.L
local BB = {}
ns.BagBar = BB

local SLOT = 34
local KEY_W = 18   -- the narrow Keys slot at the left, like the button's icon
-- The classic client's keyring button art (narrow and tall, made for this
-- spot), if Forever still has it; otherwise BagSmith's drawn vertical key.
local KEYRING_ART = "Interface\\Buttons\\UI-Button-KeyRing"
local KEYRING_COORDS = { 0, 0.5625, 0, 0.609375 }
local DRAWN_KEY = "Interface\\AddOns\\BagSmith\\Media\\ui-key.tga"
function BB:KeyArt()
	if BB.keyArt == nil then
		local id = type(GetFileIDFromPath) == "function" and GetFileIDFromPath(KEYRING_ART)
		BB.keyArt = (id and id ~= 0) and "blizzard" or "drawn"
	end
	return BB.keyArt
end
local EMPTY = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag"
BB.EMPTY = EMPTY   -- the empty bag slot picture (the bank strip uses it too, in Classic)
local BACKPACK = "Interface\\Buttons\\Button-Backpack-Up"

-- Blizzard's bag bar order, right to left from the backpack: the reagent bag
-- at the left, then bags 4 down to 1, the backpack at the far right.
local function bags()
	local reagent, normal = {}, {}
	for _, b in ipairs(ns.BAGS) do
		if b ~= ns.KEYRING then
			if ns:IsReagentBag(b) then reagent[#reagent + 1] = b else normal[#normal + 1] = b end
		end
	end
	table.sort(normal, function(a, b) return a > b end)
	for _, b in ipairs(normal) do reagent[#reagent + 1] = b end
	return reagent
end
-- (2.4.0-beta1, a player's report: "6 of 90 slots free" when all six were in the Reagent Bag) The free slots by kind of
-- bag. What each special bag holds, in a few words (the strip's second line) and a sentence (the tooltips). Forever's
-- own Reagent, Cooking and Trinket Bags get their names and free slots only (Shweep: "name and slots is perfectly fine").
BB.HOLDS = {
	quiver = { L["arrows only"], L["Holds arrows only."] },
	ammo = { L["bullets only"], L["Holds bullets only."] },
	soul = { L["Soul Shards only"], L["Holds Soul Shards only."] },
	herb = { L["herbs only"], L["Holds herbs only."] },
	enchanting = { L["enchanting only"], L["Holds enchanting materials only."] },
	engineering = { L["engineering only"], L["Holds engineering parts and tools only."] },
	mining = { L["mining only"], L["Holds ore, stone, bars and gems only."] },
	leatherworking = { L["leather only"], L["Holds leather and hides only."] },
	fishing = { L["fishing gear only"], L["Holds fishing gear only."] },
}
BB.TEXT_MAX = 170   -- the widest the strip's words may grow before they take a shorter form
BB.LOOT_NOTE = L["Loot that isn't one of these needs a free slot in your ordinary bags."]
local function hexOf(key)
	local r, g, b = ns:BagKindColor(key)
	return ("|cff%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
BB.HexOf = hexOf
local function invFor(bag)
	if bag == 0 then return nil end
	return C_Container.ContainerIDToInventoryID and C_Container.ContainerIDToInventoryID(bag) or nil
end
local function bagName(bag) return ns:BagName(bag) or L["Bag %s"]:format(tostring(bag)) end
-- The kind of a bag in the strip: "reagent", a special kind's key, or nil for an ordinary bag.
local function kindOf(bag)
	if ns:IsReagentBag(bag) then return "reagent" end
	local info = ns.bagInfo[bag]
	return info and info.kind or nil
end
BB.KindOf = kindOf
-- (2.4.0-beta1) a special bag's tooltip line: what goes in it (nothing for an ordinary bag, or a kind not described)
-- (2.4.0-beta4, Shweep: "a nice soft brown font for the bag info in tooltip ... so it stands out better"; "#D4B48C is
-- fine") A bag's own information in its tooltip, its free slots and what it holds, in a soft brown; the click hint
-- stays grey.
BB.INFO = { 212 / 255, 180 / 255, 140 / 255 }
function BB:InfoLine(text, wrap) ns.TipLine(GameTooltip, text, BB.INFO[1], BB.INFO[2], BB.INFO[3], wrap) end
function BB:HoldsLine(bag)
	local holds = BB.HOLDS[kindOf(bag) or ""]
	if holds then BB:InfoLine(holds[2], true) end
end
-- Your ordinary bags' free and total slots, and each special kind you carry ({ key, free, total }), in Settings' order.
function BB:FreeKinds(list)
	local g, gt, r, rt, special = ns:FreeSlots(list or bags())
	local kinds = {}
	if (rt or 0) > 0 then kinds[#kinds + 1] = { key = "reagent", free = r, total = rt } end
	for _, k in ipairs(ns:BagKindsSorted()) do
		local v = k.key ~= "reagent" and special and special[k.key]
		if v and (v.total or 0) > 0 then kinds[#kinds + 1] = { key = k.key, free = v.free or 0, total = v.total } end
	end
	return g or 0, gt or 0, kinds
end
-- The words beside the bags. Only ordinary bags: "Bags" and their free slots, as before. With a special bag: your
-- ordinary bags' free slots, then the special bags' in their colors: one kind, its free slots and what it holds (or its
-- name); more, each one's name and free slots. Too wide for the strip: a shorter form (the tooltip has it all).
function BB:FreeLines(bar)
	local g, gt, kinds = self:FreeKinds()
	bar.freeKinds = #kinds
	if #kinds == 0 then
		bar.line1:Hide(); bar.label:Show()
		bar.label:SetText(L["Bags"])
		bar.label:SetTextColor(ns.Skins:Color("accent"))
		bar.hint:SetText(L["%d of %d slots free"]:format(g, gt))
		bar.hint:SetTextColor(ns.Skins:Color("muted"))
		return math.max(bar.label:GetStringWidth(), bar.hint:GetStringWidth())
	end
	bar.label:Hide(); bar.line1:Show()
	bar.line1:SetText(L["%d of %d slots free"]:format(g, gt))
	bar.line1:SetTextColor(1, 1, 1)
	bar.hint:SetTextColor(1, 1, 1)
	-- each form as { plain words, the words in color }: measured plain, shown in color
	local forms = {}
	if #kinds == 1 then
		local k = kinds[1]
		local holds = BB.HOLDS[k.key]
		local words = holds and L["%d of %d free, %s"]:format(k.free, k.total, holds[1]) or L["%d of %d free in %s"]:format(k.free, k.total, ns:BagKindName(k.key))
		forms[1] = { words, hexOf(k.key) .. words .. "|r" }
		local short = L["%d of %d free"]:format(k.free, k.total)
		forms[2] = { short, hexOf(k.key) .. short .. "|r" }
	else
		local plainParts, parts, total = {}, {}, 0
		for _, k in ipairs(kinds) do
			local words = ("%d %s"):format(k.free, ns:BagKindName(k.key))
			plainParts[#plainParts + 1] = words; parts[#parts + 1] = hexOf(k.key) .. words .. "|r"; total = total + k.free
		end
		forms[1] = { table.concat(plainParts, ", "), table.concat(parts, ", ") }
		local short = L["%d free in special bags"]:format(total)
		forms[2] = { short, short }
	end
	local width = 0
	for i, f in ipairs(forms) do
		bar.hint:SetText(f[1]); width = bar.hint:GetStringWidth()
		if i == #forms or width <= BB.TEXT_MAX then bar.hint:SetText(f[2]); break end
	end
	return math.max(bar.line1:GetStringWidth(), width)
end
-- Hovering the words: every kind of bag you carry, its free slots, and what it holds. bank: the bank window's strip,
-- for the bags in your bank (2.4.0-beta1, Shweep: "yes add bank as suggested"), without the note about loot.
function BB:FreeTooltip(owner, bank)
	if not ns.TooltipsOK() then return end
	local g, gt, kinds = self:FreeKinds(bank and ns.BANK_BAGS or nil)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	ns.TipText(GameTooltip, L["Free slots"], 1, 0.82, 0)
	local name = bank and L["Bank"] or L["Bags"]
	GameTooltip:AddDoubleLine(#kinds > 0 and L["%s (anything fits)"]:format(name) or name, ("%d / %d"):format(g, gt), 1, 1, 1, 1, 1, 1)
	for _, k in ipairs(kinds) do
		local r, gg, b = ns:BagKindColor(k.key)
		GameTooltip:AddDoubleLine(ns:BagKindName(k.key), ("%d / %d"):format(k.free, k.total), r, gg, b, 1, 1, 1)
		local holds = BB.HOLDS[k.key]
		if holds then BB:InfoLine(holds[2], true) end
	end
	if #kinds > 0 and not bank then ns.TipLine(GameTooltip, BB.LOOT_NOTE, 0.55, 0.54, 0.5, true) end
	GameTooltip:Show()
end
-- Each bag's own free slots, on its picture: white for an ordinary bag, the bag's color for a special one. In the
-- corner a stack count uses; the top corner when the bag wears the picture of what it's assigned to there. (The bank
-- window's strip uses it too, for the bags in your bank.)
function BB:SlotCount(b)
	local info = b.altKey and b.altInfo or (b.bag and ns.bagInfo[b.bag])   -- (2.6.0-beta1) another character's: as saved
	if not (info and (tonumber(info.size) or 0) > 0) then if b.freeCount then b.freeCount:Hide() end; return end
	if not b.freeCount then
		b.freeCount = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
		if b.freeCount.SetJustifyH then b.freeCount:SetJustifyH("RIGHT") end
	end
	local fc = b.freeCount
	fc:ClearAllPoints()
	if b.sortMark and b.sortMark:IsShown() then fc:SetPoint("TOPRIGHT", -2, -2) else fc:SetPoint("BOTTOMRIGHT", -2, 2) end
	fc:SetText(tostring(tonumber(info.free) or 0))
	local kind
	if b.altKey then kind = (info.reagent and "reagent") or (type(info.kind) == "string" and info.kind) or nil else kind = kindOf(b.bag) end
	if kind then fc:SetTextColor(ns:BagKindColor(kind)) else fc:SetTextColor(1, 1, 1) end
	fc:Show()
end

function BB:Open() return ns.db and ns.db.bagBar and not ns.db.hideBagBarBtn and true or false end   -- in Travel Mode too
-- (2.2.0-beta1) not with Hide the Bag Bar Button: nothing else would close it

-- Open or close one bag's own window (only that one, if none were open).
function BB:ToggleWindow(bag)
	if ns:IsReagentBag(bag) then
		local _, r = ns.SessionWindows(); ns.ui.reagentWindow = not r
	else
		local v = rawget(ns.Window.bagViews, bag)   -- (1.6.2-beta1) only looks: a window not built yet isn't open
		ns.ui.closedBags = ns.ui.closedBags or {}
		if v and v:IsShown() then
			ns:CloseBagWindow(bag, false)   -- the same as its X
		else
			local b = ns.SessionWindows()
			if not b then
				ns.ui.bagWindows = true
				for _, other in ipairs(ns.BAGS) do if other ~= bag then ns.ui.closedBags[other] = true end end
			end
			ns.ui.closedBags[bag] = nil
		end
	end
	if ns.Window.main then ns.Window.main:SyncTools() end
	ns:RefreshViews(true)
end

local function tooltip(btn)
	if not ns.TooltipsOK() then return end
	GameTooltip:SetOwner(btn, "ANCHOR_TOP")
	if btn.altKey then BB:AltTooltip(btn); return end   -- (2.6.0-beta1)
	local info = ns.bagInfo[btn.bag]
	if btn.inv and GetInventoryItemLink("player", btn.inv) then
		GameTooltip:SetInventoryItem("player", btn.inv)
	elseif btn.bag == 0 then
		ns.TipText(GameTooltip, bagName(0), 1, 1, 1)
	else
		ns.TipText(GameTooltip, ns:IsReagentBag(btn.bag) and L["Empty Reagent Bag Slot"] or L["Empty Bag Slot"], 1, 1, 1)
		ns.TipLine(GameTooltip, L["Drop a bag here"], 0.6, 0.6, 0.6)
	end
	if info and (info.size or 0) > 0 then
		BB:InfoLine(L["%d of %d slots free"]:format(info.free or 0, info.size))
		BB:HoldsLine(btn.bag)   -- (2.4.0-beta1) a special bag: what goes in it
		-- (2.0.0-beta12) what the game is told about this bag: "Assigned To: Equipment", "Ignore this bag: Cleanup"
		if ns.BagSorting then for _, line in ipairs(ns.BagSorting:TipLines(btn.bag)) do ns.TipLine(GameTooltip, line, 1, 0.82, 0) end end
		ns.TipLine(GameTooltip, L["Click to open or close its own window"], 0.6, 0.6, 0.6)
	end
	GameTooltip:Show()
end

-- Classic: each slot gets the frame art of Blizzard's own bag bar slots,
-- read from Blizzard's bag button (its normal texture's atlas or file and
-- its size relative to the button); if that can't be read, the classic slot
-- border (UI-Quickslot2). Modern keeps BagSmith's flat thin border.
function BB:SlotFrameArt()
	if BB.slotFrame ~= nil then return BB.slotFrame end
	local art
	for _, name in ipairs({ "CharacterBag0Slot", "MainMenuBarBackpackButton" }) do
		local btn = _G[name]
		local nt = type(btn) == "table" and btn.GetNormalTexture and btn:GetNormalTexture()
		if nt then
			local atlas = nt.GetAtlas and nt:GetAtlas()
			local file = nt.GetTexture and nt:GetTexture()
			local bw, nw = btn.GetWidth and btn:GetWidth(), nt.GetWidth and nt:GetWidth()
			local scale = (bw and nw and bw > 0 and nw > 0) and (nw / bw) or 1
			if atlas and atlas ~= "" then art = { atlas = atlas, scale = scale, from = name .. " (" .. atlas .. ")" }
			elseif file and file ~= "" then art = { file = file, scale = scale, from = name } end
			if art then break end
		end
	end
	BB.slotFrame = art or { file = "Interface\\Buttons\\UI-Quickslot2", scale = 64 / 37, from = "classic slot border (UI-Quickslot2)" }
	return BB.slotFrame
end
-- One helper for both strips (this one and the bank window's Bank Bags):
-- the frame is made the first time Classic is on for that slot, then only
-- shown or hidden. sublevel (optional) puts it under the slot's own overlay
-- art (the bank's plus on the slot for sale).
function BB:ClassicFrame(b, on, sublevel)
	if on and not b.classicFrame then
		local art = BB:SlotFrameArt()
		local t = b:CreateTexture(nil, "OVERLAY", nil, sublevel)
		if art.atlas then t:SetAtlas(art.atlas) else t:SetTexture(art.file) end
		t:SetSize(b:GetWidth() * art.scale, b:GetHeight() * art.scale); t:SetPoint("CENTER")
		b.classicFrame = t
	end
	if b.classicFrame then b.classicFrame:SetShown(on and true or false) end
end

local function drop(btn)
	if not CursorHasItem() then return false end
	if btn.bag == 0 then if PutItemInBackpack then PutItemInBackpack() end
	elseif btn.inv then
		-- (1.7.1-beta1) a bag stored in the bag it should replace: BagSmith moves it out first and swaps it in
		if not (ns.SwapHint and ns.SwapHint.Intercept and ns.SwapHint:Intercept(btn.bag, btn.inv)) then PutItemInBag(btn.inv) end
	end
	return true
end

local function makeSlot(parent, bag)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetSize(SLOT, SLOT)
	b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b.bsBagSlot = true   -- (2.5.0-beta15) a bag slot, for the controller (Y's menu, its words while holding a bag)
	b:SetScript("OnClick", function(self)
		if self.altKey then return end   -- (2.6.0-beta1) another character's bag: only to look at
		if drop(self) then return end
		if (ns.bagInfo[self.bag] and ns.bagInfo[self.bag].size or 0) > 0 then BB:ToggleWindow(self.bag) end
	end)
	b:SetScript("OnDragStart", function(self) if not self.altKey and self.inv and GetInventoryItemID and GetInventoryItemID("player", self.inv) then PickupBagFromSlot(self.inv) end end)
	b:SetScript("OnReceiveDrag", function(self) if not self.altKey then drop(self) end end)
	b:SetScript("OnEnter", tooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide(); ResetCursor() end)
	ns.HoverWash(b, 0)
	b.bag = bag
	return b
end

-- The narrow Keys slot. Forever has no keyring (keys are ordinary items in
-- your bags), so this slot gives the narrow slot a job: hover lists the keys
-- you carry; click shows only your keys, click again shows everything.
local function keys()
	local out = {}
	for _, r in ipairs(ns.items or {}) do if r.cat == "Keys" then out[#out + 1] = r end end
	table.sort(out, function(a, b) return (a.name or "") < (b.name or "") end)
	return out
end
local function keysOnly()
	local f = ns.ui.filters
	if not (f and f.cat and f.cat.Keys) then return false end
	for k in pairs(f.cat) do if k ~= "Keys" then return false end end
	return true
end
function BB:ToggleKeys()
	local f = ns.ui.filters
	if keysOnly() then
		-- Back to the categories you had, but only in the same filter set
		-- (a sheet or profile switch replaces it; then this just clears Keys).
		local saved = BB.catsBeforeKeys
		f.cat = (saved and saved.filters == f) and saved.cat or {}
		BB.catsBeforeKeys = nil
	else
		local before = {}
		for k, v in pairs(f.cat or {}) do before[k] = v end
		BB.catsBeforeKeys = { filters = f, cat = before }
		f.cat = { Keys = true }
	end
	if ns.Window.main then ns.Window.main:SyncTools() end
	ns:RefreshViews(true)
end
local function keyTooltip(btn)
	if not ns.TooltipsOK() then return end
	GameTooltip:SetOwner(btn, "ANCHOR_TOP")
	ns.TipText(GameTooltip, L["Keys"], 1, 1, 1)
	local list = keys()
	if #list == 0 then
		ns.TipLine(GameTooltip, L["No keys in your bags"], 0.6, 0.6, 0.6)
	else
		for i, r in ipairs(list) do
			if i > 12 then ns.TipLine(GameTooltip, L["and %d more"]:format(#list - 12), 0.6, 0.6, 0.6); break end
			local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[r.quality or 1]
			local name = (r.count or 1) > 1 and ("%s x%d"):format(r.name or "?", r.count) or (r.name or "?")
			if c then ns.TipLine(GameTooltip, name, c.r, c.g, c.b) else ns.TipLine(GameTooltip, name, 1, 1, 1) end
		end
		ns.TipLine(GameTooltip, keysOnly() and L["Click to show everything again"] or L["Click to show only your keys"], 0.6, 0.6, 0.6)
	end
	GameTooltip:Show()
end
local function makeKeySlot(parent)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetSize(KEY_W, SLOT)
	b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	b.icon = b:CreateTexture(nil, "ARTWORK")
	if BB:KeyArt() == "blizzard" then
		b.icon:SetAllPoints(b)
		b.icon:SetTexture(KEYRING_ART); b.icon:SetTexCoord(unpack(KEYRING_COORDS))
		b:SetHighlightTexture(KEYRING_ART .. "-Highlight")
		local hl = b:GetHighlightTexture(); if hl then hl:SetTexCoord(unpack(KEYRING_COORDS)) end
	else
		b.icon:SetSize(14, 28); b.icon:SetPoint("CENTER")
		b.icon:SetTexture(DRAWN_KEY)
		b.drawn = true
	end
	b:SetScript("OnClick", function() BB:ToggleKeys() end)
	b:SetScript("OnEnter", keyTooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	ns.HoverWash(b, 0)
	return b
end

-- The strip's status only (free slots, bag icons, key dimming, open-window
-- borders), with no layout: used while rows hold still under the pointer.
function BB:UpdateStatus(bar)
	if not (bar and bar.label and bar:IsShown()) or bar.altKey then return end   -- (2.6.0-beta1) another character's: as saved
	BB:FreeLines(bar)   -- (2.4.0-beta1) by kind of bag
	local ks = bar.keySlot
	if ks then ks.icon:SetAlpha(#keys() > 0 and 1 or 0.5); if not ks.drawn then ks.icon:SetDesaturated(#keys() == 0) end end
	for _, b in ipairs(bar.slots or {}) do
		if b:IsShown() and b.bag then
			b.inv = invFor(b.bag)
			local tex = b.bag == 0 and BACKPACK or (b.inv and GetInventoryItemTexture("player", b.inv))
			b.icon:SetTexture(tex or EMPTY); b.icon:SetDesaturated(tex == nil); b.icon:SetAlpha(tex and 1 or 0.5)
			BB:SlotCount(b)
		end
	end
end

------------------------------------------------------------------------
-- Another character's bags (2.6.0-beta1)
------------------------------------------------------------------------
-- (2.6.0-beta1, a player on Discord: "Is there a way to see what size bags your alts have equipped? I had a bag drop
-- tonight and I couldn't figure out who needed it the most", and Shweep: "showing bag bar in a read only as you swap
-- between alts") With another character picked in the top left, the strip shows that character's bags as BagSmith last
-- saved them: each bag's picture, its free slots on it, and on hover its name and slots. Only to look at: nothing to
-- click, drag, equip or take out, and no Keys slot. A bag's picture comes from its item ID (saved since 2.6.0-beta1,
-- ns:BagItemID), else from its name among the items BagSmith has saved for any character (bags and bank) or the game
-- already knows, else a plain bag.
BB.ALT_BAG_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
BB.ALT_NOTE = L["As of this character's last login"]
function BB:AltData(key)
	local c = BagSmithDB and BagSmithDB.cache
	local d = type(c) == "table" and c[key] or nil
	return type(d) == "table" and d or nil
end
-- (2.6.0-beta3) Forever keeps the item calls under C_Item (its plain GetItemInfoInstant is gone: Shweep's test in game,
-- "attempt to call a nil value"), so C_Item's are asked first and the plain ones only where a client still has them.
local function iconOfID(id)
	if C_Item and type(C_Item.GetItemIconByID) == "function" then
		local ok, t = pcall(C_Item.GetItemIconByID, id); if ok and t then return t end
	end
	if C_Item and type(C_Item.GetItemInfoInstant) == "function" then   -- (its fifth answer: the picture)
		local ok, _, _, _, _, t = pcall(C_Item.GetItemInfoInstant, id); if ok and t then return t end
	end
	if type(GetItemIcon) == "function" then local ok, t = pcall(GetItemIcon, id); if ok and t then return t end end
	return nil
end
BB.IconOfID = iconOfID
-- an item's picture by its name, if the game already knows the item
local function iconOfName(name)
	for _, fn in ipairs({ C_Item and C_Item.GetItemInfo, rawget(_G, "GetItemInfo") }) do
		if type(fn) == "function" then
			local ok, _, _, _, _, _, _, _, _, _, icon = pcall(fn, name)
			if ok and icon then return icon end
		end
	end
	return nil
end
-- a saved bag's name without the slot's mark ("Linen Bag (3)")
local function bareName(name)
	return type(name) == "string" and (name:gsub(" %(%d+%)$", "")) or nil
end
-- every item name BagSmith has saved for any character, with its picture (made once a session: other characters' saved
-- items don't change while you play)
function BB:NameIcons()
	if BB.nameIcons then return BB.nameIcons end
	local map = {}
	for _, data in pairs(BagSmithDB and type(BagSmithDB.cache) == "table" and BagSmithDB.cache or {}) do
		if type(data) == "table" then
			for _, list in ipairs({ data.items, data.bank }) do
				if type(list) == "table" then
					for _, r in ipairs(list) do
						if type(r) == "table" and type(r.name) == "string" and r.name ~= "" and map[r.name] == nil then
							local t = (type(r.icon) == "number" or type(r.icon) == "string") and r.icon or nil
							if not t and tonumber(r.itemID) then t = iconOfID(tonumber(r.itemID)) end
							if t then map[r.name] = t end
						end
					end
				end
			end
		end
	end
	BB.nameIcons = map
	return map
end
function BB:AltIcon(info)
	if type(info) ~= "table" then return nil end
	local id = tonumber(info.id)
	if id then local t = iconOfID(id); if t then return t end end
	local name = bareName(info.name)
	if not name or name == "" then return nil end
	local t = BB:NameIcons()[name]
	if t then return t end
	return iconOfName(name)
end

------------------------------------------------------------------------
-- Every bag's ID, from the game's own list (2.6.0-beta3)
------------------------------------------------------------------------
-- (Shweep: "find IDs of every single bag in the game so that way we could have a way to add them as almost a migration
-- when this loads instead of having to wait for everyone to log into their next character", then "would a command in
-- game do the same thing?", and "go ahead") Bags saved before 2.6.0-beta1 have a name and a size but no ID, so their
-- pictures waited for that character's next login. The first time BagSmith shows such a bag, it looks through the game's
-- own item list for every bag and quiver (by what each item is, not by its name), asks the game their names (in the
-- player's own language), matches them to the saved bags' names and saves the IDs into every character's saved bags.
-- Once for the account: a little each frame, waiting while in combat, quiet. A name it can't match isn't looked for
-- again until the game itself changes (a new build).
BB.LEARN_MAX_ID = 400000   -- the highest item ID looked at (2.6.0-beta5: Forever's run to about 280000, ForeverDB)
BB.LEARN_STEP = 1500       -- item IDs looked at each frame
BB.LEARN_ASK = 20          -- names asked of the game each frame
BB.LEARN_WAIT = 20         -- seconds to wait for names the game hasn't sent yet
BB.LEARN_CLASSES = { [1] = true, [11] = true }   -- Container (bags), Quiver (quivers, ammo pouches)
local learn = { state = "idle" }
BB.learn = learn
local function gameBuild()
	if type(GetBuildInfo) ~= "function" then return "?" end
	local ok, _, build = pcall(GetBuildInfo)
	return ok and tostring(build or "?") or "?"
end
local function nameOfID(id)
	for _, fn in ipairs({ C_Item and C_Item.GetItemNameByID, C_Item and C_Item.GetItemInfo, rawget(_G, "GetItemInfo") }) do
		if type(fn) == "function" then
			local ok, name = pcall(fn, id)
			if ok and type(name) == "string" and name ~= "" then return name end
		end
	end
	return nil
end
-- every character's saved bags (and bank bags) with a name but no ID, by name: { name = { info, ... } }, and how many
-- names. Not your own bags: they're saved afresh, with their IDs, every time BagSmith saves (your bank's only at the bank).
function BB:BagsWithoutID()
	local want, n = {}, 0
	local skip = { [tostring(ns.BACKPACK or 0)] = true, [tostring(ns.KEYRING)] = true, [tostring(ns.BANK)] = true }
	local me = ns.CharKey and ns:CharKey() or nil
	for key, data in pairs(BagSmithDB and type(BagSmithDB.cache) == "table" and BagSmithDB.cache or {}) do
		if type(data) == "table" then
			for _, field in ipairs(key == me and { "bankBags" } or { "bags", "bankBags" }) do
				local t = data[field]
				if type(t) == "table" then
					for k, info in pairs(t) do
						if type(info) == "table" and not skip[tostring(k)] and not tonumber(info.id) and (tonumber(info.size) or 0) > 0 then
							local name = bareName(info.name)
							if name and name ~= "" and name ~= "Default" then
								if not want[name] then want[name] = {}; n = n + 1 end
								table.insert(want[name], info)
							end
						end
					end
				end
			end
		end
	end
	return want, n
end
-- one name heard: every saved bag of that name gets this ID (the lowest ID wins when two bags share a name)
local function heard(id, name)
	local list = learn.want and learn.want[name]
	if not list then return end
	local had = learn.got[name]
	if had and had <= id then return end
	if not had then learn.left = learn.left - 1 end
	learn.got[name] = id
	for _, info in ipairs(list) do info.id = id end
	learn.idle = 0
end
local function finish()
	learn.state = "done"
	if learn.frame then learn.frame:SetScript("OnUpdate", nil) end
	local missed = {}
	for name in pairs(learn.want or {}) do if not learn.got[name] then missed[name] = true end end
	if BagSmithDB then BagSmithDB.bagIDScan = { build = gameBuild(), missed = missed } end
	learn.want, learn.queue, learn.pending = nil, nil, nil
	if next(learn.got) and ns.RefreshViews then ns:RefreshViews() end   -- (the pictures, where a strip shows them)
end
local function tick(_, elapsed)
	if learn.state ~= "running" then return end
	if InCombatLockdown and InCombatLockdown() then return end   -- (never in combat: it waits)
	learn.idle = learn.idle + (tonumber(elapsed) or 0)
	-- the game's list, a stretch at a time: bags and quivers, by what they are
	local instant = C_Item and C_Item.GetItemInfoInstant
	local last = math.min(learn.nextID + BB.LEARN_STEP - 1, BB.LEARN_MAX_ID)
	for id = learn.nextID, last do
		local ok, _, _, _, _, _, classID = pcall(instant, id)
		if ok and BB.LEARN_CLASSES[classID] then learn.queue[#learn.queue + 1] = id end
	end
	learn.nextID = last + 1
	-- their names, a few at a time; the ones the game must send arrive later (GET_ITEM_INFO_RECEIVED)
	for _ = 1, BB.LEARN_ASK do
		local id = table.remove(learn.queue, 1)
		if not id then break end
		local name = nameOfID(id)
		if name then heard(id, name)
		else
			learn.pending[id] = true; learn.idle = 0
			if C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then pcall(C_Item.RequestLoadItemDataByID, id) end
		end
	end
	local walked = learn.nextID > BB.LEARN_MAX_ID and #learn.queue == 0
	if learn.left <= 0 or (walked and (next(learn.pending) == nil or learn.idle >= BB.LEARN_WAIT)) then finish() end
end
-- Start it if a shown bag needs it; once a session at most, and not again for names already looked for in this build.
function BB:LearnBagIDs()
	if learn.state ~= "idle" then return end
	learn.state = "done"
	if not (C_Item and type(C_Item.GetItemInfoInstant) == "function") then return end
	local want, n = BB:BagsWithoutID()
	if n == 0 then return end
	local rec = BagSmithDB and BagSmithDB.bagIDScan
	if type(rec) == "table" and rec.build == gameBuild() and type(rec.missed) == "table" then
		local fresh = false
		for name in pairs(want) do if not rec.missed[name] then fresh = true; break end end
		if not fresh then return end
	end
	learn.state, learn.want, learn.left, learn.got = "running", want, n, {}
	learn.nextID, learn.queue, learn.pending, learn.idle = 1, {}, {}, 0
	if not learn.listening then
		learn.listening = true
		ns:On("GET_ITEM_INFO_RECEIVED", function(id)
			id = tonumber(id)
			if learn.state ~= "running" or not (id and learn.pending[id]) then return end
			learn.pending[id] = nil
			local name = nameOfID(id)
			if name then heard(id, name) end
		end)
	end
	learn.frame = learn.frame or CreateFrame("Frame")
	learn.frame:SetScript("OnUpdate", tick)
end
local function altKind(info)
	return (info.reagent and "reagent") or (type(info.kind) == "string" and info.kind) or nil
end
-- their ordinary bags' free and total slots, and each special kind's ({ key, free, total }), in Settings' order; list:
-- only those bags (the strip's), else every saved bag
function BB:AltFree(saved, list)
	saved = type(saved) == "table" and saved or {}
	local keys = {}
	if list then for _, bag in ipairs(list) do keys[#keys + 1] = tostring(bag) end
	else for k in pairs(saved) do keys[#keys + 1] = k end end
	local g, gt, byKind, kinds = 0, 0, {}, {}
	for _, k in ipairs(keys) do
		local info = saved[k]
		if type(info) == "table" and tostring(k) ~= tostring(ns.KEYRING) then
			local size, free = tonumber(info.size) or 0, tonumber(info.free) or 0
			local kind = altKind(info)
			if kind then
				local v = byKind[kind] or { free = 0, total = 0 }
				v.free, v.total = v.free + free, v.total + size
				byKind[kind] = v
			else g, gt = g + free, gt + size end
		end
	end
	if byKind.reagent and byKind.reagent.total > 0 then kinds[#kinds + 1] = { key = "reagent", free = byKind.reagent.free, total = byKind.reagent.total } end
	for _, k in ipairs(ns:BagKindsSorted()) do
		local v = k.key ~= "reagent" and byKind[k.key]
		if v and v.total > 0 then kinds[#kinds + 1] = { key = k.key, free = v.free, total = v.total } end
	end
	return g, gt, kinds
end
-- (2.6.0-beta2) a bank tab's own slots (Forever's placeholder "bag", saved under the name ns:BagName gives it)
local function bankTab(info) return type(info) == "table" and info.name == "Default" end
function BB:AltTooltip(btn)
	local info = btn.altInfo
	if info and (tonumber(info.size) or 0) > 0 then
		local name
		if btn.altBank and bankTab(info) then name = L["Bank Tab"]
		else name = (type(info.name) == "string" and info.name ~= "" and info.name) or (btn.bag == 0 and (BACKPACK_TOOLTIP or L["Backpack"])) or L["Bag"] end
		ns.TipText(GameTooltip, name, 1, 1, 1)
		BB:InfoLine(L["%d of %d slots free"]:format(tonumber(info.free) or 0, tonumber(info.size) or 0))
		local holds = BB.HOLDS[altKind(info) or ""]
		if holds then BB:InfoLine(holds[2], true) end
	elseif btn.altBank then
		ns.TipText(GameTooltip, L["Empty Bank Bag Slot"], 1, 1, 1)
	else
		ns.TipText(GameTooltip, ns:IsReagentBag(btn.bag) and L["Empty Reagent Bag Slot"] or L["Empty Bag Slot"], 1, 1, 1)
	end
	ns.TipLine(GameTooltip, btn.altNote or BB.ALT_NOTE, 0.6, 0.6, 0.6)
	GameTooltip:Show()
end
function BB:AltFreeTooltip(owner, bar)
	if not ns.TooltipsOK() then return end
	local g, gt, kinds = BB:AltFree(bar.altSaved, bar.altList)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	ns.TipText(GameTooltip, L["Free slots"], 1, 0.82, 0)
	local name = bar.altBank and L["Bank"] or L["Bags"]
	GameTooltip:AddDoubleLine(#kinds > 0 and L["%s (anything fits)"]:format(name) or name, ("%d / %d"):format(g, gt), 1, 1, 1, 1, 1, 1)
	for _, k in ipairs(kinds) do
		local r, gg, b = ns:BagKindColor(k.key)
		GameTooltip:AddDoubleLine(ns:BagKindName(k.key), ("%d / %d"):format(k.free, k.total), r, gg, b, 1, 1, 1)
	end
	ns.TipLine(GameTooltip, bar.altNote or BB.ALT_NOTE, 0.6, 0.6, 0.6)
	GameTooltip:Show()
end
-- (2.6.0-beta2) the bank's bag slots, in the strip's order: the bank tabs (Forever) or bank bag slots, one per slot
function BB:BankStripBags()
	local out = {}
	for i = 1, (ns.NUM_BANK_BAGS or 0) do out[#out + 1] = ns.NUM_BAGS + i end
	return out
end
-- Another character's bags (the bags strip), or a character's bank bags (the bank window's strip at the bank, or the bags
-- window's Bank tab), as saved: spec = { key, saved, list, label, note, bank, field }. field: which of the bar's slot lists
-- the strip uses (the bags strip shares its own; the bank window's keeps its live slots apart). Read only throughout.
function BB:FillAltStrip(bar, spec)
	bar.altKey, bar.altSaved, bar.altList, bar.altNote, bar.altBank = spec.key, spec.saved, spec.list, spec.note, spec.bank
	BB:MakeLabels(bar)
	if not bar.line1 then bar.line1 = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); bar.line1:SetPoint("LEFT", 10, 6) end
	local saved = type(spec.saved) == "table" and spec.saved or {}
	local g, gt = BB:AltFree(saved, spec.list)
	bar.line1:Hide(); bar.label:Show(); bar.hint:Show()
	bar.label:SetText(spec.label)
	bar.label:SetTextColor(ns.Skins:Color("accent"))
	bar.hint:SetText(L["%d of %d slots free"]:format(g, gt))
	bar.hint:SetTextColor(ns.Skins:Color("muted"))
	local textW = math.max(bar.label:GetStringWidth(), bar.hint:GetStringWidth())
	bar.freeHover:SetSize(textW + 8, SLOT); bar.freeHover:Show()
	local x = textW + 24
	if bar.keySlot then bar.keySlot:Hide() end   -- (their keys: in their items, not a keyring to show)
	local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
	local slots = bar[spec.field]
	if not slots then slots = {}; bar[spec.field] = slots end
	for i, bag in ipairs(spec.list) do
		local b = slots[i]
		if not b then b = makeSlot(bar, bag); slots[i] = b end
		local info = saved[tostring(bag)]
		if type(info) ~= "table" then info = nil end
		b.bag, b.inv, b.altKey, b.altInfo, b.bsBagSlot = bag, nil, spec.key, info, nil   -- (not a bag slot for the gamepad's menu)
		b.altNote, b.altBank = spec.note, spec.bank
		local filled = info and (tonumber(info.size) or 0) > 0
		local tex
		if bag == 0 then tex = BACKPACK
		elseif filled and spec.bank and bankTab(info) then tex = nil   -- (a bank tab's own slots: the empty slot's picture)
		elseif filled then
			tex = BB:AltIcon(info) or BB.ALT_BAG_ICON
			if not tonumber(info.id) then BB:LearnBagIDs() end   -- (2.6.0-beta3) saved before its ID was: find it
		end
		b:SetBackdropColor(0, 0, 0, 0.35)
		BB:ClassicFrame(b, classic)
		if classic then b:SetBackdropBorderColor(0, 0, 0, 0); b.classicFrame:SetVertexColor(1, 1, 1)
		else b:SetBackdropBorderColor(1, 1, 1, 0.12) end
		b.icon:SetTexture(tex or EMPTY); b.icon:SetDesaturated(tex == nil); b.icon:SetAlpha(tex and 1 or 0.5); b.icon:Show()
		if b.sortMark then b.sortMark:Hide() end
		b.sortAtlas = nil
		BB:SlotCount(b)
		b:ClearAllPoints(); b:SetPoint("LEFT", bar, "LEFT", x, 0)
		b:Show()
		x = x + SLOT + 4
	end
	for j = #spec.list + 1, #slots do slots[j]:Hide() end
	return SLOT + 14
end
function BB:FillAlt(bar, key, data)
	return BB:FillAltStrip(bar, { key = key, saved = data.bags, list = bags(), label = L["Bags"], note = BB.ALT_NOTE, field = "slots" })
end
-- (2.6.0-beta2) a character's bank bags as saved at their last bank visit (you, or another character): the bags window's
-- Bank tab, and the bank window's strip with another character picked
BB.ALT_BANK_NOTE = L["As of the last visit to the bank"]
function BB:FillBankAlt(bar, key, data, field)
	return BB:FillAltStrip(bar, { key = key, saved = data.bankBags, list = BB:BankStripBags(), label = L["Bank Bags"], note = BB.ALT_BANK_NOTE, bank = true, field = field or "slots" })
end

-- The words' font strings and their hover, made once.
function BB:MakeLabels(bar)
	if bar.label then return end
	bar.label = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	bar.label:SetPoint("LEFT", 10, 6)
	bar.hint = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	bar.hint:SetPoint("LEFT", 10, -8)
	-- (2.4.0-beta1) with a special bag, the first line is your ordinary bags' free slots, in the small font
	bar.line1 = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	bar.line1:SetPoint("LEFT", 10, 6)
	-- and hovering the words tells the whole of it
	bar.freeHover = CreateFrame("Frame", nil, bar)
	bar.freeHover:SetPoint("LEFT", 6, 0)
	bar.freeHover:EnableMouse(true)
	bar.freeHover:SetScript("OnEnter", function(h) if bar.altKey then BB:AltFreeTooltip(h, bar) else BB:FreeTooltip(h, bar.bankStrip) end end)
	bar.freeHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Fills the strip for the bags window. Returns the height it needs (0 = hidden).
function BB:FillBar(bar)
	-- (2.6.0-beta1) another character picked in the top left: their bags, as last saved (BB:FillAlt)
	local alt = ns.ui.owner and self:AltData(ns.ui.owner) or nil
	-- (2.6.0-beta2) on the Bank tab: the bank bags of whoever's shown (you or another character), as last saved
	local bankTabKey = (ns.ui.sheet == "Bank" and not ns.ui.global) and (ns.ui.owner or ns:CharKey()) or nil
	local bankData = bankTabKey and self:AltData(bankTabKey) or nil
	if bankData and type(bankData.bankBags) ~= "table" then bankData = nil end
	if self:Open() and bankData then
		BB:MakeLabels(bar)
		bar.slots = bar.slots or {}
		return self:FillBankAlt(bar, bankTabKey, bankData, "slots")
	end
	if not self:Open() or (ns.ui.owner and not alt) or ns.ui.global or ns.ui.sheet == "Bank" then   -- (1.9.0-beta3) not in Global Inventory
		for _, b in ipairs(bar.slots or {}) do b:Hide() end
		if bar.keySlot then bar.keySlot:Hide() end
		if bar.label then bar.label:Hide(); bar.hint:Hide(); bar.line1:Hide(); bar.freeHover:Hide() end
		return 0
	end
	bar.slots = bar.slots or {}
	BB:MakeLabels(bar)
	if alt then return self:FillAlt(bar, ns.ui.owner, alt) end
	bar.altKey = nil
	for _, b in ipairs(bar.slots) do b.altKey, b.altInfo, b.bsBagSlot = nil, nil, true end
	local textW = BB:FreeLines(bar)
	bar.hint:Show()
	bar.freeHover:SetSize(textW + 8, SLOT); bar.freeHover:Show()
	local x = textW + 24
	-- The narrow Keys slot first, then the bags.
	bar.keySlot = bar.keySlot or makeKeySlot(bar)
	local ks = bar.keySlot
	local hasKeys = #keys() > 0
	ks:SetBackdropColor(0, 0, 0, 0.35)
	if keysOnly() then local r, g, bl = ns.Skins:Accent(); ks:SetBackdropBorderColor(r, g, bl, 0.9)
	else ks:SetBackdropBorderColor(1, 1, 1, 0.12) end
	if ks.drawn then
		-- The drawn key: gold in Classic, a soft light in Modern.
		if ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() then ks.icon:SetVertexColor(1, 0.82, 0)
		else ks.icon:SetVertexColor(0.85, 0.83, 0.78) end
	else
		ks.icon:SetDesaturated(not hasKeys)
	end
	ks.icon:SetAlpha(hasKeys and 1 or 0.5)
	ks:ClearAllPoints(); ks:SetPoint("LEFT", bar, "LEFT", x, 0); ks:Show()
	x = x + KEY_W + 4
	local list = bags()
	for i, bag in ipairs(list) do
		local b = bar.slots[i]
		if not b then b = makeSlot(bar, bag); bar.slots[i] = b end
		b.bag, b.inv = bag, invFor(bag)
		local tex = bag == 0 and BACKPACK or (b.inv and GetInventoryItemTexture("player", b.inv))
		local classic = ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn()
		b:SetBackdropColor(0, 0, 0, 0.35)
		BB:ClassicFrame(b, classic)
		-- A bag whose own window is open: the accent border (Modern), or a
		-- brighter gold frame (Classic).
		local v = ns.Window.bagViews and rawget(ns.Window.bagViews, bag)   -- (1.6.2-beta1) only looks, never builds
		local open = v and v:IsShown()
		if classic then
			b:SetBackdropBorderColor(0, 0, 0, 0)
			if open then b.classicFrame:SetVertexColor(1, 0.9, 0.55) else b.classicFrame:SetVertexColor(1, 1, 1) end
		elseif open then local r, g, bl = ns.Skins:Accent(); b:SetBackdropBorderColor(r, g, bl, 0.9)
		else b:SetBackdropBorderColor(1, 1, 1, 0.12) end
		b.icon:SetTexture(tex or EMPTY); b.icon:SetDesaturated(tex == nil); b.icon:SetAlpha(tex and 1 or 0.5)
		-- (2.0.0-beta12) a bag assigned to a kind of item wears the game's small picture for it in its corner (the
		-- game's own "several" for more than one); none where the client has no such picture
		local atlas = ns.BagSorting and ns.BagSorting:Atlas(bag) or nil
		if atlas and not b.sortMark then
			b.sortMark = b:CreateTexture(nil, "OVERLAY"); b.sortMark:SetSize(14, 14); b.sortMark:SetPoint("BOTTOMRIGHT", 1, -1)
		end
		if b.sortMark then
			if atlas then b.sortMark:SetAtlas(atlas); b.sortMark:Show() else b.sortMark:Hide() end
		end
		b.sortAtlas = atlas
		BB:SlotCount(b)   -- (2.4.0-beta1) its own free slots
		b:ClearAllPoints(); b:SetPoint("LEFT", bar, "LEFT", x, 0)
		b:Show()
		x = x + SLOT + 4
	end
	for j = #list + 1, #bar.slots do bar.slots[j]:Hide() end
	return SLOT + 14
end

------------------------------------------------------------------------
-- Blizzard's bag bar (optional: faded out and click-through)
------------------------------------------------------------------------
local BLIZZ = { "BagsBar" }   -- (not MicroButtonAndBagsBar: on clients that have it, it also holds the micro menu)
local BUTTONS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
	"CharacterReagentBag0Slot", "BagBarExpandToggle" }
function BB:BlizzardFrames()
	local out, found = {}, {}
	for _, name in ipairs(BLIZZ) do
		local f = _G[name]
		if type(f) == "table" and f.SetAlpha then out[#out + 1] = f; found[#found + 1] = name; break end
	end
	for _, name in ipairs(BUTTONS) do
		local f = _G[name]
		if type(f) == "table" and f.SetAlpha then out[#out + 1] = f; if #found < 2 then found[#found + 1] = name end end
	end
	BB.blizzFound = #found > 0 and table.concat(found, ", ") or "none found"
	return out
end
function BB:ApplyBlizzard()
	if InCombatLockdown() then ns:Safely("bagBarBlizzard", function() BB:ApplyBlizzard() end); return end
	local hide = ns.db and ns.db.hideBlizzBagBar and true or false
	if not hide and not BB.blizzHidden then return end   -- never touch it unless asked
	for _, f in ipairs(self:BlizzardFrames()) do
		if hide then
			-- Remember what we found, to put it back exactly.
			if f.bagSmithSaved == nil then
				f.bagSmithSaved = { alpha = f.GetAlpha and f:GetAlpha() or 1, mouse = (f.IsMouseEnabled and f:IsMouseEnabled()) }
			end
			f:SetAlpha(0)
			if f.EnableMouse then f:EnableMouse(false) end
		elseif f.bagSmithSaved then
			f:SetAlpha(f.bagSmithSaved.alpha or 1)
			if f.EnableMouse and f.bagSmithSaved.mouse ~= nil then f:EnableMouse(f.bagSmithSaved.mouse) end
			f.bagSmithSaved = nil
		end
	end
	BB.blizzHidden = hide
end

ns:OnSignal("ADDON_READY", function()
	ns:On("PLAYER_ENTERING_WORLD", function() BB:ApplyBlizzard() end)
	ns:OnSignal("SETTINGS_CHANGED", function(key)
		if key == nil or key == "hideBlizzBagBar" then BB:ApplyBlizzard() end
	end)
end)
