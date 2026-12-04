-- ======== 2.0.0-beta4 (Shweep, 29 Nov US Eastern: "build") ========
-- What he asked for after looking at 2.0.0-beta3 in the game:
--   (a) Classic, tabs on the left: "the icon being over the tab's frame". The art was mirrored and its mask was not.
--   (b) Names are only shown along the bottom ("will we disable left and right ... and force it back to Bottom?"): the
--       row is named Tab Type; with Names, Left and Right are greyed; choosing Names on a side moves the tabs back.
--   (c) "currency can open on same side as tabs just past them": the Currency Drawer keeps its side.
--   (d) "wowhead button at top is slightly confusing with instructions further down": it stands with them.
--   (e) In Classic's art the plus, the pencil and the small "more" each stand on a small tab of the same art.
--   (f) "for classic and modern we could allow for tabs below or inside as another setting that is only for bottom":
--       tabBottom, a new saved setting ("auto" is the look's own way), greyed while the tabs stand on a side.
-- (c) and the left's mask are also read where 2.0.0-beta3's set had them (core_2_0_0_beta3_tests.lua, by design).
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.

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
	n.version = "2.0.0-beta4"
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


local function settingsOpen(n, M)
	local P = n.SettingsPanel
	-- (by design since 2.0.0-beta18, Shweep: the tab rows "to the primary setting page for Tabs and put it at top of that page
	-- as the primary settings": they are on Settings > Tabs' plain card, so nothing is unfolded and no card's line follows
	-- them; where the checks below read that line, they read the tabs themselves)
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the Tabs page's folded Placement and Collapsing;
	-- opened here, as a player opens it, so the checks below read it as before)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local S = {}
	function S.more(title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
	function S.row(key) for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == key then return w end end end
	function S.card(key, value) local r = S.row(key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
	function S.press(w) w:GetScript("OnClick")(w); settle(M) end
	function S.cards(key)
		local t = {}
		for _, c in ipairs(S.row(key) and S.row(key).cards or {}) do if c:IsShown() then t[#t + 1] = c.label.text .. (c.active and "*" or "") .. (c.off and "(off)" or "") end end
		return table.concat(t, "|")
	end
	function S.help(key) local r = S.row(key); return (r and r.help:IsShown() and r.help.text) or "" end
	return P, S
end

------------------------------------------------------------------------
-- 1. What is saved: tabBottom, and names with a side
------------------------------------------------------------------------
do
	local n = boot("modern")
	check(n.db.tabBottom == "auto", "a fresh profile: along the bottom, the look's own way")
	for _, bad in ipairs({ "outside", "", 3, true, {}, "Below" }) do
		local n2 = boot("modern", { tabBottom = bad })
		check(n2.db.tabBottom == "auto" and (n2.errors or 0) == 0, "a bottom placement this version does not know (" .. tostring(bad) .. "): the look's own")
	end
	for _, good in ipairs({ "auto", "below", "inside" }) do
		check(boot("modern", { tabBottom = good }).db.tabBottom == good, good .. " loads as saved")
	end
	local found
	for _, part in ipairs(n.PROFILE_PARTS) do for _, k in ipairs(part.keys) do if k == "tabBottom" then found = part.key end end end
	check(found == nil, "it is the profile's own (in no part a character keeps for itself)")
	-- a profile saved by 2.0.0-beta3 with names on the tabs and the tabs on a side
	-- (by design since 2.0.0-beta26, Shweep: "use that with names if on left, right, or bottom": names stand on a side
	-- too, so a side saved beside names loads as saved; until then it loaded along the bottom)
	for _, side in ipairs({ "left", "right" }) do
		local n2 = boot("modern", { tabStyle = "text", tabPosition = side })
		check(n2.db.tabPosition == side and n2.db.tabStyle == "text" and (n2.errors or 0) == 0, "names saved with the tabs on the " .. side .. ": as saved")
		local n3 = boot("modern", { tabStyle = "icons", tabPosition = side })
		check(n3.db.tabPosition == side, "icons saved with the tabs on the " .. side .. ": as saved")
	end
	check(boot("modern", { tabPosition = "left" }).db.tabPosition == "left", "a side saved with no tab type at all (names, the default): as saved")
end

------------------------------------------------------------------------
-- 2. Names are only shown along the bottom
-- (by design since 2.0.0-beta26, Shweep: "use that with names if on left, right, or bottom": names stand on a side as
-- icons do. This block held that choosing names on a side moved the tabs back to the bottom, that both changes were
-- announced, and that a side saved beside names was no side; now each choice is kept as made.)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "icons", tabPosition = "left" })
	local V = open(n, M)
	V:UpdateTabs()   -- (the window was first laid out before this set gave its frame a screen hold to record: once more)
	local T = n.TabIcons
	check(V.TabSide() == "left" and V.tabsSide == "left" and T:On() == true and V.frame.clamp and V.frame.clamp[1] < 0, skin .. ": icons, on the left")
	local iconHold = V.frame.clamp[1]
	local fired = {}
	n:OnSignal("SETTINGS_CHANGED", function(key) fired[#fired + 1] = tostring(key) end)
	n:Set("tabStyle", "text"); settle(M)
	check(n.db.tabStyle == "text" and n.db.tabPosition == "left" and V.TabSide() == "left" and V.tabsSide == "left" and T:On() == false, skin .. ": names chosen: the tabs stay on the left, with names")
	check(table.concat(fired, ",") == "tabStyle", skin .. ": only the tab type changes, and only that is announced: " .. table.concat(fired, ","))
	check(tab(V, "All").label.text == "All" and tab(V, "All").tabIcon == nil and V.frame.clamp[1] < iconHold and V.frame.clamp[2] == 0, skin .. ": names on the tabs, and the window's hold on the screen reaches past the wider strip")
	n:Set("tabStyle", "icons"); settle(M)
	check(n.db.tabPosition == "left" and V.tabsSide == "left" and tab(V, "All").label.text == "" and V.frame.clamp[1] == iconHold, skin .. ": icons again: still on the left, the hold as it was")
	-- a side written beside names is a side
	n.db.tabStyle, n.db.tabPosition = "text", "right"
	check(V.TabSide() == "right" and T:On() == false, skin .. ": a side saved beside names is a side")
	n:Fire("SETTINGS_CHANGED")   -- (as when a profile is put in place)
	check(n.db.tabPosition == "right" and n.db.tabStyle == "text", skin .. ": and a profile put in place with both keeps both")
	n:Set("tabPosition", "left"); settle(M)
	check(V.tabsSide == "left" and tab(V, "All").label.text == "All", skin .. ": asked for the left with names on: the tabs go there")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Settings > Style > Sheet Tabs: Tab Type, the greyed cards, Along the Bottom
-- (by design since 2.0.0-beta26: names stand on a side, so Left and Right are never greyed for them and no line says
-- how to get them; Tab Type has four cards; the row is Tab Placement, and on a side it offers Outside the Window, with
-- Inside the Window greyed and a line saying it comes next beta. The greyed card read here, faint and doing nothing
-- when clicked, is that one. This block greyed Left and Right with names, and greyed Bottom Tab Placement on a side.)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS })
	local V = open(n, M)
	local P, S = settingsOpen(n, M)
	local own = skin == "classic" and "below" or "inside"
	check(S.row("tabStyle").text.text == "Tab Type" and S.cards("tabStyle") == "Names*|Icons and Names|Icons|No Tabs", skin .. ": the row is named Tab Type: " .. S.cards("tabStyle"))
	check(S.cards("tabPosition") == "Bottom*|Left|Right" and S.help("tabPosition") == "" and S.card("tabPosition", "left"):GetAlpha() == 1, skin .. ": with names, Left and Right can be chosen and no line is needed: " .. S.cards("tabPosition"))
	-- along the bottom: each look starts on its own way, with nothing saved
	check(S.row("tabBottom").text.text == "Tab Placement" and S.cards("tabBottom") == (own == "below" and "Below the Window*|Inside the Window" or "Below the Window|Inside the Window*") and n.db.tabBottom == "auto" and S.help("tabBottom") == "",
		skin .. ": Tab Placement along the bottom: the look's own way is the one in use, and nothing is saved: " .. S.cards("tabBottom"))
	local other = own == "below" and "inside" or "below"
	S.press(S.card("tabBottom", other))
	check(n.db.tabBottom == other and S.card("tabBottom", other).active and V.tabsOut == (other == "below"), skin .. ": the other way picked: saved, and the open window's tabs move at once")
	S.press(S.card("tabBottom", own))
	check(n.db.tabBottom == own and V.tabsOut == (own == "below"), skin .. ": and back: now saved as chosen")
	-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": Tab Placement is one choice for every edge,
	-- and Inside can be chosen on a side. Modern's choice just saved, Inside, puts the tabs in a sidebar on the left;
	-- Classic's, Below, outside it. Picking the other way there moves them and is in force at the bottom too. Until then
	-- a side was always outside, Inside greyed with a line saying it came next beta.)
	local inSide = own == "inside"
	local function at(V) return inSide and V.tabsInSide or V.tabsSide end
	-- names on the left
	S.press(S.card("tabPosition", "left"))
	check(n.db.tabPosition == "left" and at(V) == "left" and S.card("tabPosition", "left").active and tab(V, "All").label.text == "All", skin .. ": Left with names: the tabs move, names and all, " .. (inSide and "into a sidebar inside" or "outside"))
	check(S.cards("tabBottom") == (inSide and "Outside the Window|Inside the Window*" or "Outside the Window*|Inside the Window") and S.help("tabBottom") == "" and n.db.tabBottom == own, skin .. ": on a side, Tab Placement offers both, the saved one in use: " .. S.cards("tabBottom"))
	local flip = inSide and "below" or "inside"
	S.press(S.card("tabBottom", flip))
	check(n.db.tabBottom == flip and (flip == "inside" and V.tabsInSide == "left" or V.tabsSide == "left"), skin .. ": the other way picked on the side: saved, and the tabs move")
	S.press(S.card("tabBottom", own))
	-- icons: the same side
	S.press(S.card("tabStyle", "icons"))
	check(S.cards("tabPosition") == "Bottom|Left*|Right" and at(V) == "left", skin .. ": icons: still on the left: " .. S.cards("tabPosition"))
	S.press(S.card("tabPosition", "bottom"))
	check(S.cards("tabBottom") == (own == "below" and "Below the Window*|Inside the Window" or "Below the Window|Inside the Window*") and V.tabsOut == (own == "below"), skin .. ": back at the bottom: the choice is in force again")
	-- names chosen while on a side, from the cards
	S.press(S.card("tabPosition", "right")); S.press(S.card("tabStyle", "text"))
	check(n.db.tabPosition == "right" and S.cards("tabPosition") == "Bottom|Left|Right*" and at(V) == "right", skin .. ": Names picked while the tabs stand on the right: they stay there: " .. S.cards("tabPosition"))
	-- a side written beside names, by whatever means: the tabs and the cards go by it
	n.db.tabStyle, n.db.tabPosition = "text", "left"
	P:Refresh(); settle(M)
	n:RefreshViews(true); settle(M)
	check(at(n.Window.main) == "left" and S.cards("tabBottom") == (inSide and "Outside the Window|Inside the Window*" or "Outside the Window*|Inside the Window"), skin .. ": the tabs and Tab Placement go by the side saved beside names")
	n.db.tabPosition = "bottom"
	-- found by search
	P:ShowPage("general"); settle(M)
	for _, q in ipairs({ "tab type", "along the bottom", "inside the window", "tab placement" }) do
		P:SetQuery(q); settle(M)
		check(S.row(q == "tab type" and "tabStyle" or "tabBottom") ~= nil, skin .. ": search finds \"" .. q .. "\"")
	end
	P:SetQuery(""); settle(M)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the two drawings: the tabs under the window, and inside it
	local n = boot("modern")
	local pics = n.SettingsPanel.PICTURES.tabBottom
	local function where(spec)
		local win, piece
		for _, r in ipairs(spec) do
			if r[5] == "panel" and not win then win = r end
			if r[5] == "accentfill" then piece = r end
			if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 then return "outside the field" end
		end
		if not (win and piece) then return "no window or no tab" end
		if piece[2] >= win[2] + win[4] then return "below" end
		if piece[1] >= win[1] and piece[1] + piece[3] <= win[1] + win[3] and piece[2] >= win[2] and piece[2] + piece[4] <= win[2] + win[4] then return "inside" end
		return "elsewhere"
	end
	check(pics and where(pics.below()) == "below" and where(pics.inside()) == "inside", "Along the Bottom's drawings: the tabs under the window, and inside it")
end

------------------------------------------------------------------------
-- 4. Modern: the tabs hanging below the window, on a shelf
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS, tabBottom = "below" })
	local V = open(n, M)
	check(V.TabsBelow(false) == true and V.tabsOut == true and place(V, V.tabs) == "TOPLEFT,frame,BOTTOMLEFT,12,-3 / TOPRIGHT,frame,BOTTOMRIGHT,-12,-3", "Modern, below, names: the bar hangs under the window: " .. place(V, V.tabs))
	check(pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4", "the list runs down to the footer")
	local b = tab(V, "All")
	-- (by design since 2.0.0-beta26: names are the icon tabs' size, 36 tall on a bar of 38 and a shelf of 44, each as
	-- wide as its name; the shelf holds them, the plus and the pencil. They were 20 tall on 22, on a shelf of 28: 464
	-- long, 484 with the pencil.)
	check(ids(V) == EIGHT and b.label.text == "All" and b:GetHeight() == 36 and b.tabIcon == nil and V.tabs:GetHeight() == 38 and at(V, b) == "TOPLEFT,tabs,TOPLEFT,0,0", "the same tabs with names, as they are inside")
	local sh = V.tabShelf
	check(sh and sh:IsShown() and pt(V, sh.points[1]) == "TOPLEFT,tabs,TOPLEFT,-4,4" and sh:GetHeight() == 44 and sh:GetWidth() == 510, "on a shelf whose top edge laps the window's bottom edge by 1 px, 4 px round the tabs, as long as what it holds: " .. tostring(sh and sh:GetWidth()))
	-- a sheet of your own open: the shelf reaches the pencil
	local own = tab(V, "Cloth"); own:GetScript("OnClick")(own); settle(M)
	check(V.tabEdit:IsShown() and sh:GetWidth() == 534, "names, with the pencil showing: the shelf reaches it: " .. sh:GetWidth())
	local all = tab(V, "All"); all:GetScript("OnClick")(all); settle(M)
	n:Set("tabStyle", "icons"); settle(M)
	check(place(V, V.tabs) == "TOPLEFT,frame,BOTTOMLEFT,12,-3 / TOPRIGHT,frame,BOTTOMRIGHT,-12,-3" and tab(V, "All").tabLook == "chip" and tab(V, "All"):GetHeight() == 36 and V.tabs:GetHeight() == 38 and sh:IsShown() and sh:GetHeight() == 44 and sh:GetWidth() == 414
		and pt(V, sh.points[1]) == "TOPLEFT,tabs,TOPLEFT,-4,4", "icons below: the 44 by 36 tabs on a taller, shorter shelf, 4 px round them: " .. sh:GetWidth() .. " by " .. sh:GetHeight())
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	check(sh:GetWidth() == 438, "with the pencil showing the shelf reaches it")
	n:Set("tabBottom", "inside"); settle(M)
	check(V.tabsOut == false and place(V, V.tabs) == "BOTTOMLEFT,12,40 / BOTTOMRIGHT,-12,40" and not sh:IsShown() and pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,tabs,TOPRIGHT,0,4", "inside again: the bar above the footer, no shelf, the list ending at the tabs")
	n:Set("tabBottom", "auto"); settle(M)
	check(V.tabsOut == false and V.TabsBelow(false) == false and V.TabsBelow(true) == true, "the look's own way: Modern inside (and Classic below)")
	-- the trap: Classic keeps where Modern's pieces were when it took over, and puts them back
	n:Set("skin", "classic"); settle(M)
	n:Set("tabBottom", "below"); settle(M)
	n:Set("skin", "modern"); settle(M)
	check(V.tabsOut == true and place(V, V.tabs) == "TOPLEFT,frame,BOTTOMLEFT,12,-3 / TOPRIGHT,frame,BOTTOMRIGHT,-12,-3" and pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4" and sh:IsShown(),
		"Below picked in Classic, then to Modern: the bar hangs below and the list ends at the footer, not where Modern last had them")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Classic: the tabs inside the window
------------------------------------------------------------------------
do
	local n, M = boot("classic", { sheets = SHEETS, tabBottom = "inside" })
	local V = open(n, M)
	-- (by design since 2.0.0-beta26: names inside are BagSmith's own tabs, as with icons: 36 tall on a bar of 38, 4 px
	-- apart, in the Classic skin's tones, lifting on hover; the plus and the pencil small and bare. Below, the Professions
	-- art, cut to fit each name, 44 tall on 46, 2 px apart, the pencil on a small tab of the art. Inside they wore the
	-- game's plain button art, 22 tall on 24, 2 px apart, with a plus and a pencil of the same art; below, the game's tab
	-- art, 28 tall on 30, overlapping by 2 px.)
	-- (by design since 2.0.0-beta41, Shweep on the mockups: "work w/ B but make them full buttons", "framed buttons all the way around": inside, Classic's tabs are framed buttons of the tab art, with a rail over the row)
	local FR, RL = n.View.TAB_FRAMED, n.View.TAB_RAIL
	local drop = RL.thick + RL.gap   -- (by design since 2.0.0-beta43, Shweep: "why the classic dividers so dark?": the rail drawn as 4 lines in the window edge's colors, all of it showing; and his "option B": the list ends 2 px above the bar there, not 4)
	check(V.TabsBelow(true) == false and V.tabsOut == false and place(V, V.tabs) == "BOTTOMLEFT,12,40 / BOTTOMRIGHT,-12,40" and V.tabs:GetHeight() == FR.h + 2 + drop, "Classic, inside, names: the bar sits above the footer, as tall as the row and its rail: " .. place(V, V.tabs))
	check(pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,tabs,TOPRIGHT,0," .. RL.above, "and the list ends at it, " .. RL.above .. " above")
	local own, spots = true, {}
	for _, b in ipairs(shownTabs(V)) do
		if not (not b.classicOn and not (b.classic and b.classic:IsShown()) and not (b.tabArt and b.tabArt:IsShown()) and b.tabLook == "framedname" and b.tabFramed:IsShown() and b:GetHeight() == FR.h and b.label.text ~= "") then own = false end
		spots[#spots + 1] = at(V, b)
	end
	check(own and ids(V) == EIGHT, "each tab a framed button of the art, " .. FR.h .. " tall")
	local first = shownTabs(V)[1]
	check(spots[1] == "TOPLEFT,tabs,TOPLEFT,0," .. -drop and spots[2] == "TOPLEFT,tabs,TOPLEFT," .. (first:GetWidth() + FR.gap) .. "," .. -drop, FR.gap .. " px apart, under the rail: " .. spots[2])
	local g = tab(V, "Gear"); g:GetScript("OnEnter")(g)
	local lit = g.tabFramed.hov[2]:IsShown()
	g:GetScript("OnLeave")(g)
	check(lit and not g.tabFramed.hov[2]:IsShown(), "a tab not open lights under the pointer (the art's hover piece)")
	-- (by design since 2.0.0-beta27, Shweep on beta26: "classic when tabs inside the \">\" needs a slim tab of some kind":
	-- inside, the plus, the pencil and the more stand on a slim tab of BagSmith's own, 22 wide and as tall as the tabs;
	-- they were bare 20 px glyphs)
	check(V.tabAdd:IsShown() and V.tabAdd:GetWidth() == FR.tool and V.tabAdd:GetHeight() == FR.h and V.tabAdd.framedOn and not V.tabAdd.slimOn and not (V.tabAdd.toolBg and V.tabAdd.toolBg:IsShown()) and V.tabAddTab == nil, "the plus on a framed button, not the outside's small tab")   -- (by design since 2.0.0-beta41, Shweep on the mockups: "work w/ B but make them full buttons", "framed buttons all the way around": inside, Classic's tabs are framed buttons of the tab art, with a rail over the row)
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	check(V.tabEdit:IsShown() and not (V.tabEdit.toolBg and V.tabEdit.toolBg:IsShown()), "and the small pencil, on no art")
	-- below: the Professions art around each name
	n:Set("tabBottom", "below"); settle(M)
	local b = tab(V, "Gear")
	check(V.tabsOut == true and place(V, V.tabs) == "TOPLEFT,frame,BOTTOMLEFT,12,3 / TOPRIGHT,frame,BOTTOMRIGHT,-12,3" and V.tabs:GetHeight() == 46 and b.tabLook == "artname" and b.tabSlices and b.tabSlices:IsShown() and b:GetHeight() == 44 and not b.classicOn
		and V.tabEdit:IsShown() and V.tabEdit.toolBg and V.tabEdit.toolBg:IsShown() and pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,footer,TOPRIGHT,0,6", "below: the Professions art around each name, hanging under the window, the pencil on a small tab of it")
	check(at(V, tab(V, "Gear")) == "TOPLEFT,tabs,TOPLEFT,46,0", "2 px apart, as the art's icon tabs are")
	-- icons inside: BagSmith's own tab, as Modern's; the Professions art is for tabs hanging from an edge
	n:Set("tabBottom", "inside"); n:Set("tabStyle", "icons"); settle(M)
	b = tab(V, "Gear")
	check(b.tabLook == "framed" and b:GetWidth() == FR.icon and b:GetHeight() == FR.icon and b.tabFramed:IsShown() and not (b.tabChip and b.tabChip:IsShown()) and not (b.tabArt and b.tabArt:IsShown()) and not b.classicOn and V.tabs:GetHeight() == FR.icon + 2 + drop and place(V, V.tabs) == "BOTTOMLEFT,12,40 / BOTTOMRIGHT,-12,40",
		"icons inside: a square framed button of the art, not the outside's tab")   -- (by design since 2.0.0-beta41, Shweep on the mockups: "work w/ B but make them full buttons", "framed buttons all the way around": inside, Classic's tabs are framed buttons of the tab art, with a rail over the row)
	-- (by design since 2.0.0-beta27: the slim tab, with icons too, so a change of Tab Type leaves the tools as they are)
	check(V.tabAdd:IsShown() and V.tabAdd:GetWidth() == FR.tool and V.tabAdd.framedOn and not (V.tabAdd.toolBg and V.tabAdd.toolBg:IsShown()), "and the plus on its framed button")   -- (by design since 2.0.0-beta41, Shweep on the mockups: "work w/ B but make them full buttons", "framed buttons all the way around": inside, Classic's tabs are framed buttons of the tab art, with a rail over the row)
	n:Set("tabBottom", "below"); settle(M)
	b = tab(V, "Gear")
	check(b.tabLook == "art" and b.tabArt:IsShown() and not (b.tabChip and b.tabChip:IsShown()) and not b.tabFramed:IsShown() and V.tabs:GetHeight() == 46, "icons below: the Professions art again")   -- (by design since 2.0.0-beta41: no chip had been made; the framed button put away)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. Classic's art: the tools on small tabs of it, and the left's mask
------------------------------------------------------------------------
do
	local n, M = boot("classic", { sheets = SHEETS, tabStyle = "icons" })
	local V = open(n, M)
	local info = ATLAS["common-sidetab"]
	local function small(btn, turn, mirrored)
		local t = btn.toolBg
		if not (t and t:IsShown()) then return "no small tab" end
		if t.texture ~= info.file or not near(t:GetWidth(), 27.5) or not near(t:GetHeight(), 30) then return "not the art at half size" end
		if not (t.points[1][1] == "CENTER" and t.points[1][2] == btn and t.layer == "BACKGROUND") then return "not behind the glyph, in the button's middle" end
		if not near(t.rotation, turn) then return "turned " .. tostring(t.rotation) end
		local l, r = info.leftTexCoord, info.rightTexCoord
		if mirrored then l, r = r, l end
		if not (near(t.texCoord[1], l) and near(t.texCoord[2], r)) then return "mirrored wrongly" end
		return "ok"
	end
	check(V.TAB_TOOL_ART.size == 28 and V.TAB_TOOL_ART.scale == 0.5 and V.tabAdd:GetWidth() == 28 and V.tabAdd:GetHeight() == 28, "in the art, a tool is 28 px on a tab of the art at half size")
	-- (by design since 2.0.0-beta5, Shweep on 2.0.0-beta4: "the + / > tab is floating in classic": in the art a tool's small tab stands against the window's edge, as the tabs do. The places in this block were 8 px down the bar and 8 px in from the strip's inner edge.)
	check(small(V.tabAdd, -math.pi / 2, false) == "ok" and at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,370,-0", "along the bottom: the plus on a small tab, turned as the tabs are: " .. small(V.tabAdd, -math.pi / 2, false))
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	check(V.tabEdit:IsShown() and small(V.tabEdit, -math.pi / 2, false) == "ok" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,402,-0", "the pencil beside it, on its own small tab: " .. at(V, V.tabEdit))
	local realWidth = V.tabs.GetWidth
	V.tabs.GetWidth = function() return 250 end
	V:UpdateTabs()
	check(V.tabMoreI:IsShown() and small(V.tabMoreI, -math.pi / 2, false) == "ok" and not V.tabAdd:IsShown() and ids(V) == "All Gear Consumables Cloth", "and the small more, when the tabs do not fit: " .. ids(V))
	V.tabs.GetWidth = realWidth
	-- on a side they stand one under the other (two do not fit across a 44 px strip)
	n:Set("tabPosition", "right"); settle(M)
	check(small(V.tabAdd, 0, false) == "ok" and small(V.tabEdit, 0, false) == "ok" and at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,0,-368" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,0,-398", "on the right: as the art is drawn, the pencil under the plus: " .. at(V, V.tabEdit))
	V.frame:SetHeight(314); V:UpdateTabs()
	-- 314 tall: 314 - 72 - 12 = 230 of strip; the more and the pencil take 30 each, which leaves 170: three tabs' room
	-- (counting only one of the two would leave room for four)
	check(ids(V) == "All Gear Cloth" and V.tabMoreI:IsShown() and at(V, V.tabMoreI) == "TOPLEFT,tabs,TOPLEFT,0,-138" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,0,-168", "a short window: the room both tools take is counted: " .. ids(V))
	V.frame:SetHeight(560); V:UpdateTabs()
	n:Set("tabPosition", "left"); settle(M)
	check(small(V.tabAdd, 0, true) == "ok", "on the left: mirrored with the tabs: " .. small(V.tabAdd, 0, true))
	-- the masks: as drawn on the right, turned with the art along the bottom, a half turn (its mirror) on the left
	local a = tab(V, "All").tabArt
	check(a.mask and near(a.mask.rotation, math.pi) and near(a.bg.rotation, 0) and near(a.bg.texCoord[1], info.rightTexCoord), "left: the art is mirrored and its mask given a half turn, so the icon is cut to the mirrored shape")
	n:Set("tabPosition", "right"); settle(M)
	a = tab(V, "All").tabArt
	check(near(a.mask.rotation, 0) and near(a.bg.texCoord[1], info.leftTexCoord), "right: both as drawn")
	n:Set("tabPosition", "bottom"); settle(M)
	a = tab(V, "All").tabArt
	check(near(a.mask.rotation, -math.pi / 2) and near(a.bg.rotation, -math.pi / 2), "bottom: both turned a quarter turn")
	-- names again, and Modern: no small tabs left behind
	n:Set("tabStyle", "text"); settle(M)
	-- (by design since 2.0.0-beta26: names along the bottom wear the Professions art too, so the plus and the pencil keep
	-- their small tabs; with names they were put away)
	check(V.tabAdd.toolBg:IsShown() and V.tabEdit.toolBg:IsShown() and tab(V, "All").tabLook == "artname", "names again: the names in the art, and the small tabs stay")
	n:Set("tabStyle", "icons"); n:Set("skin", "modern"); settle(M)
	check(not V.tabAdd.toolBg:IsShown() and V.tabAdd:GetWidth() == 20, "Modern: the bare 20 px plus")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The chooser's Search page: the Wowhead Icons button with its instructions
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS })
	local V = open(n, M)
	local K = n.IconPicker
	K:Open("All", V)
	local f = K.frame
	local function page(mode) for _, b in ipairs(f.modes) do if b.mode == mode then b:GetScript("OnClick")(b); settle(M) end end end
	check(not f.wowhead:IsShown() and not f.wowheadNote:IsShown(), skin .. ": Suggested: no button")
	page("search")
	check(K.SEARCH_HOW == "Know its name? Type a spell, or an item you've had.\n\nFound it on Wowhead? Paste the page's address in the box above with Ctrl+V. An icon's number works too." and f.empty.text == K.SEARCH_HOW and f.empty:IsShown(), skin .. ": the empty Search page's words")
	check(pt(V, f.empty.points[1]) == "CENTER,other,CENTER,0,34" and f.empty.points[1][2] == f.grid, skin .. ": a little above the grid's middle, to leave room under them")
	local w, note = f.wowhead, f.wowheadNote
	check(w:IsShown() and w.label.text == "Wowhead Icons" and w.points[1][1] == "TOP" and w.points[1][2] == f.empty and w.points[1][3] == "BOTTOM" and w.points[1][5] == -14, skin .. ": the button stands under the words about Wowhead")
	check(note:IsShown() and note.text == "Gives you a link to copy into your browser." and note.points[1][1] == "TOP" and note.points[1][2] == w and note.points[1][3] == "BOTTOM", skin .. ": and under it, what it gives")
	check(f.edit:GetWidth() == f:GetWidth() - 48, skin .. ": the search box has its row to itself")
	f.edit:SetText("zzzz"); K:Typing("zzzz"); settle(M, 40)
	check(not w:IsShown() and not note:IsShown() and f.empty.text == "Nothing found. Try another word, or paste an icon's number." and pt(V, f.empty.points[1]) == "CENTER,other,CENTER,0,0", skin .. ": something typed: no button, and what is said sits in the middle")
	f.edit:SetText(""); K:Typing(""); settle(M, 40)
	check(w:IsShown() and note:IsShown(), skin .. ": emptied: the button is back")
	page("all")
	check(not w:IsShown() and not note:IsShown(), skin .. ": another page: gone")
	f:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. The version and the changelog
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(toc:find("\n## Version: 2%.0%.0") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%.")), "the TOC version is 2.0.0's (the exact one is pinned in tests/run.lua)")
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the changelog's entry says "Settings > Style > Tabs >
	-- Along the Bottom"; it said "Settings > Style > Sheet Tabs > Along the Bottom")
	-- (by design since 2.0.0-beta16, Shweep: "also can we rename \"Along the bottom\"": the row is Bottom Tab Placement)
-- (by design since 2.0.0-beta18: the entry says "Settings > Tabs > Bottom Tab Placement"; it said "Settings > Style >
-- Tabs > Bottom Tab Placement")
-- (by design since 2.0.0-beta26: the row is Tab Placement, for every side, so the entry says "Settings > Tabs > Tab
-- Placement"; it said "Settings > Tabs > Bottom Tab Placement")
	-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": the entry is "Tabs outside or inside the
	-- window", for every edge; it was "Tabs below or inside the window: with your tabs along the bottom, ...")
	-- (by design since 2.0.0-beta32: Tab Placement is in the Tabs page's folded Placement and Collapsing, so the entry
	-- says "Tab Placement (Settings > Tabs > Placement and Collapsing)"; it said "Settings > Tabs > Tab Placement")
	check(flat:find("\n- Tabs outside or inside the window: Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding) puts your tabs outside the window or inside it, along the bottom or on either side, in either skin. Inside on a side, they stand in a sidebar beside your items. Inside the window in the Classic skin, each tab is a framed button in Classic's own style, with a slim strip of the window's edge between your tabs and your items.\n", 1, true), "New: tabs below or inside the window")   -- (by design since 2.0.0-beta39: the fold's new name; by design since 2.0.0-beta41: Classic's framed buttons inside)
	-- (by design since 2.0.0-beta10: the changelog's Currency Drawer line speaks of every window that opens beside the
	-- bags, the Disenchant Helper among them; it read "The Currency Drawer opens just past your tabs when they stand
	-- on its side of the window.")
	check(flat:find("\n- Windows that open beside your bags, like the Currency Drawer and the Disenchant Helper, open just past your tabs when they stand on that side.\n", 1, true), "Changed: the Currency Drawer, the other windows beside the bags, and the tabs")
	check(flat:find("set Tab Type to Icons", 1, true) and not flat:find("Tabs Show", 1, true), "the section says Tab Type, and Tabs Show nowhere")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no long line and no dashes in the section")
	local src = slurp("BagSmith/Frames/View.lua") .. slurp("BagSmith/Frames/Drawer.lua") .. slurp("BagSmith/Frames/IconPicker.lua")
	check(not src:find("\226\128\148") and not src:find("\226\128\147"), "no dashes in the files changed")
end
