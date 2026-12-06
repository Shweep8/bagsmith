-- ======== 2.3.0-beta6: Quick Setup in the Classic skin starts under the title strip (Shweep, 6 Dec) ========
-- His words, with a screenshot of Quick Setup in Classic: "We need to make this fit a little nicer in Quicksetup - we
-- kinda are wasting a ton of space on top"; "well I gues just in classic we have that problem". In Classic the game's
-- title strip is short and Settings starts its list under the portrait, 66 down, leaving a row for its profile line and
-- search box, which Quick Setup hides: 32 empty under the strip, and Your Setup's fifteen lines (beta5) ran into the
-- footer. So, in Classic only:
-- 1. the page and Your Setup start right under the strip (34 down); the header's line and the bar from the portrait's
--    right (62 in); a step's question indented past the portrait;
-- 2. Modern is as it was;
-- 3. switched on the Skin step, the window follows at once, both ways;
-- 4. Your Setup's fifteen lines and every step fit the room, in both skins; Settings is as it was once Quick Setup ends.
-- Kept quick: one boot per skin.

local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin } }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	local q = P.frame.quick; q:GetScript("OnClick")(q); M.runTimers()
	return n, M, P, n.QuickSetup
end
local function top(w) return w.points[1] end
local function question(P) for _, w in ipairs(P.pools.ptitle or {}) do if w:IsShown() then return w end end end
-- a text's x from its frame's corner (SetPoint("BOTTOMLEFT", x, y) keeps no frame between)
local function xOf(t) local p = t.points[1]; if type(p[2]) == "number" then return p[2] end return p[4] end
local ROOM = { modern = 520 - 50 - 46, classic = 520 - 34 - 46 }   -- the page's height: under the list's top (Modern) or the strip (Classic), over the footer

for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	local f, sc = P.frame, P.scroll
	local classic = skin == "classic"
	------------------------------------------------------------------------
	-- 1 and 2. Where the page, the bar and the line start
	------------------------------------------------------------------------
	local p = top(sc)
	if classic then
		check(p[2] == f and p[4] == 12 and p[5] == -34, "classic: the page starts right under the title strip, 34 down (" .. tostring(p[5]) .. ")")
		check(top(QS.bar)[2] == f and top(QS.bar)[4] == 62 and top(QS.bar)[5] == -34 and QS.bar:GetWidth() == 820 - 62 - 12, "classic: the bar from the portrait's right, under the strip")
		check(top(f.headShade)[2] == f and top(f.headShade)[4] == 62 and top(f.headShade)[5] == -33, "classic: and the header's line with it")
	else
		check(p[2] == P.nav and p[4] == 0 and p[5] == 0 and top(QS.bar)[2] == P.nav and QS.bar:GetWidth() == 820 - 24, "modern: the page and the bar where the list starts, as before")
	end
	check(top(QS.col)[2] == sc and top(QS.col)[5] == 0, skin .. ": Your Setup starts level with the page")
	-- a step's question: past the portrait in Classic, at the left in Modern
	QS:Go(1); M.runTimers()
	local t = question(P)
	local x = t and xOf(t.text)
	check(t and t.text.text == "Pick a look" and x == (classic and 52 or 2), skin .. ": a step's question " .. (classic and "indented past the portrait (52)" or "at the left, as before (2)") .. ": " .. tostring(x))
	------------------------------------------------------------------------
	-- 4. Everything fits
	------------------------------------------------------------------------
	local rows = QS.col.rows
	local last = rows[#rows]
	local bottom = -last.points[1][3] + last:GetHeight()
	check(#rows == 15 and bottom <= ROOM[skin], skin .. ": Your Setup's fifteen lines fit above the footer (" .. bottom .. " of " .. ROOM[skin] .. ")")
	local tall = {}
	for k, st in ipairs(QS.STEPS) do
		QS:Go(k); M.runTimers()
		local b = 0
		for _, pool in pairs(P.pools) do for _, w in ipairs(pool) do if w:IsShown() and w.rowY then b = math.max(b, w.rowY + (w:GetHeight() or 0)) end end end
		if b > ROOM[skin] then tall[#tall + 1] = st.name .. " " .. b end
	end
	check(#tall == 0, skin .. ": every step fits its page (" .. table.concat(tall, ", ") .. ")")
	------------------------------------------------------------------------
	-- 3. Switched on the Skin step, the window follows
	------------------------------------------------------------------------
	QS:Go(1); M.runTimers()
	local other = classic and "modern" or "classic"
	n:Set("skin", other); M.runTimers(); M.runTimers()
	p = top(sc)
	if other == "classic" then
		check(p[2] == f and p[5] == -34 and xOf(question(P).text) == 52, skin .. " to classic: the page moves up under the strip, the question past the portrait")
	else
		check(p[2] == P.nav and p[5] == 0 and xOf(question(P).text) == 2, skin .. " to modern: the page back where the list starts, the question at the left")
	end
	n:Set("skin", skin); M.runTimers(); M.runTimers()
	p = top(sc)
	check((classic and p[2] == f and p[5] == -34) or (not classic and p[2] == P.nav), skin .. ": and back again")
	-- Quick Setup over: Settings as it was
	QS:Go(99); M.runTimers()
	P:Hide(); M.runTimers(); P:Show(); M.runTimers()
	p = top(sc)
	check(not P.wizard and p[2] == P.nav and p[3] == "TOPRIGHT" and top(f.headShade)[2] == P.nav, skin .. ": Quick Setup over, Settings' page and line hang from its list again")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. Item Icons: Icon Size and Icon Frame Weight; Frame Colors under it
------------------------------------------------------------------------
-- His words: "Can we get/fit Icon Size into Quick Setup?"; "what if Frame Weight and Iconsize was the Item Icons step and
-- then Rarity and Quest was under it?"; of its name, "Frame Colors?".
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	local function at(key) for i, st in ipairs(QS.STEPS) do if st.key == key then return i, st end end end
	local function keys()
		local t = {}
		for _, pool in ipairs({ "check", "seg", "pick", "step", "color", "dropdown" }) do for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key then t[#t + 1] = pool .. ":" .. w.key end end end
		table.sort(t)
		return table.concat(t, ",")
	end
	local i, st = at("icons")
	local j, fc = at("colors")
	check(i == 7 and not st.sub and st.ask == "How should your icons look?" and table.concat(st.rows, ",") == "iconSize,borderWeight", skin .. ": Item Icons asks how your icons should look: Icon Size, then Icon Frame Weight")
	check(j == i + 1 and fc.sub and fc.name == "Frame Colors" and fc.ask == "Frames on your icons?" and fc.line == "They show an item's rarity at a glance." and table.concat(fc.rows, ",") == "border,questFrame",
		skin .. ": Frame Colors under it: Rarity Frames and Quest Item Frame, with the question and line Item Icons had")
	check(at("weight") == nil and QS.STEPS[j + 1].key == "junk", skin .. ": no Frame Weight step; Junk & Unusable after Frame Colors")
	QS:Go(i); M.runTimers()
	check(keys() == "pick:borderWeight,step:iconSize", skin .. ": the step's rows: " .. keys())
	local size
	for _, w in ipairs(P.pools.step) do if w:IsShown() and w.key == "iconSize" then size = w end end
	check(size and size.text.text == "Icon Size" and size.info and size.info:IsShown() and size.viewTag and size.viewTag:IsShown() and size.viewTag.view == "Icons view", skin .. ": Icon Size as in Settings: its name, its (i) and its Icons view tag")
	check(QS.Says(st) == "Size 37, Normal", skin .. ": Your Setup says the size and the weight: " .. tostring(QS.Says(st)))
	size.plus:GetScript("OnClick")(size.plus); M.runTimers()
	check(n.db.iconSize == 39 and QS.Says(st) == "Size 39, Normal", skin .. ": a step up is saved at once, and Your Setup follows: " .. tostring(QS.Says(st)))
	n:Set("borderWeight", "bold"); M.runTimers()
	check(QS.Says(st) == "Size 39, Bold", skin .. ": and the weight: " .. tostring(QS.Says(st)))
	QS:Go(j); M.runTimers()
	check(keys() == "pick:border,pick:questFrame" and QS.Says(fc) == "All", skin .. ": Frame Colors' rows, and Your Setup says All")
	-- Settings: Icon Size is where it was, read from the same row
	QS:Go(99); M.runTimers(); P:Hide(); M.runTimers(); P:Show(); M.runTimers()
	P:ShowPage("icons"); M.runTimers()
	size = nil
	for _, w in ipairs(P.pools.step) do if w:IsShown() and w.key == "iconSize" then size = w end end
	check(P.ROWS.iconSize and P.ROWS.iconSize.page == "icons" and size and size.value.text == "39" and size.info.title == "Smaller icons" and size.viewTag.view == "Icons view", skin .. ": Settings > Item Icons shows Icon Size as before, from the same row")
	P:SetQuery("cooldown"); M.runTimers()
	local found = false
	for _, w in ipairs(P.pools.step) do if w:IsShown() and w.key == "iconSize" then found = true end end
	check(found, skin .. ": and a search for what its (i) says still finds it")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
