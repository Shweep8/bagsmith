-- ======== 2.3.0-beta4: Item Icons and its two sub-pages (Shweep, 6 Dec) ========
-- His words: "Item Icons needs to become multiple sections w/ some goals. Icon Size is important to stand out as it's the
-- primary setting. Rarity, Gold Frame for Quest Items (btw think that is backwards for ease of skimming), Junk Dimming and
-- Unsable Items all kinda go together and even would be awesome above the fold.. Frame Weight is kinda secondary to them,
-- but important all the same.. Ilvl kinda goes w/ corners... Special Bag Indicators dedicatea idk.."; "to clarify I was
-- speaking of sub-seting areas under Itrem Icons"; of the drawing, "what you shared originally was fine"; "not sure about
-- icon size preview tho, just a picker is fine I think"; "the two sub sections tho, we need to make sure NEW can fit after
-- them and they will need icons before them". So:
-- 1. Settings' list: Item Icons, and under it (while it or one of them is open) Corners & Marks and Special Bags, each
--    with its icon, each wearing 2.3's NEW with room for it after the name;
-- 2. Item Icons: its line; Icon Size on a card of its own, first; At a Glance: Rarity Frames, Quest Item Frame (renamed,
--    its old words still found), Dim Junk, Unusable Items as Red Overlay / Off cards with Opacity beside, a line, Icon
--    Frame Weight; nothing folded;
-- 3. Corners & Marks: Icon Corners, then Marks (the green dot and Clear Recent, Item Level and its color);
-- 4. Special Bags: one kind at a time, as the card was;
-- 5. links and searches by the old names land where things went; What's New's link to Dim Junk opens At a Glance.
-- Kept quick: one boot per skin.

local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.3.0-beta4"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return w.rowY or 0 end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function rowsInOrder(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if w.key then t[#t + 1] = w end end end
	table.sort(t, function(a, b) return (a.rowY or 0) < (b.rowY or 0) end)
	local keys = {}
	for _, w in ipairs(t) do keys[#keys + 1] = w.key end
	return table.concat(keys, ","), t
end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function navOf(P, page) for _, b in ipairs(P.navButtons) do if b.page == page then return b end end end
local function tagOn(b) return b.newTag and b.newTag:IsShown() end
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"

for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot({ skin = skin })
	------------------------------------------------------------------------
	-- 1. The list: two sub-pages under Item Icons, with icons and room for NEW
	------------------------------------------------------------------------
	P:Show(); M.runTimers()
	local corners, bags, icons = navOf(P, "iconcorners"), navOf(P, "specialbags"), navOf(P, "icons")
	check(corners and bags and corners.text.text == "Corners & Marks" and bags.text.text == "Special Bags" and corners.parent == "icons" and bags.parent == "icons",
		skin .. ": Corners & Marks and Special Bags, under Item Icons")
	check(corners.icon and corners.icon.texture == MEDIA .. "ui-set-corners.tga" and bags.icon and bags.icon.texture == MEDIA .. "ui-set-specialbag.tga", skin .. ": each with its icon before its name")
	P:ShowPage("general"); M.runTimers()
	check(not corners:IsShown() and not bags:IsShown(), skin .. ": folded away while another page is open")
	P:ShowPage("icons"); M.runTimers()
	check(corners:IsShown() and bags:IsShown() and icons.arrow ~= nil, skin .. ": shown, indented, while Item Icons is open")
	check(P.NEW.pages.iconcorners and P.NEW.pages.specialbags and P:NewPage("iconcorners") and P:NewPage("specialbags"), skin .. ": 2.3's NEW on both")
	for _, b in ipairs({ corners, bags }) do
		local x = b.newTag and b.newTag.points[1][4]
		local textEnd = 18 + 14 + 4 + #b.text.text * 6   -- (the mock measures 6 a letter)
		check(tagOn(b) and x and textEnd + 6 <= x, skin .. ": " .. b.text.text .. ": NEW shows after the name, with room (" .. textEnd .. ", tag at " .. tostring(x) .. ")")
	end

	------------------------------------------------------------------------
	-- 2. Item Icons
	------------------------------------------------------------------------
	P:ShowPage("icons"); M.runTimers()
	local keys, list = rowsInOrder(P)
	check(keys == "iconSize,border,questFrame,__dimJunk,unusableOverlay,unusableOverlayOpacity,borderWeight", skin .. ": Icon Size, then rarity, quest items, junk, unusable items and their opacity, then Frame Weight (" .. keys .. ")")
	check(#shown(P, "more") == 0 and heads(P) == "At a Glance", skin .. ": nothing folded; one heading, At a Glance (" .. heads(P) .. ")")
	local texts = shown(P, "text")
	check(texts[1] and texts[1].text.text == "How your item icons look, and what they tell you.", skin .. ": the page's line")
	local at = shown(P, "head")[1]
	check(top(row(P, "step", "iconSize")) < (at and at.rowY or 0), skin .. ": Icon Size above At a Glance, on its own card")
	local q = row(P, "pick", "questFrame")
	check(q and q.text.text == "Quest Item Frame", skin .. ": Quest Item Frame, its subject first")
	local gl = shown(P, "groupline")[1]
	local glY = gl and -gl.points[1][5]
	check(#shown(P, "groupline") == 1 and glY > top(row(P, "pick", "unusableOverlay")) and glY < top(row(P, "pick", "borderWeight")), skin .. ": a line, then Icon Frame Weight")
	-- Unusable Items: two picture cards, Opacity beside them
	local u, op = row(P, "pick", "unusableOverlay"), row(P, "step", "unusableOverlayOpacity")
	local names = {}
	for _, c in ipairs(u and u.cards or {}) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	check(u and u.text.text == "Unusable Items" and table.concat(names, "|") == "Red Overlay*|Off", skin .. ": Unusable Items: Red Overlay (in use) and Off (" .. table.concat(names, "|") .. ")")
	check(op and op.text.text == "Opacity" and (op.rowX or 0) > (u.rowX or 0) + 100 and top(op) >= top(u) and top(op) < top(u) + (u:GetHeight() or 0) and top(op) < top(row(P, "pick", "borderWeight")),
		skin .. ": Opacity beside the cards, not under them (" .. tostring(op and op.rowX) .. "," .. tostring(op and op.rowY) .. " by " .. tostring(u.rowX) .. "," .. tostring(u.rowY) .. ", " .. tostring(u:GetHeight()) .. ")")
	local red, plain = P.PICTURES.unusableOverlay[true](), P.PICTURES.unusableOverlay[false]()
	local hasRed = function(sp) for _, r in ipairs(sp) do if r[5] == "unusable" then return true end end return false end
	check(hasRed(red) and not hasRed(plain), skin .. ": its pictures: an item with the red over it, and without")
	-- the cards set the setting; Opacity greys while it is off
	local off
	for _, c in ipairs(u.cards) do if c:IsShown() and c.value == false then off = c end end
	off:GetScript("OnClick")(off); M.runTimers()
	op = row(P, "step", "unusableOverlayOpacity")
	check(n.db.unusableOverlay == false and op and not op.plus:IsEnabled(), skin .. ": Off: the overlay off, Opacity greyed")
	n:Set("unusableOverlay", true); P:Refresh(); M.runTimers()
	op = row(P, "step", "unusableOverlayOpacity")
	check(op and op.plus:IsEnabled() and op.value.text == "35", skin .. ": Red Overlay: Opacity at 35, live")

	------------------------------------------------------------------------
	-- 3 and 4. The sub-pages
	------------------------------------------------------------------------
	n:Set("newdot", true); P:ShowPage("iconcorners"); M.runTimers()
	keys = rowsInOrder(P)
	check(heads(P) == "Icon Corners|Marks" and #shown(P, "cornerCards") == 1, skin .. ": Corners & Marks: Icon Corners, then Marks (" .. heads(P) .. ")")
	check(keys:find("newdot,newdotClearRecent,iconItemLevel,iconItemLevelColor", 1, true) ~= nil, skin .. ": Marks: the green dot, Clear Recent, Item Level and its color (" .. keys .. ")")
	P:ShowPage("specialbags"); M.runTimers()
	keys = rowsInOrder(P)
	check(keys:find("^bagKindPick") ~= nil and #shown(P, "more") == 0, skin .. ": Special Bags: the kind picker first, nothing folded (" .. keys .. ")")

	------------------------------------------------------------------------
	-- 5. Old names land where things went
	------------------------------------------------------------------------
	for _, it in ipairs({ { "Marks", "iconcorners" }, { "Icon Corners", "iconcorners" }, { "Special Bag Slot Indicators", "specialbags" },
			{ "Junk & Unusable Items", "icons" }, { "Icon Size & Dimming", "icons" }, { "Frames", "icons" }, { "Appearance", "icons" }, { "Size and Dimming", "icons" }, { "At a Glance", "icons" } }) do
		local ok, y = P:Open("icons", it[1]); M.runTimers()
		check(ok and P.page == it[2] and y ~= nil, skin .. ": a link to Item Icons > " .. it[1] .. " lands on " .. it[2] .. " (" .. tostring(P.page) .. ", " .. tostring(y) .. ")")
	end
	for _, it in ipairs({ { "gold frame for quest items", "questFrame" }, { "unusable", "unusableOverlay" }, { "green dot", "newdot" }, { "item level", "iconItemLevel" } }) do
		P:SetQuery(it[1]); M.runTimers()
		local found = false
		for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if w.key == it[2] then found = true end end end
		check(found, skin .. ": a search for \"" .. it[1] .. "\" finds " .. it[2])
	end
	-- a search for a row finds that row; the old headings' names find the rows they held
	local function found(q)
		P:SetQuery(q); M.runTimers()
		local t = {}
		for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if w.key then t[#t + 1] = w.key end end end
		table.sort(t)
		return table.concat(t, ",")
	end
	check(found("dim junk") == "__dimJunk", skin .. ": a search for \"dim junk\" finds Dim Junk alone, not all of At a Glance (" .. found("dim junk") .. ")")
	check(found("unusable") == "unusableOverlay,unusableOverlayOpacity", skin .. ": \"unusable\" finds Unusable Items and its Opacity (" .. found("unusable") .. ")")
	check(found("appearance") == "__dimJunk,border,borderWeight,questFrame,unusableOverlay,unusableOverlayOpacity", skin .. ": an old heading's name finds At a Glance's rows (" .. found("appearance") .. ")")
	P:SetQuery(""); M.runTimers()
	-- a link by an old name lands on At a Glance's own place, under Icon Size's card
	local function glanceY() for _, h in ipairs(shown(P, "head")) do if h.text.text == "At a Glance" then return h.rowY end end end
	for _, name in ipairs({ "Appearance", "Size and Dimming", "Icon Size & Dimming" }) do
		local ok, y = P:Open("icons", name); M.runTimers()
		check(ok and P.page == "icons" and y == glanceY(), skin .. ": a link to Item Icons > " .. name .. " lands on At a Glance itself (" .. tostring(y) .. ", " .. tostring(glanceY()) .. ")")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- What's New's link to Dim Junk
------------------------------------------------------------------------
do
	local n, M, P = boot()
	local card
	for _, e in ipairs(n.WhatsNew.ENTRIES) do if e.v == "2.3.0" then card = e end end
	local b3 = ""
	for _, it in ipairs(card and card.items or {}) do if it:find("More Ways to Dim Junk", 1, true) then b3 = it end end   -- (by design since 2.3.0-beta5: found by its title, the card having gained a bullet)
	check(b3:find("Settings > Item Icons > At a Glance.", 1, true) ~= nil, "What's New: Dim Junk's place, Settings > Item Icons > At a Glance")
	local ok = P:Open("icons", "At a Glance"); M.runTimers()
	check(ok and P.page == "icons", "and that link opens Item Icons at At a Glance")
end
