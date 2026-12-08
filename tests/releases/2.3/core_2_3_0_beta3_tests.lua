-- ======== 2.3.0-beta3 (Shweep, 6 Dec, on beta2) ========
-- 1. "Dim Junk should have had the appropriate junk color bag frame around it based on the style viewed in": each
--    card's item in the frame the bags give a grey (Poor) item in the skin shown (Core/Buttons.lua Buttons.PoorFrame):
--    Modern, the drawn border as four edges in Poor's grey (the neutral grey when Rarity Frames leaves grey items
--    uncolored), one unit thick or two at Icon Frame Weight Bold, the icon cropped 0.08 in; Classic, the Classic frame
--    art in its plain 0.72 grey (bold art at Bold), the icon cropped 0.07 in and masked to its shape. The frame is the
--    same on all four cards (dimming touches the item only); item, frame, then the coin on top. A picture drawn after it
--    on the same card keeps no mask.
-- 2. "let's update Icon Size & Dimming ... says nothing about Junk and unusable items is lost inside there", his pick
--    "A - two cards": Icon Size on its own card ("37, in Icons view"), and Junk & Unusable Items (Dim Junk, a group line,
--    the Unusable Item Overlay and its opacity), its line saying how both are set; a link or search that names "Icon
--    Size & Dimming" lands on Junk & Unusable Items; 2.3's NEW tag on it.
-- 3. "we need some language in Width & Height and how the new auto settings translate to list view. Possibly a mini
--    callout?": a small callout, "In List view", closing the Auto group of Width & Height in Fit to Items. And (3b) "we
--    need to add a callout and clear messaging that Fit to items is for the first tab only": one under Window Size.
-- 4. "a tooltip on item in header of DE helper not just for items moused over in the list below": the item at the top
--    of the Disenchant Helper shows the same tooltip as its row.
-- Kept quick (the test-speed standard): one boot per skin for the Settings parts, one for the helper.

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	M.put(0, 2, { id = 5571, name = "Broken Fang", q = 0, count = 1, class = 15, subclass = 0, price = 5 })
	local p = { skin = "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.3.0-beta3"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function card(P, value) local r = row(P, "pick", "__dimJunk"); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local function pieces(c, tone) local t = {}; for i = 1, c.drawn or 0 do local x = c.px[i]; if x:IsShown() and x.tone == tone then t[#t + 1] = x end end; return t end
local function near(a, b) return math.abs((a or -1) - (b or -2)) < 1e-6 end
local function sameColor(x, c, a) return x.color and near(x.color[1], c[1]) and near(x.color[2], c[2]) and near(x.color[3], c[3]) and near(x:GetAlpha(), a) end
local function openJunk(P, M) P:Show(); M.runTimers(); P:ShowPage("icons"); P:OpenMore("icons/Junk & Unusable Items", true); P:Refresh(); M.runTimers() end

------------------------------------------------------------------------
-- 1. The cards' item in the bags' frame for a grey item
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot({ skin = skin, dimJunk = true })
	local B = n.Buttons
	openJunk(P, M)
	local pf = B.PoorFrame(n.db)
	local poorR, poorG, poorB = C_Item.GetItemQualityColor(0)
	local looks = { "off", "sepia", "gray", "bw" }
	if skin == "modern" then
		check(not pf.classic and near(pf.color[1], poorR) and near(pf.color[2], poorG) and near(pf.color[3], poorB) and pf.alpha == 0.95 and pf.thick == 1 and pf.crop == 0.08,
			"modern: a grey item's frame: Poor's grey, one thick, the icon cropped 0.08 in, as the bags draw it")
		for _, k in ipairs(looks) do
			local c = card(P, k)
			local edges, it, coin = c and pieces(c, "frame") or {}, c and pieces(c, "item")[1], c and pieces(c, "coin")[1]
			local ok = #edges == 4
			for _, e in ipairs(edges) do
				if not (sameColor(e, pf.color, 0.95) and e.desaturated == false and e.texture == "Interface\\Buttons\\WHITE8X8" and (e.sublayer or 0) > (it.sublayer or 0) and (e.sublayer or 0) < (coin.sublayer or 0)) then ok = false end
			end
			-- the four edges around the item's own square, one thick
			local L, T = it.points[1][4], it.points[1][5]
			local tops = 0
			for _, e in ipairs(edges) do if near(e.points[1][4], L) and near(e.points[1][5], T) and near(e.h, math.max(1, it.w / 48)) and near(e.w, it.w) then tops = tops + 1 end end
			check(ok and tops == 1 and it.texCoord[1] == 0.08, "modern: " .. k .. ": the item in four grey edges, over it and under the coin, the same whatever the look")
		end
		-- Rarity Frames leaving grey items uncolored: the neutral grey, as in the bags; Bold: two thick
		n:Set("border", "unc"); n:Set("borderWeight", "bold"); P:Refresh(); M.runTimers()
		local c = card(P, "sepia")
		local e = pieces(c, "frame")
		local k = pieces(c, "item")[1].w / 48   -- (the card's drawing scale: the item is 48 units)
		local nf = B.NEUTRAL_FRAME
		check(#e == 4 and sameColor(e[1], nf, 0.95) and near(e[1].h, math.max(1, 2 * k)), "modern: Rarity Frames on Green and Up, Icon Frame Weight Bold: the neutral grey, two thick (" .. tostring(e[1] and e[1].h) .. ")")
		n:Set("border", "off"); P:Refresh(); M.runTimers()
		check(sameColor(pieces(card(P, "sepia"), "frame")[1], nf, 0.95), "modern: Rarity Frames Off: the neutral grey too")
	else
		check(pf.classic and pf.file == "Interface\\AddOns\\BagSmith\\Media\\ui-icon-frame.tga" and near(pf.color[1], 0.72) and pf.alpha == 1 and pf.crop == 0.07 and pf.mask == "Interface\\AddOns\\BagSmith\\Media\\ui-icon-mask.tga",
			"classic: a grey item's frame: the plain Classic frame (0.72), the icon cropped 0.07 in and masked")
		for _, k in ipairs(looks) do
			local c = card(P, k)
			local fr, it, coin = pieces(c, "frame"), pieces(c, "item")[1], pieces(c, "coin")[1]
			check(#fr == 1 and fr[1].texture == pf.file and sameColor(fr[1], pf.color, 1) and fr[1].desaturated == false and near(fr[1].w, it.w)
				and (fr[1].sublayer or 0) > (it.sublayer or 0) and (fr[1].sublayer or 0) < (coin.sublayer or 0)
				and it.mask and it.mask.texture == pf.mask and it.texCoord[1] == 0.07,
				"classic: " .. k .. ": the item masked, in the Classic frame, under the coin")
		end
		n:Set("borderWeight", "bold"); P:Refresh(); M.runTimers()
		check(pieces(card(P, "sepia"), "frame")[1].texture == "Interface\\AddOns\\BagSmith\\Media\\ui-icon-frame-bold.tga", "classic: Icon Frame Weight Bold: the bold frame art")
		-- a picture drawn after it on the same card keeps no mask
		local c = card(P, "sepia")
		local it = pieces(c, "item")[1]
		P.DrawPicture(c, P.PICTURES.border.all(), 120, 56)
		check(not it.masked, "classic: another picture on that card: no mask left on the texture")
		P:Refresh(); M.runTimers()
	end
	-- the skin switched with Settings open: the frame follows
	n:Set("skin", skin == "modern" and "classic" or "modern"); P:Refresh(); M.runTimers()
	local fr = pieces(card(P, "sepia"), "frame")
	check(#fr == (skin == "modern" and 1 or 4), skin .. ": switched to the other skin: its frame")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Icon Size, and Junk & Unusable Items
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot({ skin = skin, dimJunk = true, dimJunkLook = "gray", unusableOverlay = true, iconSize = 37 })
	P:Show(); M.runTimers(); P:ShowPage("icons"); P:Refresh(); M.runTimers()
	-- (by design since 2.3.0-beta4, Shweep: "Item Icons needs to become multiple sections w/ some goals": the two cards this
	-- beta made are folded no more. Icon Size stands on a card of its own at the top, and Dim Junk and Unusable Items are
	-- under At a Glance, with Rarity Frames, Quest Item Frame and Icon Frame Weight. The old names still land there.)
	check(#shown(P, "more") == 0 and heads(P) == "At a Glance", skin .. ": no folded cards; Icon Size first, then At a Glance (" .. heads(P) .. ")")
	local size, dim, ov, op = row(P, "step", "iconSize"), row(P, "pick", "__dimJunk"), row(P, "pick", "unusableOverlay"), row(P, "step", "unusableOverlayOpacity")
	local glance = shown(P, "head")[1]
	check(size and dim and ov and op and size.rowY < glance.rowY and glance.rowY < dim.rowY and dim.rowY < ov.rowY, skin .. ": Icon Size above At a Glance; Dim Junk, then Unusable Items and its Opacity, under it")
	check(P.JunkLine({ dimJunk = false, unusableOverlay = false }) == "Junk not dimmed, no red on unusable items"
		and P.JunkLine({ dimJunk = true, dimJunkLook = "bw", unusableOverlay = true }) == "Junk in Black and White, unusable items in red"
		and P.JunkLine({ dimJunk = true, dimJunkLook = "sepia" }) == "Junk in Sepia, no red on unusable items", skin .. ": (the junk line, kept, in every state)")
	-- a link that names the card they shared, or the card's own name, lands on At a Glance (as What's New's links open Settings)
	local function glanceY() for _, h in ipairs(shown(P, "head")) do if h.text.text == "At a Glance" then return h.rowY end end end
	for _, name in ipairs({ "Icon Size & Dimming", "Size and Dimming", "Junk & Unusable Items" }) do
		local ok, y = P:Open("icons", name); M.runTimers()
		check(ok and P.page == "icons" and y == glanceY() and row(P, "pick", "__dimJunk") ~= nil, skin .. ": a link to \"" .. name .. "\" lands on At a Glance, with Dim Junk")
	end
	-- a search for unusable finds the overlay
	P:SetQuery("unusable"); M.runTimers()
	check(row(P, "pick", "unusableOverlay") ~= nil, skin .. ": a search for \"unusable\" finds the overlay")
	P:SetQuery(""); M.runTimers()
	check(P.NEW.heads["icons/Junk & Unusable Items"] == nil and P.NEW.heads["icons/Icon Size & Dimming"] == nil and P.NEW.keys.__dimJunk == nil, skin .. ": no card left to tag, and Dim Junk was 2.3's NEW, which 2.4's list does not carry")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; 2.4's no longer carries 2.3's)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Width & Height's small callout for List view
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot({ skin = skin, sizeMode = "auto", autoWidth = true, autoHeight = true })
	P:Show(); M.runTimers(); P:ShowPage("window"); P:OpenMore("window/Width & Height", true); P:Refresh(); M.runTimers()
	local notes = shown(P, "mininote")
	local m
	for _, w in ipairs(notes) do if w.title:GetText() == "In List view" then m = w end end
	check(#notes == 2 and m
		and m.text:GetText():gsub("\n", " ") == "Icons Across isn't used. Auto Height works the same in both views.",   -- (his "go": Auto Width's own help says how it sizes List view)
		skin .. ": Fit to Items: the callout \"In List view\" with its words")
	-- it closes the Auto group: below Max Height, above Global Inventory's switch
	local maxH, gi = row(P, "step", "maxH"), row(P, "check", "globalResize")
	check(maxH and gi and m.rowY > maxH.rowY and m.rowY < gi.rowY, skin .. ": below Max Height, above Custom Window Size for Global Inventory")
	-- inside the Auto group: above the line that closes it
	local lines = {}
	for _, t in ipairs(shown(P, "groupline")) do lines[#lines + 1] = -t.points[1][5] end
	table.sort(lines)
	check(#lines == 2 and m.rowY < lines[2] and m.rowY > lines[1], skin .. ": inside the Auto group, before the line that closes it")
	local ar, ag, ab = n.Skins:Accent()
	check(m.bar.color and near(m.bar.color[1], ar) and m.icon.texture == "Interface\\AddOns\\BagSmith\\Media\\ui-info.tga", skin .. ": the accent bar and the (i), as Settings' callouts have")
	n:Set("sizeMode", "fixed"); P:Refresh(); M.runTimers()
	-- (by design since 2.3.1-beta3, Shweep: "for scalable maybe a little message by width and height": Scalable has its own
	-- note, "Drag the corner", under Width & Height; none of Fit to Items' callouts)
	local autoNotes = 0
	for _, w in ipairs(shown(P, "mininote")) do if w.title.text == n.SettingsPanel.AUTO.tabsTitle or w.title.text == n.SettingsPanel.AUTO.listTitle then autoNotes = autoNotes + 1 end end
	check(autoNotes == 0, skin .. ": Scalable: no callout (no Auto settings)")
	n:Set("sizeMode", "auto"); P:SetQuery("icons across"); M.runTimers()
	check(#shown(P, "mininote") == 0, skin .. ": while searching: no callout")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3b. Window Size's callout: Fit to Items sizes to the first tab (Shweep: "we need to add a callout and clear messaging
--     that Fit to items is for the first tab only when bags load and all tab changes keep to that same size even if
--     that means some scrolling")
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot({ skin = skin, sizeMode = "auto" })
	P:Show(); M.runTimers(); P:ShowPage("window"); P:Refresh(); M.runTimers()
	local notes = shown(P, "mininote")
	local m = notes[1]
	check(#notes == 1 and m.title:GetText() == "Fit to Items and your tabs"
		and m.text:GetText():gsub("\n", " ") == "Your bags fit the items on your first tab when they open. Other tabs, searches and filters keep that size and scroll if they need more room, so the window doesn't jump around.",
		skin .. ": Fit to Items: the callout under Window Size, with its words")
	local size, lock = row(P, "pick", "sizeMode"), row(P, "check", "lockWindows")
	check(size and lock and m.rowY > size.rowY and m.rowY < lock.rowY, skin .. ": right under Window Size, above Lock Windows")
	P:OpenMore("window/Width & Height", true); P:Refresh(); M.runTimers()
	check(#shown(P, "mininote") == 2, skin .. ": with Width & Height open, its List view callout too")
	n:Set("sizeMode", "fixed"); P:OpenMore("window/Width & Height", false); P:Refresh(); M.runTimers()
	check(#shown(P, "mininote") == 0, skin .. ": Scalable: neither")
	n:Set("sizeMode", "auto"); P:SetQuery("fit to items"); M.runTimers()
	check(#shown(P, "mininote") == 0, skin .. ": while searching: none")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. The Disenchant Helper's header item has the tooltip its row has
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 1, price = 452, ilvl = 23, equip = "INVTYPE_FEET" })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", deEnabled = true } }, whatsNewSeen = "2.3.0" }
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 300 end
	_G.GetSpellInfo = function(id) if id == 13262 then return "Disenchant" end end
	_G.RegisterStateDriver = function() end
	_G.UnregisterStateDriver = function() end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); for _ = 1, 10 do M.runTimers() end
	local DE = n.Disenchant
	DE:Show(); M.runTimers()
	local f = DE.frame
	local cur = DE.current or DE.viewing
	local h = f and f.cur and f.cur.hover
	check(cur and h and h.entry == cur and f.cur:IsShown(), "the helper shows an item at the top, and its hover area knows it (" .. tostring(cur and cur.name) .. ")")
	check(h and h.mouse ~= false and h:GetScript("OnEnter") and h:GetScript("OnLeave"), "the hover area takes the mouse")
	-- over the icon and the lines beside it, left of the rule: clear of the info button on the right
	local p = {}
	for _, pt in ipairs(h.points or {}) do p[pt[1]] = pt end
	check(p.TOPLEFT and p.TOPLEFT[2] == f.cur.icon and p.RIGHT and p.RIGHT[2] == f.cur.rule and p.RIGHT[3] == "LEFT", "over the icon and its lines, up to the rule (not over the info button)")
	GameTooltip.ClearLines = GameTooltip.ClearLines or function(self) self.lines = {} end   -- (the mock's has none)
	GameTooltip:Hide(); GameTooltip.owner = nil
	h:GetScript("OnEnter")(h)
	local rowTip = { owner = GameTooltip.owner, link = GameTooltip.item and GameTooltip.item.link, shown = GameTooltip:IsShown(), lines = table.concat(GameTooltip.lines or {}, "|") }
	check(rowTip.shown and rowTip.owner == h and rowTip.link == cur.link, "pointing at it: the item's own tooltip (" .. tostring(rowTip.link) .. ")")
	-- the same as its row's
	local r
	for _, x in ipairs(f.rows or {}) do if x:IsShown() and x.entry == cur then r = x end end
	if r then
		GameTooltip:Hide(); r:GetScript("OnEnter")(r)
		check(GameTooltip.item and GameTooltip.item.link == rowTip.link and table.concat(GameTooltip.lines or {}, "|") == rowTip.lines, "the same tooltip as its row in the list")
	end
	h:GetScript("OnLeave")(h)
	check(not GameTooltip:IsShown(), "and gone when the mouse leaves")
	check((n.errors or 0) == 0, "no errors")
end
