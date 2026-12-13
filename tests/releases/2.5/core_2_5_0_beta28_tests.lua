-- ======== 2.5.0-beta28: wraparound as a setting; Gamepad, the word players see ========
-- Shweep after beta27 (12 Dec): "can we make wraparound a setting, maybe general or windows?"; "think there will be a
-- pref for how it wraps, if it keeps you inside the grid of icons or brings you to the tabs (if they are on the sides.
-- maybe a setting about if wraparound escapes to tabs or stays within the grid?"; "Yes to all above (not the
-- alternative) and ideally this is quick setup if using a controller, with the other controller only setting"; then
-- "build", "call it Gamepad Setup in Quick Setup" and "we should change it all to Gamepad but let you search controller
-- anytime for these".
-- Wrap Around at the Edges (ctlWrap, on) and Wrap Around To (ctlWrapTo: "bags", within your bags; "tabs", out to the tab
-- on that line): Core/Controller.lua C:WrapOn, C:WrapToTabs, C:WrapLink, C:Link's way round, C:WrapChanged; Settings >
-- Windows > Gamepad (the card was Controller), Panel.ROWS, PICTURES, Panel.WrapToWhy; Quick Setup's Gamepad Setup.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function item(id, name, class, subclass, typ, sub) return { id = id, name = name, q = 1, count = 1, stack = 20, class = class, subclass = subclass, type = typ, sub = sub, price = 1 } end
local function shape(food, cloth)
	local all = {}
	for i = 1, food do all[#all + 1] = item(100 + i, "Food " .. i, 0, 5, "Consumable", "Food & Drink") end
	for i = 1, cloth do all[#all + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
	for i = 1, 3 do all[#all + 1] = item(300 + i, "Recipe " .. i, 9, 1, "Recipe", "Leatherworking") end
	for i = 1, 3 do all[#all + 1] = item(400 + i, "Quest " .. i, 12, 0, "Quest", "Quest") end
	local B0, B1 = {}, {}
	for i, it in ipairs(all) do if i <= 16 then B0[#B0 + 1] = it else B1[#B1 + 1] = it end end
	return B0, B1
end
local function boot(p, food, cloth)
	local prof = { skin = "modern", splitView = true, tabPosition = "left", fixW = 700, fixH = 640 }
	for k, v in pairs(p or {}) do prof[k] = v end
	local B0, B1 = shape(food or 1, cloth or 15)
	local n, M, pad, N = S.boot(prof, B0)
	for i, it in ipairs(B1) do M.put(1, i, it) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	local V, C = n.Window.main, n.Controller
	V.ctlEdgeC = C
	n:RefreshViews(true); settle(M, 8); C:Link(V, true); settle(M, 3)
	local byName = {}
	for _, e in ipairs(C:Elements(V)) do byName[e.b.rec and e.b.rec.name or ("[" .. tostring(e.b.laneId) .. "]")] = e.b end
	return n, M, pad, N, V, C, byName
end
local function nm(b)
	if b == nil then return "-" end
	if b == true then return "held" end
	if b == "stay" then return "held" end
	if type(b) == "function" then return "a way round" end
	if type(b) ~= "table" then return tostring(b) end
	if b.rec then return tostring(b.rec.name) end
	if b.laneId then return "[" .. tostring(b.laneId) .. "]" end
	local name = b.GetName and b:GetName()
	return type(name) == "string" and name or "a button"
end
local function mid(b) local l, bt, w, h = b:GetRect(); return l + w / 2, bt + h / 2, w, h end
local function isOut(V, b)
	if b == nil or type(b) ~= "table" then return false end
	local h, tabs
	if V.ctlEdgeC then local _; _, h, _, tabs = V.ctlEdgeC:EdgePieces(V) end   -- (all four: "a and f()" keeps only the first)
	if h and b == h then return true end
	for _, t in ipairs(tabs or {}) do if t == b then return true end end
	for _, t in ipairs(V.tabButtons or {}) do if t == b then return true end end
	return false
end
local function rowEnds(C, V, prefix, side)
	local els = C:Elements(V)
	local out = {}
	for _, e in ipairs(els) do if e.item and e.b.rec.name:find("^" .. prefix) and C:AtRowEdge(els, e, side) then out[#out + 1] = e.b end end
	table.sort(out, function(a, b) local _, ay = mid(a); local _, by = mid(b); return ay > by end)
	return out
end
-- every way round the window was given (pad.links: the raw links, a way round a function)
local function waysRound(pad, V, C)
	local k = 0
	for _, e in ipairs(C:Elements(V)) do
		local l = pad.links[e.b]
		if l then for _, d in ipairs({ "left", "right", "up", "down" }) do if pad.isWrap(l[d]) then k = k + 1 end end end
	end
	return k
end

------------------------------------------------------------------------
-- 1. The settings themselves: on, within your bags; kept as saved; a choice that isn't one dropped
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = boot({})
	check(n.db.ctlWrap == true and n.db.ctlWrapTo == "bags", "new: Wrap Around at the Edges on, Wrap Around To Your Bags")
	check(C:WrapOn() and not C:WrapToTabs(), "the controller reads them so")
	check(waysRound(pad, V, C) > 0, "(setup) on: the bags have ways round")
	local n2 = boot({ ctlWrap = false, ctlWrapTo = "tabs" })
	check(n2.db.ctlWrap == false and n2.db.ctlWrapTo == "tabs", "saved choices kept")
	local n3 = boot({ ctlWrapTo = "sideways" })
	check(n3.db.ctlWrapTo == "bags", "a choice that isn't one: back to Your Bags")
end

------------------------------------------------------------------------
-- 2. Off: no way round anywhere (the bags, the bank's links the same rule, every window): each place as before beta24
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C, byName = boot({ ctlWrap = false })
	check(not C:WrapOn(), "(setup) off")
	check(waysRound(pad, V, C) == 0, "off: the bags have no way round (" .. waysRound(pad, V, C) .. ")")
	-- the right column's row end, nothing further right: held, or the game's own guess, never round to the line's start
	local ends = rowEnds(C, V, "Cloth", "right")
	local ps = N.stops(V.frame)
	local to = ends[1] and N.move(ps, ends[1], "right")
	check(ends[1] and not (type(to) == "table" and to.rec and to.rec.name:find("^Food")), "off: Trade Goods' row end Right doesn't go round to Consumables (" .. nm(to) .. ")")
	check(C:WrapLink(ends[1], "RIGHT", byName["Food 1"], V.frame) == nil, "off: C:WrapLink makes no way round")
	-- a window by the line rule (Settings): no way round either
	local P = n.SettingsPanel
	P:Show(); settle(M, 4); P:ShowPage("window"); settle(M, 4)
	local stops = C:StopsIn(P.frame)
	local want = C:LineWant(stops, nil, P.frame)
	local k = 0
	for _, v in pairs(want) do for _, d in ipairs({ "LEFT", "RIGHT", "UP", "DOWN" }) do if pad.isWrap(v[d]) then k = k + 1 end end end
	check(k == 0, "off: a window by the line rule has no way round (" .. k .. ")")
	P:Hide(); settle(M, 2)
	-- turned on: linked again at once, the ways round back
	n.db.ctlWrap = true; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	check(waysRound(pad, V, C) > 0, "turned on: linked again, the ways round back")
	n.db.ctlWrap = false; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	check(waysRound(pad, V, C) == 0, "and off again: gone again")
	-- a way round kept from before it was turned off answers nothing when pressed
	n.db.ctlWrap = true
	local fn = C:WrapLink(ends[1], "RIGHT", byName["Food 1"], V.frame)
	n.db.ctlWrap = false
	check(type(fn) == "function" and fn() == nil, "a way round made before it was turned off answers nothing")
	-- (c) a window open while it changes (Settings): its links follow at once, with nothing else asking
	n.db.ctlWrap = true; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	P:Show(); settle(M, 4); P:ShowPage("window"); settle(M, 4)
	local function winWays()
		local k2 = 0
		for _, st in ipairs(C:StopsIn(P.frame)) do
			local l = pad.links[st.b]
			if l then for _, d in ipairs({ "left", "right", "up", "down" }) do if pad.isWrap(l[d]) then k2 = k2 + 1 end end end
		end
		return k2
	end
	local before = winWays()
	n.db.ctlWrap = false; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	check(before > 0 and winWays() == 0, ("Settings open: turned off, its ways round gone at once (%d, then %d)"):format(before, winWays()))
	n.db.ctlWrap = true; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	check(winWays() > 0, "and back on: back")
	P:Hide(); settle(M, 2)
	-- a window that doesn't redraw when a setting changes (What's New): linked again all the same (C:WrapChanged)
	local WN = n.WhatsNew
	WN:ShowLatest(); settle(M, 6)
	local f = _G.BagSmithWhatsNew
	local function ways(fr)
		local k3 = 0
		for _, st in ipairs(C:StopsIn(fr)) do
			local l = pad.links[st.b]
			if l then for _, d in ipairs({ "left", "right", "up", "down" }) do if pad.isWrap(l[d]) then k3 = k3 + 1 end end end
		end
		return k3
	end
	local w0 = f and f:IsShown() and ways(f) or -1
	n.db.ctlWrap = false; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	local w1 = f and ways(f) or -1
	n.db.ctlWrap = true; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	local w2 = f and ways(f) or -1
	check(w0 > 0 and w1 == 0 and w2 > 0, ("What's New open: its ways round follow the setting at once (%d, %d, %d)"):format(w0, w1, w2))
	if f then f:Hide() end; settle(M, 2)
	check((n.errors or 0) == 0, "off: no errors")
end
-- (b) Wrap Around To changed alone: the bags linked again to the tabs, and back
do
	local n, M, pad, N, V, C, byName = boot({ ctlWrapTo = "bags", tabPosition = "left" })
	local ends = rowEnds(C, V, "Cloth", "right")
	local b = ends[1]
	local function target() local raw = pad.links[b] and pad.links[b].right; return pad.isWrap(raw) and raw() or raw end
	check(not isOut(V, target()), "(setup) Your Bags: round within the bags")
	n.db.ctlWrapTo = "tabs"; n:Fire("SETTINGS_CHANGED", "ctlWrapTo"); settle(M, 4)
	check(isOut(V, target()), "Wrap Around To changed to Your Tabs: linked again at once, round to the tabs (" .. nm(target()) .. ")")
	n.db.ctlWrapTo = "bags"; n:Fire("SETTINGS_CHANGED", "ctlWrapTo"); settle(M, 4)
	check(not isOut(V, target()), "and back to Your Bags")
end

------------------------------------------------------------------------
-- 3. Your Tabs: round from the side away from the tabs to the tab on that line (or the handle, folded)
------------------------------------------------------------------------
for _, pos in ipairs({ "left", "right" }) do
	for _, fold in ipairs({ false, true }) do
		local label = pos .. (fold and ", folded" or "")
		-- tabs on the left: the right column's row ends go Right; on the right, the left column's (the mirror) Left
		local n, M, pad, N, V, C, byName = boot({ ctlWrapTo = "tabs", tabPosition = pos, tabsCollapsible = fold or nil }, pos == "left" and 1 or 16, pos == "left" and 15 or 2)
		if fold then V:ToggleTabsFold(); settle(M, 4); C:Link(V, true); settle(M, 2) end
		check(C:WrapToTabs(), label .. ": (setup) Your Tabs")
		local away = pos == "left" and "right" or "left"
		local ends = rowEnds(C, V, pos == "left" and "Cloth" or "Food", away)
		local ps = N.stops(V.frame)
		local bad, outs = {}, 0
		for _, b in ipairs(ends) do
			local to = N.move(ps, b, away)
			-- a row's end with the other column beside it that way goes across to it (beta27); the far side's go out
			local _, bs = C:Neighbours(C:Elements(V), { split = true })
			local across = bs[b] and bs[b][away:upper()]
			if across then if to ~= across then bad[#bad + 1] = nm(b) .. " to " .. nm(to) end
			elseif isOut(V, to) then outs = outs + 1
			else bad[#bad + 1] = nm(b) .. " to " .. nm(to) end
		end
		check(outs > 0 and #bad == 0, ("%s: the far side's row ends go round to the tabs (%d; %s)"):format(label, outs, table.concat(bad, "; ")))
		-- and to the tab on that row's own line (the near side's way out: C:SideLines), not just any tab
		local lines = C:SideLines(V, C:Elements(V))
		local off = {}
		for _, b in ipairs(ends) do
			local want = lines and lines.fromList[b]
			local _, bs = C:Neighbours(C:Elements(V), { split = true })
			if want and not (bs[b] and bs[b][away:upper()]) and N.move(ps, b, away) ~= want then off[#off + 1] = nm(b) .. " to " .. nm(N.move(ps, b, away)) end
		end
		if not fold then check(lines ~= nil and #off == 0, label .. ": to the tab on the row's own line (" .. table.concat(off, "; ") .. ")") end
		if fold then
			local _, h = C:EdgePieces(V)
			check(h ~= nil and N.move(ps, ends[#ends], away) == h, label .. ": folded, to the handle (" .. nm(N.move(ps, ends[#ends], away)) .. ")")
		end
		check((n.errors or 0) == 0, label .. ": no errors")
	end
end
-- and Your Bags, the same layout: round within the list, never a tab
do
	local n, M, pad, N, V, C, byName = boot({ ctlWrapTo = "bags", tabPosition = "left" })
	local ends = rowEnds(C, V, "Cloth", "right")
	local ps = N.stops(V.frame)
	local outs = 0
	for _, b in ipairs(ends) do if isOut(V, N.move(ps, b, "right")) then outs = outs + 1 end end
	check(#ends > 0 and outs == 0, "Your Bags: the same row ends never round onto a tab")
	-- with the tabs along the bottom, Your Tabs is Your Bags
	local n2, M2, pad2, N2, V2, C2 = boot({ ctlWrapTo = "tabs", tabPosition = "bottom" })
	local ends2 = rowEnds(C2, V2, "Cloth", "right")
	local ps2 = N2.stops(V2.frame)
	local o2 = 0
	for _, b in ipairs(ends2) do if isOut(V2, N2.move(ps2, b, "right")) then o2 = o2 + 1 end end
	check(#ends2 > 0 and o2 == 0, "tabs along the bottom: Your Tabs goes round within your bags")
	-- one column: its last item's way round stays in the list (it went over every stop, a tab among them)
	local n3, M3, pad3, N3, V3, C3 = boot({ splitView = false, tabPosition = "left" })
	local els = C3:Elements(V3)
	local last
	for _, e in ipairs(els) do if e.item and (not last or e.y > last.y or (e.y == last.y and e.x > last.x)) then last = e end end
	local raw = pad3.links[last.b] and pad3.links[last.b].right
	local t = pad3.isWrap(raw) and raw() or nil
	check(not isOut(V3, t), "one column, Your Bags: the last item's way round never a tab (" .. nm(t) .. ")")
end

------------------------------------------------------------------------
-- 4. Settings > Windows > Gamepad: the rows, greyed with why, found by "controller" too
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = boot({ tabPosition = "left" })
	local P = n.SettingsPanel
	local function more(title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
	local function pick(key) for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == key then return w end end end
	P:Show(); settle(M, 2); P:ShowPage("window"); settle(M, 2)
	check(more("Gamepad") ~= nil and more("Controller") == nil, "the card is Gamepad now")
	P:OpenMore("window/Gamepad", true); P:Refresh(); settle(M, 2)
	local a, b = pick("ctlWrap"), pick("ctlWrapTo")
	check(a and a.text:GetText() == "Wrap Around at the Edges" and b and b.text:GetText() == "Wrap Around To", "its rows: Wrap Around at the Edges, Wrap Around To")
	check(not b.compact, "tabs at the side, on: Wrap Around To can be chosen")
	local words = {}
	for _, c in ipairs(b.cards) do if c:IsShown() then words[#words + 1] = tostring(c.label or (c.text and c.text:GetText())) end end
	n.db.ctlWrap = false; P:Refresh(); settle(M, 2)
	b = pick("ctlWrapTo")
	check(b and b.compact and P.WrapToWhy(n.db) == P.WRAP_OFF_WHY, "off: Wrap Around To greyed, saying why (" .. tostring(P.WrapToWhy(n.db)) .. ")")
	n.db.ctlWrap = true; n.db.tabPosition = "bottom"; P:Refresh(); settle(M, 2)
	b = pick("ctlWrapTo")
	check(b and b.compact and P.WrapToWhy(n.db) == P.WRAP_SIDE_WHY, "tabs along the bottom: greyed, saying why")
	n.db.tabPosition = "left"; n.db.tabsHidden = true
	check(P.WrapToWhy(n.db) == P.WRAP_SIDE_WHY, "tabs hidden: the same")
	n.db.tabsHidden = nil; P:Refresh(); settle(M, 2)
	-- found by either word
	for _, word in ipairs({ "controller", "gamepad", "wrap" }) do
		P:SetQuery(word); settle(M, 2)
		check(pick("ctlWrap") ~= nil, "a search for \"" .. word .. "\" finds Wrap Around at the Edges")
	end
	P:SetQuery(""); settle(M, 2)
	-- the Move & Size note and the fight note's title
	check(P.MOVE_SIZE_TITLE == "With a Gamepad", "Move & Size's note: With a Gamepad")
	P:Hide(); settle(M, 2)
	check((n.errors or 0) == 0, "Settings: no errors")
end

------------------------------------------------------------------------
-- 5. The drawings: inside the card; Your Tabs mirrored with the tabs on the right
------------------------------------------------------------------------
do
	local n = boot({})
	local P = n.SettingsPanel
	local PIC = P.PICTURES
	local ok = true
	for _, f in ipairs({ PIC.ctlWrap[true], PIC.ctlWrap[false], PIC.ctlWrapTo.bags, PIC.ctlWrapTo.tabs }) do
		for _, r in ipairs(f({ tabPosition = "left" })) do if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120.01 or r[2] + r[4] > 56.01 then ok = false end end
	end
	check(ok, "every drawing inside its card")
	local function lit(o) local xs = {}; for _, r in ipairs(o) do if r[5] == "accentfill" then xs[#xs + 1] = r[1] end end return xs end
	local L, R = lit(PIC.ctlWrapTo.tabs({ tabPosition = "left" })), lit(PIC.ctlWrapTo.tabs({ tabPosition = "right" }))
	check(#L == 1 and #R == 1 and L[1] < 40 and R[1] > 80, "Your Tabs: the lit tab at the left, or mirrored at the right")
	check(#lit(PIC.ctlWrapTo.bags({ tabPosition = "left" })) == 0, "Your Bags: no tab lit")
	local function hasBar(o) for _, r in ipairs(o) do if r[5] == "accent" and r[4] >= 10 and r[3] == 2 then return true end end return false end
	check(hasBar(PIC.ctlWrap[false]({})) and not hasBar(PIC.ctlWrap[true]({})), "Off: the arrow stops at a bar")
end

------------------------------------------------------------------------
-- 6. Quick Setup: Gamepad Setup after Place Your Bags, only with the Controller UI on
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = boot({ tabPosition = "left" })
	local QS, P = n.QuickSetup, n.SettingsPanel
	QS:Open(false); settle(M, 4)
	local at, place
	for i, st in ipairs(QS.STEPS) do if st.key == "gamepad" then at = i end; if st.key == "place" then place = i end end
	check(at and place and at == place + 1 and QS.STEPS[at].name == "Gamepad Setup", "Gamepad Setup, right after Place Your Bags")
	QS:Go(at); settle(M, 4)
	local kick
	for _, w in ipairs(P.pools.kicker or {}) do if w:IsShown() then kick = w end end
	check(kick and kick.text:GetText() == "WITH A GAMEPAD", "WITH A GAMEPAD over its question")
	local keys = {}
	for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() then keys[#keys + 1] = w.key end end
	check(table.concat(keys, ",") == "ctlWrap,ctlWrapTo", "its two rows as picture cards (" .. table.concat(keys, ",") .. ")")
	local function tell() for _, st in ipairs(QS.STEPS) do if st.key == "gamepad" then return st.tell() end end end
	check(tell() == QS.TELL.wrapBags, "Your Setup: Within your bags")
	n.db.ctlWrapTo = "tabs"; check(tell() == QS.TELL.wrapTabs, "Your Setup: To your tabs")
	n.db.tabPosition = "bottom"; check(tell() == QS.TELL.wrapBags, "tabs along the bottom: Within your bags")
	n.db.ctlWrap = false; check(tell() == QS.TELL.wrapOff, "off: Stops at the edge")
	n.db.ctlWrap, n.db.ctlWrapTo, n.db.tabPosition = true, "bags", "left"
	-- the place step's word too
	for _, st in ipairs(QS.STEPS) do if st.key == "place" then check(st.kicker == "WITH A GAMEPAD", "Place Your Bags: WITH A GAMEPAD") end end
	-- the Controller UI off: neither step
	local total = #QS.STEPS
	_G.InputUtil.IsGamepadUIEnabled = function() return false end
	QS.RefreshSteps(); settle(M, 2)
	local any = false
	for _, st in ipairs(QS.STEPS) do if st.key == "gamepad" or st.key == "place" then any = true end end
	check(not any and #QS.STEPS == total - 2, "the Controller UI off: no Gamepad Setup, no Place Your Bags")
	_G.InputUtil.IsGamepadUIEnabled = function() return pad.on end
	QS.RefreshSteps(); settle(M, 2)
	check((n.errors or 0) == 0, "Quick Setup: no errors")
end

------------------------------------------------------------------------
-- 7. Gamepad, the word players see; the game's own Controller UI kept as the game names it
------------------------------------------------------------------------
do
	local n = boot({})
	local C, P = n.Controller, n.SettingsPanel
	for _, t in ipairs({ C.COMBAT_NOTE, C.COMBAT_ERROR, C.COMPANION_NOTE, C.TAINT_CLEAN, P.CONTROLLER_INTRO, P.MOVE_SIZE_TITLE }) do
		local rest = tostring(t):gsub("Controller UI", "")
		check(not rest:lower():find("controller", 1, true), "no \"controller\" left: " .. tostring(t):sub(1, 60))
	end
	check(C.COMBAT_NOTE:find("gamepad", 1, true) and C.COMPANION_NOTE:find("Gamepad support", 1, true), "gamepad in its place")
	check(P.CONTROLLER_INTRO:find("game's Controller UI", 1, true), "the game's own option keeps its name")
	local slash = io.open("BagSmith/Core/Slash.lua"):read("*a")
	check(slash:find("Gamepad support is built into BagSmith now.", 1, true) ~= nil and not slash:find("\"Controller support", 1, true), "/bs gamepad: Gamepad support")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("You can turn that off, or send it out to your tabs at the side, in Settings > Windows > Gamepad or in Quick Setup.", 1, true) ~= nil, "the notes: the setting")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("Gamepad support, built in.", 1, true) ~= nil and flat:find("Settings > Windows > Gamepad says what each button does.", 1, true) ~= nil, "the notes: Gamepad")   -- (by design since 2.5.0: RELEASED_25)
	local rest = flat:gsub("Controller UI", "")
	check(not rest:lower():find("controller", 1, true), "the notes: no \"controller\" but the game's Controller UI")
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 28, "the version: 2.5.0-beta28 (or a later beta)")   -- (by design since 2.5.0-beta29: on to the next beta)   -- (by design since 2.5.0: RELEASED_25)
end
