-- ======== 2.0.0-beta10 (Shweep, 30 Nov): windows that open beside the bags ========
-- "when DE helper opens on side it doesn't respect tabs being on that side and move more to accommodate them": the
-- Disenchant Helper, the What's New card and the individual bag windows' first places start past the tabs when they
-- stand on that side of the window, as the Currency Drawer has since 2.0.0-beta4. One measure for all four,
-- View:TabsPast.
-- (beta10's other two sets: core_2_0_0_beta10_tests.lua, the words; core_2_0_0_beta10_quicksetup_tests.lua.)

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
-- The six steps' names as wide as the game draws them: measured on Shweep's screenshot of beta8 (Friz Quadrata at the
-- game's small size, the window at its own scale; "Gear set" and "Default section" from the words they share with
-- "Its gear set" and "Its default section"). The mock's letters are 6 wide each, wider than the game's.
local GAME_W = { ["Gear set"] = 43, Junk = 22, Favorites = 45, ["Moved by hand"] = 77, ["Your sections"] = 66, ["Default section"] = 75 }
local function fresh(greet, gameWidths)
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = greet and true or nil
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetWidth = function(self, w) self.w = w end; return t end
	if gameWidths then
		local fs0 = M.fs
		M.fs = function()
			local s = fs0()
			local w0 = s.GetStringWidth
			s.GetStringWidth = function(self) return GAME_W[tostring(self.text)] or w0(self) end
			return s
		end
	end
	return M
end
local function boot(skin, profile, o)
	o = o or {}
	local M = fresh(o.greet, o.gameWidths)
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	if o.saved == "none" then _G.BagSmithDB = nil
	else _G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.2" } end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, n.QuickSetup
end
-- The interface reloads ("reload") or the player logs out and in again ("login"): the game writes the saved data
-- (PLAYER_LOGOUT), and the addon loads again with it. before: a change to the saved data in between.
local function again(M, how, before, greet)
	M.fire("PLAYER_LOGOUT")
	local db, cdb = _G.BagSmithDB, _G.BagSmithCharDB
	if before then before(db, cdb) end
	local M2 = fresh(greet ~= false)
	M2.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithDB, _G.BagSmithCharDB, _G.BagSmithWhatsNew = db, cdb, nil
	local n = M2.loadAddon("BagSmith")
	M2.fire("ADDON_LOADED", "BagSmith")
	return n, M2, n.SettingsPanel, n.QuickSetup, function(combat)
		M2.combat = combat and true or false
		if how == "reload" then M2.fire("PLAYER_ENTERING_WORLD", false, true) else M2.fire("PLAYER_ENTERING_WORLD", true, false) end
		M2.runTimers(); M2.runTimers()
	end
end
local function click(M, b) b:GetScript("OnClick")(b); M.runTimers() end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
local function sorted(t) table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function texts(P) local t = {}; for _, w in ipairs(sorted(shown(P, "text"))) do t[#t + 1] = w.text.text end; return t end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function mores(P) local t = {}; for _, w in ipairs(sorted(shown(P, "more"))) do t[#t + 1] = w.title end; return table.concat(t, " | "), t end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs((c[4] or 1) - a) < 1e-9) end
local function openAll(P) P.moreOpen = setmetatable({}, { __index = function() return true end }) end
local function nav(P) local t = {}; for _, b in ipairs(P.navButtons) do t[#t + 1] = b.text.text end; return table.concat(t, " | ") end
local function link(QS, key) for _, l in ipairs(QS.center.links) do if l:IsShown() and l.key == key then return l end end end
local function lines(QS) local t = {}; for _, l in ipairs(QS.center.lines) do if l:IsShown() then t[#t + 1] = l end end; return t end
local function column(QS)
	local t = {}
	for _, b in ipairs(QS.col.rows) do t[#t + 1] = (b.here and ">" or (b.picked and "*" or "")) .. b.name.text .. "=" .. tostring(b.value.text) end
	return table.concat(t, "; ")
end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function pt(p, names)
	local t = {}
	for _, x in ipairs(p or {}) do t[#t + 1] = type(x) == "table" and ((x == UIParent and "UIParent") or (names and names[x]) or "frame") or tostring(x) end
	return table.concat(t, ",")
end
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }

------------------------------------------------------------------------
-- 1. Windows that open beside the bags start past the tabs
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, side in ipairs({ "bottom", "left", "right" }) do
		local n, M = boot(skin, { tabStyle = "icons", tabPosition = side, deEnabled = true })
		ToggleAllBags(); M.runTimers()
		local V = n.Window.main
		local S = skin .. ", tabs on the " .. side .. ": "
		local strip = side ~= "bottom" and V.tabs:GetWidth() or 0
		check((side == "bottom" and V.tabsSide == nil) or V.tabsSide == side, S .. "(setup) the tabs stand there")
		check(side == "bottom" or (strip > 20 and strip < 120), S .. "(setup) the strip has a width (" .. strip .. ")")
		-- how far the tabs reach past an edge
		check(V:TabsPast("left") == (side == "left" and strip or 0) and V:TabsPast("right") == (side == "right" and strip or 0) and V:TabsPast(nil) == 0 and V:TabsPast("bottom") == 0,
			S .. "past the left " .. V:TabsPast("left") .. ", past the right " .. V:TabsPast("right"))
		local main = V.frame
		main.GetLeft = function() return 900 end; main.GetRight = function() return 1400 end; main.GetTop = function() return 800 end; main.GetBottom = function() return 200 end
		-- the Disenchant Helper: left of the bags, 12 from them, or from their tabs
		n.Disenchant:Show(); M.runTimers()
		local d = n.Disenchant.frame
		local w = d:GetWidth()
		check(d:IsShown() and pt(d.points[1]) == "TOPRIGHT,UIParent,BOTTOMLEFT," .. (900 - (side == "left" and strip or 0) - 12) .. ",800" and #d.points == 1,
			S .. "the Disenchant Helper opens " .. (side == "left" and "12 past the tabs" or "12 from the window") .. ": " .. pt(d.points[1]))
		-- no room on the left: to the right, past the tabs there
		n.Disenchant.frame:Hide(); M.runTimers()
		main.GetLeft = function() return w + 12 + (side == "left" and strip or 0) - 1 end
		n.Disenchant:Show(); M.runTimers()
		check(pt(d.points[1]) == "TOPLEFT,UIParent,BOTTOMLEFT," .. (1400 + (side == "right" and strip or 0) + 12) .. ",800",
			S .. "a pixel short of room on the left: it opens on the right" .. (side == "right" and ", 12 past the tabs" or "") .. ": " .. pt(d.points[1]))
		-- exactly enough room on the left: the left
		n.Disenchant.frame:Hide(); M.runTimers()
		main.GetLeft = function() return w + 12 + (side == "left" and strip or 0) end
		n.Disenchant:Show(); M.runTimers()
		check(d.points[1][1] == "TOPRIGHT" and d.points[1][4] == w, S .. "exactly enough room on the left, the tabs counted: the left")
		n.Disenchant.frame:Hide(); M.runTimers()
		main.GetLeft = function() return 900 end
		-- a place the player dragged it to is kept
		n.db.dePos = { "TOPLEFT", "UIParent", "TOPLEFT", 33, -44 }
		n.Disenchant:Show(); M.runTimers()
		check(pt(d.points[1]) == "TOPLEFT,UIParent,TOPLEFT,33,-44", S .. "a Helper the player placed stays where it was put")
		n.Disenchant.frame:Hide(); M.runTimers()
		-- the Currency Drawer, as since beta4, by the same measure
		n.Drawer:Show(); M.runTimers()
		check(pt(n.Drawer.frame.points[1]) == "TOPRIGHT,frame,TOPLEFT," .. (-4 - (side == "left" and strip or 0)) .. ",0" and n.Drawer.beyond == (side == "left" and strip or 0), S .. "the Currency Drawer: " .. pt(n.Drawer.frame.points[1]))
		n:Set("side", "right"); M.runTimers()
		n.Drawer:Position()
		check(pt(n.Drawer.frame.points[1]) == "TOPLEFT,frame,TOPRIGHT," .. (4 + (side == "right" and strip or 0)) .. ",0", S .. "the drawer on the right: " .. pt(n.Drawer.frame.points[1]))
		n.Drawer:Hide(); M.runTimers()
		-- the What's New card
		n.WhatsNew:ShowLatest(); M.runTimers()
		local card = _G.BagSmithWhatsNew
		check(card and card:IsShown() and pt(card.points[1]) == "TOPRIGHT,frame,TOPLEFT," .. (-10 - (side == "left" and strip or 0)) .. ",0", S .. "the What's New card: " .. tostring(card and pt(card.points[1])))
		check((n.errors or 0) == 0, S .. "no errors")
	end
end
do
	-- the bags drawn at another scale than the Helper and the card: the tabs' width is taken to their units
	local n, M = boot("modern", { tabStyle = "icons", tabPosition = "left", deEnabled = true })
	ToggleAllBags(); M.runTimers()
	local V = n.Window.main
	local strip = V.tabs:GetWidth()
	local main = V.frame
	main.GetLeft = function() return 1800 end; main.GetRight = function() return 2800 end; main.GetTop = function() return 1600 end; main.GetBottom = function() return 400 end
	main.GetEffectiveScale = function() return 0.5 end
	n.Disenchant:Show(); M.runTimers()
	local d = n.Disenchant.frame
	check(pt(d.points[1]) == "TOPRIGHT,UIParent,BOTTOMLEFT," .. (900 - strip * 0.5 - 12) .. ",800", "bags at half scale: the Helper clears the tabs by their width on the screen: " .. pt(d.points[1]))
	n.Disenchant.frame:Hide(); M.runTimers()
	n.WhatsNew:ShowLatest(); M.runTimers()
	local card = _G.BagSmithWhatsNew
	check(pt(card.points[1]) == "TOPRIGHT,frame,TOPLEFT," .. (-10 - strip * 0.5) .. ",0", "and so does the What's New card: " .. pt(card.points[1]))
	-- beside Settings the card is as it was
	card:Hide()
	n.SettingsPanel:Show(); M.runTimers()
	n.WhatsNew:ShowLatest(); M.runTimers()
	check(card.points[1][1] == "TOPLEFT" and card.points[1][2] == n.SettingsPanel.frame and card.points[1][4] == 10, "with Settings open the card stands beside Settings, as before")
	check((n.errors or 0) == 0, "no errors")
end
for _, side in ipairs({ "bottom", "left", "right" }) do
	-- each bag's own window, the first time they open: in a row to the left of the main window, and of its tabs
	local n, M = boot("modern", { tabStyle = "icons", tabPosition = side })
	ToggleAllBags(); M.runTimers()
	local V = n.Window.main
	local strip = side == "left" and V.tabs:GetWidth() or 0
	local main = V.frame
	main.GetLeft = function() return 900 end; main.GetBottom = function() return 200 end
	for _, v in pairs(n.Window.bagViews) do v:Hide() end
	n.db.bagPoints = {}
	n.ui.bagWindows, n.ui.closedBags = true, {}
	n:ApplyLayout(); M.runTimers()
	local rightmost, count
	count = 0
	for _, v in pairs(n.Window.bagViews) do
		if v:IsShown() and v.frame.points[1] and v.frame.points[1][2] == UIParent then
			count = count + 1
			local r = v.frame.points[1][4] + v.frame:GetWidth()
			if not rightmost or r > rightmost then rightmost = r end
		end
	end
	check(count >= 1 and rightmost == 900 - 8 - strip, "tabs on the " .. side .. ": the bag windows' row ends " .. (side == "left" and "8 left of the tabs" or "8 left of the main window") .. " (" .. tostring(rightmost) .. ", " .. count .. " windows)")
	check((n.errors or 0) == 0, "tabs on the " .. side .. ": no errors")
end
