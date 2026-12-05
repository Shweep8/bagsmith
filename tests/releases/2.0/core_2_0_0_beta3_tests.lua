-- ======== 2.0.0-beta3 (Shweep, 29 Nov: "slightly wide, and yes open on General. build") ========
-- The tabs themselves. (This beta's other two sets: core_2_0_0_beta3_chooser_tests.lua, the icon chooser's fixes, and
-- core_2_0_0_beta3_settings_tests.lua, the Settings pages.)
--   Icon tabs get a shape of their own (his question on beta2: "why don't our icon-based tabs look like the nice ones
--   from profession window?", and for Modern "can the shape be slightly rectangular ... slightly wide"). Modern:
--   BagSmith's own tab, 44 by 36, the icon filling it. Classic: the game's Professions side tab art at four fifths,
--   with the measures he read off his client (every piece 55 by 60 and centered, the icon 50 by 50 and 4 px toward the
--   window, cut to the mask; a 55 px button every 57).
--   Tab Position (his plan of 29 Nov): bottom, left or right, one choice for the bags, the bank and Global Inventory.
--   On a side the tabs are always icons and stand outside the window's edge: in Classic as the Professions window's do
--   (mirrored on the left; along the bottom the art is turned a quarter turn), in Modern on a slim shelf.
--   New saved setting: tabPosition.
-- The mock draws nothing: what is tested is what each piece is told (texture, size, anchor, mirror, turn). How it looks
-- in the game is Shweep's to see.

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
	n.version = "2.0.0-beta3"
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

------------------------------------------------------------------------
-- 1. What is saved: tabPosition
------------------------------------------------------------------------
do
	local n = boot("modern")
	check(n.db.tabPosition == "bottom" and n.db.tabStyle == "text", "a fresh profile: the tabs are along the bottom, with names")
	for _, bad in ipairs({ "top", "", 7, true, {}, "Left", "RIGHT" }) do
		local n2 = boot("modern", { tabPosition = bad })
		check(n2.db.tabPosition == "bottom" and (n2.errors or 0) == 0, "a tab position this version does not know (" .. tostring(bad) .. "): the bottom")
	end
	-- (by design since 2.0.0-beta4, Shweep on this beta: with names, "will we disable left and right ... and force it back to Bottom?": only icon tabs stand on a side;
	-- these load with icons on the tabs. Names with a side, which this beta allowed, is read in core_2_0_0_beta4_tests.lua)
	for _, good in ipairs({ "bottom", "left", "right" }) do
		local n2 = boot("modern", { tabPosition = good, tabStyle = "icons" })
		check(n2.db.tabPosition == good, good .. " loads as saved")
	end
	-- it is the profile's own, not part of what a character can keep for itself
	local found
	for _, part in ipairs(n.PROFILE_PARTS) do for _, k in ipairs(part.keys) do if k == "tabPosition" then found = part.key end end end
	check(found == nil, "where the tabs stand is the profile's (in no part a character keeps for itself)")
end

------------------------------------------------------------------------
-- 2. Names along the bottom: untouched
-- (by design since 2.0.0-beta26, Shweep: "use that with names if on left, right, or bottom": tabs with names are the
-- icon tabs' size and look, 36 tall in Modern on a bar of 38, the Professions art in Classic on a bar of 46. Where the
-- bar stands is unchanged. It was the word tabs' own, 20 tall on a bar of 22 in Modern, the game's tab art on 30 in
-- Classic.)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS })
	local V = open(n, M)
	local T = n.TabIcons
	check(T:On() == false and V.tabsSide == nil, skin .. ": names along the bottom: the tabs are not showing icons")
	if skin == "modern" then
		check(place(V, V.tabs) == "BOTTOMLEFT,12,40 / BOTTOMRIGHT,-12,40" and V.tabs:GetHeight() == 38, skin .. ": the bar is where it always was, inside the window above the footer: " .. place(V, V.tabs))
		check(pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,tabs,TOPRIGHT,0,4", skin .. ": and the list ends at it")
	else
		check(place(V, V.tabs) == "TOPLEFT,frame,BOTTOMLEFT,12,3 / TOPRIGHT,frame,BOTTOMRIGHT,-12,3" and V.tabs:GetHeight() == 46, skin .. ": the bar hangs below the window, as always: " .. place(V, V.tabs))
		check(pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,footer,TOPRIGHT,0,6", skin .. ": and the list ends at the footer")
	end
	local b = tab(V, "All")
	check(ids(V) == EIGHT and b.label.text == "All" and b.tabIcon == nil and not (b.tabArt and b.tabArt:IsShown()) and not b.classicOn and (skin == "modern" and b.tabLook == nil and b:GetHeight() == 36 or skin == "classic" and b.tabLook == "artname" and b:GetHeight() == 44), skin .. ": tabs with names, the size and look of the icon tabs")
	check(V.frame.clamp == nil and not (V.tabShelf and V.tabShelf:IsShown()) and not (V.tabMoreI and V.tabMoreI:IsShown()), skin .. ": nothing of the icon tabs is about")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Modern: the icon tab's own shape, along the bottom
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "icons" })
	local V = open(n, M)
	local T = n.TabIcons
	check(T:On() == true and V.TAB_ICON.w == 44 and V.TAB_ICON.h == 36 and V.TAB_ICON.gap == 4, "Modern's icon tab is 44 by 36, slightly wide, 4 px between two")
	check(place(V, V.tabs) == "BOTTOMLEFT,12,40 / BOTTOMRIGHT,-12,40" and V.tabs:GetHeight() == 38 and pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,tabs,TOPRIGHT,0,4", "the bar stays inside the window above the footer, 38 tall now, the list ending at it")
	local shape, spots = true, {}
	for i, b in ipairs(shownTabs(V)) do
		if b:GetWidth() ~= 44 or b:GetHeight() ~= 36 or b.label.text ~= "" or b.tabLook ~= "chip" then shape = false end
		spots[#spots + 1] = at(V, b)
	end
	check(shape and ids(V) == EIGHT, "every tab is that shape, with no words")
	check(spots[1] == "TOPLEFT,tabs,TOPLEFT,0,0" and spots[2] == "TOPLEFT,tabs,TOPLEFT,48,0" and spots[8] == "TOPLEFT,tabs,TOPLEFT,336,0", "one every 48 px from the bar's left end: " .. spots[2])
	-- the icon fills the tab, a sliver trimmed top and bottom so it is not squashed
	local b = tab(V, "Gear")
	local t = b.tabIcon
	check(t == b.tabChip and t.texture == 132686 and t:IsShown() and pt(V, t.points[1]) == "TOPLEFT,other,TOPLEFT,2,-2" and t.points[1][2] == b and pt(V, t.points[2]) == "BOTTOMRIGHT,other,BOTTOMRIGHT,-2,2", "the icon fills its tab, 2 px inside the edge")
	local c = t.texCoord
	check(c and near(c[1], 0.07) and near(c[2], 0.93) and near(c[3], 0.5 - 0.43 * 32 / 40) and near(c[4], 0.5 + 0.43 * 32 / 40), "all of its width is shown and the middle four fifths of its height: it keeps its proportions in a tab that is not square")
	-- the open one in the accent, the others a touch quieter, full when pointed at
	local open_, other = tab(V, "All"), tab(V, "Gear")
	check(open_.active and open_.tabChip.color[1] == 1 and not other.active and other.tabChip.color[1] == 0.82, "the open tab's icon at full strength, the others at 0.82 (not dimmed, as they were in beta2)")
	other:GetScript("OnEnter")(other)
	check(other.tabChip.color[1] == 1, "pointed at: full strength")
	other:GetScript("OnLeave")(other)
	check(other.tabChip.color[1] == 0.82, "and quiet again")
	-- the plus after the last tab, in the middle of the bar's height; the pencil beside it on a sheet of your own
	check(V.tabAdd:IsShown() and at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,386,-8" and V.tabAdd:GetWidth() == 20 and not V.tabEdit:IsShown() and not V.tabMoreI:IsShown() and not V.tabMore:IsShown(), "the plus after the last tab, level with the tabs' middle: " .. at(V, V.tabAdd))
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	check(V.st.sheet == "Cloth" and V.tabEdit:IsShown() and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,410,-8", "a sheet of your own open: the pencil after the plus")
	-- a narrow bar: the tabs that do not fit fold away behind a small "more", the open one stays
	local realWidth = V.tabs.GetWidth
	V.tabs.GetWidth = function() return 240 end
	V:UpdateTabs()
	check(ids(V) == "All Gear Consumables Cloth" and V.tabMoreI:IsShown() and not V.tabAdd:IsShown() and V.tabEdit:IsShown() and at(V, V.tabMoreI) == "TOPLEFT,tabs,TOPLEFT,194,-8", "240 px of bar: three tabs and the open one, then the small more: " .. ids(V))
	check(table.concat(V.tabFolded, " ") == "TradeGoods Quest Junk Bank", "the rest are folded, in their order")
	V.tabMoreI:GetScript("OnClick")(V.tabMoreI)
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the menu's last line is New Tab...; it was New Sheet...)
	check(menu(n) == "Trade Goods | Quest | Junk | Bank | New Tab...", "the small more opens the same menu as the more tab: " .. menu(n))
	n.menuFrame:Hide()
	-- the fold is worked out with the icon tabs' own gap and the small more's size, not the word tabs': at 332 px five
	-- icon tabs fit beside the more and the pencil (six of the word tabs' spacing would)
	V.tabs.GetWidth = function() return 332 end
	V:UpdateTabs()
	check(ids(V) == "All Gear Consumables TradeGoods Cloth" and table.concat(V.tabFolded, " ") == "Quest Junk Bank" and at(V, V.tabMoreI) == "TOPLEFT,tabs,TOPLEFT,242,-8", "332 px of bar: four tabs and the open one: " .. ids(V))
	V.tabs.GetWidth = realWidth
	-- names again: the tabs for words, exactly as before
	n:Set("tabStyle", "text"); settle(M)
	local back = tab(V, "Gear")
	-- (by design since 2.0.0-beta26: names are the icon tabs' size, so the tab stays 36 tall on a bar of 38 and the plus
	-- sits in the row as the icon tabs' does; it was 20 on 22, the plus at the top. The small more is the named tabs'
	-- too now, put away here only because all eight fit.)
	check(back.label.text == "Gear" and back:GetHeight() == 36 and back.tabIcon == nil and not back.tabChip:IsShown() and V.tabs:GetHeight() == 38 and at(V, V.tabAdd):find("^TOPLEFT,tabs,TOPLEFT,%d+,%-8$") ~= nil, "names again: the tabs, the bar's height and the plus, in the icon tabs' size")
	check(not V.tabMoreI:IsShown(), "and the small more is put away while every tab fits")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Modern: tabs on a side, on a shelf
------------------------------------------------------------------------
for _, side in ipairs({ "left", "right" }) do
	-- (by design since 2.0.0-beta4, Shweep on this beta: with names, "will we disable left and right ... and force it back to Bottom?": only icon tabs stand on a side;
	-- this block starts with icons chosen. It began with names and held that a side made them icons all the same.)
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "icons" })
	local V = open(n, M)
	local T = n.TabIcons
	n:Set("tabPosition", side); settle(M)
	check(V.TabSide() == side and V.tabsSide == side and T:On() == true and n.db.tabStyle == "icons", side .. ": icon tabs stand on the side chosen")
	if side == "left" then
		check(place(V, V.tabs) == "TOPRIGHT,frame,TOPLEFT,1,-42 / BOTTOMRIGHT,frame,BOTTOMLEFT,1,12", side .. ": the strip stands outside the window's left edge, from under the title down: " .. place(V, V.tabs))
		check(V.frame.clamp and V.frame.clamp[1] == -51 and V.frame.clamp[2] == 0 and V.frame.clamp[3] == 0 and V.frame.clamp[4] == 0, side .. ": the window keeps 51 px more of the screen on its left, so the strip stays on it")
	else
		check(place(V, V.tabs) == "TOPLEFT,frame,TOPRIGHT,-1,-42 / BOTTOMLEFT,frame,BOTTOMRIGHT,-1,12", side .. ": the strip stands outside the window's right edge: " .. place(V, V.tabs))
		check(V.frame.clamp and V.frame.clamp[1] == 0 and V.frame.clamp[2] == 51, side .. ": the window keeps 51 px more of the screen on its right")
	end
	check(V.tabs:GetWidth() == 52, side .. ": 52 wide: a tab and 4 px each side")
	check(pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4", side .. ": the list runs down to the footer, the tabs being outside")
	local shape, spots = true, {}
	for _, b in ipairs(shownTabs(V)) do
		if b:GetWidth() ~= 44 or b:GetHeight() ~= 36 or b.tabLook ~= "chip" or b.label.text ~= "" or b.tip ~= (n.TAB_LABEL[b.sheet] or b.sheet) then shape = false end
		spots[#spots + 1] = at(V, b)
	end
	check(shape and ids(V) == EIGHT, side .. ": the same tabs, 44 by 36, each with its name as its tooltip")
	check(spots[1] == "TOPLEFT,tabs,TOPLEFT,4,-4" and spots[2] == "TOPLEFT,tabs,TOPLEFT,4,-44" and spots[8] == "TOPLEFT,tabs,TOPLEFT,4,-284", side .. ": one under the other, 40 apart: " .. spots[2])
	check(V.tabAdd:IsShown() and at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,16,-324" and not V.tabEdit:IsShown(), side .. ": the plus under the last tab, in the middle of the strip: " .. at(V, V.tabAdd))
	local sh = V.tabShelf
	-- (by design since 2.0.0-beta4: the shelf is placed by its top left corner and given a size, so it can also lie
	-- under the window; it was hung from the strip's two top corners. Same place, same size.)
	check(sh and sh:IsShown() and sh:GetHeight() == 348 and sh:GetWidth() == 52 and pt(V, sh.points[1]) == "TOPLEFT,tabs,TOPLEFT,0,0", side .. ": the shelf they stand on, as long as what it holds (" .. tostring(sh and sh:GetHeight()) .. ")")
	-- a sheet of your own open: plus and pencil side by side
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	check(at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,4,-324" and V.tabEdit:IsShown() and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,28,-324", side .. ": with the pencil: the two side by side, centered")
	-- a short window: what does not fit folds, the open tab stays, the small more points down
	V.frame:SetHeight(300); V:UpdateTabs()
	check(ids(V) == "All Gear Consumables TradeGoods Cloth" and table.concat(V.tabFolded, " ") == "Quest Junk Bank" and V.tabMoreI:IsShown() and not V.tabAdd:IsShown() and V.tabMoreI.tex.texture:find("ui%-chev%-down") ~= nil,
		side .. ": a window 300 tall: four tabs and the open one, the rest behind a small more: " .. ids(V))
	check(at(V, V.tabMoreI) == "TOPLEFT,tabs,TOPLEFT,4,-204" and at(V, V.tabEdit) == "TOPLEFT,tabs,TOPLEFT,28,-204" and V.tabShelf:GetHeight() == 228, side .. ": more and pencil under them, the shelf shorter")
	V.frame:SetHeight(560); V:UpdateTabs()
	check(ids(V) == EIGHT, side .. ": tall again: all of them")
	-- a right-click still offers the icon
	local g = tab(V, "Gear"); g:GetScript("OnMouseUp")(g, "RightButton")
	check(menu(n) == "Gear | Choose Icon...", side .. ": right-click a side tab: " .. menu(n))
	n.menuFrame:Hide()
	-- back to the bottom: everything as it was
	n:Set("tabPosition", "bottom"); settle(M)
	-- (by design since 2.0.0-beta4: the block has icons chosen, so back along the bottom the tabs are icon tabs, the
	-- bar 38 tall; it had names there, 22 tall)
	check(V.tabsSide == nil and T:On() == true and place(V, V.tabs) == "BOTTOMLEFT,12,40 / BOTTOMRIGHT,-12,40" and V.tabs:GetWidth() == 600 and V.tabs:GetHeight() == 38 and not V.tabShelf:IsShown()
		and pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,tabs,TOPRIGHT,0,4" and tab(V, "Gear").tabLook == "chip", side .. ": back along the bottom: the bar, the list, the icon tabs, and no shelf")
	check(V.frame.clamp[1] == 0 and V.frame.clamp[2] == 0, side .. ": and the window's hold on the screen as before")
	-- the tab pass itself moves the list's end; it does not wait for the window's next redraw
	n.db.tabPosition = side; V:UpdateTabs()
	check(pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4", side .. ": the tab pass alone: the list ends at the footer")
	n.db.tabPosition = "bottom"; V:UpdateTabs()
	check(pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,tabs,TOPRIGHT,0,4", side .. ": and at the tabs again")
	check((n.errors or 0) == 0, side .. ": no errors")
end

------------------------------------------------------------------------
-- 5. Classic: the Professions tab art, along the bottom, on the right, on the left
------------------------------------------------------------------------
do
	local n, M = boot("classic", { sheets = SHEETS, tabStyle = "icons" })
	local V = open(n, M)
	local A = V.TAB_ART
	check(A.out == 44 and A.along == 44 and A.gap == 2 and A.scale == 0.8 and A.icon == 50 and A.iconShift == 4 and A.bg == "common-sidetab" and A.mask == "common-sidetab-mask" and A.sel == "common-sidetab-selected" and A.hov == "common-sidetab-hover",
		"the art's measures: the game's own (a 55 px button every 57, the icon 50 and 4 px toward the window) at four fifths")
	local function art(b, turn, ix, iy, mirrored)
		local a = b.tabArt
		if not (a and a:IsShown() and b.tabLook == "art" and not b.classicOn) then return "not wearing the art" end
		for _, key in ipairs({ "bg", "sel", "hov" }) do
			local t, info = a[key], ATLAS[A[key]]
			if t.texture ~= info.file then return key .. ": not the atlas's file" end
			if not (near(t:GetWidth(), 44) and near(t:GetHeight(), 48)) then return key .. ": not 44 by 48" end
			if not (t.points[1][1] == "CENTER" and t.points[1][2] == a and t.points[1][4] == 0 and t.points[1][5] == 0) then return key .. ": not centered on the tab" end
			if not near(t.rotation, turn) then return key .. ": turned " .. tostring(t.rotation) end
			local l, r = info.leftTexCoord, info.rightTexCoord
			if mirrored then l, r = r, l end
			local c = t.texCoord
			if not (c and near(c[1], l) and near(c[2], r) and near(c[3], info.topTexCoord) and near(c[4], info.bottomTexCoord)) then return key .. ": wrong part of the file, or not mirrored as it should be" end
		end
		-- (by design since 2.0.0-beta4, Shweep on this beta: on the left "the icon being over the tab's frame": the
		-- left's mask is given a half turn, its mirror; it was left as drawn for the right)
		local maskTurn = mirrored and turn + math.pi or turn
		if not (a.mask and a.mask.atlas == "common-sidetab-mask" and near(a.mask:GetWidth(), 44) and near(a.mask:GetHeight(), 48) and near(a.mask.rotation, maskTurn) and a.icon.mask == a.mask) then return "the mask is not the game's, sized and turned like the art, on the icon" end
		local i = a.icon
		if not (i.texture == b.tabIconID and near(i:GetWidth(), 40) and near(i:GetHeight(), 40) and i.rotation == nil) then return "the icon is not 40 by 40 and upright" end
		if not (i.points[1][1] == "CENTER" and i.points[1][2] == a and i.points[1][4] == ix and i.points[1][5] == iy) then return "the icon sits at " .. tostring(i.points[1][4]) .. "," .. tostring(i.points[1][5]) end
		return "ok"
	end
	-- along the bottom: turned a quarter turn clockwise, the icon upright and a little up, toward the window
	check(place(V, V.tabs) == "TOPLEFT,frame,BOTTOMLEFT,12,3 / TOPRIGHT,frame,BOTTOMRIGHT,-12,3" and V.tabs:GetHeight() == 46 and pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,footer,TOPRIGHT,0,6", "Classic, bottom: the bar hangs below the window as always, 46 tall")
	local spots, all = {}, "ok"
	for _, b in ipairs(shownTabs(V)) do
		spots[#spots + 1] = at(V, b)
		if b:GetWidth() ~= 44 or b:GetHeight() ~= 44 then all = "a tab is not 44 by 44" end
		local r = art(b, -math.pi / 2, 0, 3, false)
		if r ~= "ok" then all = b.sheet .. ": " .. r end
	end
	check(all == "ok" and ids(V) == EIGHT, "Classic, bottom: every tab wears the Professions art, turned so its flat edge meets the window, the icon inside it: " .. all)
	check(spots[1] == "TOPLEFT,tabs,TOPLEFT,0,0" and spots[2] == "TOPLEFT,tabs,TOPLEFT,46,0", "one every 46 px (the game's 57 at four fifths): " .. spots[2])
	-- the open tab wears the game's selected piece; a tab pointed at, its hover piece; the button's own colors are gone
	local open_, other = tab(V, "All"), tab(V, "Gear")
	check(open_.tabArt.sel:IsShown() and not open_.tabArt.hov:IsShown() and not other.tabArt.sel:IsShown() and not other.tabArt.hov:IsShown(), "the open tab wears the selected piece, and only it")
	other:GetScript("OnEnter")(other)
	check(other.tabArt.hov:IsShown() and not other.tabArt.sel:IsShown() and other.tabArt.icon.color[1] == 1, "a tab pointed at wears the hover piece")
	other:GetScript("OnLeave")(other)
	check(not other.tabArt.hov:IsShown() and other.tabArt.icon.color[1] == 0.9, "and loses it again")
	check(other.tabArt.hov.blend == "ADD", "(the hover piece is added to what is under it, as a glow)")
	open_:GetScript("OnEnter")(open_)
	check(open_.tabArt.sel:IsShown() and not open_.tabArt.hov:IsShown(), "the open tab pointed at keeps its selected piece and takes no hover piece")
	open_:GetScript("OnLeave")(open_)
	-- (by design since 2.0.0-beta4, Shweep on this beta: the plus "on a small tab of the same art ... YES": it is 28 px
	-- on a small tab now, so it sits 8 px down the bar; it was a bare 20 px plus, 12 px down)
	-- (by design since 2.0.0-beta5, Shweep on 2.0.0-beta4: "the + / > tab is floating in classic": in the art a tool's small tab stands against the window's edge, as the tabs do: at the bar's top; it was 8 px down)
	check(V.tabAdd:IsShown() and at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,370,-0" and V.tabAdd:GetWidth() == 28 and not (V.tabAddTab and V.tabAddTab:IsShown()), "the small plus after the last tab; the tab-shaped plus for words is put away: " .. at(V, V.tabAdd))
	other:GetScript("OnClick")(other); settle(M)
	check(V.st.sheet == "Gear" and tab(V, "Gear").tabArt.sel:IsShown() and not tab(V, "All").tabArt.sel:IsShown(), "clicking one opens its sheet and moves the selected piece")
	-- on the right: as the art is drawn
	n:Set("tabPosition", "right"); settle(M)
	check(place(V, V.tabs) == "TOPLEFT,frame,TOPRIGHT,-2,-72 / BOTTOMLEFT,frame,BOTTOMRIGHT,-2,12" and V.tabs:GetWidth() == 44 and V.frame.clamp[2] == 42 and V.frame.clamp[1] == 0, "Classic, right: the strip outside the window's right edge, under the title: " .. place(V, V.tabs))
	spots, all = {}, "ok"
	for _, b in ipairs(shownTabs(V)) do
		spots[#spots + 1] = at(V, b)
		if b:GetWidth() ~= 44 or b:GetHeight() ~= 44 then all = "a tab is not 44 by 44" end
		local r = art(b, 0, -3, 0, false)
		if r ~= "ok" then all = b.sheet .. ": " .. r end
	end
	check(all == "ok", "Classic, right: the art as the game draws it, the icon a little toward the window: " .. all)
	check(spots[1] == "TOPLEFT,tabs,TOPLEFT,0,-0" and spots[2] == "TOPLEFT,tabs,TOPLEFT,0,-46" and at(V, V.tabAdd) == "TOPLEFT,tabs,TOPLEFT,0,-368", "one under the other every 46, the plus under the last: " .. spots[2])   -- (by design since 2.0.0-beta5, Shweep on 2.0.0-beta4: "the + / > tab is floating in classic": in the art a tool's small tab stands against the window's edge, as the tabs do: at the strip's inner edge; it was 8 px in)   -- (by design since 2.0.0-beta4: the plus is 28 px on its small tab, so 8 px in; it was 20 px, 12 in)
	check(not (V.tabShelf and V.tabShelf:IsShown()), "no shelf in Classic: the art is the tab")
	-- on the left: mirrored
	n:Set("tabPosition", "left"); settle(M)
	check(place(V, V.tabs) == "TOPRIGHT,frame,TOPLEFT,2,-72 / BOTTOMRIGHT,frame,BOTTOMLEFT,2,12" and V.frame.clamp[1] == -42 and V.frame.clamp[2] == 0, "Classic, left: the strip outside the window's left edge, under the portrait: " .. place(V, V.tabs))
	all = "ok"
	for _, b in ipairs(shownTabs(V)) do local r = art(b, 0, 3, 0, true); if r ~= "ok" then all = b.sheet .. ": " .. r end end
	check(all == "ok", "Classic, left: the art mirrored, the icon toward the window on that side: " .. all)
	-- names along the bottom again: the game's tab art for words is back
	n:Set("tabPosition", "bottom"); n:Set("tabStyle", "text"); settle(M)
	local b = tab(V, "Gear")
	-- (by design since 2.0.0-beta26: names along the bottom wear the Professions art too, cut in three to fit the name,
	-- 44 tall on a bar of 46, with the small plus; it was the game's tab art for a word, 28 on 30, and a tab-shaped plus)
	check(not b.classicOn and not (b.classic and b.classic:IsShown()) and b.tabLook == "artname" and not b.tabArt:IsShown() and b.tabIcon == nil and b.label.text == "Gear" and b:GetHeight() == 44 and V.tabs:GetHeight() == 46 and not (V.tabAddTab and V.tabAddTab:IsShown()) and V.tabAdd:IsShown(),
		"names again: each tab in the Professions art, cut to fit its name, the small plus")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a client without masks, or without the atlas table, or with one that errors: the art as far as it can be drawn
	local n, M = boot("classic", { tabStyle = "icons", tabPosition = "right" })
	local V = open(n, M)
	local a = tab(V, "All").tabArt
	check(a.mask ~= nil, "(this client has masks)")
	local n2, M2 = boot("classic", { tabStyle = "icons", tabPosition = "right" }, { noAtlasInfo = true })
	local V2 = open(n2, M2)
	local a2 = tab(V2, "All").tabArt
	check(a2.bg.atlas == "common-sidetab" and a2.bg.texture == nil and near(a2.bg:GetWidth(), 44) and near(a2.bg:GetHeight(), 48) and (n2.errors or 0) == 0, "a client whose atlas table does not know the art: it is set by its atlas name, at the size his client gave")
	local n3, M3 = boot("classic", { tabStyle = "icons", tabPosition = "left" }, { atlasError = true })
	local V3 = open(n3, M3)
	check(tab(V3, "All").tabArt.bg.atlas == "common-sidetab" and (n3.errors or 0) == 0, "an atlas table that errors for it: the same, and no error of BagSmith's")
	local n4, M4 = boot("classic", { tabStyle = "icons" }, { noRotation = true })
	local V4 = open(n4, M4)
	check(tab(V4, "All").tabArt.bg.rotation == nil and (n4.errors or 0) == 0, "a client that cannot turn a texture: no error (the art is then not turned)")
end

------------------------------------------------------------------------
-- 6. The look changed while the tabs are on a side, and the bank and Global Inventory
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS, tabPosition = "left", tabStyle = "icons" })   -- (by design since 2.0.0-beta4: with icons chosen, as a side needs)
	local V = open(n, M)
	check(V.tabsSide == "left" and tab(V, "All").tabLook == "chip" and V.tabShelf:IsShown(), "Modern, left, from the start")
	n:Set("skin", "classic"); settle(M)
	local b = tab(V, "All")
	check(place(V, V.tabs) == "TOPRIGHT,frame,TOPLEFT,2,-72 / BOTTOMRIGHT,frame,BOTTOMLEFT,2,12" and b.tabLook == "art" and b.tabArt:IsShown() and not b.tabChip:IsShown() and not b.classicOn and not V.tabShelf:IsShown() and V.tabs:GetWidth() == 44,
		"to Classic: the strip under the portrait, the tabs in the Professions art, no shelf")
	-- the trap: Classic remembers where Modern's pieces were, to put them back. The tabs were on a side then.
	n:Set("tabPosition", "bottom"); settle(M)
	n:Set("skin", "modern"); settle(M)
	check(place(V, V.tabs) == "BOTTOMLEFT,12,40 / BOTTOMRIGHT,-12,40" and V.tabsSide == nil and tab(V, "All").tabLook == "chip" and pt(V, V.scroll.points[2]) == "BOTTOMRIGHT,tabs,TOPRIGHT,0,4",
		"moved to the bottom in Classic, then to Modern: the bar is along the bottom, not where Modern last had it: " .. place(V, V.tabs))
	n:Set("tabPosition", "right"); settle(M)
	b = tab(V, "All")
	check(place(V, V.tabs) == "TOPLEFT,frame,TOPRIGHT,-1,-42 / BOTTOMLEFT,frame,BOTTOMRIGHT,-1,12" and b.tabLook == "chip" and b.tabChip:IsShown() and not b.tabArt:IsShown() and V.tabShelf:IsShown(), "and to the right in Modern: the shelf, the chips")
	-- the bank and Global Inventory stand the same way
	M.bags[-1] = {}; M.sizes[-1] = 28
	M.put(-1, 1, { id = 25, name = "Linen Cloth", q = 1, count = 9, class = 7, subclass = 5, price = 13 })
	M.fire("BANKFRAME_OPENED"); settle(M)
	local B = n.Window.bank
	check(B and B.tabsSide == "right" and B.tabs.points[1][1] == "TOPLEFT" and B.tabs.points[1][2] == B.frame and B.tabs.points[1][3] == "TOPRIGHT" and tab(B, "All") and tab(B, "All").tabLook == "chip" and tab(B, "All").tabIconID == 133652,
		"the bank's tabs stand on its right too")
	V:SetGlobal(true); settle(M)
	check(V.tabsSide == "right" and tab(V, "Bank") and tab(V, "Bank").tabIconID == 901746 and not V.tabAdd:IsShown(), "and Global Inventory's, with no plus (its tabs are BagSmith's own)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The Currency Drawer and the tabs' side
------------------------------------------------------------------------
do
	-- (by design since 2.0.0-beta4, Shweep on this beta: "currency can open on same side as tabs just past them": the
	-- drawer keeps the side it is set to and opens just past the tabs standing there. In this beta it moved to the
	-- other side, and stood past the tabs only when that side had no room on the screen.)
	local n, M = boot("modern", { side = "left", tabPosition = "left", tabStyle = "icons" })
	local V = open(n, M)
	local D = n.Drawer
	D:Show(); settle(M)
	local f = D.frame
	check(D.side == "left" and D.beyond == 52 and f.points[1][1] == "TOPRIGHT" and f.points[1][3] == "TOPLEFT" and f.points[1][4] == -56, "the drawer is set to the left, where the tabs stand: it opens on the left, just past them (52 px further out)")
	n:Set("tabPosition", "right"); settle(M); D:Position()
	check(D.side == "left" and D.beyond == 0 and f.points[1][1] == "TOPRIGHT" and f.points[1][4] == -4, "tabs to the right: the drawer against the window on its own side")
	n:Set("side", "right"); settle(M); D:Position()
	check(D.side == "right" and D.beyond == 52 and f.points[1][1] == "TOPLEFT" and f.points[1][3] == "TOPRIGHT" and f.points[1][4] == 56, "drawer set to the right, tabs on the right: on the right, past them")
	-- the screen's edge still turns it round, and counts the tabs: room for the drawer alone, not for it past the tabs
	local realRight = V.frame.GetRight
	V.frame.GetRight = function() return 1920 - f:GetWidth() - 20 end
	D:Position()
	check(D.side == "left" and D.beyond == 0 and f.points[1][1] == "TOPRIGHT" and f.points[1][4] == -4, "20 px to spare on the right, less than the tabs take: the drawer opens on the left")
	n:Set("tabPosition", "bottom"); settle(M); D:Position()
	check(D.side == "right" and D.beyond == 0 and f.points[1][4] == 4, "with the tabs along the bottom there is room on the right: there, against the window")
	V.frame.GetRight = realRight
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. Settings > Style > Sheet Tabs: Tab Position
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- (by design since 2.0.0-beta4: the block starts with icons chosen, since Left and Right need them; the row above
	-- is named Tab Type; and Tab Position has no line about the Currency Drawer, which no longer changes sides. Names
	-- with the cards greyed is read in core_2_0_0_beta4_tests.lua.)
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "icons" })
	local V = open(n, M)
	local P = n.SettingsPanel
	-- (by design since 2.0.0-beta18, Shweep: the tab rows "to the primary setting page for Tabs and put it at top of that page
	-- as the primary settings": they are on Settings > Tabs, on its plain card, so no card is unfolded and no card's line
	-- says what they are set to; the rows themselves say it. Below, the card's lines are left out of the checks.)
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local function more(title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
	local function row(key) for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == key then return w end end end
	local function card(key, value) local r = row(key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
	local function press(w) w:GetScript("OnClick")(w); settle(M) end
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the card Sheet Tabs is named Tabs, here and in the
	-- four checks below that find it by its name)
	check(more("Tabs") == nil and row("tabPosition") ~= nil and row("tabStyle") ~= nil, skin .. ": the Tabs page shows Tab Type and Tab Position at once, on its plain card")
	local show, pos = row("tabStyle"), row("tabPosition")
	local cards = {}
	for _, c in ipairs(pos and pos.cards or {}) do if c:IsShown() then cards[#cards + 1] = c.label.text .. (c.active and "*" or "") .. ":" .. tostring(c.drawn and c.drawn > 20) end end
	check(pos and pos.text.text == "Tab Position" and table.concat(cards, "|") == "Bottom*:true|Left:true|Right:true", skin .. ": Tab Position, three picture cards, each with a drawing, Bottom the one in use: " .. table.concat(cards, "|"))
	check(not pos.help:IsShown() or (pos.help.text or "") == "", skin .. ": with icons chosen it needs no line under it")
	check(show and show.text.text == "Tab Type" and show.points[1][5] > pos.points[1][5], skin .. ": under Tab Type")
	press(card("tabPosition", "left"))
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the card Sheet Tabs is named Tabs)
	check(n.db.tabPosition == "left" and V.tabsSide == "left" and card("tabPosition", "left").active and not card("tabPosition", "bottom").active,
		skin .. ": Left: saved, the open window's tabs move at once, and the row says so")
	press(card("tabPosition", "right"))
	check(n.db.tabPosition == "right" and V.tabsSide == "right" and card("tabPosition", "right").active, skin .. ": Right")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the card Sheet Tabs is named Tabs)
	press(card("tabPosition", "bottom"))
	check(n.db.tabPosition == "bottom" and V.tabsSide == nil and card("tabPosition", "bottom").active and V.tabButtons[1].label.text == "", skin .. ": Bottom: back")   -- (by design since 2.0.0-beta10: sheets are called tabs, so the card Sheet Tabs is named Tabs)
	-- found by search from another page
	P:ShowPage("general"); settle(M)
	P:SetQuery("tab position"); settle(M)
	check(row("tabPosition") ~= nil, skin .. ": search finds Tab Position")
	P:SetQuery(""); settle(M)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the three drawings: a window with its tabs below it, left of it, right of it
	local n, M = boot("modern")
	local pics = n.SettingsPanel.PICTURES.tabPosition
	local function where(spec)
		local win, tabPiece
		for _, r in ipairs(spec) do
			if r[5] == "panel" and not win then win = r end
			if r[5] == "accentfill" then tabPiece = r end
			if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 then return "outside the field" end
		end
		if not (win and tabPiece) then return "no window or no tab" end
		if tabPiece[2] >= win[2] + win[4] then return "below" end
		if tabPiece[1] + tabPiece[3] <= win[1] then return "left" end
		if tabPiece[1] >= win[1] + win[3] then return "right" end
		return "inside"
	end
	-- (by design since 2.0.0-beta26: the bottom's drawing follows Tab Placement, below the window or inside it, so it is
	-- asked for each; it always drew them below)
	check(pics and where(pics.bottom({ tabBottom = "below" })) == "below" and where(pics.bottom({ tabBottom = "inside" })) == "inside" and where(pics.left()) == "left" and where(pics.right()) == "right", "Tab Position's drawings: the tabs below the window (or inside it, as placed), to its left, to its right")
end

------------------------------------------------------------------------
-- 9. The version, the files, the changelog
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(toc:find("\n## Version: 2%.0%.0") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%.")), "the TOC version is 2.0.0's (the exact one is pinned in tests/run.lua)")
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta4: a side needs icons on the tabs, and the entry says so; it said the tabs show icons there)
	-- (by design since 2.0.0-beta10: sheets are called tabs, so the changelog's entry says "Settings > Style > Tabs >
	-- Tab Position"; it said "Settings > Style > Sheet Tabs > Tab Position")
-- (by design since 2.0.0-beta18: the entry says "Settings > Tabs > Tab Position"; it said "Settings > Style > Tabs > Tab
-- Position")
-- (by design since 2.0.0-beta26: names stand on a side too, so the entry says "with names, icons or both"; it began
-- "with icons on your tabs")
-- (by design since 2.0.0-beta28: tabs inside the window on a side are BagSmith's own, so the entry says "Outside the
-- window in the Classic skin, they look like..."; it said "In the Classic skin they look like...")
	check(flat:find("\n- Tabs on the left or right: Settings > Tabs > Tab Position moves the tabs of your bags, bank and Global Inventory to the window's left or right edge, with names, icons or both. Outside the window in the Classic skin, they look like the Professions window's tabs.\n", 1, true), "New: tabs on the left or right")
	-- (by design since 2.0.0-beta4: the drawer opens past the tabs on its own side, and the entry says so)
	-- (by design since 2.0.0-beta10: the changelog's Currency Drawer line speaks of every window that opens beside the
	-- bags, the Disenchant Helper among them; it read "The Currency Drawer opens just past your tabs when they stand
	-- on its side of the window.")
	check(flat:find("\n- Windows that open beside your bags, like the Currency Drawer and the Disenchant Helper, open just past your tabs when they stand on that side.\n", 1, true), "Changed: the Currency Drawer, the other windows beside the bags, and the tabs")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no long line and no dashes in the section")
	local src = slurp("BagSmith/Frames/View.lua") .. slurp("BagSmith/Frames/Drawer.lua")
	check(not src:find("\226\128\148") and not src:find("\226\128\147"), "no dashes in the two files changed for the tabs")
end
