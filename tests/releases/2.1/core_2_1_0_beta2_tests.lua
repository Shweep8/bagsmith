-- ======== 2.1.0-beta2 (Shweep, 4 Dec) ========
-- His look at beta1 in the game: "the ring around the top left bagsmith icon in classic has no soft glow on hover"; "the
-- modern bag icon in top left would be nice to see that soft glow with the accent color on hover for clean up". beta1's
-- highlight was a white wash inside the portrait's circle (Classic) or over a square round the mark (Modern), at 0.16 and
-- 0.08: the ring never lit and the wash hardly showed. Now a soft ring of light with a clear centre (a new file,
-- Media/ui-glow-ring.tga, made by tools/generate_glow_ring.py), in the HIGHLIGHT layer, with ADD: in Classic 100 px
-- across, centred on the portrait so its brightest circle sits on the portrait's ring, warm gold; in Modern 36 px across
-- round the 16 px icon, in the accent, read each time it is pointed at. A game running since before the update can't
-- see the new file until it restarts: there the icon keeps beta1's wash. The 2.1.0 Heads up says to restart.
--   1. The ring's file. 2. Classic. 3. Modern and the accent. 4. A skin change. 5. Before the restart: beta1's wash.
--   6. The changelog and the version.
local function slurp(p, mode) local f = assert(io.open(p, mode or "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, ringMissing)
	package.loaded.mock = nil
	local M = require("mock")
	-- textures keep their size, their one point and whether they fill their frame (the mock's own keep none)
	local tex = M.tex
	M.tex = function()
		local t = tex()
		t.SetSize = function(self, w, h) self.w, self.h = w, h end
		t.SetPoint = function(self, p, rel, rp, x, y) self.pt = { p, rel, rp, x, y } end
		t.SetAllPoints = function(self, rel) self.fills = rel or true end
		t.ClearAllPoints = function(self) self.pt, self.fills = nil, nil end
		local set = t.SetTexture
		t.SetTexture = function(self, path, ...)
			-- the game says false for a file it can't see yet (added by an update while it was running)
			if ringMissing and type(path) == "string" and path:find("ui%-glow%-ring") then return false end
			set(self, path, ...)
		end
		return t
	end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.1.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	ToggleAllBags(); M.runTimers(); M.runTimers()
	return n, M
end
local function near(a, b) return a and b and math.abs(a - b) < 1e-6 end
local function hex(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end

------------------------------------------------------------------------
-- 1. The ring's file
------------------------------------------------------------------------
do
	local art = slurp("BagSmith/Media/ui-glow-ring.tga", "rb")
	-- a TGA's header: run-length true colour (10), 128 by 128, 32 bits with 8 of alpha
	check(art:byte(3) == 10 and art:byte(13) + 256 * art:byte(14) == 128 and art:byte(15) + 256 * art:byte(16) == 128 and art:byte(17) == 32, "the ring is a 128 by 128 32-bit TGA, as BagSmith's other art")
	local gen = slurp("tools/generate_glow_ring.py")
	check(gen:find("NAME = 'ui-glow-ring.tga'", 1, true) and gen:find("RING, IN, OUT = 0.62, 0.08, 0.12", 1, true), "made by tools/generate_glow_ring.py, its ring at 0.62 of the half-width")
end

------------------------------------------------------------------------
-- 2. Classic: a gold ring on the portrait's
------------------------------------------------------------------------
do
	local n, M = boot("classic")
	local V = n.View
	for _, W in ipairs({ n.Window.main }) do
		local b = W.cleanIcon
		local w = b.wash
		check(b.ring == true and w.texture == V.CLEAN_ICON_GLOW.art and w.layer == "HIGHLIGHT", "classic: the ring's art, lit only while pointed at")
		check(w.w == 100 and w.h == 100 and w.pt and w.pt[1] == "CENTER" and w.pt[2] == b and w.pt[4] == 0 and w.pt[5] == 0 and not w.fills, "classic: 100 across, centred on the portrait, so its brightest circle (62 across) sits on the ring")
		check(near(w.color[1], 1) and near(w.color[2], 0.82) and near(w.color[3], 0.38) and near(w.color[4], 0.8), "classic: warm gold, soft: " .. table.concat(w.color, ","))
		check(w.mask == nil, "classic: no mask: the ring is round itself, and reaches past the portrait")
		-- pointing at it keeps the gold (the accent is Modern's)
		n:Set("accent", "3366ff"); M.runTimers()
		b:GetScript("OnEnter")(b)
		check(near(w.color[1], 1) and near(w.color[2], 0.82), "classic: whatever the accent, gold")
	end
	check((n.errors or 0) == 0, "classic: no errors")
end

------------------------------------------------------------------------
-- 3. Modern: a ring round the icon, in the accent
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local V, W = n.View, n.Window.main
	local b = W.cleanIcon
	local w = b.wash
	check(b.ring == true and w.texture == V.CLEAN_ICON_GLOW.art and w.layer == "HIGHLIGHT", "modern: the ring's art, lit only while pointed at")
	check(w.w == 36 and w.h == 36 and w.pt and w.pt[1] == "CENTER" and w.pt[2] == b and not w.fills, "modern: 36 across, centred on the icon")
	local r, g, bl = hex("fac775")
	check(near(w.color[1], r) and near(w.color[2], g) and near(w.color[3], bl) and near(w.color[4], 0.85), "modern: the accent as it comes, soft: " .. table.concat(w.color, ","))
	n:Set("accent", "3366ff"); M.runTimers()
	b:GetScript("OnEnter")(b)
	r, g, bl = hex("3366ff")
	check(near(w.color[1], r) and near(w.color[2], g) and near(w.color[3], bl) and near(w.color[4], 0.85), "modern: a changed accent, the next time it is pointed at: " .. table.concat(w.color, ","))
	-- the bank window's icon the same
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	local bb = n.Window.bank.cleanIcon
	bb:GetScript("OnEnter")(bb)
	check(bb.ring and bb.wash.w == 36 and near(bb.wash.color[1], r) and near(bb.wash.color[3], bl), "modern: the bank window's icon too")
	-- the tooltip is a help tip; the glow is not: it shows with Show Help Tooltips off
	n:Set("helpTips", false); M.runTimers()
	n:Set("accent", "fac775"); M.runTimers()
	b:GetScript("OnEnter")(b)
	r = hex("fac775")
	check(near(w.color[1], r), "modern: with help tooltips off it still takes the accent")
	check((n.errors or 0) == 0, "modern: no errors")
end

------------------------------------------------------------------------
-- 4. A skin change
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local b = n.Window.main.cleanIcon
	n:Set("skin", "classic"); M.runTimers(); M.runTimers()
	check(b.wash.w == 100 and near(b.wash.color[2], 0.82), "to Classic: the gold ring, 100 across")
	n:Set("skin", "modern"); M.runTimers(); M.runTimers()
	local r = hex("fac775")
	check(b.wash.w == 36 and near(b.wash.color[1], r) and near(b.wash.color[4], 0.85), "back to Modern: the accent ring, 36 across")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Before the restart: the file not seen, beta1's wash
------------------------------------------------------------------------
for _, skin in ipairs({ "classic", "modern" }) do
	local n, M = boot(skin, nil, true)
	local V = n.View
	local b = n.Window.main.cleanIcon
	local w = b.wash
	check(b.ring == false and w.texture == "Interface\\Buttons\\WHITE8X8" and w.fills and w.layer == "HIGHLIGHT", skin .. ": the new file not seen yet: a wash over the icon, never nothing")
	if skin == "classic" then
		check(w.mask ~= nil and w.mask == b.washMask and near(w.color[4], V.CLEAN_ICON_WASH.classic), "classic: round, as in beta1")
	else
		check(w.mask == nil and near(w.color[4], V.CLEAN_ICON_WASH.modern), "modern: as in beta1")
		b:GetScript("OnEnter")(b)
		check(near(w.color[4], V.CLEAN_ICON_WASH.modern) and near(w.color[1], 1), "modern: pointing at it leaves the wash as it is (no accent ring to tint)")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. The changelog and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("^(## 2%.1%.0\n.-)\n## 2%.0%.0\n") or ""
	check(sec:find("*Heads up:*\n- *Restart the game fully after updating, not just /reload. 2.1 adds a file.*\n", 1, true) ~= nil, "the Heads up list opens with the restart: 2.1 adds a file")
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("A soft glow lights up around it when you point at it, gold in the Classic skin and your accent color in Modern.", 1, true) ~= nil, "New: the glow, as it is")
	check(not flat:find("It lights up softly when you point at it.", 1, true), "beta1's words for it are gone")
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (the exact version is pinned in tests/run.lua; from here on, 2.1.0-beta2 or later)
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b2, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b2) or 0) * 100 + (tonumber(c) or 0)
	local beta = tonumber(ver:match("%-beta(%d+)$") or "") or math.huge
	check(num > 20100 or (num == 20100 and beta >= 2), "the TOC is at 2.1.0-beta2 or later: " .. ver)
end
