-- ======== 2.2.0-beta2 (Shweep, 4 Dec: "Choice A", then "build") ========
-- A player (JoelTheDangerous): "if you use a mode where the bag window is quite compact and short, then the category tabs
-- to the left clips continues below and clips outside the bag window"; steps: "choose a compact version, and have the
-- window be resizeable, then resize the bag window and make it really short ... Then enable the bag category tabs".
-- Found: in Fit to Items the tabs were laid out before the window was sized (View:Refresh), on a side planned for the
-- old height; nothing laid them out again, and Fit to Items had no floor, so an empty tab, a search with no results or
-- Travel Mode made the window 108 to 184 px with every tab still shown, up to 430 px past its foot. A 50 px guard kept
-- every tab showing on a strip that short. Fixed (his Choice A): a height that changed lays the tabs out again, a side
-- strip folds at any length, and Fit to Items keeps the main window at least one tab, "more" and a pencil tall while
-- the tabs stand on a side (View:UpdateTabs, tabMinHeight; View:ApplySize). Scalable is as it was.
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 }, { n = "Herbs", f = { text = "herb" }, i = 134400 } }
local ATLAS = {
	["common-sidetab"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.00390625, rightTexCoord = 0.43359375, topTexCoord = 0.00390625, bottomTexCoord = 0.47265625 },
	["common-sidetab-selected"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.5, rightTexCoord = 0.9, topTexCoord = 0.01, bottomTexCoord = 0.47 },
	["common-sidetab-hover"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.01, rightTexCoord = 0.43, topTexCoord = 0.5, bottomTexCoord = 0.97 },
	["common-sidetab-mask"] = { width = 55, height = 60, file = 8254786, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 },
}
local function boot(skin, profile, mode, items)
	package.loaded.mock = nil
	local M = require("mock")
	local G
	if mode then G = dofile("tests/layout.lua"); G.mode = mode; G.install(M) end
	local realTex = M.tex
	M.tex = function() local t = realTex(); t.SetRotation = function(self, r) self.rotation = r end; t.SetBlendMode = function(self, m) self.blend = m end; return t end
	local realInfo = C_Texture.GetAtlasInfo
	C_Texture.GetAtlasInfo = function(name) return ATLAS[name] or realInfo(name) end
	M.installEquipmentSets()
	M.eqSets[1] = { name = "Tank", icon = 1, slots = {} }
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	for i = 2, 1 + (items or 13) do M.put(0, i, { id = 100 + i, name = "Thing " .. i, q = 1, count = 1, class = 15, subclass = 0, price = 1 }) end
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, G
end
local function settle(M, times) for _ = 1, times or 4 do M.runTimers() end end
local function open(n, M)
	n.Window.main.frame.SetClampRectInsets = function(self, l, r, t, b) self.clamp = { l, r, t, b } end
	ToggleAllBags(); settle(M)
	return n.Window.main
end
local function drag(V, M, w, h)
	local g = V.grip
	g:GetScript("OnMouseDown")(g)
	V.outline:SetSize(math.max(w, V.minWidth or 0), math.max(h, 300))
	g:GetScript("OnMouseUp")(g)
	settle(M)
end
local function r1(v) return v and math.floor(v + 0.5) or nil end
local function report(tag, V, G)
	local _, fB, fR, fT = G.resolve(V.frame)
	local _, tB = G.resolve(V.tabs)
	local lowest, lowName = math.huge, "-"
	local shown = {}
	local function look(b, name)
		if not b:IsVisible() then return end
		local _, B_ = G.resolve(b)
		if B_ and B_ < lowest then lowest, lowName = B_, name end
		shown[#shown + 1] = name
	end
	for _, b in ipairs(V.tabButtons or {}) do look(b, tostring(b.sheet)) end
	for _, k in ipairs({ "tabMore", "tabAdd", "tabEdit" }) do local b = V[k]; if b then look(b, k) end end
	local over = (lowest ~= math.huge and fB) and (fB - lowest) or 0
	check(over <= 0.5, tag .. ": no tab below the window's foot (" .. lowName .. ", " .. tostring(r1(over)) .. " px; shown " .. table.concat(shown, ",") .. "; in more " .. table.concat(V.tabFolded or {}, ",") .. ")")
	return shown
end
local function merged(a, b) local t = {}; for k, v in pairs(a) do t[k] = v end; for k, v in pairs(b or {}) do t[k] = v end; return t end

local function merged(a, b) local t = {}; for k, v in pairs(a) do t[k] = v end; for k, v in pairs(b or {}) do t[k] = v end; return t end
local BASE = { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "auto", sizeMode = "auto" }
local function search(V, M, text)
	if V.search then V.search:SetText(text); local s = V.search:GetScript("OnTextChanged"); if s then s(V.search, true) end end
	settle(M)
end

-- 1. The player's steps, and the ways Fit to Items gets short: tabs on the left outside the window and inside it, names
--    and icons, Travel Mode, Compact View, an empty tab and a search with no results, in both skins
for _, skin in ipairs({ "modern", "classic" }) do
	for _, extra in ipairs({ {}, { travelMode = true }, { view = "icons", compactCategories = true }, { tabStyle = "icons" }, { tabBottom = "inside" }, { tabPosition = "right" } }) do
		local ek = {}; for k, v in pairs(extra) do ek[#ek + 1] = k .. "=" .. tostring(v) end
		local tag0 = skin .. " Fit to Items" .. (#ek > 0 and (" " .. table.concat(ek, "+")) or "")
		local n, M, G = boot(skin, merged(merged(BASE, { maxH = 700 }), extra), "deferred", 60)
		local V = open(n, M)
		report(tag0 .. ", all", V, G)
		local Hall = V.frame:GetHeight()
		V:SetSheet("Quest"); settle(M, 1)
		local shown = report(tag0 .. ", an empty tab, at once", V, G)
		local quest = false
		for _, id in ipairs(shown) do if id == "Quest" then quest = true end end
		check(quest and #(V.tabFolded or {}) == 0, tag0 .. ": the window keeps All's size, so every tab stays in view (" .. table.concat(shown, ",") .. ")")   -- (by design since 2.3.0-beta3, Shweep: "Fit to items is for the first tab only ... all tab changes keep to that same size", and with tabs on the side every tab shows)
		settle(M, 6)
		report(tag0 .. ", an empty tab, settled", V, G)
		check(V.tabMinHeight and V.frame:GetHeight() >= V.tabMinHeight - 0.5 and math.abs(V.frame:GetHeight() - Hall) < 0.5, tag0 .. ": the window is no shorter than the tabs' least (" .. tostring(r1(V.frame:GetHeight())) .. " >= " .. tostring(V.tabMinHeight) .. "), and as tall as on All")   -- (by design since 2.3.0-beta3, Shweep: "Fit to items is for the first tab only ... all tab changes keep to that same size", and with tabs on the side every tab shows)
		V:SetSheet("All"); settle(M)
		search(V, M, "zzzzqqq")
		report(tag0 .. ", a search with no results", V, G)
		search(V, M, "")
		report(tag0 .. ", the search cleared", V, G)
		check(#(V.tabFolded or {}) == 0 or V.frame:GetHeight() < 600, tag0 .. ": all the tabs back when the window has room again")
		check((n.errors or 0) == 0, tag0 .. ": no errors")
	end
end

-- 2. Where no floor applies: tabs along the bottom, tabs folded to their handle, Scalable
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, G = boot(skin, merged(BASE, { tabPosition = "bottom", maxH = 700 }), "deferred", 60)
	local V = open(n, M)
	V:SetSheet("Quest"); settle(M, 6)
	check(V.tabMinHeight == nil, skin .. ": tabs along the bottom: no floor from them")
	n, M, G = boot(skin, merged(BASE, { maxH = 700, tabsCollapsible = true, tabsFolded = true }), "deferred", 60)
	V = open(n, M)
	V:SetSheet("Quest"); settle(M, 6)
	check(V.tabMinHeight == nil or V.tabs:IsShown(), skin .. ": tabs folded to their handle: no floor from them")
	n, M, G = boot(skin, merged(BASE, { sizeMode = "fixed", fixH = 300, maxH = 700 }), "deferred", 60)
	V = open(n, M)
	V:SetSheet("Quest"); settle(M, 6)
	check(math.abs(V.frame:GetHeight() - 300) < 0.5, skin .. ": Scalable keeps the size you gave it (" .. r1(V.frame:GetHeight()) .. ")")
	report(skin .. " Scalable at 300, an empty tab", V, G)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

-- 2b. A short side strip folds even where no floor holds the window up (the window kept short some other way), and a
--     floor goes with the side tabs when they move to the bottom or fold to their handle
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, G = boot(skin, merged(BASE, { maxH = 700 }), "deferred", 60)
	local V = open(n, M)
	V.frame:SetHeight(V.tabMinHeight - V.tabNeed + 30); V:UpdateTabs()
	check(#(V.tabFolded or {}) > 0 and V.tabs:IsShown(), skin .. ": a strip with 30 px of room still folds its tabs into more (" .. #(V.tabFolded or {}) .. " in more)")
	settle(M, 2)
	V:SetSheet("Quest"); settle(M, 6)
	local floor = V.tabMinHeight
	check(floor and V.frame:GetHeight() >= floor - 0.5, skin .. ": (set up: an empty tab, the window at the side tabs' least)")
	n:Set("tabPosition", "bottom"); settle(M, 6)
	check(V.tabMinHeight == nil and V.tabAllHeight == nil and V:HoldsSize() and math.abs(V.frame:GetHeight() - V:FitHeight()) < 0.5, skin .. ": the tabs moved to the bottom: their floors go with them, the window keeps All's height on this tab (" .. r1(V.frame:GetHeight()) .. ")")   -- (by design since 2.3.0-beta3, Shweep: "Fit to items is for the first tab only ... all tab changes keep to that same size", and with tabs on the side every tab shows)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

-- 3. The version and the changelog
do
	local f = io.open("BagSmith/BagSmith.toc"); local toc = f:read("*a"); f:close()
	local ver = toc:match("## Version: ([^\n]+)\n") or ""
	check(ver == "2.2.0" or ver:match("^2%.2%.0%-beta%d+$") ~= nil or (tonumber(ver:match("^2%.(%d+)%.")) or 0) * 100 + (tonumber(ver:match("^2%.%d+%.(%d+)")) or 0) > 200, "the TOC says 2.2.0-beta2 or later in 2.2.0: " .. ver)   -- (by design since 2.2.0-beta3: the version moves on)   -- (by design since 2.2.1-beta1: a later version passes too)
	f = io.open("BagSmith/CHANGELOG.md"); local log = f:read("*a"); f:close()
	local sec = ("\n" .. log):match("\n## 2%.2%.0\n(.-)\n## 2%.1%.0\n") or ""   -- (by design since 2.2.1-beta1: the 2.2.1 hotfix goes above 2.2.0)
	check(sec:find("tabs on the side of a short window", 1, true) ~= nil and not sec:find("\226\128\148", 1, true), "the 2.2.0 notes tell of the tabs fix, with no em dash")
end
