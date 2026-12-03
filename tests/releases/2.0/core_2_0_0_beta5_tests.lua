-- ======== 2.0.0-beta5 (Shweep, 29 Nov US Eastern: "1 for both, build") ========
-- The two faults he found in 2.0.0-beta4 in the game. (This beta's other two sets: core_2_0_0_beta5_itemicons_tests.lua
-- and core_2_0_0_beta5_automations_tests.lua, the two Settings pages redone.)
--   (1) "just had an issue with swapping from classic to modern and lost everything in the window", and a small box at
--       the top of the tab strip. With the tabs on a side: leaving Classic puts Modern's pieces back where they were,
--       which hangs the list from the tab bar; the bar's top is near the window's top, so the list has no height; and
--       the redraw that would place the list again waits for a list that has a height. The box was the list's
--       scrollbar. The mock's frames have a height whatever they hang from, which is why no set saw it: this set
--       gives the list the game's behaviour for that one case.
--   (2) "the + / > tab is floating in classic": the tools' small tabs stood in the middle of the strip's width.

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
-- the side tab's four atlases as the game reports them (the first is his dump of 29 Nov; the others are given the same
-- size, as his second dump showed, and coordinates of their own)
local ATLAS = {
	["common-sidetab"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.00390625, rightTexCoord = 0.43359375, topTexCoord = 0.00390625, bottomTexCoord = 0.47265625 },
	["common-sidetab-selected"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.5, rightTexCoord = 0.9, topTexCoord = 0.01, bottomTexCoord = 0.47 },
	["common-sidetab-hover"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.01, rightTexCoord = 0.43, topTexCoord = 0.5, bottomTexCoord = 0.97 },
	["common-sidetab-mask"] = { width = 55, height = 60, file = 8254786, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 },
}
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- textures that remember a turn and a blend mode (the mock's do not), unless this client has neither
	if not o.noRotation then
		local realTex = M.tex
		M.tex = function() local t = realTex(); t.SetRotation = function(self, r) self.rotation = r end; t.SetBlendMode = function(self, m) self.blend = m end; return t end
	end
	local realInfo = C_Texture.GetAtlasInfo
	-- (a client that does not know these four atlases, or errors when asked for them; the rest of the table as it is)
	if o.noAtlasInfo then C_Texture.GetAtlasInfo = function(name) if ATLAS[name] then return nil end return realInfo(name) end
	elseif o.atlasError then C_Texture.GetAtlasInfo = function(name) if ATLAS[name] then error("no such atlas today") end return realInfo(name) end
	else C_Texture.GetAtlasInfo = function(name) return ATLAS[name] or realInfo(name) end end
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0-beta5"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function open(n, M)
	ToggleAllBags(); settle(M)
	local V = n.Window.main
	V.frame.SetClampRectInsets = function(self, l, r, t, b) self.clamp = { l, r, t, b } end   -- (the mock's frames have none)
	return V
end
local function tab(V, id) for _, b in ipairs(V.tabButtons) do if b:IsShown() and b.sheet == id then return b end end end
local function shownTabs(V) local t = {}; for _, b in ipairs(V.tabButtons) do if b:IsShown() then t[#t + 1] = b end end; return t end
local function ids(V) local t = {}; for _, b in ipairs(shownTabs(V)) do t[#t + 1] = b.sheet end; return table.concat(t, " ") end
-- a point as words: what it is anchored to by name, where that is one of the window's own pieces
local function pt(V, p)
	local t = {}
	for _, x in ipairs(p or {}) do
		if type(x) == "table" then t[#t + 1] = (x == V.frame and "frame") or (x == V.tabs and "tabs") or (x == V.footer and "footer") or "other" else t[#t + 1] = tostring(x) end
	end
	return table.concat(t, ",")
end
local function place(V, f) return pt(V, f.points[1]) .. " / " .. pt(V, f.points[2]) end
local function at(V, b) return pt(V, b.points[1]) end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.0001 end
local function menu(n) local t = {}; if not n.menuFrame or not n.menuFrame:IsShown() then return "(closed)" end; for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text and r.text.text ~= "" then t[#t + 1] = r.text.text end end; return table.concat(t, " | ") end
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }
local EIGHT = "All Gear Consumables TradeGoods Quest Junk Bank Cloth"



-- As the game does: a list whose bottom hangs from the tab bar has no height while that bar stands outside the window
-- on a side (the bar's top is then above the list's own top). Anything else: the mock's usual height.
local function gameLikeList(V)
	local real = V.scroll.GetHeight
	V.scroll.GetHeight = function(self)
		if V.tabsSide then for _, p in ipairs(self.points) do if p[2] == V.tabs then return 0 end end end
		return real(self)
	end
end
local function listEnd(V) return pt(V, V.scroll.points[2]) end

------------------------------------------------------------------------
-- 1. Classic to Modern with the tabs on a side: the list keeps its place
------------------------------------------------------------------------
for _, side in ipairs({ "right", "left" }) do
	-- started in Classic, as he had it
	local n, M = boot("classic", { sheets = SHEETS, tabStyle = "icons", tabPosition = side })
	local V = open(n, M)
	gameLikeList(V)
	check(V.tabsSide == side and listEnd(V) == "BOTTOMRIGHT,footer,TOPRIGHT,0,6" and V.scroll:GetHeight() > 0, side .. ": Classic, tabs on the " .. side .. ": the list ends at the footer")
	n:Set("skin", "modern"); settle(M)
	check(V.tabsSide == side and listEnd(V) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4" and V.scroll:GetHeight() > 0, side .. ": to Modern: the list still ends at the footer and has its height: " .. listEnd(V))
	check(tab(V, "All").tabLook == "chip" and V.tabShelf:IsShown(), side .. ": and the tabs are Modern's, on their shelf")
	-- and round again
	n:Set("skin", "classic"); settle(M)
	n:Set("skin", "modern"); settle(M)
	check(listEnd(V) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4" and V.scroll:GetHeight() > 0, side .. ": Classic and back once more: the same")
	check((n.errors or 0) == 0, side .. ": no errors")
	-- started in Modern
	local n2, M2 = boot("modern", { sheets = SHEETS, tabStyle = "icons", tabPosition = side })
	local V2 = open(n2, M2)
	gameLikeList(V2)
	n2:Set("skin", "classic"); settle(M2)
	n2:Set("skin", "modern"); settle(M2)
	check(listEnd(V2) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4" and V2.scroll:GetHeight() > 0 and (n2.errors or 0) == 0, side .. ": started in Modern, to Classic and back: the list ends at the footer")
end
do
	-- the trap itself, laid by hand: the list hung from a bar that is outside is found and placed again by the tab pass
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "icons", tabPosition = "right" })
	local V = open(n, M)
	gameLikeList(V)
	local function hang() V.scroll:ClearAllPoints(); V.scroll:SetPoint("TOPLEFT", V.header, "TOPLEFT", 0, 0); V.scroll:SetPoint("BOTTOMRIGHT", V.tabs, "TOPRIGHT", -22, 4) end
	hang()
	check(V.scroll:GetHeight() == 0, "(the list hung from the bar on the right: no height, as in the game)")
	n:RefreshViews(true); settle(M)
	check(listEnd(V) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4" and V.scroll:GetHeight() > 0, "a redraw finds it and places it again: " .. listEnd(V))
	-- in combat the list cannot be moved: it is left, with no error, and placed when combat ends
	hang()
	V.scroll.protected = true
	M.combat = true
	local before = n.errors or 0
	V:UpdateTabs()
	check((n.errors or 0) == before and listEnd(V) == "BOTTOMRIGHT,tabs,TOPRIGHT,-22,4", "in combat the tab pass does not move the list (it holds the item buttons), and nothing errors")
	M.combat = false
	M.fire("PLAYER_REGEN_ENABLED"); settle(M)
	check(listEnd(V) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4" and (n.errors or 0) == before, "when combat ends it is placed: " .. listEnd(V))
	V.scroll.protected = nil
	-- tabs inside the window: the list hangs from the bar, as it always has, and is left alone
	n:Set("tabPosition", "bottom"); settle(M)
	check(V.tabsOut == false and listEnd(V) == "BOTTOMRIGHT,tabs,TOPRIGHT,0,4", "tabs inside the window: the list ends at the bar, as always")
	local moved = 0
	local realPlace = V.PlaceScroll
	V.PlaceScroll = function(...) moved = moved + 1; return realPlace(...) end
	V:PlaceTabs(nil, false)
	check(moved == 0, "and the tab pass does not place it again when nothing has changed")
	V.PlaceScroll = realPlace
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Classic's art: the tools' small tabs stand against the window
------------------------------------------------------------------------
do
	local n, M = boot("classic", { sheets = SHEETS, tabStyle = "icons" })
	local V = open(n, M)
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	local function glyph(btn) return pt(V, btn.tex.points[1]) end
	-- along the bottom: at the bar's top, where the tabs hang from the window
	check(at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,370,-0" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,402,-0" and at(V, tab(V, "All")) == "TOPLEFT,tabs,TOPLEFT,0,0", "bottom: the plus and the pencil hang from the bar's top, as the tabs do: " .. at(V, V.tabAdd))
	check(glyph(V.tabAdd) == "CENTER,other,CENTER,0,2" and V.tabAdd.tex.points[1][2] == V.tabAdd and pt(V, V.tabAdd.toolBg.points[1]) == "CENTER,other,CENTER,0,0", "bottom: the glyph sits 2 px up its small tab, toward the window, as a tab's icon does")
	local realWidth = V.tabs.GetWidth
	V.tabs.GetWidth = function() return 250 end
	V:UpdateTabs()
	check(V.tabMoreI:IsShown() and at(V, V.tabMoreI):find(",%-0$") ~= nil and glyph(V.tabMoreI) == "CENTER,other,CENTER,0,2", "bottom: the small more too: " .. at(V, V.tabMoreI))
	V.tabs.GetWidth = realWidth
	-- on the right: against the strip's inner edge, the window's
	n:Set("tabPosition", "right"); settle(M)
	check(at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,0,-368" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,0,-398" and at(V, tab(V, "All")) == "TOPLEFT,tabs,TOPLEFT,0,-0", "right: against the window's edge, where the tabs' flat edge is: " .. at(V, V.tabAdd))
	check(glyph(V.tabAdd) == "CENTER,other,CENTER,-2,0", "right: the glyph 2 px toward the window")
	-- on the left: the strip's inner edge is its right
	n:Set("tabPosition", "left"); settle(M)
	check(at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,16,-368" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,16,-398" and V.tabAdd:GetWidth() == 28 and V.tabs:GetWidth() == 44, "left: against the window's edge on that side (16 + 28 = the strip's 44): " .. at(V, V.tabAdd))
	check(glyph(V.tabAdd) == "CENTER,other,CENTER,2,0", "left: the glyph 2 px toward the window")
	-- Modern, and Classic's tabs inside the window: bare glyphs, level with the tabs' middle, the glyph in its own middle
	n:Set("tabPosition", "bottom"); n:Set("tabBottom", "inside"); settle(M)
	-- (by design since 2.0.0-beta27, Shweep on beta26: "classic when tabs inside the \">\" needs a slim tab of some
	-- kind": inside, the plus stands on a slim tab as tall as the tabs, at the row's top, a tab's gap (4) past the last
	-- tab; it was a bare glyph level with the tabs' middle, 2 px further on and 8 down)
	-- (by design since 2.0.0-beta41, Shweep on the mockups: "framed buttons all the way around": inside, Classic's tabs are
	-- square framed buttons of the art, 44 a side, 5 apart, under a rail (here a plain line: no edge art on this client);
	-- the plus on a framed button of the art too, as tall as the tabs, its glyph centered)
	local FR, RL = n.View.TAB_FRAMED, n.View.TAB_RAIL
	check(at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT," .. 8 * (FR.icon + FR.gap) .. "," .. -(RL.thick + RL.gap) and V.tabAdd.framedOn and V.tabAdd:GetHeight() == FR.icon and glyph(V.tabAdd) == "CENTER,other,CENTER,0,0" and not V.tabAdd.toolBg:IsShown(), "Classic, inside the window: the plus on a framed button in the row, its glyph centered again: " .. at(V, V.tabAdd))   -- (by design since 2.0.0-beta43, Shweep: "why the classic dividers so dark?": the rail drawn as 4 lines in the window edge's colors, all of it showing; and his "option B": the list ends 2 px above the bar there, not 4)
	n:Set("tabBottom", "auto"); n:Set("skin", "modern"); settle(M)
	check(at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,386,-8" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,410,-8" and glyph(V.tabAdd) == "CENTER,other,CENTER,0,0", "Modern: as before")
	n:Set("tabPosition", "right"); settle(M)
	check(at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,4,-324" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,28,-324", "Modern, on a side: side by side in the middle of the shelf, as before")
	check((n.errors or 0) == 0, "no errors")
end
