--[[
	Core/Junk.lua

	Sell Junk + Mark as Junk. Grey items are junk (Blizzard sells them with Sell All
	Junk); a character can also mark other items as junk. Marked items sort
	into the Junk section, show Blizzard's junk coin on their icon, and are
	sold right after Blizzard's own sale: BagSmith watches the game's
	sell-all function (it runs only after the player accepts Blizzard's
	confirmation) and sells the marked items inside that same click.

	If the game won't let BagSmith sell then, or Blizzard's button isn't
	usable (hidden or disabled with no grey items), a Sell Marked button
	appears on the vendor window instead; one click sells them all.

	Marks are per character (BagSmithCharDB.junkMarks, by item ID), kept
	across sessions. Items with no vendor price, and quest items, can't be
	marked; grey items are always junk.
--]]
local ADDON, ns = ...
local L = ns.L
local J = { blocked = 0 }
ns.Junk = J

local COIN_ATLAS = "bags-junkcoin"                 -- Blizzard's junk coin (bag item buttons)
local POUCH_ATLAS = "SpellIcon-256x256-SellJunk"   -- Blizzard's Sell All Junk button
local function atlasExists(name) return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil end

------------------------------------------------------------------------
-- Art: read from Blizzard where possible, with fallbacks (/bs check says).
------------------------------------------------------------------------
function J:SetCoin(tex)
	if atlasExists(COIN_ATLAS) then tex:SetAtlas(COIN_ATLAS); J.coinArt = "atlas " .. COIN_ATLAS
	else tex:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon"); J.coinArt = "gold coin texture (fallback)" end
end
-- The Junk column's icon: BagSmith's pouch-with-coin, drawn to match the
-- star and wallet beside it. (The Sell Marked button on Blizzard's vendor
-- window keeps Blizzard's own pouch, via SetPouch.)
function J:SetColumnIcon(tex) tex:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-pouch.tga") end
J.ON_COLOR = { 0.98, 0.78, 0.46 }   -- every column icon that's "on" (marked, starred, tracked) is gold
function J:SetPouch(tex)
	local b = _G.MerchantSellAllJunkButton
	local icon = b and (b.Icon or b.icon)
	local atlas = icon and icon.GetAtlas and icon:GetAtlas()
	if atlas and atlas ~= "" then tex:SetAtlas(atlas); J.pouchArt = "atlas " .. atlas .. " (from the Sell All Junk button)"; return end
	if atlasExists(POUCH_ATLAS) then tex:SetAtlas(POUCH_ATLAS); J.pouchArt = "atlas " .. POUCH_ATLAS; return end
	tex:SetTexture("Interface\\Icons\\INV_Misc_Bag_10"); J.pouchArt = "bag icon texture (fallback)"
end

------------------------------------------------------------------------
-- What counts as junk
------------------------------------------------------------------------
function J:Marks()
	if not ns.cdb then return {} end
	if type(ns.cdb.junkMarks) ~= "table" then ns.cdb.junkMarks = {} end
	return ns.cdb.junkMarks
end
function J:Marked(itemID) return itemID and ns.cdb and type(ns.cdb.junkMarks) == "table" and ns.cdb.junkMarks[itemID] and true or false end
function J:Sellable(rec) return rec and rec.itemID and not rec.hasNoValue and (rec.sellPrice or 0) > 0 and true or false end
function J:IsGrey(rec) return rec and not rec.empty and rec.quality == 0 and J:Sellable(rec) or false end
-- In one of your gear sets (the game's equipment sets): never junk.
-- A failed read of the game's sets counts as membership: nothing is marked or sold on a guess (1.2.0).
local function inGearSet(rec)
	if not ns.GearSets then return nil end
	if ns.GearSets.readFailed then return { L["(gear sets could not be read)"] } end
	return ns.GearSets:SetsOf(rec) or nil
end
-- Can this item be marked? Your own items with a vendor price, better than
-- grey, not quest items, not in a gear set.
function J:Markable(rec)
	return rec and not rec.empty and not rec.cached and J:Sellable(rec) and (rec.quality or 0) > 0 and not rec.isQuest and not inGearSet(rec) and true or false
end
-- Junk: grey, or marked (marks are this character's, so another character's saved bags only show greys).
function J:IsJunk(rec)
	if not rec or rec.empty then return false end
	if J:IsGrey(rec) then return true end
	return not rec.cached and J:Marked(rec.itemID)
end
-- (2.7.3-beta2, Shweep: "Just noticed today that I'm not getting the junk color anymore", then of a photo of his Junk
-- section, "it actually seems to be specific items"; to dimming every grey item, "yes") What Dim Junk dims: whatever
-- J:IsJunk takes, and every other grey item. A grey item with no vendor price (a note one can read, a page) sits in
-- the Junk section, where every grey item goes (Core/Classify.lua), but is not junk to sell, so it had no coin and,
-- until now, no dimming either: beside dimmed junk it looked like a mistake. The coin and the selling are unchanged.
function J:LooksJunk(rec)
	if not rec or rec.empty then return false end
	if rec.quality == 0 and not rec.qualityUnknown then return true end
	return J:IsJunk(rec)
end

-- Why an item can't be marked (for the Junk column's tooltip).
function J:WhyNot(rec)
	if rec.cached then return L["Marks are per character: switch to that character to mark their items."] end
	if rec.isQuest then return L["Quest items can't be marked as junk."] end
	if ns.GearSets and ns.GearSets.readFailed then return L["BagSmith couldn't check your gear sets just now, so nothing can be marked as junk. Try again in a moment."] end
	local sets = inGearSet(rec)
	if sets then return L["It's in your gear set %s, so it can't be marked as junk."]:format(sets[1]) end
	if not J:Sellable(rec) then return L["This item can't be sold to a vendor, so it can't be marked as junk."] end
	return L["This item can't be marked as junk."]
end

function J:Toggle(rec)
	if not rec or rec.empty then return end
	if J:IsGrey(rec) then ns:Print(L["Grey items are always sold with Sell All Junk."]); return end
	-- Adding a mark needs an item that can be marked; removing one never does.
	if not J:Markable(rec) and not (not rec.cached and J:Marked(rec.itemID)) then return end
	local m = J:Marks()
	m[rec.itemID] = (not m[rec.itemID]) or nil
	ns:Scan()
	-- Show the change right away on every button for that item, even while
	-- rows hold still under the pointer; the move into Junk follows with the
	-- next full layout.
	for _, list in ipairs({ ns.Buttons.all, ns.Buttons.recent }) do
		for _, b in ipairs(list or {}) do
			if b.rec and b.rec.itemID == rec.itemID and not b.rec.empty and not b.rec.cached then
				b.rec.cat = m[rec.itemID] and "Junk" or b.rec.cat
				J:Decorate(b, b.rec)
			end
		end
	end
	ns:RefreshViews(true)
	J:UpdateSellButton()
end

------------------------------------------------------------------------
-- On the item buttons: the coin, the Junk column's icon, and dimming.
------------------------------------------------------------------------
-- An unmarked item's icon stays in place (so it can always be clicked) but is
-- invisible until you hover the row, faint then, brighter on the icon itself.
-- Moving from the row onto the icon never hides it.
local CELL_FAINT, CELL_HOVER, CELL_BLOCKED = 0.35, 0.8, 0.3
function J:PaintCell(b)
	local jc = b.colJunk
	if not jc then return end
	local state = jc.state or "none"
	local show = b.junkColumn and b.mode == "row" and b.filled and state ~= "none"
	jc:SetShown(show and true or false)
	if state == "eligible" then
		local over = jc.hover or b.rowHover or (b.IsMouseOver and b:IsMouseOver())
		jc.tex:SetAlpha(jc.hover and CELL_HOVER or (over and CELL_FAINT or 0))
		jc.tex:SetDesaturated(false); jc.tex:SetVertexColor(1, 1, 1)
	elseif state == "blocked" then
		-- Can't be marked: invisible, faint and greyed only on the icon itself.
		jc.tex:SetAlpha(jc.hover and CELL_BLOCKED or 0)
		jc.tex:SetDesaturated(true); jc.tex:SetVertexColor(1, 1, 1)
	else   -- grey or marked: on
		jc.tex:SetAlpha(1)
		jc.tex:SetDesaturated(false); jc.tex:SetVertexColor(J.ON_COLOR[1], J.ON_COLOR[2], J.ON_COLOR[3])
	end
end
-- Dim Junk Items: darker, not faded (fading let light icons wash out to
-- near white). The greyed icon gets a darkening sepia and stays mostly
-- opaque; row text turns a fixed muted sepia-grey.
local SEPIA = { 0.70, 0.62, 0.50 }
local DIM_ALPHA = 0.9
local DIM_TEXT = { 0.58, 0.53, 0.45 }
J.SEPIA, J.DIM_ALPHA, J.DIM_TEXT = SEPIA, DIM_ALPHA, DIM_TEXT
-- (2.3.0-beta1, a player's suggestion; Shweep: "sure, I can allow for a choice of B/W, Grayscale and Sepia or something
-- like that") Dim Junk Look. The game's textures can only be greyed (SetDesaturated), tinted (SetVertexColor) and faded,
-- so the three are: Sepia, as junk was always dimmed; Grayscale, the same depth of grey without the warm tint; Black
-- and White, greyed at full brightness and not faded, the color gone and nothing else. Row text follows each.
J.LOOKS = {
	sepia = { tint = SEPIA, alpha = DIM_ALPHA, text = DIM_TEXT },
	gray = { tint = { 0.62, 0.62, 0.62 }, alpha = DIM_ALPHA, text = { 0.55, 0.55, 0.55 } },
	bw = { tint = { 1, 1, 1 }, alpha = 1, text = { 0.72, 0.72, 0.72 } },
}
function J:DimLook() return J.LOOKS[ns.db and ns.db.dimJunkLook or "sepia"] or J.LOOKS.sepia end
-- The junk coin's size, as a share of the icon's width. (2.3.0-beta2) Settings' Dim Junk cards draw it at the same.
J.COIN_SCALE = 0.45
function J:Decorate(b, rec)
	local junk = rec and J:IsJunk(rec) or false
	if b.junkCoin then
		b.junkCoin:SetShown(junk)
		if junk then
			local w = b.icon and b.icon:GetWidth() or 24
			local s = math.max(10, math.floor((w > 0 and w or 24) * J.COIN_SCALE + 0.5))
			b.junkCoin:SetSize(s, s)
			b.junkCoin:ClearAllPoints(); b.junkCoin:SetPoint("TOPLEFT", b.icon, "TOPLEFT", 1, -1)
		end
	end
	if b.colJunk then
		local state = "none"
		if rec and not rec.empty then
			if J:IsGrey(rec) then state = "grey"
			elseif not rec.cached and J:Marked(rec.itemID) then state = "marked"   -- even if it couldn't be marked now: it can be unmarked
			elseif J:Markable(rec) then state = "eligible"
			else state = "blocked" end   -- (1.6.2-beta1) why, only when it's pointed at (J:CellEnter)
		end
		b.colJunk.state, b.colJunk.reason = state, nil
		J:PaintCell(b)
	end
	-- Dim Junk Items: icon greyed and faded, row text faded.
	-- (2.7.3-beta2) every grey item and every marked one (J:LooksJunk), a grey item no vendor buys among them. The coin
	-- above and Sell All Junk keep J:IsJunk's stricter rule: they say what will be sold.
	local dim = J:LooksJunk(rec) and ns.db and ns.db.dimJunk and true or false
	b.dimmedJunk = dim
	local look = J:DimLook()   -- (2.3.0-beta1)
	if b.icon then
		b.icon:SetAlpha(dim and look.alpha or 1)
		if dim then b.icon:SetDesaturated(true) elseif rec then b.icon:SetDesaturated(rec.isLocked and true or false) end
		if dim then b.icon:SetVertexColor(look.tint[1], look.tint[2], look.tint[3]) else b.icon:SetVertexColor(1, 1, 1) end
	end
	for _, key in ipairs(ns.Buttons.COL_KEYS or {}) do
		local fs = b[key]
		if fs then
			fs:SetAlpha(1)
			local c = dim and look.text or fs.baseColor
			if c then fs:SetTextColor(c[1], c[2], c[3]) end
		end
	end
	-- (1.12.0-beta1) a registered column's text dims with the rest of the row, and gets its own color back after
	for field in pairs(b.xfields or {}) do
		local fs = b[field]
		if fs then
			local c = dim and look.text or fs.baseColor
			if c then fs:SetTextColor(c[1], c[2], c[3]) end
		end
	end
end
-- (1.9.7-beta1, Shweep: with Clean Up Bags When Opened, the junk "color ... don't show up at first") A dimmed junk
-- icon stays greyed whatever its lock says. The game locks and unlocks an item as it moves, every item a Clean Up
-- touches, and the unlock used to give the icon its color back until the next redraw; during a Clean Up redraws are
-- spaced out on purpose (Core/Scanner.lua), so junk showed in full color on and off for as long as the sort took.
-- Color and fade are set again too: on some clients the game's own helper resets them along with the grey.
function J:KeepDim(b)
	if not (b and b.dimmedJunk and b.icon) then return end
	local look = J:DimLook()   -- (2.3.0-beta1)
	b.icon:SetDesaturated(true)
	b.icon:SetVertexColor(look.tint[1], look.tint[2], look.tint[3])
	b.icon:SetAlpha(look.alpha)
end
function J:RowHover(b, on) b.rowHover = on and true or false; J:PaintCell(b) end
function J:CellEnter(jc)
	jc.hover = true
	local b = jc:GetParent()
	J:PaintCell(b)
	if not ns.HelpTipsOK() then return end
	GameTooltip:SetOwner(jc, "ANCHOR_TOP")
	local key = J:Key()
	if jc.state == "blocked" then
		ns.TipText(GameTooltip, L["Can't Be Marked as Junk"]); ns.TipLine(GameTooltip, (b.rec and J:WhyNot(b.rec)) or "", 0.6, 0.6, 0.6, true)
	elseif jc.state == "grey" then
		ns.TipText(GameTooltip, L["Junk"]); ns.TipLine(GameTooltip, L["Grey items are always sold with Sell All Junk."], 0.6, 0.6, 0.6, true)
	elseif jc.state == "marked" then
		ns.TipText(GameTooltip, L["Marked as Junk"]); ns.TipLine(GameTooltip, L["Sold with Sell All Junk. Click to unmark."], 0.6, 0.6, 0.6, true)
		if key then ns.TipLine(GameTooltip, L["Or press %s with the pointer on the item."]:format(key), 0.6, 0.6, 0.6, true) end
	else
		ns.TipText(GameTooltip, L["Mark as Junk"]); ns.TipLine(GameTooltip, L["Click to sell it with Sell All Junk."], 0.6, 0.6, 0.6, true)
		if key then ns.TipLine(GameTooltip, L["Or press %s with the pointer on the item."]:format(key), 0.6, 0.6, 0.6, true)
		else ns.TipLine(GameTooltip, L["Tip: set a key for this in Settings > Keybindings."], 0.6, 0.6, 0.6, true) end
	end
	GameTooltip:Show()
end
function J:CellLeave(jc)
	jc.hover = false
	local b = jc:GetParent()
	b.rowHover = b.IsMouseOver and b:IsMouseOver() or false
	J:PaintCell(b)
	GameTooltip:Hide()
end
-- The Mark as Junk key, as the game shows it, or nil.
function J:Key() return ns.KeyBinds and ns.KeyBinds:Key("BAGSMITH_MARKJUNK") end
function J:AddTooltipLines(tip, rec)
	if not (tip and rec and not rec.empty and not rec.cached and not J:IsGrey(rec)) then return end
	local marked = J:Marked(rec.itemID)
	if marked then ns.TipLine(tip, L["Marked as junk: sold with Sell All Junk."], 0.98, 0.78, 0.46) end
	-- A hint only when a key is bound (no clutter otherwise).
	local key = J:Key()
	if key and (marked or J:Markable(rec)) then
		ns.TipLine(tip, L["Press %s to %s"]:format(key, marked and "unmark" or L["mark as junk"]), 0.6, 0.6, 0.6)
	end
end

------------------------------------------------------------------------
-- Selling
------------------------------------------------------------------------
local function merchantOpen() return MerchantFrame and MerchantFrame:IsShown() and true or false end
J.MerchantOpen = merchantOpen

-- What can be sold right now, read from the bags themselves: grey items
-- and/or marked items ("all" or "marked"). The vendor price is the game's
-- at this moment (not the last scan's, which can be missing for items whose
-- details hadn't loaded yet). Items whose details still aren't loaded are
-- returned separately, after asking the game for them.
local function livePrice(itemID)
	return C_Item and C_Item.GetItemInfo and select(11, C_Item.GetItemInfo(itemID)) or nil
end
-- Junk selling (Blizzard's Sell All Junk, and BagSmith's own, which follows
-- the same rule) includes favorites and items in sections hidden at vendors.
-- That's allowed, but never silent: this says why an item might have been
-- expected to stay, or nil.
function J:ProtectReason(r)
	local parts = {}
	local sets = inGearSet(r)
	if sets then parts[#parts + 1] = L["gear set: %s"]:format(sets[1]) end
	if ns.Marks and r.itemID and ns.Marks:IsFavorite(r.itemID) then parts[#parts + 1] = L["favorite"] end
	local S = ns.Sections
	if S then
		local sec = S:EffectiveSection(r, ns.ui and ns.ui.sheet)   -- (1.10.0-beta5) as the bags window shows it
		if sec and not S:Shown(sec, "vendor") then parts[#parts + 1] = L["hidden at vendors: %s"]:format(S:Label(sec)) end
	end
	if #parts > 0 then return table.concat(parts, "; ") end
end
-- One chat line naming up to three such items, then "and N more".
function J:Remind(list, blizzard)
	if #list == 0 then return end
	local names = {}
	for i = 1, math.min(3, #list) do names[#names + 1] = ("%s (%s)"):format(list[i].name or L["an item"], list[i].reason) end
	local what = table.concat(names, ", ")
	if #list > 3 then what = L["%s and %d more"]:format(what, #list - 3) end
	if blizzard then
		ns:Print(L["Blizzard's Sell All Junk sold %s. Blizzard's button always sells every grey item, even favorites and hidden ones."], what)
	else
		ns:Print(L["Sold %s. Junk selling includes grey and junk-marked items even when they're favorites or hidden."], what)
	end
end
-- Blizzard's Sell All Junk: the greys it's selling are still in the bags
-- when its button is pressed. Note the ones you might have expected to stay,
-- then name only those that actually left their slots (checked shortly after,
-- and once more later for a big sale).
J.BLIZZ_CHECK = { 1.5, 4 }
function J:RemindBlizzardSale()
	local list = {}
	for _, r in ipairs(ns.items or {}) do
		if r.bag and r.slot and r.itemID and not r.empty and r.quality == 0 then
			local info = C_Container.GetContainerItemInfo(r.bag, r.slot)
			if info and info.itemID == r.itemID and not info.hasNoValue and livePrice(r.itemID) ~= 0 then
				local why = J:ProtectReason(r)
				if why then list[#list + 1] = { bag = r.bag, slot = r.slot, itemID = r.itemID, name = r.name, reason = why } end
			end
		end
	end
	if #list == 0 then return end
	local reported = {}
	local function check(final)
		local sold = {}
		for _, it in ipairs(list) do
			if not reported[it] then
				local info = C_Container.GetContainerItemInfo(it.bag, it.slot)
				if not (info and info.itemID == it.itemID) then sold[#sold + 1] = it; reported[it] = true end
			end
		end
		J:Remind(sold, true)
	end
	C_Timer.After(J.BLIZZ_CHECK[1], function() check(false) end)
	C_Timer.After(J.BLIZZ_CHECK[2], function() check(true) end)
end

-- (2.0.0-beta23, the 2.0.0-beta22 audit's BS20-01 and BS20-02) May BagSmith sell from this bag? "sell", "keep" or
-- "unknown". Decided apart from what the bag sorting menu shows, which is hopeful by design (a choice just made shows at
-- once): what the game says right now, read with its own getter, the setters not needed. A request just sent to ignore
-- the bag keeps its junk at once; a request to stop ignoring it counts for nothing until the game's own reading says so
-- (a refusal, a slow answer or quick clicks never let a sale through). A reading that errors, or a getter missing on a
-- client that has the game's choice for that kind of bag, is "unknown": the junk stays, with its reason. A client
-- without the choice for that kind of bag at all (neither its getter nor its setter, nor for the bags the flag) sells
-- from it as 1.12.3 did. The backpack has calls of its own, so it is asked about apart from the other bags. This lives here, in a file every version has, so an update that only reloaded (Core/
-- BagSorting.lua not read yet) still keeps an ignored bag's junk. Until beta23 it was the menu's hopeful state
-- (BS:KeepsJunk), and an unreadable answer counted as "not ignored".
local function containerFn(name) local f = type(C_Container) == "table" and C_Container[name]; return type(f) == "function" and f or nil end
local function sellJunkFlag() return type(Enum) == "table" and type(Enum.BagSlotFlags) == "table" and Enum.BagSlotFlags.ExcludeJunkSell or nil end
-- Has this client the game's "Ignore this bag: Sell Junk" for this bag (any bag when none is named)?
function J:ClientHasIgnoreSellJunk(bag)
	local pack = containerFn("GetBackpackSellJunkDisabled") ~= nil or containerFn("SetBackpackSellJunkDisabled") ~= nil
	local bags = containerFn("GetBagSlotFlag") ~= nil or sellJunkFlag() ~= nil
	if bag == nil then return pack or bags end
	if bag == ns.BACKPACK then return pack end
	return bags
end
-- The game's own word now: true (the bag ignores Sell Junk), false (it doesn't), or nil (it couldn't be read).
function J:ReadIgnoresSellJunk(bag)
	if type(bag) ~= "number" then return nil end
	local ok, v
	if bag == ns.BACKPACK then
		local get = containerFn("GetBackpackSellJunkDisabled")
		if not get then return nil end
		ok, v = pcall(get)
	else
		local get, f = containerFn("GetBagSlotFlag"), sellJunkFlag()
		if not (get and f) then return nil end
		ok, v = pcall(get, bag, f)
	end
	if not ok or type(v) ~= "boolean" then return nil end
	return v
end
-- (2.0.0-beta24, Shweep, on the beta23 re-audit's two boundaries: "build all", options B and C) A request to ignore a
-- bag for Sell Junk counts from the moment it is made, wherever it is made (BagSmith's bag sorting menu, the game's own
-- bag menu, another addon), and holds the bag's junk until the game says the bag is ignored, however long that takes.
-- Every call to the game's two setters is seen just after it is made (hooksecurefunc: the game's call is left as it
-- was), and BagSmith's own menu also says so directly (J:Asked, from Core/BagSorting.lua), so its requests count even
-- where a setter can't be watched. Until beta24 only BagSmith's own menu counted, and only for its two-second wait.
-- (2.0.0-beta25, the beta24 re-audit's BS24-01) No count of requests and answers: an event says neither which request
-- it answers nor, without a bag number, which bag, and beta24's count could be fooled into ending a hold early (an
-- event for no bag ended every bag's; a reading that matched an older request let that request's late event end a
-- newer one). What is kept is the player's last Sell Junk choice for each bag this session, from either menu. Last
-- asked "ignore": held until the game itself reads "ignored", whatever events come, with no clock; the player's own
-- "stop ignoring" is the one other way out (Shweep, 2 Dec, the re-audit's own words: the last explicit "off" wins when
-- the game also reads "not ignored"). Last asked "stop ignoring": nothing held; the game's reading decides. Both menus
-- follow this one rule: BagSmith's menu shows a held bag as ticked (BS:Has), so unticking it is the way out of a
-- request the game never takes, and the sale says so once (J.HOLD_HINT). BS:AskedToKeep (its two-second hold of a
-- quick on-then-off) no longer decides a sale.
-- [bag] = true (last asked: ignore) or false (last asked: stop ignoring), this session
local asks = {}
J.asks = asks
function J:Asked(bag, on)
	if type(bag) ~= "number" then return end
	asks[bag] = on and true or false
end
-- Is this bag held because the player's last choice was "ignore" and the game doesn't read it so yet?
function J:Unanswered(bag)
	local want = type(bag) == "number" and asks[bag]
	if want == nil then return false end
	local v = self:ReadIgnoresSellJunk(bag)
	if want == false then
		if v == false then asks[bag] = nil end   -- (nothing left to remember: the game reads what was asked)
		return false
	end
	return v ~= true
end
-- (2.0.0-beta25, the beta24 re-audit's BS24-02) Can BagSmith see this kind of bag's requests (the backpack's own
-- setter, or the other bags' flag setter)? A setter the client doesn't have can't be asked, so there is nothing to miss;
-- one it has that couldn't be watched (J:Install) means a request made in the game's own menu would go unseen. Then
-- automatic selling leaves that kind of bag alone, with its reason, what the player asks for sells by the game's
-- reading, and both say so once (J.UNWATCHED).
J.watchPack, J.watchBags = nil, nil   -- set by J:Install: true watched, false not; nil before (nothing sells before)
function J:Watched(bag)
	if bag == ns.BACKPACK then return J.watchPack ~= false end
	return J.watchBags ~= false
end
-- (2.3.0-beta1, the plain-words pass, batch 2 #16)
J.UNWATCHED = L["BagSmith can't see when your bags' Sell Junk settings change, so it won't sell from those bags automatically. The pouch still sells, using the game's current settings."]
-- (2.3.0-beta1, the plain-words pass, batch 5 #8 and audit #14)
J.HOLD_HINT = L["The game hasn't confirmed that change yet. To sell from that bag anyway, uncheck Sell Junk under Ignore this bag in its menu."]
function J:SaleState(bag)
	if not self:ClientHasIgnoreSellJunk(bag) then return "sell" end
	if self:Unanswered(bag) then return "keep" end   -- (beta24; beta25: the one rule for both menus)
	local v = self:ReadIgnoresSellJunk(bag)
	if v == nil then return "unknown" end
	return v and "keep" or "sell"
end
-- (2.0.0-beta24) Why a bag that isn't "sell" keeps its junk, in Core/Why.lua's words: the game says it ignores Sell
-- Junk; or a request to ignore it is still on its way; or its setting couldn't be read; (beta25) or, for an automatic
-- sale, its kind of bag can't be watched ("unwatched").
function J:KeptReason(bag, state)
	state = state or self:SaleState(bag)
	if state == "unwatched" then return "bagUnwatched" end
	if state == "unknown" then return "bagUnread" end
	if self:ReadIgnoresSellJunk(bag) == true then return "bagKeeps" end
	return "bagWaiting"
end

function J:Sellables(kind)
	local ready, waiting, skipped = {}, {}, 0
	local kept = ns.Why:New()   -- junk that stays because it's protected (1.3.0: said in chat)
	-- (2.0.0-beta12, Shweep, asked whether BagSmith's own junk selling should honour the game's "Ignore this bag: Sell
	-- Junk": "Yes") a bag set so keeps its junk, and the sale says so. Asked of the game once for each bag.
	-- (2.0.0-beta23) through J:SaleState, above; a bag it couldn't read keeps its junk too, with its own reason
	local state = {}
	local function saleState(bag)
		if state[bag] == nil then state[bag] = J:SaleState(bag) end
		return state[bag]
	end
	for _, r in ipairs(ns.items or {}) do
		if r.bag and r.slot and r.itemID and not r.empty and saleState(r.bag) ~= "sell" then
			local grey = r.quality == 0
			local marked = J:Marked(r.itemID)
			if (kind == "all" and (grey or marked)) or (kind == "marked" and marked and not grey) then
				ns.Why:Add(kept, J:KeptReason(r.bag, saleState(r.bag)), r.name)
			end
		elseif r.bag and r.slot and r.itemID and not r.empty then
			local grey = r.quality == 0
			local marked = J:Marked(r.itemID)
			-- Gear set items are never sold by BagSmith (checked against where
			-- the game says set items are right now).
			local inSet, unreadable
			if ns.GearSets then inSet, unreadable = ns.GearSets:SetsAt(r.bag, r.slot) end
			if unreadable then inSet = { "(unreadable)" } end
			if inSet and ((kind == "all" and (grey or marked)) or (kind == "marked" and marked and not grey)) then
				ns.Why:Add(kept, unreadable and "unknown" or "gearset", r.name)
			end
			if not inSet and ((kind == "all" and (grey or marked)) or (kind == "marked" and marked and not grey)) then
				local info = C_Container.GetContainerItemInfo(r.bag, r.slot)
				if info and info.itemID == r.itemID and not info.isLocked then
					local price = livePrice(r.itemID)
					if info.hasNoValue or price == 0 then
						skipped = skipped + 1
					elseif price == nil then
						if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, r.itemID) end
						waiting[#waiting + 1] = { bag = r.bag, slot = r.slot, itemID = r.itemID }
					else
						ready[#ready + 1] = { bag = r.bag, slot = r.slot, itemID = r.itemID, value = price * (info.stackCount or r.count or 1),
							name = r.name, reason = J:ProtectReason(r), grey = grey }
					end
				end
			end
		end
	end
	return ready, waiting, skipped, kept
end
-- Kept for the Sell Marked button's tooltip and visibility.
function J:MarkedInBags() local ready, waiting = J:Sellables("marked"); for _, w in ipairs(waiting) do ready[#ready + 1] = w end; return ready end
function J:JunkInBags() local ready, waiting = J:Sellables("all"); for _, w in ipairs(waiting) do ready[#ready + 1] = w end; return ready end

-- Sell a list now, then check which items actually left the bags. Items
-- still there are reported once, and the Sell Marked button offers a
-- one-click retry; nothing is ever missed silently.
local VERIFY_DELAY, RETRY_DELAY = 0.6, 0.6
-- The check looks again while the server is still finishing (1.3.1): until nothing it sold is locked and the
-- count of what's left has held for one interval, or the last look.
local SETTLE_DELAY, SETTLE_TRIES = 0.6, 6
function J:Sell(kind, how, retried)
	if not merchantOpen() or InCombatLockdown() then return 0 end
	-- Gear set membership straight from the game, right before selling.
	if ns.GearSets and ns.GearSets.Refresh then ns.GearSets:Refresh() end
	local ready, waiting, skipped, kept = J:Sellables(kind)
	ns:Debug("Junk sale (%s): selling %d, waiting for item details %d, skipped %d (no vendor price)", how, #ready, #waiting, skipped)
	local before = J.blocked
	local n = 0
	local held = 0
	local unwatched = false
	for _, it in ipairs(ready) do
		if not merchantOpen() then break end
		-- (2.0.0-beta23, the beta22 audit's BS20-01) asked again for each item right before it is sold: what the game
		-- says can change between the list and the sale
		local state = J:SaleState(it.bag)
		-- (beta25, BS24-02) an automatic sale leaves alone a kind of bag whose requests BagSmith can't see
		if state == "sell" and not J:Watched(it.bag) and J:ClientHasIgnoreSellJunk(it.bag) then
			unwatched = true
			if how == "auto" then state = "unwatched" end
		end
		if state ~= "sell" then
			it.held = true; held = held + 1
			-- (2.0.0-beta24, the beta23 re-audit's BS23-01) and said, with its reason, in the one Kept line below
			ns.Why:Add(kept, J:KeptReason(it.bag, state), it.name)
		else
			if ns.MarkAction then ns.MarkAction("sell junk") end
			if pcall(C_Container.UseContainerItem, it.bag, it.slot) then n = n + 1 end
		end
	end
	-- never silent about what stays: protected junk, and junk the vendor won't pay for. (beta24) Said once the sale has
	-- been sent, so a bag that came to keep its junk at the last moment is in the same line; until beta23 it was said
	-- before, and an item held back at the last moment went unmentioned.
	if kept and kept.total > 0 then ns:Print(ns.LN("Kept %d item out of the sale: %s.", "Kept %d items out of the sale: %s.", kept.total), kept.total, ns.Why:Phrase(kept)) end
	-- (beta25) once a session each: the way out of a request the game hasn't taken, and a kind of bag BagSmith can't watch
	if kept and kept.by.bagWaiting and not J.holdHintSaid then J.holdHintSaid = true; ns:Print(J.HOLD_HINT) end
	if unwatched and not J.unwatchedSaid then J.unwatchedSaid = true; ns:Print(J.UNWATCHED) end
	if skipped > 0 then ns:Print(ns.LN("%d junk item has no vendor price, so it stays.", "%d junk items have no vendor price, so they stay.", skipped), skipped) end
	if held > 0 then
		-- (an item held back here was never sent: it is not "didn't sell", and the check below leaves it out)
		local sent = {}
		for _, it in ipairs(ready) do if not it.held then sent[#sent + 1] = it end end
		ready = sent
	end
	-- Items whose details hadn't loaded: try once more in a moment. The retry
	-- belongs to this merchant session and, for an automatic sale, re-checks
	-- that automatic selling is still allowed right before it sells.
	if #waiting > 0 and not retried then
		local visit, gen = J.visit or 0, J.autoGen or 0
		C_Timer.After(RETRY_DELAY, function()
			if visit ~= (J.visit or 0) or not merchantOpen() then return end
			if how == "auto" and gen ~= (J.autoGen or 0) then return end   -- the setting or profile changed meanwhile
			if how == "auto" and (not (ns.db and ns.db.autoSellJunk) or J.autoBlocked) then return end
			J:Sell(kind, how, true)
		end)
	end
	if #ready == 0 then return 0 end
	-- The check belongs to this merchant visit only (a settings change never
	-- silences the receipt of a sale that was already sent).
	local visit = J.visit or 0
	local tries, lastLeft = 0, nil
	local function check()
		if visit ~= (J.visit or 0) then return end   -- that merchant visit is over: nothing to report or block
		tries = tries + 1
		if tries == 1 and J.blocked > before then
			J.needsClick = true
			-- (2.3.0-beta1, the plain-words pass, batch 2 #14)
			if how == "auto" then J.autoBlocked = true; ns:Print(L["The game only sells on a click, so use Sell All Junk."])
			-- (2.3.0-beta1, the plain-words pass, batch 2 #14 and audit #5)
			else ns:Print(L["The game only sells marked items on a click, so use the %s button on the vendor window."], J:ButtonTitle()) end
			J:UpdateSellButton()
			return
		end
		local sold, value, still, pending = 0, 0, {}, 0
		local remind = {}
		for _, it in ipairs(ready) do
			local info = C_Container.GetContainerItemInfo(it.bag, it.slot)
			if info and info.itemID == it.itemID then
				still[#still + 1] = { it = it, count = info.stackCount or 1 }
				if info.isLocked then pending = pending + 1 end
			else
				sold = sold + 1; value = value + it.value
				if it.reason then remind[#remind + 1] = it end
			end
		end
		-- The server may still be finishing: stacks it's selling stay in place (locked) for a moment. Look again until
		-- nothing is locked and what's left has held for one interval, or the last look (1.3.1).
		if #still > 0 and tries < SETTLE_TRIES and (pending > 0 or lastLeft ~= #still) then
			lastLeft = #still
			C_Timer.After(SETTLE_DELAY, check)
			return
		end
		ns:Debug("Junk sale check (%s, look %d): %d left the bags, %d still there (%d locked)", how, tries, sold, #still, pending)
		if sold > 0 then
			local money = GetCoinTextureString and GetCoinTextureString(value) or ns.Money(value)
			local fmt
			if how == "after Sell All Junk" then
				fmt = kind == "marked" and ns.LN("Also sold %d marked item for %s.", "Also sold %d marked items for %s.", sold)
					or ns.LN("Also sold %d junk item for %s.", "Also sold %d junk items for %s.", sold)
			else
				fmt = kind == "marked" and ns.LN("Sold %d marked item for %s.", "Sold %d marked items for %s.", sold)
					or ns.LN("Sold %d junk item for %s.", "Sold %d junk items for %s.", sold)
			end
			ns:Print(fmt, sold, money)
		end
		J:Remind(remind, false)
		if #still > 0 then
			-- Name what really didn't sell, and the button that will try again: it tries the same sale again, all junk
			-- after a sale of all junk, marked items only after a sale of marked items.
			-- (2.0.0-beta24, the beta23 re-audit's BS23-03) Until beta24 the button's words followed whether a grey was
			-- left, and its click sold all junk after any sale that left something: a marked-items sale that failed
			-- offered "Sell Marked Items" and then sold the greys too. The words and the click now both follow the sale.
			local names = {}
			for i, s in ipairs(still) do
				if i <= 3 then names[#names + 1] = (s.it.name or L["an item"]) .. ((s.count or 1) > 1 and (" x" .. s.count) or "") end
			end
			local more = #still - #names
			local junk = kind == "all"
			J.retry, J.retryJunk = true, junk
			-- (2.3.0-beta1, the plain-words pass, batch 2 #15 and audit #5)
			local what = table.concat(names, ", ")
			if more > 0 then what = L["%s, and %d more"]:format(what, more) end
			ns:Print(L["Didn't sell: %s. Click %s, the pouch on the vendor window, to try again."], what, J:ButtonTitle())
		end
		J:UpdateSellButton()
	end
	C_Timer.After(VERIFY_DELAY, check)
	return n
end
-- The vendor-window button sells what its words say: all junk only as the retry of a sale of all junk (beta24).
function J:SellMarked(fromButton)
	return J:Sell(fromButton and ((J.retry and J.retryJunk) and "all" or "marked") or "marked", fromButton and "button" or "after Sell All Junk")
end
-- (2.0.0-beta24, Shweep: option A of the beta23 re-audit's restart boundary) A game that is running an update it has
-- not fully read (Core/Init.lua, the load check) sells nothing by itself: automatic selling waits for the restart,
-- and says so once. What the player asks for (the pouch, Sell All Junk) still sells, with every bag check.
J.AUTO_PAUSED = L["Automatic junk selling is paused until you restart the game."]
function J:AutoSell()
	if not (ns.db and ns.db.autoSellJunk) or J.autoBlocked then return 0 end
	if ns.LoadCheck and ns.LoadCheck.Incomplete and ns.LoadCheck:Incomplete() then
		if not J.autoPausedSaid then J.autoPausedSaid = true; ns:Print(J.AUTO_PAUSED) end
		return 0
	end
	return J:Sell("all", "auto")
end

-- The Sell Marked button: only when you have marked items and Blizzard's
-- button can't take them along (hidden, disabled, or the game wants a click).
function J:SellButton()
	if J.btn ~= nil then return J.btn or nil end
	if not MerchantFrame then J.btn = false; return nil end
	local b = CreateFrame("Button", "BagSmithSellMarkedButton", MerchantFrame)
	b:SetSize(36, 36)
	b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints(b)
	J:SetPouch(b.icon)
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	b:SetScript("OnClick", function() J:SellMarked(true) end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		ns.TipText(GameTooltip, J:ButtonTitle())
		local junk = J.retry and J.retryJunk
		local list, value, loading = junk and J:JunkInBags() or J:MarkedInBags(), 0, false
		for _, it in ipairs(list) do if it.value then value = value + it.value else loading = true end end
		local line = junk and ns.LN("%d junk item for %s", "%d junk items for %s", #list) or ns.LN("%d marked item for %s", "%d marked items for %s", #list)
		line = line:format(#list, GetCoinTextureString and GetCoinTextureString(value) or ns.Money(value))
		ns.TipLine(GameTooltip, loading and L["%s (some prices still loading)"]:format(line) or line, 1, 1, 1)
		ns.TipLine(GameTooltip, junk and L["Junk that didn't sell last time, with any other junk in your bags."] or L["Items you marked as junk in BagSmith."], 0.6, 0.6, 0.6, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:Hide()
	J.btn = b
	return b
end
-- What the vendor-window button will do: after junk that didn't sell, it sells all junk; otherwise marked items.
function J:ButtonTitle() return (J.retry and J.retryJunk) and L["Sell Junk"] or L["Sell Marked Items"] end
function J:UpdateSellButton()
	local b = J.btn
	if not merchantOpen() then if b then b:Hide() end return end
	local blz = _G.MerchantSellAllJunkButton
	local blzUsable = blz and blz:IsShown() and (not blz.IsEnabled or blz:IsEnabled()) and true or false
	local want = (#J:MarkedInBags() > 0 and (not blzUsable or J.needsClick)) or (J.retry and #(J.retryJunk and J:JunkInBags() or J:MarkedInBags()) > 0)
	if not want then if b then b:Hide() end return end
	b = J:SellButton()
	if not b then return end
	if blz and blz.GetSize then local w, h = blz:GetSize(); if w and w > 0 then b:SetSize(w, h) end end
	b:ClearAllPoints()
	if blzUsable then
		b:SetPoint("LEFT", blz, "RIGHT", 4, 0)          -- beside Blizzard's (which still sells the greys)
	elseif blz and blz.GetNumPoints and blz:GetNumPoints() > 0 then
		for i = 1, blz:GetNumPoints() do b:SetPoint(blz:GetPoint(i)) end   -- in its place
	else
		b:SetPoint("BOTTOMLEFT", MerchantFrame, "BOTTOMLEFT", 170, 32)
	end
	b:SetFrameLevel(((blz and blz.GetFrameLevel and blz:GetFrameLevel()) or MerchantFrame:GetFrameLevel()) + 2)
	b:Show()
end

function J:Install()
	if J.installed then return end
	J.installed = true
	ns.Buttons.InstallTooltipHook()
	if C_MerchantFrame and type(C_MerchantFrame.SellAllJunkItems) == "function" then
		J.hooked = pcall(hooksecurefunc, C_MerchantFrame, "SellAllJunkItems", function() J:RemindBlizzardSale(); J:SellMarked(false) end)
	end
	ns:On("ADDON_ACTION_BLOCKED", function(addon) if addon == ADDON then J.blocked = J.blocked + 1 end end)
	local function later() C_Timer.After(0.2, function() J:UpdateSellButton() end) end
	ns:On("MERCHANT_SHOW", later)
	ns:On("MERCHANT_SHOW", function() C_Timer.After(0.3, function() J:AutoSell() end) end)
	ns:On("MERCHANT_UPDATE", later)
	ns:On("MERCHANT_CLOSED", function() J.visit = (J.visit or 0) + 1; J.needsClick = nil; J.autoBlocked = nil; J.retry = nil; J.retryJunk = nil; if J.btn then J.btn:Hide() end end)
	-- Turning automatic selling off, or a profile change, ends any pending automatic retry
	-- (never the check on a sale that was already sent).
	ns:OnSignal("SETTINGS_CHANGED", function(key) if key == nil or key == "autoSellJunk" then J.autoGen = (J.autoGen or 0) + 1 end end)
	ns:OnSignal("ITEMS_CHANGED", function() if merchantOpen() then J:UpdateSellButton() end end)
	-- (2.0.0-beta24, the beta23 re-audit's BS23-02) The pouch follows a bag's Sell Junk setting while the vendor is
	-- open: a request made, the game's answer, a wait that ends. Only the button: nothing sells by itself here.
	-- (beta25, BS24-01) The game's flag event ends no hold: it only redraws the pouch, and with /bs debug on says what
	-- came and what the game reads then (a trace of Forever's own order, for the native check).
	local function follow() if merchantOpen() then J:UpdateSellButton() end end
	local function reads(bag) local v = J:ReadIgnoresSellJunk(bag); return v == nil and "unreadable" or tostring(v) end
	ns:On("BAG_SLOT_FLAGS_UPDATED", function(bag)
		if ns.db and ns.db.debug then
			local seen = {}
			for b in pairs(asks) do seen[#seen + 1] = ("bag %d reads %s"):format(b, reads(b)) end
			ns:Debug("BAG_SLOT_FLAGS_UPDATED (%s): %s", tostring(bag), #seen > 0 and table.concat(seen, ", ") or "no bag asked about")
		end
		follow()
	end)
	ns:OnSignal("BAG_SORTING_CHANGED", follow)
	ns:OnSignal("BAG_SORTING_SETTLED", follow)
	-- (beta24, options B and C) every request to the game's two setters, from anywhere
	local f = sellJunkFlag()
	local function seen(bag, on, what)
		J:Asked(bag, on)
		ns:Debug("Sell Junk request (%s): bag %s, ignore %s; the game reads %s", what, tostring(bag), tostring(on and true or false), reads(bag))
		follow()
	end
	J.watchBags, J.watchPack = true, true   -- (a setter the client lacks: no request to miss)
	if containerFn("SetBagSlotFlag") then
		J.hookedFlags = type(hooksecurefunc) == "function" and pcall(hooksecurefunc, C_Container, "SetBagSlotFlag", function(bag, flag, on)
			if f ~= nil and flag == f then ns:Guard("a bag's Sell Junk request", seen, bag, on, "a bag's setter") end
		end) or false
		J.watchBags = J.hookedFlags
	end
	if containerFn("SetBackpackSellJunkDisabled") then
		J.hookedPack = type(hooksecurefunc) == "function" and pcall(hooksecurefunc, C_Container, "SetBackpackSellJunkDisabled", function(on)
			ns:Guard("the backpack's Sell Junk request", seen, ns.BACKPACK, on, "the backpack's setter")
		end) or false
		J.watchPack = J.hookedPack
	end
end
ns:OnSignal("ADDON_READY", function() J:Install() end)

------------------------------------------------------------------------
-- Keybinding: Mark as Junk (the game's Keybindings, BagSmith section; no default
-- key). Works on the item under the pointer in either view.
------------------------------------------------------------------------
function BagSmith_ToggleJunk()
	local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
	for _, f in ipairs(foci or {}) do
		local x = f
		for _ = 1, 3 do
			if not x then break end
			if x.rec and x.filled then J:Toggle(x.rec); return end
			x = x.GetParent and x:GetParent()
		end
	end
end
