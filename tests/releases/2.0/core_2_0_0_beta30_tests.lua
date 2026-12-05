-- ======== 2.0.0-beta30 (Shweep, 2 Dec: "Build and and fold as you suggest") ========
-- His look at beta29 in the game, four points:
--   "can we improve how the collapsible handle looks so that it feels more like an extension of the frame rather than
--     layered on top of it? including it being a bit thicker framed so it matches in each theme": the handle is now the
--     frame's own edge, in each skin's own colors and thickness (measured on his shots), bending round a six-sided
--     button set into it, as his own mockup of 2 Dec drew it; nothing laid over the frame past the window's bounds.
--   "also looks like on bottom in modern especially it could use a bit more breathing space": the footer sits higher
--     while the handle is along the bottom (Modern 10, Classic 9; was 4), and on a side the list steps further from the
--     handle's edge (Modern 4, Classic 6; was 2), for the deeper, thicker tab.
--   "can we also fix the skeleton for the collapsible tabs so the handle looks better and more like a pointy thing":
--     the Collapsible Tabs card draws the handle as the real one, a small six-sided tab with an arrow.
--   "the window being too small when it is set to inside - seems to only happen tho when you swap to inside after
--     shrinking the window - seems to be fine after. prob check for more similar issues like this": the tabs measured
--     their room from frames the game had just moved and not yet placed, read nothing, and showed every tab; nothing
--     measured again until a resize. Now a measure is taken only from placed frames; until then an estimate from the
--     window's size, and the window is laid out again the next frame, once the list that moved with the tabs is
--     placed (its row width did this already; with Fit to Items the room round the list now does too: moving the
--     bottom tabs out left the window too tall). Tabs that don't fit fold into the small more (his "fold as you
--     suggest"), on a side and along the bottom.
-- Section 1 runs on tests/layout.lua, a layout model for the mock in the game's way (a frame just moved has no place
-- until the frame's end); the mock alone has no layout. The mock draws nothing: how it looks is Shweep's to see.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local ATLAS = {   -- (Classic's tab art, as the client answers it: the beta26 set's)
	["common-sidetab"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.00390625, rightTexCoord = 0.43359375, topTexCoord = 0.00390625, bottomTexCoord = 0.47265625 },
	["common-sidetab-selected"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.5, rightTexCoord = 0.9, topTexCoord = 0.01, bottomTexCoord = 0.47 },
	["common-sidetab-hover"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.01, rightTexCoord = 0.43, topTexCoord = 0.5, bottomTexCoord = 0.97 },
	["common-sidetab-mask"] = { width = 55, height = 60, file = 8254786, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 },
}
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 }, { n = "Herbs", f = { text = "herb" }, i = 134400 } }
-- boot: mode "deferred" (the game's way) or "fresh" puts the layout model in; nil, the plain mock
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
	n.Window.main.frame.SetClampRectInsets = function(self, l, r, t, b) self.clamp = { l, r, t, b } end   -- (the mock's frames have none)
	ToggleAllBags(); settle(M)
	return n.Window.main
end
local function near(a, b, e) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < (e or 0.0001) end
local function pointOf(f, name) for _, p in ipairs(f.points or {}) do if p[1] == name then return p end end end
-- the resize grip, as a drag: pressed, the outline sized to w x h (the game stops it at the window's bounds), released
local function drag(V, M, w, h)
	local g = V.grip
	g:GetScript("OnMouseDown")(g)
	V.outline:SetSize(math.max(w, V.minWidth or 0), math.max(h, 300))
	g:GetScript("OnMouseUp")(g)
	settle(M)
end
-- what is wrong with how the tabs stand, read from where the model places everything
local function r1(v) return v and math.floor(v + 0.5) or nil end
local function problems(V, G)
	local out = {}
	if not V.tabs:IsShown() then return out end
	local _, fB, fR = G.resolve(V.frame)
	local _, tB, tR, tT = G.resolve(V.tabs)
	local _, _, _, footT = G.resolve(V.footer)
	local function check(b, name)
		local L_, B_, R_ = G.resolve(b)
		if not L_ then return end
		if V.tabsInSide and B_ < tB - 0.5 then out[#out + 1] = ("%s ends %d px below the sidebar's foot"):format(name, r1(tB - B_)) end
		if V.tabsInSide and B_ < footT - 0.5 then out[#out + 1] = ("%s runs %d px into the footer"):format(name, r1(footT - B_)) end
		if not V.tabsSide and not V.tabsInSide and R_ > tR + 0.5 then out[#out + 1] = ("%s runs %d px past the bar's end"):format(name, r1(R_ - tR)) end
		if not V.tabsSide and not V.tabsInSide and R_ > fR + 0.5 then out[#out + 1] = ("%s runs %d px past the window's edge"):format(name, r1(R_ - fR)) end
		if not V.tabsOut and B_ < fB - 0.5 then out[#out + 1] = ("%s hangs %d px below the window"):format(name, r1(fB - B_)) end
		-- a strip outside on a side runs beside the window, no lower than its foot
		if V.tabsSide and not V.tabsInSide and B_ < fB - 0.5 then out[#out + 1] = ("%s runs %d px below the window's foot, beside it"):format(name, r1(fB - B_)) end
	end
	for _, b in ipairs(V.tabButtons or {}) do if b:IsVisible() then check(b, "tab " .. tostring(b.sheet)) end end
	for _, k in ipairs({ "tabMore", "tabAdd", "tabEdit", "tabMoreI" }) do local b = V[k]; if b and b:IsVisible() then check(b, k) end end
	return out
end
local function shownTabs(V)
	local t = {}
	for _, b in ipairs(V.tabButtons or {}) do if b:IsVisible() then t[#t + 1] = tostring(b.sheet) end end
	return table.concat(t, ",")
end
local function merged(a, b) local t = {}; for k, v in pairs(a) do t[k] = v end; for k, v in pairs(b or {}) do t[k] = v end; return t end

------------------------------------------------------------------------
-- 1. The tabs' room measured from placed frames only, and again the next frame (the game's way: tests/layout.lua)
------------------------------------------------------------------------
-- Each case: (A) boot with base, open, shrink (to the narrowest and short), make the change; (B) boot with the change
-- already made, open, shrink to the same size. A must stand as B does, and neither may have a tab out of its place.
local CASES = {
	{ "Outside on the right to Inside (his steps)", { tabPosition = "right", tabBottom = "below" }, { tabBottom = "inside" } },
	{ "Outside on the left to Inside", { tabPosition = "left", tabBottom = "below" }, { tabBottom = "inside" } },
	{ "Inside on the left to the right", { tabPosition = "left", tabBottom = "inside" }, { tabPosition = "right" } },
	{ "Inside along the bottom to a side", { tabPosition = "bottom", tabBottom = "inside" }, { tabPosition = "right" } },
	{ "the sidebar's tabs to Icons and Names", { tabPosition = "right", tabBottom = "inside", tabStyle = "icons" }, { tabStyle = "both" } },
	{ "No Tabs off, with the sidebar", { tabPosition = "right", tabBottom = "inside", tabsHidden = true }, { tabsHidden = false } },
	{ "a side to the bottom, Below the Window", { tabPosition = "right", tabBottom = "below" }, { tabPosition = "bottom" } },
	{ "Below the Window to Inside, along the bottom", { tabPosition = "bottom", tabBottom = "below" }, { tabBottom = "inside" } },
}
for _, skin in ipairs({ "modern", "classic" }) do
	for _, c in ipairs(CASES) do
		local name, base, change = c[1], c[2], c[3]
		local tag = skin .. ", " .. name
		local nA, MA, GA = boot(skin, merged({ sheets = SHEETS, tabStyle = "text" }, base), "deferred")
		local VA = open(nA, MA)
		drag(VA, MA, 1, 330)
		local savedW, savedH = nA.db.fixW, nA.db.fixH
		for k, v in pairs(change) do nA:Set(k, v) end
		settle(MA)
		local pA = problems(VA, GA)
		check(#pA == 0, tag .. ": after shrinking, every tab in its place: " .. (pA[1] or "") .. (#pA > 1 and (" (and " .. (#pA - 1) .. " more)") or ""))
		local nB, MB, GB = boot(skin, merged(merged({ sheets = SHEETS, tabStyle = "text" }, base), change), "deferred")
		local VB = open(nB, MB)
		drag(VB, MB, savedW, savedH)
		check(shownTabs(VA) == shownTabs(VB) and table.concat(VA.tabFolded or {}, ",") == table.concat(VB.tabFolded or {}, ","),
			tag .. ": the same tabs shown and folded as a window opened that way: " .. shownTabs(VA) .. " | " .. shownTabs(VB))
		check((nA.errors or 0) == 0 and (nB.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- a client that answers where a frame stood before it moved (tests/layout.lua's "stale"): the same, his steps and a
	-- skin's side change, so the measure asks whether the frames are placed, not only whether they answer
	for _, skin in ipairs({ "modern", "classic" }) do
		for _, c in ipairs({ CASES[1], CASES[3], CASES[7] }) do
			local name, base, change = c[1], c[2], c[3]
			local n, M, G = boot(skin, merged({ sheets = SHEETS, tabStyle = "text" }, base), "stale")
			local V = open(n, M)
			drag(V, M, 1, 330)
			for k, v in pairs(change) do n:Set(k, v) end
			settle(M)
			local p = problems(V, G)
			check(#p == 0, skin .. ", " .. name .. ", the stale answer: every tab in its place: " .. (p[1] or ""))
		end
	end
end
do
	-- his shot, by number: the window short, every tab that doesn't fit folded into the small more, which is shown
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M, G = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "right", tabBottom = "below" }, "deferred")
		local V = open(n, M)
		drag(V, M, 1, 330)
		n:Set("tabBottom", "inside"); settle(M)
		check(#(V.tabFolded or {}) > 0 and V.tabMoreI and V.tabMoreI:IsVisible(), skin .. ": a short window folds what doesn't fit into the small more (" .. #(V.tabFolded or {}) .. " folded)")
		-- and the window keeps the size he gave it (his "fold as you suggest")
		check(near(V.frame:GetHeight(), 330, 0.5), skin .. ": the window keeps its height: " .. tostring(V.frame:GetHeight()))
		-- grown again, they come back
		drag(V, M, V.frame:GetWidth(), 900)
		check(#(V.tabFolded or {}) == 0 and #problems(V, G) == 0, skin .. ": made tall again, every tab shows, nothing folded")
	end
end
do
	-- opening after the change was made while the window was closed
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M, G = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "right", tabBottom = "below" }, "deferred")
		local V = open(n, M)
		drag(V, M, 1, 330)
		ToggleAllBags(); settle(M)
		n:Set("tabBottom", "inside"); settle(M)
		ToggleAllBags(); settle(M)
		local p = problems(V, G)
		check(V.frame:IsShown() and #p == 0, skin .. ": changed while closed, opened again: every tab in its place: " .. (p[1] or ""))
	end
end
do
	-- the bank window, at the bank
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M, G = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "right", tabBottom = "below" }, "deferred")
		open(n, M)
		M.fire("BANKFRAME_OPENED"); settle(M)
		local B = n.Window.bank
		drag(B, M, 1, 330)
		n:Set("tabBottom", "inside"); settle(M)
		local p = problems(B, G)
		check(#p == 0, skin .. ": the bank window, shrunk then Inside: every tab in its place: " .. (p[1] or ""))
	end
end
do
	-- Fit to Items: the tabs are planned again once the window has the height its items give it
	for _, skin in ipairs({ "modern", "classic" }) do
		for _, base in ipairs({ { tabPosition = "right", tabBottom = "inside" }, { tabPosition = "right", tabBottom = "below" } }) do
			local tag = skin .. ", Fit to Items, " .. (base.tabBottom == "inside" and "the sidebar" or "a strip outside")
			local n, M, G = boot(skin, merged({ sheets = SHEETS, tabStyle = "text", sizeMode = "auto" }, base), "deferred", 3)
			local V = open(n, M)
			n:Set("travelMode", true); settle(M)
			local p = problems(V, G)
			check(#p == 0, tag .. ", Travel Mode: every tab in its place: " .. (p[1] or ""))
			n:Set("travelMode", false); settle(M)
			p = problems(V, G)
			check(#p == 0, tag .. ", and out of it: " .. (p[1] or ""))
			check((n.errors or 0) == 0, tag .. ": no errors")
		end
	end
end
do
	-- Fit to Items: the window's height from its items and the room round the list, read from a placed list only (just
	-- after the tabs move it, the list has no height yet: the room round it was the whole window, and the window grew)
	for _, skin in ipairs({ "modern", "classic" }) do
		for _, c in ipairs({ { { tabPosition = "bottom", tabBottom = "inside" }, { tabBottom = "below" } }, { { tabPosition = "bottom", tabBottom = "below" }, { tabPosition = "right" } },
			{ { tabPosition = "right", tabBottom = "below" }, { tabBottom = "inside" } } }) do
			local base, change = c[1], c[2]
			local tag = skin .. ", Fit to Items, " .. base.tabPosition .. " " .. base.tabBottom .. " to " .. (change.tabPosition or base.tabPosition) .. " " .. (change.tabBottom or base.tabBottom)
			local nA, MA = boot(skin, merged({ sheets = SHEETS, tabStyle = "text", sizeMode = "auto" }, base), "deferred", 3)
			local VA = open(nA, MA)
			for k, v in pairs(change) do nA:Set(k, v) end
			settle(MA)
			local nB, MB = boot(skin, merged(merged({ sheets = SHEETS, tabStyle = "text", sizeMode = "auto" }, base), change), "deferred", 3)
			local VB = open(nB, MB)
			check(near(VA.frame:GetHeight(), VB.frame:GetHeight(), 0.5), tag .. ": as tall as a window opened that way: " .. tostring(VA.frame:GetHeight()) .. " | " .. tostring(VB.frame:GetHeight()))
		end
	end
end
do
	-- in the plain mock (no layout), as before: a frame with no place reads as placed, and nothing waits for a frame
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "bottom", tabBottom = "below" })
	local V = open(n, M)
	check(V.tabs:IsShown() and (n.errors or 0) == 0, "the plain mock: the tabs as before, no errors")
end

------------------------------------------------------------------------
-- 2. The handle as the frame's own edge round a button: its measures, art, button and arrow
------------------------------------------------------------------------
do
	local n = boot("modern", { sheets = SHEETS })
	local H = n.View.TAB_HANDLE
	check(H.long == 46 and H.deep == 9.5 and H.button == 8 and H.arrow == 8, "the tab 46 along, the edge bending 9.5, the button 8 deep")
	check(H.line.modern == 2.4 and H.line.classic == 0, "the edge's outer side: Modern's light line 2.4 inside the bounds, Classic's gold at them")
	check(near(H.edge.modern, 4 / 1.45, 0.01) and near(H.edge.classic, 11 / 1.45, 0.01), "each skin's edge as thick as its frame's (measured on Shweep's shots: 4 and 11 screen px at 1.45 to a unit)")
	check(H.art.long == 64 and H.art.across == 32 and H.art.line == 12, "the art's canvas, the edge 12 in from its outside end")
	check(H.step.modern == 4 and H.step.classic == 6 and H.lift.modern == 10 and H.lift.classic == 9, "room for it: the list steps 4 (Modern) or 6 (Classic) from the handle's edge; the footer lifts 10 or 9 along the bottom")
end
for _, skin in ipairs({ "modern", "classic" }) do
	for _, where in ipairs({ "left", "right", "bottom" }) do
		local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = where, tabBottom = "below", tabsCollapsible = true })
		local V = open(n, M)
		local tag = skin .. ", " .. where
		local H, h = n.View.TAB_HANDLE, V.tabHandle
		local side = where ~= "bottom"
		local line, edge = H.line[skin], H.edge[skin]
		local function inward(p) if where == "left" then return p[4] elseif where == "right" then return -p[4] end return p[5] end
		local edgePoint = (where == "left" and "LEFT") or (where == "right" and "RIGHT") or "BOTTOM"
		for _, folded in ipairs({ false, true }) do
			local t2 = tag .. (folded and ", folded" or ", open")
			if folded ~= (h.folded and true or false) then h:GetScript("OnClick")(h); settle(M) end
			check(h:IsShown() and h.seen and h.art:IsShown() and h.art.texture == MEDIA .. "ui-tabhandle-" .. skin .. "-" .. (folded and "out" or "in") .. "-" .. (side and "v" or "h") .. ".tga", t2 .. ": this skin's art, bending " .. (folded and "out" or "in"))
			local ap = h.art.points[1]
			-- the art's middle 4 in from the edge's outer side (its canvas: 12 outside the edge, 20 inside)
			check(ap[1] == "CENTER" and ap[2] == V.frame and ap[3] == edgePoint and near(inward(ap), line + H.art.across / 2 - H.art.line), t2 .. ": the art's edge on the window's: " .. tostring(inward(ap)))
			-- the button's middle: open, half its depth in from the edge's outer side; folded, ending where the edge's
			-- inner side was. The arrow and the click there.
			local mid = line + (folded and (edge - H.button / 2) or H.button / 2)
			local arp, hp = h.arrow.points[1], h.points[1]
			check(near(inward(arp), mid) and arp[2] == V.frame and arp[3] == edgePoint, t2 .. ": the arrow in the button's middle: " .. tostring(inward(arp)) .. " (" .. mid .. ")")
			check(near(inward(hp), mid) and hp[3] == edgePoint, t2 .. ": the click on the button")
			check((side and h:GetWidth() == H.deep + 5 and h:GetHeight() == H.long) or (not side and h:GetWidth() == H.long and h:GetHeight() == H.deep + 5), t2 .. ": the click the bend's depth and a little more")
			local tc = h.art.texCoord
			check((where == "right" and tc[1] == 1 and tc[2] == 0) or (where ~= "right" and tc[1] == 0 and tc[2] == 1), t2 .. ": the right edge wears the left's art turned over")
		end
		h:GetScript("OnClick")(h); settle(M)
		check(not h.folded and (n.errors or 0) == 0, tag .. ": open again, no errors")
	end
end
do
	-- the files and the tool that draws them
	local function tga(path)
		local f = io.open(path, "rb"); if not f then return nil end
		local h = f:read(18); f:close()
		return h:byte(3), h:byte(13) + h:byte(14) * 256, h:byte(15) + h:byte(16) * 256, h:byte(17), h:byte(18)
	end
	for _, skin in ipairs({ "modern", "classic" }) do
		for _, way in ipairs({ "out", "in" }) do
			local kh, wh, hh, dh, ah = tga("BagSmith/Media/ui-tabhandle-" .. skin .. "-" .. way .. "-h.tga")
			local kv, wv, hv, dv, av = tga("BagSmith/Media/ui-tabhandle-" .. skin .. "-" .. way .. "-v.tga")
			check(wh == 256 and hh == 128 and wv == 128 and hv == 256 and dh == 32 and dv == 32 and kh == 10 and kv == 10 and ah == 8 and av == 8, skin .. ", " .. way .. ": 256 by 128 (and turned), 32-bit, compressed")
		end
	end
	local kc, wc, hc, dc, ac = tga("BagSmith/Media/ui-tabhandle-card-h.tga")
	local kd, wd, hd, dd, ad = tga("BagSmith/Media/ui-tabhandle-card-v.tga")
	check(wc == 64 and hc == 32 and wd == 32 and hd == 64 and dc == 32 and dd == 32 and kc == 10 and kd == 10 and ac == 8 and ad == 8, "the card's handle: 64 by 32 (and turned), 32-bit, compressed")
	local tool = slurp("tools/generate_tab_handle.py")
	check(tool:find("CANVAS = (64, 32)", 1, true) and tool:find("LINE = 12", 1, true) and tool:find("LONG, CHAMFER = 46, 8", 1, true)
		and tool:find("BUTTON, RECESS = 8, 1.5", 1, true) and tool:find("ONE = 1 / 1.45", 1, true), "the tool draws at the measures View.TAB_HANDLE uses")
	local function rings(skin)
		local block = tool:match("'" .. skin .. "': dict%((.-)\n    %)") or tool:match("'" .. skin .. "': dict%((.-)%),\n}")
		local r = block and block:match("rings=%[(.-)%]")
		local count = 0
		for _ in (r or ""):gmatch("%(ONE, %(") do count = count + 1 end
		return count
	end
	check(rings("classic") == 11 and rings("modern") == 4, "each skin's edge in the tool as View.TAB_HANDLE.edge has it (" .. rings("classic") .. " and " .. rings("modern") .. " rings)")
end

------------------------------------------------------------------------
-- 3. Room for it: the list's step and the footer's lift, by skin
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below", tabsCollapsible = true })
	local V = open(n, M)
	local H = n.View.TAB_HANDLE
	local insL, insR = V:ListSteps()
	check(insL == H.step[skin] and insR == 0, skin .. ": the handle on the left: the list steps " .. H.step[skin] .. " from it")
	n:Set("tabPosition", "bottom"); settle(M); V:UpdateTabs(); settle(M)
	local fp = V.footer.points[1]
	local drop = (skin == "classic") and 0 or 6
	check(V.tabsHandleAt == "bottom" and fp and fp[3] == 12 - drop + H.lift[skin], skin .. ": along the bottom the footer lifts " .. H.lift[skin] .. ": " .. tostring(fp and fp[3]))
	n:Set("tabsCollapsible", false); settle(M); V:UpdateTabs(); settle(M)
	fp = V.footer.points[1]
	check(fp and fp[3] == 12 - drop, skin .. ": no handle, no lift")
end
do
	-- a change of skin with the handle on a side: the step follows the skin
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below", tabsCollapsible = true })
	local V = open(n, M)
	local function headerStep()
		local hp = pointOf(V.header, "TOPLEFT")
		return hp and (hp[4] - ((hp[2] == V.title) and (V.belowShift or 0) or 0))
	end
	check(select(1, V:ListSteps()) == 4 and headerStep() == 4, "Modern: a step of 4, the headers with it: " .. tostring(headerStep()))
	n:Set("skin", "classic"); settle(M); V:UpdateTabs(); settle(M)
	check(select(1, V:ListSteps()) == 6 and headerStep() == 6, "to Classic: a step of 6, the headers with it: " .. tostring(headerStep()))
	check((n.errors or 0) == 0, "and no errors")
end

------------------------------------------------------------------------
-- 4. The Collapsible Tabs card: the handle drawn as the real one
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS })
	local P = n.SettingsPanel
	local function handlePiece(spec) for _, r in ipairs(spec) do if r.file then return r end end end
	local left = handlePiece(P.TabsPicture({ tabStyle = "text", tabPosition = "left", tabBottom = "below" }, nil, "outside", true))
	local right = handlePiece(P.TabsPicture({ tabStyle = "text", tabPosition = "right", tabBottom = "below" }, nil, "outside", true))
	local bottom = handlePiece(P.TabsPicture({ tabStyle = "text", tabPosition = "bottom", tabBottom = "below" }, nil, "outside", true))
	check(left and left.file == P.HANDLE_CARD .. "v.tga" and left[5] == "accent" and not left.flip and left[1] == 34.5 and left[3] == 8 and left[4] == 16,
		"on the left: the small tab on the window's edge (its edge on the window's, at 35), in the accent")
	check(right and right.file == P.HANDLE_CARD .. "v.tga" and right.flip and right[1] == 120 - 34.5 - 8, "on the right: the same, turned over")
	check(bottom and bottom.file == P.HANDLE_CARD .. "h.tga" and bottom[1] == 52 and bottom[2] == 30.5 and bottom[3] == 16 and bottom[4] == 8, "along the bottom: along the window's foot, in its middle")
	check(not handlePiece(P.TabsPicture({ tabStyle = "text", tabPosition = "left", tabBottom = "below" }, nil, "outside", false)), "the Off card: no handle")
	-- drawn: the file, turned over on the right; a client without the file draws the plain piece
	local card = { canvas = CreateFrame("Frame") }
	P.DrawPicture(card, { right }, 240, 112)
	local t = card.px[1]
	check(t.texture == P.HANDLE_CARD .. "v.tga" and t.texCoord[1] == 1 and t.texCoord[2] == 0 and t.file == right.file, "drawn from its file, turned over")
	P.DrawPicture(card, { { 1, 1, 4, 4, "block" } }, 240, 112)
	check(t.texture == "Interface\\Buttons\\WHITE8X8" and t.texCoord[1] == 0 and t.texCoord[2] == 1 and t.file == nil, "the same piece used again for a plain one: plain, the right way round")
	local real = t.SetTexture
	t.SetTexture = function(self, p) if p and p:find("tabhandle%-card") then self.texture = nil; return false end return real(self, p) end
	P.DrawPicture(card, { left }, 240, 112)
	check(t.texture == "Interface\\Buttons\\WHITE8X8" and t.file == nil, "a game not restarted since the file came: a plain accent piece, never nothing")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta31: a later beta; the exact version is pinned in tests/run.lua)
	local beta = tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(((beta and beta >= 30) or toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n"), "the TOC is 2.0.0-beta30 or later, with its build day")
	check(not toc:find("tabhandle", 1, true) and not toc:find("layout", 1, true), "art and a test helper, nothing for the TOC")
end
