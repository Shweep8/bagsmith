-- ======== 2.0.0-beta29 (Shweep, 2 Dec: "3. build") ========
-- His look at beta28 in the game: "scroll bar issues w/ right side in both themes / collapsing graphic looks terrible,
-- is not always centered on it's edge, looks modern in classic and doesn't meld into the frame well at all in either -
-- this is not how I showed it ideally looking". What came of it, with his answers on the plan:
--   The list check: a list left hanging from the tab bar is placed again with the sidebar too, and with tabs folded or
--     hidden away (in Modern with the sidebar on the right, after a change of skin, the list hung from the sidebar's
--     top: no height, nothing drawn, its scrollbar on the sidebar's corner).
--   The scrollbar beside a sidebar on the right: its lane is wider, so the bar is as far from the divider as it is from
--     the window's edge with the sidebar on the left (it stood against the divider; Classic's arrows reached it).
--   The handle, drawn to his mockup: the window's own edge bends into a six-sided tab with a solid arrow inside, in each
--     skin's own edge (new art files: a restart after updating), Classic's above the frame's art; centered on the
--     edge's line, half way along it. Open, it bends into the window and points at the tabs; folded, it bends out and
--     points back. Along the bottom, in the middle ("no way to be middle for bottom?"), the tab bar running the whole
--     width again; the footer 4 px higher while it is there ("couldn't we also add a handful of pixels to help w/ that
--     collapse handle"); on a side, the list and its column headers 2 px further from that edge ("can even be 1 or 2
--     px more").
--   The bank's Clean Up from 1.12.4, folded into 2.0: the bank window's broom, and at the bank Clean Up sorts the bags
--     and the bank together from either window.
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function open(n, M)
	ToggleAllBags(); settle(M)
	local V = n.Window.main
	V.frame.SetClampRectInsets = function(self, l, r, t, b) self.clamp = { l, r, t, b } end   -- (the mock's frames have none)
	V:UpdateTabs()
	return V
end
local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.0001 end
local function pointOf(f, name) for _, p in ipairs(f.points or {}) do if p[1] == name then return p end end end
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }
local PAD, BAR = 12, 22

------------------------------------------------------------------------
-- 1. The list placed again when it hangs from a bar it no longer ends at
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, case in ipairs({ "sidebar right", "sidebar left", "folded", "hidden in Travel Mode" }) do
		local prof = { sheets = SHEETS, tabStyle = "text", tabPosition = "right", tabBottom = "inside" }
		if case == "sidebar left" then prof.tabPosition = "left" end
		if case == "folded" then prof.tabBottom = "below"; prof.tabsCollapsible = true; prof.tabsFolded = true end
		if case == "hidden in Travel Mode" then prof.tabsTravelHide = true; prof.travelMode = true end
		local n, M = boot(skin, prof)
		local V = open(n, M)
		local tag = skin .. ", " .. case
		-- what leaving Classic does (beta5): the list hung from the tab bar again, as Modern built it
		V.scroll:ClearAllPoints()
		V.scroll:SetPoint("TOPLEFT", V.header, "BOTTOMLEFT", 0, -2)
		V.scroll:SetPoint("BOTTOMRIGHT", V.tabs, "TOPRIGHT", -BAR, 4)
		V:UpdateTabs()
		local p = pointOf(V.scroll, "BOTTOMRIGHT")
		check(p and p[2] == V.footer, tag .. ": the list is placed again, ending at the footer (it hung from the bar: no height)")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- the order Shweep met it in: Classic, then Modern, with the sidebar on the right
	local n, M = boot("classic", { sheets = SHEETS, tabStyle = "text", tabPosition = "right", tabBottom = "inside" })
	local V = open(n, M)
	n:Set("skin", "modern"); settle(M)
	V:UpdateTabs()
	local p = pointOf(V.scroll, "BOTTOMRIGHT")
	check(p and p[2] == V.footer and V.tabsInSide == "right", "Classic to Modern with the sidebar on the right: the list ends at the footer, beside the sidebar")
end

------------------------------------------------------------------------
-- 2. The scrollbar's lane beside a sidebar on the right
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, where in ipairs({ "right", "left" }) do
		local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = where, tabBottom = "inside" })
		local V = open(n, M)
		local tag = skin .. ", sidebar " .. where
		local lane = n.View.TAB_SIDEBAR.lane
		check(lane == PAD - n.View.TAB_SIDEBAR.gap, "the lane's extra: the window's margin less the sidebar's gap (" .. tostring(lane) .. ")")
		V.barHidden = false; V:PlaceScroll()
		local p = pointOf(V.scroll, "BOTTOMRIGHT")
		local ins = V.tabsInset
		if where == "right" then
			check(near(p[4], -(BAR + lane) - ins), tag .. ": with the bar, its lane is " .. lane .. " wider: " .. tostring(p[4]))
			-- the bar's right edge (the list's right + BAR) is then PAD from the divider, as from the window's edge
			local divider = -(ins - n.View.TAB_SIDEBAR.gap - 1) - 1   -- the divider's left, from the footer's right
			check(near((p[4] + BAR) - divider, -PAD) or near(divider - (p[4] + BAR), PAD), tag .. ": the bar's right edge " .. PAD .. " from the divider")
		else
			check(near(p[4], -BAR), tag .. ": on the left the lane is as it was: " .. tostring(p[4]))
		end
		V.barHidden = true; V:PlaceScroll()
		p = pointOf(V.scroll, "BOTTOMRIGHT")
		check(near(p[4], where == "right" and -ins or 0), tag .. ": nothing scrolling: the lane given back, the list " .. n.View.TAB_SIDEBAR.gap .. " from the divider as on the left")
		V.barHidden = false; V:PlaceScroll()
		-- the column headers are not moved by the lane (the bar's lane is under their right end, as at the window's edge)
		local hr = pointOf(V.header, "TOPRIGHT")
		check(near(hr[4], where == "right" and -ins or 0), tag .. ": the column headers end where they did")
		-- the narrowest window keeps the list what it needs
		V:ApplyMinWidth(); settle(M)
		local base = math.max(n.View.MinWidthFor(false), V:FooterNeed())
		check(V.minWidth == base + ins + (where == "right" and lane or 0), tag .. ": the narrowest width counts the lane: " .. tostring(V.minWidth))
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 3. The handle: its art, its place, its arrow
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, where in ipairs({ "left", "right", "bottom" }) do
		local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = where, tabBottom = "below", tabsCollapsible = true })
		local V = open(n, M)
		local tag = skin .. ", " .. where
		local H, h = n.View.TAB_HANDLE, V.tabHandle
		local side = where ~= "bottom"
		local line = H.line[skin]
		-- (by design since 2.0.0-beta30, Shweep on beta29: "feels more like an extension of the frame"; "it could use a bit more breathing space": the edge
		-- bends 9.5 round a button, and the step and the lift are each skin's own; they were 8, 2 and 4)
		check(H.long == 46 and H.deep == 9.5 and H.step[skin] == (skin == "classic" and 6 or 4) and H.lift[skin] == (skin == "classic" and 9 or 10) and H.art.long == 64 and H.art.across == 32, "the handle's measures")
		check(h and h:IsShown() and h.seen and h.art:IsShown() and not h.fill:IsShown() and not h.edge[1]:IsShown(), tag .. ": the new art shows (beta28's flat pieces hidden)")
		check(h.art.texture == MEDIA .. "ui-tabhandle-" .. skin .. "-in-" .. (side and "v" or "h") .. ".tga", tag .. ": open: the art bending into the window, in this skin's edge: " .. tostring(h.art.texture))
		local tc = h.art.texCoord
		check(tc and ((where == "right" and tc[1] == 1 and tc[2] == 0) or (where ~= "right" and tc[1] == 0 and tc[2] == 1)) and tc[3] == 0 and tc[4] == 1, tag .. ": the right edge wears the left's art turned over")
		-- centered on the edge's line, half way along the window's edge
		local ap = h.art.points[1]
		local edgePoint = (where == "left" and "LEFT") or (where == "right" and "RIGHT") or "BOTTOM"
		check(ap[1] == "CENTER" and ap[2] == V.frame and ap[3] == edgePoint, tag .. ": on the window's " .. edgePoint .. " (its middle)")
		-- (by design since 2.0.0-beta30, Shweep on beta29: the art's own edge, the frame's, now begins `line` inside the bounds, and the art's middle is
		-- 4 further in, its canvas 12 outside the edge and 20 inside; it was centered on the edge's line)
		line = line + H.art.across / 2 - H.art.line
		if where == "left" then check(near(ap[4], line) and ap[5] == 0, tag .. ": on the edge's line, " .. line .. " inside the bounds")
		elseif where == "right" then check(near(ap[4], -line) and ap[5] == 0, tag .. ": on the edge's line, " .. line .. " inside the bounds")
		else check(ap[4] == 0 and near(ap[5], line), tag .. ": in the middle of the bottom edge, on its line") end
		check((side and h.art.w == H.art.across and h.art.h == H.art.long) or (not side and h.art.w == H.art.long and h.art.h == H.art.across), tag .. ": the art's size")
		-- the arrow: inside the tab, pointing at the tabs
		check(h.dir == (side and where or "down") and not h.folded, tag .. ": open, it points at the tabs")
		check(h.arrow.texture == MEDIA .. "ui-tabhandle-arrow-" .. (side and "right" or "down") .. ".tga", tag .. ": the solid arrow")
		local atc = h.arrow.texCoord
		check((where == "left" and atc[1] == 1) or (where == "right" and atc[1] == 0) or (where == "bottom" and atc[3] == 0 and atc[4] == 1), tag .. ": drawn that way")
		local arp = h.arrow.points[1]
		-- (by design since 2.0.0-beta30, Shweep on beta29: the arrow in the middle of the button set into the bend, half its depth in from the edge's
		-- outer side; it was 0.55 of the bend in from the edge's line)
		local inward = H.line[skin] + H.button / 2
		if where == "left" then check(near(arp[4], inward), tag .. ": inside the tab, in the window")
		elseif where == "right" then check(near(arp[4], -inward), tag .. ": inside the tab, in the window")
		else check(near(arp[5], inward), tag .. ": inside the tab, in the window") end
		-- the click: the tab, a little either side of the line
		check((side and h:GetWidth() == H.deep + 5 and h:GetHeight() == H.long) or (not side and h:GetWidth() == H.long and h:GetHeight() == H.deep + 5), tag .. ": its click covers the tab")
		-- the arrow's colors
		local c = h.arrow.color
		if skin == "modern" then check(near(c[1], 0.66) and near(c[2], 0.63) and near(c[3], 0.57), tag .. ": Modern's icon grey")
		else check(near(c[1], 0.91) and near(c[2], 0.73) and near(c[3], 0.43), tag .. ": Classic's gold") end
		h:GetScript("OnEnter")(h)
		c = h.arrow.color
		if skin == "modern" then local r, g, b = n.Skins:Accent(); check(near(c[1], r) and near(c[2], g) and near(c[3], b), tag .. ": the accent when pointed at")
		else check(near(c[1], 1) and near(c[2], 0.88), tag .. ": brighter gold when pointed at") end
		h:GetScript("OnLeave")(h)
		-- above the window's edge; in Classic above the frame's art too
		local lvl = h.level or 0
		if skin == "classic" then
			check(V.classicChrome and lvl > n.Classic.TopLevel(V.classicChrome), tag .. ": above the Classic frame's art (" .. lvl .. " over " .. n.Classic.TopLevel(V.classicChrome) .. ")")
		end
		check(lvl >= V.frame:GetFrameLevel() + 20, tag .. ": above the window's edge")
		-- folded: bending out, pointing back
		h:GetScript("OnClick")(h); settle(M)
		check(h:IsShown() and h.folded and h.art.texture == MEDIA .. "ui-tabhandle-" .. skin .. "-out-" .. (side and "v" or "h") .. ".tga", tag .. ": folded: the art bending out of the window")
		check(h.dir == ((where == "left" and "right") or (where == "right" and "left") or "up"), tag .. ": pointing back at the window (" .. tostring(h.dir) .. ")")
		local tc = h.arrow.texCoord
		check(h.arrow.texture == MEDIA .. "ui-tabhandle-arrow-" .. (side and "right" or "down") .. ".tga" and ((where == "left" and tc[1] == 0 and tc[2] == 1 and tc[3] == 0) or (where == "right" and tc[1] == 1 and tc[2] == 0 and tc[3] == 0)
			or (where == "bottom" and tc[1] == 0 and tc[3] == 1 and tc[4] == 0)), tag .. ": its arrow drawn that way, turned over from the open one")
		arp = h.arrow.points[1]
		-- (by design since 2.0.0-beta30, Shweep on beta29: folded, the button ends where the edge's inner side was, the arrow in its middle; it was
		-- 0.55 of the bend out from the edge's line)
		local outward = H.line[skin] + H.edge[skin] - H.button / 2
		if where == "left" then check(near(arp[4], outward), tag .. ": the arrow in the tab, outside the window")
		elseif where == "right" then check(near(arp[4], -outward), tag .. ": the arrow in the tab, outside the window")
		else check(near(arp[5], outward), tag .. ": the arrow in the tab, outside the window") end
		check(h.art.points[1][3] == edgePoint, tag .. ": folded, on the same edge's middle")
		h:GetScript("OnClick")(h); settle(M)
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- a skin change while it shows: the other skin's art, at the other skin's line
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabsCollapsible = true })
	local V = open(n, M)
	n:Set("skin", "classic"); settle(M); V:UpdateTabs()
	-- (by design since 2.0.0-beta30, Shweep on beta29: the art's middle 4 inside its edge's outer side, which is the skin's own line)
	local H = n.View.TAB_HANDLE
	check(V.tabHandle.art.texture:find("classic%-in%-v") and near(V.tabHandle.art.points[1][4], H.line.classic + H.art.across / 2 - H.art.line), "Modern to Classic: Classic's art on Classic's line")
	n:Set("skin", "modern"); settle(M); V:UpdateTabs()
	check(V.tabHandle.art.texture:find("modern%-in%-v") and near(V.tabHandle.art.points[1][4], H.line.modern + H.art.across / 2 - H.art.line), "and back: Modern's")
end
do
	-- Classic's frame art is a frame of its own, which the game can stack above the window's edge: the handle goes
	-- above it, however high it stands
	local n, M = boot("classic", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below", tabsCollapsible = true })
	local V = open(n, M)
	local h = V.tabHandle
	check(V.classicChrome and h and h:IsShown(), "(setup) Classic, the handle on the left")
	V.classicChrome:SetFrameLevel(V.frame:GetFrameLevel() + 40)
	h:GetScript("OnClick")(h); settle(M)
	local top = n.Classic.TopLevel(V.classicChrome)
	check(top >= V.frame:GetFrameLevel() + 40 and (h.level or 0) > top, "the frame's art stacked high: the handle still above it (" .. tostring(h.level) .. " over " .. top .. ")")
	h:GetScript("OnClick")(h); settle(M)
	check((h.level or 0) > top, "and open again")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a game running when the update came: the new files not seen until a restart: beta28's handle, never nothing
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabsCollapsible = true })
	local V = open(n, M)
	local h = V.tabHandle
	local real = h.art.SetTexture
	h.art.SetTexture = function(self, p) if p:find("ui%-tabhandle") then self.texture = nil; return false end return real(self, p) end
	V:UpdateTabs()
	check(not h.seen and not h.art:IsShown() and h.fill:IsShown() and h.edge[1]:IsShown() and h:IsShown(), "the new art not seen yet: beta28's flat handle shows instead")
	check(h.arrow.texture == MEDIA .. "ui-chev-right.tga" and h.arrow.points[1][2] == h, "with its chevron, on the handle")
	local r, g, b = n.Skins:Accent()
	check(near(h.edge[1].color[1], r) and near(h.arrow.color[1], r), "in the accent, as beta28 drew it")
	h.art.SetTexture = real
	V:UpdateTabs()
	check(h.seen and h.art:IsShown() and not h.fill:IsShown(), "after the restart: the new art")
end

------------------------------------------------------------------------
-- 4. Along the bottom: in the middle, the bar the whole width, the footer higher
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "bottom", tabBottom = "below" })
	local V = open(n, M)
	local drop = skin == "classic" and 0 or 6
	local function yOf(p) if not p then return nil end if type(p[2]) == "number" then return p[3] end return p[5] end   -- (the footer is placed by x and y alone)
	local function footY() return yOf(pointOf(V.footer, "BOTTOMLEFT")) end
	-- (by design since 2.0.0-beta30, Shweep on beta29: "on bottom in modern especially it could use a bit more breathing space": the lift is the
	-- skin's own, Modern 10 and Classic 9; it was 4)
	local LIFT = n.View.TAB_HANDLE.lift[skin]
	check(footY() == PAD - drop, skin .. ": Collapsible Tabs off: the footer where it was")
	n:Set("tabsCollapsible", true); settle(M)
	check(V.tabHandle:IsShown() and V.tabsHandleAt == "bottom", skin .. ": the handle along the bottom")
	check(footY() == PAD - drop + LIFT and yOf(pointOf(V.footer, "BOTTOMRIGHT")) == PAD - drop + LIFT, skin .. ": the footer higher while it is there")
	check(V.tabs.points[2][4] == -PAD and V.tabs.points[1][4] == PAD, skin .. ": the tab bar runs the whole width (it stopped short of the handle)")
	V.tabHandle:GetScript("OnClick")(V.tabHandle); settle(M)
	check(V.tabHandle.folded and footY() == PAD - drop + LIFT, skin .. ": folded, the handle stays and so does the footer")
	V.tabHandle:GetScript("OnClick")(V.tabHandle); settle(M)
	-- the list ends at the footer, so it is 4 px shorter, nothing else
	local p = pointOf(V.scroll, "BOTTOMRIGHT")
	check(p and p[2] == V.footer, skin .. ": the list still ends at the footer")
	n:Set("tabsCollapsible", false); settle(M)
	check(footY() == PAD - drop and not V.tabHandle:IsShown(), skin .. ": off: the footer back where it was")
	-- on a side: the footer stays
	n:Set("tabsCollapsible", true); n:Set("tabPosition", "left"); settle(M); V:UpdateTabs()
	check(V.tabsHandleAt == "left" and footY() == PAD - drop, skin .. ": the handle on a side: the footer where it was")
	n:Set("tabPosition", "bottom"); settle(M); V:UpdateTabs()
	check(footY() == PAD - drop + LIFT, skin .. ": back along the bottom: higher again")
	-- No Tabs: no handle, the footer back
	n:Set("tabsHidden", true); settle(M)
	check(footY() == PAD - drop and V.tabsHandleAt == nil, skin .. ": No Tabs: the footer back where it was")
	n:Set("tabsHidden", false); settle(M)
	check(footY() == PAD - drop + LIFT, skin .. ": tabs back: higher again")
	-- Modern's tabs inside the window along the bottom: no handle (Collapsible Tabs is for tabs outside), no lift
	if skin == "modern" then
		n:Set("tabBottom", "inside"); settle(M); V:UpdateTabs()
		check(not V.tabHandle:IsShown() and V.tabsHandleAt == nil and footY() == PAD - drop, "modern: inside along the bottom: no handle, the footer where it was")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. On a side: the list and its column headers 2 px further from the handle's edge
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, where in ipairs({ "left", "right" }) do
		local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = where })
		local V = open(n, M)
		local tag = skin .. ", " .. where
		-- (by design since 2.0.0-beta30, Shweep on beta29: "it could use a bit more breathing space": the step is the skin's own, Modern 4 and Classic 6,
		-- for the deeper, thicker edge; it was 2)
		local STEP = n.View.TAB_HANDLE.step[skin]
		local function headerX() local l, r = pointOf(V.header, "TOPLEFT"), pointOf(V.header, "TOPRIGHT"); return l[4], r[4] end
		local function listR() return pointOf(V.scroll, "BOTTOMRIGHT")[4] end
		V.barHidden = false; V:PlaceScroll()
		local l0, r0 = headerX()
		local s0 = listR()
		n:Set("tabsCollapsible", true); settle(M); V:UpdateTabs()
		V.barHidden = false; V:PlaceScroll()
		local l1, r1 = headerX()
		local s1 = listR()
		if where == "left" then
			check(l1 == l0 + STEP and r1 == r0 and s1 == s0, tag .. ": the column headers and the list (which starts under them) " .. STEP .. " px from the left edge; the right as it was")
		else
			check(r1 == r0 - STEP and l1 == l0 and s1 == s0 - STEP, tag .. ": the column headers' and the list's right ends " .. STEP .. " px from the right edge (the scrollbar with them); the left as it was")
		end
		local sl, sr = V:ListSteps()
		check((where == "left" and sl == STEP and sr == 0) or (where == "right" and sl == 0 and sr == STEP), tag .. ": ListSteps says so")
		-- folded: the handle is still there, so is the step
		V.tabHandle:GetScript("OnClick")(V.tabHandle); settle(M)
		local l2, r2 = headerX()
		check(l2 == l1 and r2 == r1, tag .. ": folded: the same")
		V.tabHandle:GetScript("OnClick")(V.tabHandle); settle(M)
		-- the narrowest width counts it
		V:ApplyMinWidth(); settle(M)
		check(V.minWidth == math.max(n.View.MinWidthFor(false), V:FooterNeed()) + STEP, tag .. ": the narrowest width counts the step")
		n:Set("tabsCollapsible", false); settle(M); V:UpdateTabs()
		local l3, r3 = headerX()
		check(l3 == l0 and r3 == r0, tag .. ": off: back as they were")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 6. The bank's Clean Up (1.12.4), in 2.0
------------------------------------------------------------------------
local function watchSorts()
	local log = {}
	C_Container.SortBags = function() log[#log + 1] = "bags" end
	C_Container.SortBankBags = function() log[#log + 1] = "bank" end
	return log
end
local function clear(t) for i = #t, 1, -1 do t[i] = nil end end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local sorts = watchSorts()
	ToggleAllBags(); settle(M)
	M.fire("BANKFRAME_OPENED"); settle(M)
	local B = n.Window.bank
	local b = B and B.btnCleanBank
	check(b ~= nil and b:IsShown() and b.tex.texture:find("ui%-broom") and b.tip == "Clean Up Bags and Bank" and b.tipSub == "Sorts your bags and your bank, and stacks their items", skin .. ": the bank window has a broom, \"Clean Up Bags and Bank\"")
	check(b.points[1][2] == B.noteSlot and b.points[1][4] == 4 and (B.btnFilter.points[1] or {})[2] == b and (B.btnFilter.points[1] or {})[4] == 4, skin .. ": in the search row, between the search box (after the room it keeps for its note) and Filter")   -- (by design since 2.3.0-beta1: the search row: the broom hangs after the room the box keeps for its note (noteSlot), not the box itself)
	local inTools = false
	for _, it in ipairs(B.toolItems) do if it.frame == b then inTools = true end end
	check(not inTools, skin .. ": not on the toolbar, which is as it was")
	-- the search box gives it the room, so Filter ends where the toolbar does: the broom and the gap each side of it,
	-- less the gap the search box and Filter had (1.12.4 took 6 more, leaving Filter 6 px short)
	local sp = pointOf(B.search, "TOPRIGHT")
	local want = (B.toolsEnd or 400) - B.btnFilter:GetWidth() - 6 - (b:GetWidth() + 2) + (B.belowShift or 0) - (B.noteRoom or 0)   -- (by design since 2.3.0-beta1: the search row: the box ends earlier by the room it keeps for its note)
	check(sp and near(sp[4], want), skin .. ": the search box ends short by the broom and its gaps: " .. tostring(sp and sp[4]) .. " (" .. want .. ")")
	local filterEnd = sp[4] + (B.noteRoom or 0) + 4 + b:GetWidth() + 4 + B.btnFilter:GetWidth()   -- (by design since 2.3.0-beta1: the search row: the note's room after the box, then the broom and Filter)
	check(near(filterEnd, (B.toolsEnd or 400) + (B.belowShift or 0)), skin .. ": so Filter ends with the toolbar: " .. filterEnd)
	if skin == "classic" then check(b.squareOn, "classic: on the same square button as the other icons") end
	check(b:IsEnabled() and b.offReason == nil, skin .. ": at the bank it can be clicked")
	b:GetScript("OnClick")(b)
	check(table.concat(sorts, ",") == "bags" and n.cleanupUntil ~= nil, skin .. ": a click sorts your bags at once")
	settle(M)
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": and your bank a moment after: " .. table.concat(sorts, ","))
	local main = n.Window.main
	check(main.btnClean.tip == "Clean Up Bags and Bank", skin .. ": the bags window's broom says it at the bank too")
	clear(sorts); main.btnClean:GetScript("OnClick")(main.btnClean, "LeftButton"); settle(M)
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": the bags window's Clean Up at the bank: both")
	clear(sorts); main:SetSheet("Bank"); settle(M)
	main.btnClean:GetScript("OnClick")(main.btnClean, "LeftButton"); settle(M)
	check(table.concat(sorts, ",") == "bags,bank", skin .. ": and from its Bank tab, both (it sorted the bank only)")
	main:SetSheet("All"); settle(M)
	-- the bags window's right click still opens the game's sorting choices, and sorts nothing
	clear(sorts); main.btnClean:GetScript("OnClick")(main.btnClean, "RightButton"); settle(M)
	check(#sorts == 0, skin .. ": the bags broom's right click sorts nothing (its menu, as since beta12)")
	-- combat
	clear(sorts); M.combat = true
	b:GetScript("OnClick")(b); settle(M)
	M.combat = false
	check(#sorts == 0 and (M.log[#M.log] or ""):find("Clean Up can't run in combat. Try again once combat ends.", 1, true), skin .. ": in combat nothing is sorted, and chat says why")   -- (by design since 2.3.0-beta5, his reply to two players: "Clean Up and sorting, will still wait until the fight ends, and I'll have messages explaining that")   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	-- the bank closing before its turn
	clear(sorts); b:GetScript("OnClick")(b)
	M.fire("BANKFRAME_CLOSED"); settle(M)
	check(table.concat(sorts, ",") == "bags", skin .. ": the bank closed before its turn: only the bags were sorted")
	check(not b:IsEnabled() and b.offReason == n.View.CLEAN_BANK_AWAY and n.View.CLEAN_BANK_AWAY == "Only at the bank. Away from it, this is a saved view of your bank.", skin .. ": away from the bank the bank window's broom is greyed, saying why")
	clear(sorts); n.View.CleanUp(B); settle(M)
	check(#sorts == 0, skin .. ": and even called, it sorts nothing there")
	check(main.btnClean.tip == "Clean Up Bags", skin .. ": the bags window's broom is Clean Up Bags again")
	main.btnClean:GetScript("OnClick")(main.btnClean, "LeftButton"); settle(M)
	check(table.concat(sorts, ",") == "bags", skin .. ": and sorts your bags, as before")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local n, M = boot("modern", { cleanOnOpen = true })
	local sorts = watchSorts()
	ToggleAllBags(); settle(M)
	check(table.concat(sorts, ",") == "bags", "Clean Up Bags When Opened: the bags, as before")
	ToggleAllBags(); settle(M); clear(sorts)
	M.fire("BANKFRAME_OPENED"); settle(M)
	check(#sorts == 0, "it still never runs at the bank")
	C_Container.SortBankBags = nil
	local B = n.Window.bank
	B.btnCleanBank:GetScript("OnClick")(B.btnCleanBank); settle(M)
	check(table.concat(sorts, ",") == "bags" and (n.errors or 0) == 0, "a client without the game's bank sort: your bags only, and no error")
	C_Container.SortBankBags = function() sorts[#sorts + 1] = "bank" end
	clear(sorts); n.ui.owner = "Someone-Else"
	n.View.CleanUp(n.Window.main); settle(M)
	check(#sorts == 0 and (M.log[#M.log] or ""):find("You can only clean up your own bags.", 1, true), "browsing another character: the bags window's Clean Up refuses, as before")
	B.btnCleanBank:GetScript("OnClick")(B.btnCleanBank); settle(M)
	-- (by design since the beta after 2.6.0-beta6, the self-audit of 2.6: since 2.6 the bank window shows that character's
	-- saved bank, read only, so its broom refuses as the bags window's does and sorts nothing of yours; it used to sort
	-- your own bags and bank from there)
	check(#sorts == 0 and (M.log[#M.log] or ""):find("You can only clean up your own bank.", 1, true), "and the bank window's refuses too, and says why")
	n.ui.owner = nil
	-- Merge Stacks stays two switches (Shweep, 2 Dec: "leave as they are"): the bank's own button and setting
	local merge = B.btnMerge
	local bagsWas = n.db.mergeStacks
	merge:GetScript("OnClick")(merge); settle(M)
	check(n.db.bankMerge == true and n.db.mergeStacks == bagsWas, "the bank's Merge Stacks is its own setting, apart from the bags'")
	M.fire("BANKFRAME_CLOSED"); settle(M)
end

------------------------------------------------------------------------
-- 7. The art's files and the tool that draws them
------------------------------------------------------------------------
do
	local function tga(path)
		local f = io.open(path, "rb"); if not f then return nil end
		local h = f:read(18); f:close()
		return h:byte(3), h:byte(13) + h:byte(14) * 256, h:byte(15) + h:byte(16) * 256, h:byte(17), h:byte(18)
	end
	for _, skin in ipairs({ "modern", "classic" }) do
		for _, way in ipairs({ "out", "in" }) do
			local kh, wh, hh, dh, ah = tga("BagSmith/Media/ui-tabhandle-" .. skin .. "-" .. way .. "-h.tga")
			local kv, wv, hv, dv, av = tga("BagSmith/Media/ui-tabhandle-" .. skin .. "-" .. way .. "-v.tga")
			check(wh == 256 and hh == 128 and dh == 32 and wv == 128 and hv == 256 and dv == 32 and kh == 10 and kv == 10, skin .. ", " .. way .. ": 256 by 128 along the bottom, 128 by 256 on a side, 32-bit (64 by 32 UI units at 4 to one)")
			-- (the texture check in 1.9.5-beta1's set finds only the names written whole; these are put together)
			check(ah == 8 and av == 8, skin .. ", " .. way .. ": with alpha, the bottom row first, stored compressed, as the addon's other art")
		end
	end
	for _, d in ipairs({ "down", "right" }) do
		local kind, w, h, depth, desc = tga("BagSmith/Media/ui-tabhandle-arrow-" .. d .. ".tga")
		check(w == 32 and h == 32 and depth == 32 and kind == 10 and desc == 8, "the arrow, " .. d .. ": 32 by 32, 32-bit, compressed")
	end
	local tool = slurp("tools/generate_tab_handle.py")
	-- (by design since 2.0.0-beta30: the tool draws the edge round a button, its measures LONG, CHAMFER and BUTTON,
	-- RECESS; it read LONG, DEPTH, CHAMFER = 46, 8, 8)
	check(tool:find("CANVAS = (64, 32)", 1, true) and tool:find("LONG, CHAMFER = 46, 8", 1, true) and tool:find("BUTTON, RECESS = 8, 1.5", 1, true) and tool:find("PX, SAMPLES = 4, 4", 1, true), "the tool draws them at the measures View.TAB_HANDLE uses")
	local toc = slurp("BagSmith/BagSmith.toc")
	check(not toc:find("tabhandle", 1, true), "art, not code: nothing for the TOC (the load check is for files of code)")
end

------------------------------------------------------------------------
-- 8. The changelog, the version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta30: a later beta; the exact version is pinned in tests/run.lua)
	local beta = tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(((beta and beta >= 29) or toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n"), "the TOC is 2.0.0-beta29 or later, with its build day")
	-- the bank's Clean Up is 1.12.4's: its own section comes into this changelog with 1.12.4, when main is merged back
	-- into dev after it is published (as 1.12.3's did); 2.0.0's section doesn't say it again
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.") or ""   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(#top > 1000 and not top:find("bank window has a Clean Up", 1, true), "2.0.0's changelog doesn't repeat 1.12.4's fix")
end
