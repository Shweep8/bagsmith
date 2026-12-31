-- ======== 2.3.1-beta3: Settings' Width & Height as Quick Setup has it; the red line only with Auto Height on (Shweep, 6 Dec) ========
-- 2.3.1 was approved for production with Auto Height's tradeoff line added ("approve production then with this added"),
-- then held back: "Actually I can't approve this patch, we really need to bring over what we have in quick setup to
-- settings for this Autho width and auto height. also the red text should only show when auto height or width is selected
-- so it is more clear it is tied to them". So:
-- 1. Settings > Windows > Width & Height, in Fit to Items: Quick Setup's Auto Size step, the same rows: Auto Height's
--    picture cards with Max Height beside them, then Auto Width's with Icons Across and Max Width, behind a soft rule
--    (Panel:RowBeside). The two checkboxes are gone. The List view note and Global Inventory's size follow, as before.
-- 2. The tradeoff line, in the Tabs page's reminder red with the Travel Mode signpost after its name, shows only while
--    Auto Height is on (the one that changes the height), in Settings and Quick Setup alike; Off says only Off's line.
--    Auto Width's help has no red line, on or off.
-- 3. Quick Setup's Auto Size step has no "Find these later" line (the Windows step above it says it) and fits its page
--    in both skins, Auto Height on; the Windows step keeps its line.
-- 4. Then, mid-build: "and quick setup should disable Auto Size if Scalable is selected previously and pass it by"; "and
--    Fit to Items maybe gold on that screen for both disclaimers so more obvious why they are not usable o nthat
--    screen?". With Window Size on Scalable, Next, Back and Skip Step pass Auto Size by; Your Setup shows it greyed,
--    saying nothing; its row still opens it, where both greyed cards say "Works only with Window Size on Fit to Items.",
--    Fit to Items in BagSmith's gold (fac775, both skins).
-- 5. And, with Window Size on Scalable (his screenshot): "the hr between reg width and height and that for global needs
--    more of a diffeentiator to show they are seperate from ewach other": Width & Height in two groups, the stronger
--    group line between them (Panel:GroupLine), as Fit to Items has; and "for scalable maybe a little message by width
--    and height saying change these anytime by changing window size from bottom right bagsmith corner": a note under
--    them, "Drag the corner".
-- 6. On the mockup: "all good but use \"set to\" not \"on\" befoire fit to items, sounds more natural": "Works only with
--    Window Size set to Fit to Items."
-- 7. The changelog's 2.3.1 section says the two changes players see, under Changed.
-- 8. His look at beta3 in the game: "found one tiny issue - icons view is not fitting well here - classic or modern same
--    issue": beside the cards, Icons Across has no "Icons view" tag (it sat over the minus); a search shows it whole.
-- Carried from the withdrawn production build's set (core_2_3_1_tests.lua, out until 2.3.1 is approved again): the line's
-- words, its red and its signpost.

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local LINE = "Your bags change height when you switch Travel Mode or open the bag bar, so buttons can shift under your pointer. That's the tradeoff for always fitting your items."
local function boot(skin, prof)
	package.loaded.mock = nil
	local M = require("mock")
	-- as the game measures text: color codes take no room, an icon its own size
	local function bare(t) t = tostring(t or ""); t = t:gsub("|T[^|]*|t", "\0\0"); t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""); return t end
	local fs0 = M.fs
	M.fs = function(...) local f = fs0(...); f.GetStringWidth = function(self) return #bare(self.text) * 6 end
		f.GetStringHeight = function(self) local w = self.width or 300; return 14 * math.max(1, math.ceil(#bare(self.text) * 6 / math.max(w, 1))) end; return f end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern", sizeMode = "auto" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, n.QuickSetup
end
local function settle(M) for _ = 1, 3 do M.runTimers() end end
local function shownIn(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function yOf(w) return w.rowY or -(w.points[1][5]) end
local function byKey(list, key) for _, w in ipairs(list) do if w.key == key then return w end end end
local function cards(w)
	local t = {}
	for _, c in ipairs(w.cards) do if c:IsShown() then t[#t + 1] = c.label.text .. (c.off and "(off)" or "") .. (c.active and "*" or "") end end
	return table.concat(t, "|")
end
local function more(P, title) for _, w in ipairs(shownIn(P, "more")) do if w.title == title then return w end end end
local function openCard(P, M)
	P:Show(); settle(M); P:Open("window"); P:OpenMore("window/Width & Height", true); P:Refresh(); settle(M)
end
-- the picks, sorted top to bottom
local function picks(P)
	local t = shownIn(P, "pick")
	table.sort(t, function(a, b) return yOf(a) < yOf(b) end)
	return t
end
local function besideOf(P, pick, w)
	return w and w.rowX >= pick.rowX + pick.cardsW + P.BESIDE_GAP - 0.5 and yOf(w) >= yOf(pick) + pick.cardsTop - 0.5
		and yOf(w) + w:GetHeight() <= yOf(pick) + pick.cardsTop + pick.cardsH + 0.5
end

for _, skin in ipairs({ "modern", "classic" }) do
	------------------------------------------------------------------------
	-- The line itself: its words, its red, the signpost after "Travel Mode"
	------------------------------------------------------------------------
	local n, M, P, QS = boot(skin)
	local c = P.REMINDER_COLOR
	local hex = ("%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
	local red = P.HeightHelp("")
	check(P.AUTO.heightTradeoff:gsub(" %%s", "") == LINE, skin .. ": the line, as he settled it")
	check(red:find("|cff" .. hex, 1, true) ~= nil and red:find("Travel Mode |T" .. P.SIGNPOST, 1, true) ~= nil and plain(red:gsub("|T[^|]*|t ?", "")) == "\n" .. LINE,
		skin .. ": in the Tabs page's reminder red, the signpost right after \"Travel Mode\"")
	check(P.AUTO.heightCheck == nil and P.AUTO.widthCheck == nil, skin .. ": the checkboxes' own help lines are gone with them")

	------------------------------------------------------------------------
	-- 1. Settings > Windows > Width & Height: Quick Setup's cards, the numbers beside them
	------------------------------------------------------------------------
	openCard(P, M)
	local pk = picks(P)
	local ah, aw = byKey(pk, "autoHeight"), byKey(pk, "autoWidth")
	local checks = shownIn(P, "check")
	check(ah and aw and yOf(ah) < yOf(aw) and ah.text.text == "Auto Height" and aw.text.text == "Auto Width", skin .. ": Settings: Auto Height's cards, then Auto Width's, as in Quick Setup")
	check(byKey(checks, "autoHeight") == nil and byKey(checks, "autoWidth") == nil, skin .. ": Settings: no Auto Width or Auto Height checkbox")
	check(cards(ah) == "Off*|On" and cards(aw) == "Off*|On", skin .. ": each Off and On, Off chosen: " .. cards(ah) .. ", " .. cards(aw))
	local steps = shownIn(P, "step")
	local mh, ia, mw = byKey(steps, "maxH"), byKey(steps, "iconsAcross"), byKey(steps, "maxW")
	check(besideOf(P, ah, mh) and besideOf(P, aw, ia) and besideOf(P, aw, mw) and yOf(ia) < yOf(mw),
		skin .. ": Settings: Max Height beside Auto Height's cards; Icons Across and Max Width beside Auto Width's")
	check(ah.cards[1]:GetWidth() == P.BESIDE_CARD_W and ah.cardsW == 2 * P.BESIDE_CARD_W + 8 and aw.cardsW == ah.cardsW, skin .. ": Settings: the cards as narrow as Quick Setup's")
	check(mh.rowX + mh:GetWidth() <= ah.rowX + ah:GetWidth() + 0.5 and mw.rowX + mw:GetWidth() <= aw.rowX + aw:GetWidth() + 0.5, skin .. ": Settings: the numbers stay inside the row")
	-- (his look at beta3 in the game: "icons view is not fitting well here - classic or modern same issue": the tag sat over
	-- Icons Across's minus) no "Icons view" tag beside the cards, as in Quick Setup; the List view note under them says it
	check(not (ia.viewTag and ia.viewTag:IsShown()) and P.beside == nil, skin .. ": Settings: no \"Icons view\" tag on Icons Across beside the cards")
	local rules = shownIn(P, "vrule")
	check(#rules == 2, skin .. ": Settings: a soft rule between the cards and the numbers, each row (" .. #rules .. ")")
	-- nothing overlaps, top to bottom: Auto Height's row, Auto Width's, the List view note, Global Inventory
	local note
	for _, w in ipairs(shownIn(P, "mininote")) do if w.title.text == P.AUTO.listTitle then note = w end end
	local gi = byKey(checks, "globalResize")
	local ahEnd = math.max(yOf(ah) + ah:GetHeight(), yOf(mh) + mh:GetHeight())
	local awEnd = math.max(yOf(aw) + aw:GetHeight(), yOf(mw) + mw:GetHeight())
	check(note and gi and ahEnd <= yOf(aw) + 0.5 and awEnd <= yOf(note) + 0.5 and yOf(note) + note:GetHeight() <= yOf(gi) + 0.5,
		skin .. ": Settings: Auto Height, Auto Width, the List view note, then Global Inventory, none overlapping")
	check(note and note.title.text == P.AUTO.listTitle, skin .. ": Settings: the List view note still closes the group")
	check(more(P, "Width & Height").sum.text == "Up to 680 wide and 720 tall", skin .. ": the card's line as before: " .. more(P, "Width & Height").sum.text)

	------------------------------------------------------------------------
	-- 2. The red line only while Auto Height is on (Settings)
	------------------------------------------------------------------------
	check(ah.help.text == P.AUTO.heightOff and not ah.help.text:find("|c", 1, true), skin .. ": Settings, Auto Height off: Off's line, no red line: " .. ah.help.text)
	check(aw.help.text == P.AUTO.widthOff, skin .. ": Settings, Auto Width off: Off's line")
	ah.cards[2]:GetScript("OnClick")(ah.cards[2]); settle(M)
	check(n.db.autoHeight == true, skin .. ": Settings: the On card turns Auto Height on")
	pk = picks(P); ah, aw = byKey(pk, "autoHeight"), byKey(pk, "autoWidth")
	check(cards(ah) == "Off|On*" and ah.help.text == P.AUTO.heightOn .. red, skin .. ": Settings, Auto Height on: On's line, the red line under it")
	steps = shownIn(P, "step"); mh = byKey(steps, "maxH")
	check(mh.help.text == "Not used while Auto Height is on." and besideOf(P, ah, mh), skin .. ": Settings: Max Height greyed beside the cards, saying why")
	aw.cards[2]:GetScript("OnClick")(aw.cards[2]); settle(M)
	pk = picks(P); ah, aw = byKey(pk, "autoHeight"), byKey(pk, "autoWidth")
	check(n.db.autoWidth == true and aw.help.text == P.AUTO.widthOn and not aw.help.text:find("|c", 1, true), skin .. ": Settings, Auto Width on: On's line, no red line (width doesn't do this)")
	check(more(P, "Width & Height").sum.text == "14 icons across, as tall as needed", skin .. ": the card's line follows: " .. more(P, "Width & Height").sum.text)
	steps = shownIn(P, "step"); ia, mw, mh = byKey(steps, "iconsAcross"), byKey(steps, "maxW"), byKey(steps, "maxH")
	ahEnd = math.max(yOf(ah) + ah:GetHeight(), yOf(mh) + mh:GetHeight())
	check(ahEnd <= yOf(aw) + 0.5, skin .. ": Settings: with the red line, Auto Height's row still ends above Auto Width's")
	ah.cards[1]:GetScript("OnClick")(ah.cards[1]); settle(M)
	pk = picks(P); ah = byKey(pk, "autoHeight")
	check(n.db.autoHeight == false and ah.help.text == P.AUTO.heightOff, skin .. ": Settings: Auto Height off again, the red line goes")

	------------------------------------------------------------------------
	-- Searching still finds them
	------------------------------------------------------------------------
	P:SetQuery("auto height"); settle(M)
	pk = picks(P)
	check(byKey(pk, "autoHeight") ~= nil, skin .. ": searching \"auto height\" shows its cards")
	P:SetQuery("icons across"); settle(M)
	local iaFound = byKey(shownIn(P, "step"), "iconsAcross")
	check(iaFound ~= nil and iaFound.viewTag and iaFound.viewTag:IsShown() and iaFound.viewTag.view == "Icons view",
		skin .. ": searching \"icons across\" shows Icons Across, the whole row, with its \"Icons view\" tag")
	P:SetQuery(""); settle(M)

	------------------------------------------------------------------------
	-- Window Size on Scalable: Width & Height as before (a width and a height)
	------------------------------------------------------------------------
	n:Set("sizeMode", "fixed"); P:Refresh(); settle(M)
	steps = shownIn(P, "step")
	check(byKey(steps, "fixW") and byKey(steps, "fixH") and not byKey(picks(P), "autoHeight") and not byKey(picks(P), "autoWidth"),
		skin .. ": Scalable: its Width and Height, no Auto cards")
	-- (his look at Scalable's card: "the hr between reg width and height and that for global needs more of a
	-- diffeentiator") two groups, the stronger line between them, as Fit to Items has
	local lines, giS, fixH = shownIn(P, "groupline"), byKey(shownIn(P, "check"), "globalResize"), byKey(steps, "fixH")
	local between = 0
	for _, t in ipairs(lines) do if yOf(t) >= yOf(fixH) + fixH:GetHeight() - 0.5 and yOf(t) <= yOf(giS) + 0.5 then between = between + 1 end end
	check(#lines == 1 and between == 1, skin .. ": Scalable: the stronger group line between the window's size and Global Inventory's (" .. #lines .. ", " .. between .. ")")
	-- (his "a little message by width and height saying change these anytime by changing window size from bottom right
	-- bagsmith corner") a note under them, above the line
	local corner
	for _, w in ipairs(shownIn(P, "mininote")) do if w.title.text == "Drag the corner" then corner = w end end
	check(corner and (corner.text.text:gsub("\n", " ")) == "The easiest way to size your bags: drag their bottom-right corner, anytime. These numbers follow."
		and yOf(corner) >= yOf(fixH) + fixH:GetHeight() - 0.5 and yOf(corner) + corner:GetHeight() <= yOf(lines[1]) + 0.5,
		skin .. ": Scalable: \"Drag the corner\" under Width and Height, above the line")
	n:Set("sizeMode", "auto"); P:Refresh(); settle(M)

	------------------------------------------------------------------------
	-- 2 and 3. Quick Setup's Auto Size step: the same rule; no where-line; it fits
	------------------------------------------------------------------------
	n:Set("autoHeight", false); n:Set("autoWidth", false)
	local q = P.frame.quick; q:GetScript("OnClick")(q); settle(M)
	local at, wi
	for i, st in ipairs(QS.STEPS) do if st.key == "autosize" then at = i elseif st.key == "windows" then wi = i end end
	QS:Go(at); settle(M)
	pk = picks(P); ah, aw = byKey(pk, "autoHeight"), byKey(pk, "autoWidth")
	check(ah.help.text == P.AUTO.heightOff and not ah.help.text:find("|c", 1, true), skin .. ": Quick Setup, Auto Height off: no red line")
	ah.cards[2]:GetScript("OnClick")(ah.cards[2]); settle(M)
	pk = picks(P); ah = byKey(pk, "autoHeight")
	check(n.db.autoHeight == true and ah.help.text == P.AUTO.heightOn .. red, skin .. ": Quick Setup, Auto Height on: the red line under it")
	local where
	for _, w in ipairs(shownIn(P, "text")) do if tostring(w.text.text):find("Find th", 1, true) then where = w end end
	check(where == nil, skin .. ": no \"Find these later\" line on the Auto Size step")
	local room = 520 - (skin == "classic" and 34 or 50) - 46
	for _, both in ipairs({ false, true }) do
		n:Set("autoWidth", both); QS:Go(at); settle(M)
		local b = 0
		for _, pool in pairs(P.pools) do for _, w in ipairs(pool) do if w:IsShown() and w.rowY then b = math.max(b, w.rowY + (w:GetHeight() or 0)) end end end
		check(b <= room, skin .. ": the step fits its page, Auto Height on, Auto Width " .. (both and "on" or "off") .. " (" .. b .. " of " .. room .. ")")
	end
	QS:Go(wi); settle(M)
	where = nil
	for _, w in ipairs(shownIn(P, "text")) do if tostring(w.text.text):find("Find these later in Settings > Windows", 1, true) then where = w end end
	check(where ~= nil, skin .. ": the Windows step still says where to find them")

	------------------------------------------------------------------------
	-- 4. Window Size on Scalable: Auto Size is passed by, greyed in Your Setup, "Fit to Items" in gold where it says why
	------------------------------------------------------------------------
	local sec
	for i, st in ipairs(QS.STEPS) do if st.key == "sections" then sec = i end end
	check(at == wi + 1 and sec == at + 1, skin .. ": (set up) Windows, Auto Size, then Sections")
	n:Set("sizeMode", "auto"); QS:Go(wi); settle(M)
	check(not QS.col.rows[at].off, skin .. ": Fit to Items: Auto Size in Your Setup as any step")
	QS:Next(); settle(M)
	check(QS.step == at, skin .. ": Fit to Items: Next from Windows goes to Auto Size")
	QS:Go(wi); settle(M)
	n:Set("sizeMode", "fixed"); settle(M)
	QS:Next(); settle(M)
	check(QS.step == sec and QS.picked[wi] and not QS.picked[at], skin .. ": Scalable: Next from Windows passes Auto Size by, to Sections (" .. QS.step .. ")")
	QS:Back(); settle(M)
	check(QS.step == wi, skin .. ": Scalable: Back from Sections passes it by too, to Windows (" .. QS.step .. ")")
	QS:Skip(); settle(M)
	check(QS.step == sec, skin .. ": Scalable: and Skip Step")
	local row = QS.col.rows[at]
	local mr, mg, mb = n.Skins:Color("muted")
	local tc = row.name.textColor or {}
	check(row.off == true and math.abs((tc[1] or 0) - mr) < 0.01 and math.abs((tc[2] or 0) - mg) < 0.01 and math.abs((tc[3] or 0) - mb) < 0.01 and tc[4] == 0.6 and row.value.text == "",
		skin .. ": Scalable: Auto Size greyed in Your Setup, saying nothing")
	-- its row still opens it, where both greyed cards say why, Fit to Items in gold
	row:GetScript("OnClick")(row); settle(M)
	pk = picks(P); ah, aw = byKey(pk, "autoHeight"), byKey(pk, "autoWidth")
	local GOLD = "Works only with Window Size set to |cfffac775Fit to Items|r."   -- (his "use \"set to\" not \"on\"")
	check(QS.step == at and P.AUTO_SIZE_WHY == GOLD and ah.help.text == GOLD and aw.help.text == GOLD and cards(ah):find("^Off%(off%)%*?|On%(off%)%*?$") ~= nil and cards(aw):find("^Off%(off%)%*?|On%(off%)%*?$") ~= nil,
		skin .. ": Scalable: its row opens it; both cards greyed, saying why, Fit to Items in gold: " .. tostring(ah.help.text))
	check(not QS.col.rows[at].off, skin .. ": the step open is not greyed in Your Setup")
	n:Set("sizeMode", "auto"); settle(M)
	check(not QS.Off(at), skin .. ": Fit to Items again: Auto Size applies")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. The changelog says it
------------------------------------------------------------------------
do
	local f = assert(io.open("BagSmith/CHANGELOG.md", "rb")); local log = f:read("*a"); f:close()
	local top = (("\n" .. log):match("\n## 2%.3%.1\n(.-)\n## 2%.3%.0\n") or ""):gsub("\n  ", " ")
	local h, ch, fx = top:find("\n%*Heads up:%*\n"), top:find("\nChanged:\n"), top:find("\nFixed:\n")
	check(h and ch and fx and h < ch and ch < fx, "the 2.3.1 section: Heads up, Changed, Fixed")
	check(top:find("\n- Settings > Windows > Width & Height now shows Auto Height and Auto Width as picture cards, as Quick Setup does, with their numbers beside them.\n", 1, true)
		and top:find("\n- Quick Setup skips its Auto Size step when Window Size is set to Scalable, since it only works with Fit to Items.\n", 1, true),
		"Changed: the cards in Settings, and Quick Setup passing Auto Size by")
end
