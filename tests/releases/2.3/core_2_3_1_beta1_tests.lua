-- ======== 2.3.1-beta1: Icons Across never asks for fewer icons than the window can show (Shweep, 6 Dec) ========
-- His words, with a screenshot of Settings (Icons Across 8, Icon Size 37) beside his bags in Compact View, nine icons in
-- a row: "Bug for a patch, just noticed, it doesn't seem to really respect how many icons across you set"; "i'm set to
-- compact tho". The window has a least width (440, or what its footer and tabs need) and Auto Width never goes under
-- it, so a smaller Icons Across filled that width anyway: 8 at Icon Size 37 showed 9, at 30 showed 11. Of three ways
-- (center the icons, limit the setting, let the window go narrower) his pick: limit the setting. Split View: "keep as
-- is" (its halves share the width, with the gap). His "let's make sure the clarifier is written well and easy to
-- understand". So:
-- 1. the fewest Icons Across is what the least width holds at this Icon Size (View.FewestAcross);
-- 2. the number in use is never below it, the saved one kept as set (a bigger Icon Size brings it back);
-- 3. Full Width rows hold exactly that many; Split View and Compact View never more;
-- 4. Settings shows the number in use, greys the minus at the fewest and says why, in plain words; the Width & Height
--    line says the number in use;
-- 5. Quick Setup's Auto Size step the same, the note short for its narrow column, and it still fits its page.
-- Kept quick: one boot per skin, settings changed live.

local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 36, 36, 36, 36
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	local k = 0
	for i = 1, 30 do k = k + 1; M.put(slots[k][1], slots[k][2], { id = 1000 + i, name = "Cloth " .. i, q = 1, count = 1, class = 7, subclass = 5, price = 5 }) end
	for i = 1, 5 do k = k + 1; M.put(slots[k][1], slots[k][2], { id = 2000 + i, name = "Potion " .. i, q = 1, count = 1, class = 0, subclass = 1, price = 5 }) end
	for i = 1, 3 do k = k + 1; M.put(slots[k][1], slots[k][2], { id = 3000 + i, name = "Recipe " .. i, q = 1, count = 1, class = 9, subclass = 0, price = 5 }) end
	local p = { skin = skin, grp = "type", tabStyle = "names", sizeMode = "auto", view = "icons", autoWidth = true, autoHeight = false, maxH = 900, iconsAcross = 8, iconSize = 37 }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	ToggleAllBags()
	local function frames(c) for _ = 1, c or 10 do M.tick(); M.runTimers() end end
	frames(12)
	return n, M, n.Window.main, frames
end
-- the most icons side by side in one row of the bags window
local function widest(V)
	local rows = {}
	for _, b in ipairs(V.used or {}) do
		if b:IsShown() and b.points and b.points[1] then
			local y = b.points[1][5] or b.points[1][3]
			rows[y] = (rows[y] or 0) + 1
		end
	end
	local m = 0
	for _, c in pairs(rows) do if c > m then m = c end end
	return m
end
local function row(P, key) for _, w in ipairs(P.pools.step or {}) do if w:IsShown() and w.key == key then return w end end end
local FLOOR = { modern = { [24] = 14, [30] = 11, [37] = 9, [44] = 8, [48] = 7 }, classic = { [24] = 13, [30] = 11, [37] = 9, [44] = 8, [48] = 7 } }
local NOTE = "Your bags are always at least 9 icons wide at Icon Size 37, so 9 is the lowest you can set. For fewer icons across, raise Icon Size."

for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, V, frames = boot(skin)
	local View, P = n.View, n.SettingsPanel
	-- (nil-safe, so the set reports each failure on a build without them)
	local function fewest() return View.FewestAcross and View.FewestAcross() end
	local function inUse() return View.IconsAcross and View.IconsAcross() end
	------------------------------------------------------------------------
	-- 1. The fewest Icons Across, by Icon Size
	------------------------------------------------------------------------
	local seen = {}
	for _, size in ipairs({ 24, 30, 37, 44, 48 }) do
		n:Set("iconSize", size); frames(4)
		seen[#seen + 1] = size .. ":" .. tostring(fewest())
		check(fewest() == FLOOR[skin][size], skin .. ": at Icon Size " .. size .. " the window shows at least " .. FLOOR[skin][size] .. " across (" .. tostring(fewest()) .. ")")
	end
	------------------------------------------------------------------------
	-- 2 and 3. The number in use, and the rows
	------------------------------------------------------------------------
	n:Set("iconSize", 37); frames()
	check(n.db.iconsAcross == 8 and inUse() == 9 and widest(V) == 9, skin .. ": his setup, 8 at Icon Size 37: 9 in use, rows of 9, the saved 8 kept (" .. widest(V) .. ")")
	n:Set("iconSize", 48); frames()
	check(inUse() == 8 and widest(V) == 8, skin .. ": a bigger Icon Size (48): his 8 comes back, rows of 8 (" .. widest(V) .. ")")
	n:Set("iconSize", 37); frames()
	local wrong = {}
	for _, size in ipairs({ 30, 37 }) do
		n:Set("iconSize", size)
		for _, across in ipairs({ FLOOR[skin][size], FLOOR[skin][size] + 1, 14 }) do
			n:Set("iconsAcross", across); frames()
			if widest(V) ~= across then wrong[#wrong + 1] = size .. "/" .. across .. ":" .. widest(V) end
		end
	end
	check(#wrong == 0, skin .. ": Full Width, from the fewest up, rows hold exactly Icons Across (" .. table.concat(wrong, ", ") .. ")")
	n:Set("iconSize", 37)
	local over = {}
	for _, lay in ipairs({ "split", "compact" }) do
		n:Set("splitView", lay == "split"); n:Set("compactCategories", lay == "compact")
		for _, across in ipairs({ 8, 12 }) do
			n:Set("iconsAcross", across); frames()
			if widest(V) > (inUse() or tonumber(n.db.iconsAcross)) then over[#over + 1] = lay .. "/" .. across .. ":" .. widest(V) end
		end
	end
	check(#over == 0, skin .. ": Split View and Compact View never hold more than the number in use (" .. table.concat(over, ", ") .. ")")
	n:Set("splitView", false); n:Set("compactCategories", false)
	------------------------------------------------------------------------
	-- 4. Settings
	------------------------------------------------------------------------
	n:Set("iconsAcross", 8); frames()
	P:Show(); M.runTimers(); P:ShowPage("window"); M.runTimers(); P:SetQuery("icons across"); M.runTimers()
	local w = row(P, "iconsAcross")
	check(w and w.value:GetText() == "9" and not w.minus:IsEnabled() and w.plus:IsEnabled(), skin .. ": Settings shows 9, the minus greyed, the plus free")
	check(w and w.help.text == NOTE, skin .. ": and says why, plainly: " .. tostring(w and w.help.text))
	check(P.SizeSummary(n.db) == "9 icons across, up to 900 tall", skin .. ": Width & Height's line says the number in use: " .. P.SizeSummary(n.db))
	w.plus:GetScript("OnClick")(w.plus); M.runTimers(); frames(2)
	w = row(P, "iconsAcross")
	check(n.db.iconsAcross == 10 and w.value:GetText() == "10" and w.minus:IsEnabled() and (w.help.text or "") == "", skin .. ": a step up from 9 saves 10; the minus is free again, no note")
	w.minus:GetScript("OnClick")(w.minus); M.runTimers(); frames(2)
	w = row(P, "iconsAcross")
	check(n.db.iconsAcross == 9 and not w.minus:IsEnabled() and w.help.text == NOTE, skin .. ": and down to 9: the minus greys and the note is back")
	n:Set("iconSize", 48); M.runTimers()
	w = row(P, "iconsAcross")
	check(w and (w.help.text or "") == "" and w.minus:IsEnabled(), skin .. ": at Icon Size 48 nothing holds 9 up: no note, the minus free")
	n:Set("iconSize", 37); n:Set("autoWidth", false); M.runTimers()
	w = row(P, "iconsAcross")
	check(w and w.help.text == P.AUTO.acrossOff, skin .. ": Auto Width off: its own line, as before, not the note")
	n:Set("autoWidth", true); n:Set("iconsAcross", 8); M.runTimers()
	P:SetQuery(""); M.runTimers()
	check(not NOTE:find("\226\128\148", 1, true) and not NOTE:find("\226\128\147", 1, true) and not NOTE:find(";", 1, true) and not NOTE:find("(", 1, true), "the note: no dashes, no semicolons, no parentheses")
	------------------------------------------------------------------------
	-- 5. Quick Setup's Auto Size step
	------------------------------------------------------------------------
	local q = P.frame.quick; q:GetScript("OnClick")(q); M.runTimers()
	local QS = n.QuickSetup
	local at
	for i, st in ipairs(QS.STEPS) do if st.key == "autosize" then at = i end end
	QS:Go(at); M.runTimers()
	w = row(P, "iconsAcross")
	check(w and w.value:GetText() == "9" and not w.minus:IsEnabled() and w.help.text == "The lowest at Icon Size 37.", skin .. ": Quick Setup's Auto Size step: 9, the minus greyed, the note short in its narrow column: " .. tostring(w and w.help.text))
	local room = 520 - (skin == "classic" and 34 or 50) - 46
	local b = 0
	for _, pool in pairs(P.pools) do for _, x in ipairs(pool) do if x:IsShown() and x.rowY then b = math.max(b, x.rowY + (x:GetHeight() or 0)) end end end
	check(b <= room, skin .. ": and the step still fits its page (" .. b .. " of " .. room .. ")")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. The changelog's 2.3.1 section (Heads up: Auto Height; Fixed: Icons Across, Travel Mode on other tabs)
------------------------------------------------------------------------
do
	local f = io.open("BagSmith/CHANGELOG.md"); local log = f:read("*a"); f:close()
	check(log:sub(1, 10) == "## 2.3.1\n\n" or ((function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2003001 end)() and log:find("\n## 2.3.1\n\n", 1, true) ~= nil),
		"the changelog opens with 2.3.1, or with a later release above it")   -- (by design since 2.3.2: a later release above it)
	local sec = ("\n" .. log):match("\n## 2%.3%.1\n(.-)\n## 2%.3%.0\n") or ""
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\n*Heads up:*\n- *With Auto Height on, your bags now grow downward once they reach the top of your screen, instead of scrolling. They go back where you put them as they get shorter.*\n", 1, true) ~= nil,
		"2.3.1's Heads up: Auto Height grows downward")
	check(flat:find("\nFixed:\n- Icons Across could show more icons in a row than you set", 1, true) ~= nil and flat:find("\n- Turning Travel Mode on or off could leave your bags the wrong height, cutting off your items with no scrollbar or leaving an empty strip. Your bags now resize to fit.\n", 1, true) ~= nil,
		"2.3.1's Fixed: Icons Across, and Travel Mode's height")   -- (by design since 2.3.1-beta2: the Travel Mode line covers both ways and every tab)
	local entries = 0
	for _ in ("\n" .. sec):gmatch("\n%- ") do entries = entries + 1 end
	local long, dash = false, false
	for line in (sec .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") or line:find(";", 1, true) then dash = true end
	end
	check(entries == 5 and not long and not dash, "five entries, no line over 116, no dashes or semicolons (" .. entries .. ")")   -- (by design since 2.3.1-beta3: and two under Changed, the cards in Settings and Quick Setup passing Auto Size by)
end
