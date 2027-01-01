-- ======== 2.3.0-beta8: Quick Setup's progress bar in Classic; the Disenchant Helper seeded from Forever (Shweep, 6 Dec) ========
-- His words on beta7, with a screenshot of Quick Setup's last step in Classic (the gold bar running past the window's
-- right edge): "all tested well, but found a minor bug - only in classic, also as for DE data, load with next build".
-- 1. Quick Setup's bar fills across its own width in either skin: in Classic from the portrait's right (beta6), so a full
--    bar ends at the window's inner edge, not 50 past it; switched on the Skin step, the fill follows at once.
-- 2. The Disenchant Helper's typical results for greens, from his 159 disenchants on Forever: each bracket with at least
--    15 results takes his odds; the 21 to 25 essence is Lesser Astral; the others keep classic's.
-- Kept quick: one boot per skin, the odds read without a window.

local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.install(M)   -- (the mock's own textures keep no width)
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin } }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	local q = P.frame.quick; q:GetScript("OnClick")(q); M.runTimers()
	return n, M, P, n.QuickSetup
end
local function near(a, b) return a and b and math.abs(a - b) < 1e-6 end
local WIDE = { modern = 820 - 24, classic = 820 - 62 - 12 }
local LEFT = { modern = 0, classic = 62 }   -- the bar's left from the window's (Modern: from the list's corner, 12 in)

------------------------------------------------------------------------
-- 1. The bar
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	local bar = QS.bar
	local N = #QS.STEPS
	check(near(bar:GetWidth(), WIDE[skin]), skin .. ": the bar " .. WIDE[skin] .. " wide (" .. tostring(bar:GetWidth()) .. ")")
	check(QS.BarWidth ~= nil and near(QS.BarWidth(), WIDE[skin]), skin .. ": QS.BarWidth gives the same width, for the bar and its fill")
	local wrong = {}
	for k = 1, N do
		QS:Go(k); M.runTimers()
		if not (bar.fill:IsShown() and near(bar.fill.w, WIDE[skin] * k / N)) then wrong[#wrong + 1] = k .. ":" .. tostring(bar.fill.w) end
	end
	check(#wrong == 0, skin .. ": on each step the fill is that share of the bar's own width (" .. table.concat(wrong, ", ") .. ")")
	check(near(bar.fill.w, bar:GetWidth()) and LEFT[skin] + bar.fill.w <= 820 - 12, skin .. ": on the last step it is full and ends inside the window (" .. tostring(LEFT[skin] + bar.fill.w) .. " of " .. (820 - 12) .. ")")
	-- switched on the Skin step: the bar and its fill follow at once
	QS:Go(1); M.runTimers()
	local other = skin == "classic" and "modern" or "classic"
	n:Set("skin", other); M.runTimers(); M.runTimers()
	check(near(bar:GetWidth(), WIDE[other]) and near(bar.fill.w, WIDE[other] / N), skin .. " to " .. other .. " on the Skin step: the bar and its fill follow (" .. tostring(bar:GetWidth()) .. ", " .. tostring(bar.fill.w) .. ")")
	n:Set("skin", skin); M.runTimers(); M.runTimers()
	check(near(bar:GetWidth(), WIDE[skin]) and near(bar.fill.w, WIDE[skin] / N), skin .. ": and back")
	-- the welcome page: empty
	QS:Go(0); M.runTimers()
	check(not bar.fill:IsShown(), skin .. ": empty on the welcome page")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. The Disenchant Helper's typical results for greens
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = {} }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers()
	local DE, MATS = n.Disenchant, n.Disenchant.MATS
	local function odds(ilvl, weapon)
		local list, key = DE:Expectation({ quality = 2, ilvl = ilvl, classID = weapon and 2 or 4 })
		local t = {}
		for _, e in ipairs(list or {}) do t[#t + 1] = { id = e[1], p = e[2], lo = e[3], hi = e[4] } end
		return t, key
	end
	local function says(t) local s = {}; for _, e in ipairs(t) do s[#s + 1] = ("%d %.2f %d-%d"):format(e.id, e.p, e.lo, e.hi) end return table.concat(s, "; ") end
	local function is(t, want)
		if #t ~= #want then return false end
		for i, w in ipairs(want) do local e = t[i]; if not (e.id == w[1] and near(e.p, w[2]) and e.lo == w[3] and e.hi == w[4]) then return false end end
		return true
	end
	local t, key = odds(10, false)
	check(key == "2:1:a" and is(t, { { MATS.strangeDust, 0.81, 1, 2 }, { MATS.lesserMagic, 0.19, 1, 2 } }), "green armor 5 to 15: Strange Dust 81%, Lesser Magic 19%, no shard (" .. says(t) .. ")")
	t, key = odds(10, true)
	check(key == "2:1:w" and is(t, { { MATS.strangeDust, 0.06, 1, 2 }, { MATS.lesserMagic, 0.94, 1, 2 } }), "green weapons 5 to 15: Lesser Magic 94%, dust 6% (" .. says(t) .. ")")
	t, key = odds(18, false)
	check(key == "2:2:a" and is(t, { { MATS.strangeDust, 0.68, 2, 3 }, { MATS.greaterMagic, 0.26, 1, 2 }, { MATS.smallGlimmering, 0.06, 1, 1 } }), "green armor 16 to 20: dust 68%, Greater Magic 26%, the shard 6% (" .. says(t) .. ")")
	t, key = odds(23, false)
	check(key == "2:3:a" and is(t, { { MATS.strangeDust, 0.65, 4, 6 }, { MATS.lesserAstral, 0.25, 1, 2 }, { MATS.smallGlimmering, 0.10, 1, 1 } }), "green armor 21 to 25: dust 65%, Lesser Astral 25% (1 or 2), the shard 10% (" .. says(t) .. ")")
	-- fewer than 15 results: classic's odds
	t = odds(18, true)
	check(is(t, { { MATS.strangeDust, 0.20, 2, 3 }, { MATS.greaterMagic, 0.75, 1, 2 }, { MATS.smallGlimmering, 0.05, 1, 1 } }), "green weapons 16 to 20: classic's odds, as before (" .. says(t) .. ")")
	t = odds(23, true)
	check(is(t, { { MATS.strangeDust, 0.15, 4, 6 }, { MATS.greaterMagic, 0.75, 1, 2 }, { MATS.smallGlimmering, 0.10, 1, 1 } }), "green weapons 21 to 25: the public table's odds, with Greater Magic (" .. says(t) .. ")")   -- (by design since 2.7.5: his one weapon there gave Greater Magic)
	t = odds(28, false)
	check(is(t, { { MATS.soulDust, 0.75, 1, 2 }, { MATS.greaterAstral, 0.20, 1, 2 }, { MATS.largeGlimmering, 0.05, 1, 1 } }), "green armor 26 to 30: classic's, as before (" .. says(t) .. ")")   -- (by design since 2.7.5: Greater Astral, as his eight results had it)
	-- every bracket's chances add up to one
	local bad = {}
	for i in ipairs(DE.UNCOMMON) do
		for _, weapon in ipairs({ false, true }) do
			local list = DE:Expectation({ quality = 2, ilvl = DE.UNCOMMON[i][1], classID = weapon and 2 or 4 })
			local sum = 0
			for _, e in ipairs(list or {}) do sum = sum + e[2] end
			if not near(sum, 1) then bad[#bad + 1] = i .. (weapon and "w" or "a") .. "=" .. sum end
		end
	end
	check(#bad == 0, "every green bracket's chances add up to 100% (" .. table.concat(bad, ", ") .. ")")
	check((n.errors or 0) == 0, "disenchant: no errors")
end

------------------------------------------------------------------------
-- 3. The changelog says so, plainly
------------------------------------------------------------------------
do
	local f = io.open("BagSmith/CHANGELOG.md"); local log = f:read("*a"); f:close()
	local sec = log:match("## 2%.3%.0\n(.-)\n## ") or ""
	local changed = sec:match("\nChanged:\n(.-)\n\nFixed:") or ""
	check(changed:find("- The Disenchant Helper's likely results for green items up to item level 25 now follow real disenchants on WoW\n  Forever.\n", 1, true) ~= nil,
		"2.3.0's Changed: the Disenchant Helper's odds from Forever")
	check(not sec:find("Quick Setup's progress bar", 1, true), "no 2.3.0 line for the progress bar: it never shipped in a release")
end
