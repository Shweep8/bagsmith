-- ======== 2.1.0-beta3 (Shweep, 4 Dec) ========
-- His look at beta2 in the game, with two screenshots: "in classic the ring itself around the bagsmith icon should have a
-- soft glow - the texture itself"; "in modern the icon itself should glow". beta2 drew light round the art (a gold halo
-- spilling past the ring onto the world behind, an accent ring round Modern's icon). Now the art itself lights:
--   Classic: a copy of the frame's top-left corner piece (NineSlice.TopLeftCorner, the piece that draws the ring), its own
--     atlas and coordinates, over it with ADD in warm gold while the icon is pointed at, masked by the ring file centred on
--     the portrait, so only the ring lights; a texture of the corner piece's own frame, above it. The button sits on the
--     portrait where the frame put it.
--   Modern: copies of the icon itself over it with ADD in the accent, one its size and one 6 px larger and fainter.
--   Without the corner piece, or without a mask: beta2's halo. Before a restart (the ring file not seen): Classic keeps
--   beta1's wash; Modern's glow needs no new file.
-- The mock's Classic frame has no NineSlice; here the frame template is given one, with the corner piece as the game's has.
--   1. Classic: the ring's own art. 2. Classic without the piece or the mask. 3. Modern: the icon itself.
--   4. A skin change, and someone else's bags. 5. Before the restart. 6. The changelog and the version.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local CORNER_ATLAS = "UI-Frame-PortraitMetal-CornerTopLeft"
local function boot(skin, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	GameTooltip.SetText = function(self, t) self.title = t end
	-- textures keep their size, their points and what they fill (the mock's own keep none)
	local tex = M.tex
	M.tex = function()
		local t = tex()
		t.SetSize = function(self, w, h) self.w, self.h = w, h end
		t.SetPoint = function(self, p, rel, rp, x, y) self.pts = self.pts or {}; self.pts[#self.pts + 1] = { p, rel, rp, x, y } end
		t.SetAllPoints = function(self, rel) self.fills = rel or true end
		t.ClearAllPoints = function(self) self.pts, self.fills = nil, nil end
		local set = t.SetTexture
		t.SetTexture = function(self, path, ...)
			if o.ringMissing and type(path) == "string" and path:find("ui%-glow%-ring") then return false end
			set(self, path, ...)
		end
		return t
	end
	-- the game's PortraitFrameTemplate draws its border with a NineSlice, the ring in its top-left corner piece
	if o.corner ~= false then
		local cf = CreateFrame
		_G.CreateFrame = function(kind, name, parent, template, ...)
			local f = cf(kind, name, parent, template, ...)
			if template == "PortraitFrameTemplate" and not f.NineSlice then
				local nine = cf("Frame", nil, f)
				local corner = nine:CreateTexture(nil, "BORDER")
				corner:SetAtlas(CORNER_ATLAS)
				corner.GetAtlas = function(self) return self.atlas end
				nine.TopLeftCorner = corner
				if o.noMask then nine.CreateMaskTexture = nil end
				f.NineSlice = nine
			end
			return f
		end
	end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = "2.1.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	ToggleAllBags(); M.runTimers(); M.runTimers()
	return n, M
end
local function near(a, b) return a and b and math.abs(a - b) < 1e-6 end
local function hex(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end
local function enter(b) b:GetScript("OnEnter")(b) end
local function leave(b) b:GetScript("OnLeave")(b) end
local function pointTo(f, rel) for _, p in ipairs(f.points or f.pts or {}) do if p[2] == rel then return p end end end

------------------------------------------------------------------------
-- 1. Classic: the ring's own art, lit
------------------------------------------------------------------------
for _, which in ipairs({ "main", "bank" }) do
	local n, M = boot("classic")
	if which == "bank" then M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers() end
	local W = n.Window[which]
	local V = n.View
	local b = W.cleanIcon
	local corner = W.classicChrome.NineSlice.TopLeftCorner
	local g = W.ringGlow
	local S = "classic, " .. which .. ": "
	check(b.mode == "ring" and g ~= nil, S .. "the ring's own art is what lights")
	check(pointTo(b, W.classicPortrait) and b.points[1][1] == "TOPLEFT" and b.points[1][4] == 0 and pointTo(b, W.classicPortrait)[1] == "TOPLEFT", S .. "the button sits on the portrait where the frame put it")
	check(g.atlas == CORNER_ATLAS and g.fills == corner and g.parentFrame == corner.parentFrame, S .. "a copy of the corner piece: its art, over it, on its own frame")
	check(g.layer == "OVERLAY" and g.sublayer == 7, S .. "above the piece")
	local G = V.CLEAN_ICON_GLOW.ring
	check(near(g.color[1], 1) and near(g.color[2], 0.82) and near(g.color[3], 0.38) and near(g.color[4], G.alpha) and G.alpha < 1, S .. "warm gold, soft: " .. table.concat(g.color, ","))
	local m = W.ringMask
	check(m and g.mask == m and m.texture == V.CLEAN_ICON_GLOW.art and m.w == 104 and m.h == 104, S .. "masked by the ring file, 104 across, so only the ring lights")
	check(m.pts and m.pts[1][1] == "CENTER" and m.pts[1][2] == W.classicPortrait and m.pts[1][4] == 0 and m.pts[1][5] == 0, S .. "the mask centred on the portrait")
	check(not g.shown, S .. "dark until pointed at")
	enter(b)
	check(g.shown, S .. "pointed at: the ring glows")
	check(b.wash.color[4] == 0, S .. "and no halo besides")
	leave(b)
	check(not g.shown, S .. "left: dark again")
	-- the accent does not touch Classic's gold
	n:Set("accent", "3366ff"); M.runTimers()
	enter(b)
	check(near(g.color[2], 0.82) and g.shown, S .. "whatever the accent, gold")
	leave(b)
	check((n.errors or 0) == 0, S .. "no errors")
end

------------------------------------------------------------------------
-- 2. Classic without the corner piece, or without a mask: beta2's halo
------------------------------------------------------------------------
do
	local n = boot("classic", { corner = false })
	local W, V = n.Window.main, n.View
	local b = W.cleanIcon
	check(b.mode == "halo" and W.ringGlow == nil and b.wash.texture == V.CLEAN_ICON_GLOW.art and b.wash.w == 100 and near(b.wash.color[4], V.CLEAN_ICON_GLOW.halo.alpha), "no corner piece (another client's frame): beta2's halo, never nothing")
	local n2 = boot("classic", { noMask = true })
	local W2 = n2.Window.main
	check(W2.cleanIcon.mode == "halo" and W2.ringMask == nil, "no mask to keep it to the ring: the halo, not the whole corner lit")
	enter(W2.cleanIcon)
	check(not W2.ringGlow.shown, "and the corner's copy stays dark")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Modern: the icon itself, lit
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local W, V = n.Window.main, n.View
	local b = W.cleanIcon
	local own, spread = W.iconGlow[1], W.iconGlow[2]
	check(b.mode == "icon" and b.wash.color[4] == 0, "modern: no ring round the icon: its own art lights")
	check(own.parentFrame == W.mark.parentFrame and own.fills == W.mark and own.layer == "ARTWORK" and own.sublayer == 7, "modern: a copy of the icon over it")
	local G = V.CLEAN_ICON_GLOW.icon
	local p1, p2 = spread.pts and spread.pts[1], spread.pts and spread.pts[2]
	check(p1 and p1[1] == "TOPLEFT" and p1[2] == W.mark and p1[4] == -G.spread / 2 and p1[5] == G.spread / 2 and p2[1] == "BOTTOMRIGHT" and p2[4] == G.spread / 2 and G.spread == 6, "modern: and one 6 px larger, under it, so the light spreads a little past its edges")
	check(not own.shown and not spread.shown, "modern: dark until pointed at")
	enter(b)
	local r, g, bl = hex("fac775")
	check(own.shown and spread.shown and own.texture == V.MARK_ART and spread.texture == V.MARK_ART, "modern: pointed at, the icon's own image lights")
	check(near(own.color[1], r) and near(own.color[2], g) and near(own.color[3], bl) and near(own.color[4], G.alpha) and near(spread.color[4], G.spreadAlpha) and G.spreadAlpha < G.alpha, "modern: in the accent, the larger one fainter")
	leave(b)
	check(not own.shown and not spread.shown, "modern: left, dark again")
	n:Set("accent", "3366ff"); M.runTimers()
	enter(b)
	r, g, bl = hex("3366ff")
	check(near(own.color[1], r) and near(own.color[3], bl), "modern: a changed accent, the next time it is pointed at")
	leave(b)
	-- the glow is not a help tip
	n:Set("helpTips", false); M.runTimers()
	enter(b)
	check(own.shown, "modern: lit with help tooltips off too")
	leave(b)
	-- the bank window's
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	local B = n.Window.bank
	enter(B.cleanIcon)
	check(B.iconGlow and B.iconGlow[1].shown and near(B.iconGlow[1].color[1], r), "modern: the bank window's icon the same")
	leave(B.cleanIcon)
	check((n.errors or 0) == 0, "modern: no errors")
end

------------------------------------------------------------------------
-- 4. A skin change; someone else's bags
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local W = n.Window.main
	local b = W.cleanIcon
	n:Set("skin", "classic"); M.runTimers(); M.runTimers()
	check(b.mode == "ring" and W.ringGlow ~= nil, "to Classic: the ring's own art")
	enter(b)
	check(W.ringGlow.shown and not W.iconGlow[1].shown, "pointed at: the ring, not Modern's icon copies")
	leave(b)
	n:Set("skin", "modern"); M.runTimers(); M.runTimers()
	enter(b)
	check(b.mode == "icon" and W.iconGlow[1].shown and not W.ringGlow.shown, "back to Modern: the icon, not the ring")
	-- pointed at, then the bags of someone else: no light left behind
	n.ui.owner = "Someone-Else"; W:SyncTools()
	check(not b:IsShown() and not W.iconGlow[1].shown, "another character's bags: the button goes, and its light with it")
	n.ui.owner = nil; W:SyncTools()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Before the restart: the ring file not seen yet
------------------------------------------------------------------------
do
	local n = boot("classic", { ringMissing = true })
	local W, V = n.Window.main, n.View
	local b = W.cleanIcon
	check(b.fileOK == false and b.mode == "wash" and W.ringGlow == nil and b.wash.texture == "Interface\\Buttons\\WHITE8X8" and near(b.wash.color[4], V.CLEAN_ICON_WASH.classic), "classic: beta1's wash until the restart, never nothing")
	local n2 = boot("modern", { ringMissing = true })
	local W2 = n2.Window.main
	enter(W2.cleanIcon)
	check(W2.cleanIcon.mode == "icon" and W2.iconGlow[1].shown, "modern: the icon itself, no new file needed")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The changelog and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n(## 2%.1%.0\n.-)\n## 2%.0%.0\n") or ""   -- (by design since 2.2.0-beta1: the changelog opens with 2.2.0 now; 2.1.0's section comes after it)
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("When you point at it, its ring glows softly in the Classic skin, and in Modern the icon itself glows in your accent color.", 1, true) ~= nil, "New: the glow, as it is now")
	check(sec:find("*Heads up:*\n- *Restart the game fully after updating, not just /reload. 2.1 adds a file.*\n", 1, true) ~= nil, "the restart line stays (the ring's mask is the new file)")
	local long = 0
	for line in sec:gmatch("[^\n]+") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true), "no line over 116, no dashes")
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (the exact version is pinned in tests/run.lua; from here on, 2.1.0-beta3 or later)
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b2, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b2) or 0) * 100 + (tonumber(c) or 0)
	local beta = tonumber(ver:match("%-beta(%d+)$") or "") or math.huge
	check(num > 20100 or (num == 20100 and beta >= 3), "the TOC is at 2.1.0-beta3 or later: " .. ver)
end
