-- ======== 2.5.0-beta32 (the revised release candidate): NEW on the Gamepad card ========
-- Shweep on beta31 (13 Dec): "why doesn't Gamepad in Windows get a new tag for primary and secondary settings
-- section?", "anywhere else missing it for this release?", then "go ahead w/ a revised RC".
-- Frames/SettingsPanel.lua Panel.NEW (2.5's): the Gamepad card on Windows (heads), Wrap Around at the Edges and Wrap
-- Around To inside it (keys), the Move & Size Your Bags button (buttons), beside Teozard's two (beta18).
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function boot(skin, padOn, extra)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = padOn and dofile("tests/controller.lua")(M, { on = true }) or nil
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = "2.4.1" }
	for k, v in pairs(extra or {}) do _G.BagSmithDB[k] = v end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.5.0-beta32"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function tagOn(b) return (b and b.newTag and b.newTag:IsShown()) and true or false end
local function navOf(P, page) for _, b in ipairs(P.navButtons or {}) do if b.page == page then return b end end end
local function card(P, title) for _, m in ipairs(P.pools.more or {}) do if m:IsShown() and m.title == title then return m end end end
local function row(P, key)
	for _, pool in ipairs({ "pick", "check", "seg", "step", "dropdown" }) do
		for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end
	end
end
local function button(P, label)
	for _, b in ipairs(P.pools.btn or {}) do
		local t = (type(b.label) == "table" and b.label.text) or (b.GetText and b:GetText())
		if b:IsShown() and t == label then return b end
	end
end

------------------------------------------------------------------------
-- 1. 2.5's NEW list
------------------------------------------------------------------------
-- (by design since 2.7.1-beta2: each release's NEW list replaces the last, and this one was 2.5's: the Gamepad card on
-- Windows, its two wraparound rows, the Move & Size Your Bags button, and Teozard's two. 2.6.0 and 2.7.0 shipped with
-- the list still naming 2.5, so these checks went on passing and nothing those releases added wore a tag (Shweep, 17
-- Dec: "we had no new tags for 2.7 so should fix that", "this is second time that got missed"). The list is a later
-- release's now. What 2.5 listed is still in Settings and wears no tag; what wears one is checked by the set of the
-- release that lists it.)
do
	local n, M, P = boot("modern")
	local N = P.NEW
	check(N.release ~= "2.5", "the list is a later release's now")
	check(N.heads["window/Gamepad"] == nil, "the Gamepad card is not among the release's own entries (a patch may name it again, for a setting it adds there)")
	check(N.keys.ctlWrap == nil and N.keys.ctlWrapTo == nil, "Wrap Around at the Edges and Wrap Around To are no longer listed")
	check(N.buttons["Move & Size Your Bags"] == nil, "nor the Move & Size Your Bags button")
	check(N.keys.allCombined == nil and N.keys.__recentTab == nil, "nor Teozard's two")
	check(not P:InRelease("keys", "ctlWrap") and not P:InRelease("keys", "ctlWrapTo") and not P:InRelease("buttons", "Move & Size Your Bags"),
		"none of them is this release's (searching \"new\" no longer finds them)")
	check(P.MOVE_SIZE_BUTTON == "Move & Size Your Bags", "(the button's own words, as before)")
end

------------------------------------------------------------------------
-- 2. In Settings, in both looks: there, and no longer NEW
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, true)
	n.version = P.NEW.release .. ".0"   -- (at the release the list names: its own entries would show, 2.5's must not)
	P:Show(); settle(M)
	P:ShowPage("window"); settle(M)
	local g = card(P, "Gamepad")
	check(g ~= nil and not tagOn(g), skin .. ": the Gamepad card is there, with no NEW for what 2.5 put in it")
	P:OpenMore("window/Gamepad", true); P:Refresh(); settle(M)
	check(row(P, "ctlWrap") ~= nil and not tagOn(row(P, "ctlWrap")), skin .. ": Wrap Around at the Edges is there, no longer NEW")
	check(row(P, "ctlWrapTo") ~= nil and not tagOn(row(P, "ctlWrapTo")), skin .. ": Wrap Around To is there, no longer NEW")
	local b = button(P, "Move & Size Your Bags")
	check(b ~= nil and not tagOn(b), skin .. ": with the Controller UI on, Move & Size Your Bags is there, no longer NEW")
	check(not P:InRelease("keys", "ctlWrap"), skin .. ": (nor found by a search for \"new\")")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local n, M, P = boot("modern")
	n.version = P.NEW.release .. ".0"
	P:Show(); settle(M)
	check(not tagOn(navOf(P, "sections")) and not tagOn(navOf(P, "dynamic")), "Sections and Dynamic Sections no longer wear NEW for Teozard's two")
	-- a first install: nothing is new
	local n2, M2, P2 = boot("modern", false, { whatsNewSeen = nil })
	P2:MarkAllNewSeen()
	P2:Show(); settle(M2)
	check(not tagOn(navOf(P2, "window")) and not P2:NewPage("window"), "a first install: Windows wears no NEW")
end

------------------------------------------------------------------------
-- 3. Show Input Legend: a callout in the Gamepad card and Quick Setup's Gamepad Setup
------------------------------------------------------------------------
-- Shweep (13 Dec): "add in Quick Setup on the dedicated Gamepad page and same in settings a Callout that if you are using
-- Controller - we highly suggest having 'Show Input Legend' enabled to fully realize all input functions available to
-- you at any given time"
local function legendNote(P)
	for _, w in ipairs(P.pools.mininote or {}) do
		local t = w.title and ((w.title.GetText and w.title:GetText()) or w.title.text)
		if w:IsShown() and t == "Show Input Legend" then return w end
	end
end
local function noteText(w) return w and ((w.text.GetText and w.text:GetText()) or w.text.text) or "" end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, true)
	P:Show(); settle(M); P:ShowPage("window"); settle(M)
	P:OpenMore("window/Gamepad", true); P:Refresh(); settle(M)
	local w = legendNote(P)
	check(w ~= nil, skin .. ": the Gamepad card holds the Show Input Legend callout")
	check(noteText(w):find("we highly suggest turning on 'Show Input Legend' in the game's controller settings", 1, true) ~= nil, skin .. ": its words: turn on 'Show Input Legend'")
	check(not noteText(w):find("\226\128\148"), skin .. ": no dash")
	-- searching: the card found by "legend", the callout not drawn (as every callout)
	P:SetQuery("input legend"); settle(M)
	check(legendNote(P) == nil, skin .. ": while searching, no callout")
	check(row(P, "ctlWrap") ~= nil, skin .. ": and a search for \"input legend\" finds the Gamepad card (its rows)")
	P:SetQuery(""); settle(M)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local n, M, P = boot("modern", true)
	local QS = n.QuickSetup
	QS:Open(false); settle(M)
	local at, combat
	for i, st in ipairs(QS.STEPS) do if st.key == "gamepad" then at = i end; if st.key == "combat" then combat = i end end
	check(at ~= nil, "(setup) Quick Setup's Gamepad Setup, with the Controller UI on")
	QS:Go(at); settle(M)
	check(legendNote(P) ~= nil, "Quick Setup's Gamepad Setup holds the callout too")
	if combat then QS:Go(combat); settle(M); check(legendNote(P) == nil, "and no other step does (Combat)") end
	check((n.errors or 0) == 0, "Quick Setup: no errors")
end

------------------------------------------------------------------------
-- 5. Filters, a window of its own beside the bags
-- Shweep on beta31: "when filters window is up you can get dropped behind it back to the bag", "seems to happen if you
-- go the edge of the filters window and keep going left or right", "doesn't seem like it is being treated like a
-- proper window, can't switch to it either", and "can we have filters window go the the left or right of the bag
-- window from now on and not directly over it by default". Frames/Popups.lua: built on its own (it was inside the bags
-- window, its buttons the bags' too: their links led its outer edges to the bags' pieces beside it), handed over as
-- BagSmith's other windows are, closed with its window, placed beside it (Popups:PlaceFilters).
------------------------------------------------------------------------
local S = dofile("tests/navsweep.lua")
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function stripWords(pad, f) local ft = f.ctlStrip; return (ft and ft.shown) and pad.prompts(ft) or {} end
local function glowing(f) local face = f.ctlFace; return (face and face.ctlGlow and face.ctlGlow:IsShown()) and true or false end
local function jumpHint(f, which) local face = f.ctlFace; local h = face and face.ctlHints and face.ctlHints[which]; return (h and h:IsShown()) and true or false end
local function beside(f, win)
	local fl, fr, wl, wr = f:GetLeft(), f:GetRight(), win:GetLeft(), win:GetRight()
	if not (fl and fr and wl and wr) then return nil end
	if fr <= wl then return "left" elseif fl >= wr then return "right" end
	return nil
end
-- every way out of each of its stops, by the links set on them (a way round answered as the game would ask)
local function waysOut(pad, C, f)
	local mine, out = {}, {}
	for _, s in ipairs(C:StopsIn(f)) do mine[s.b] = true end
	for b in pairs(mine) do
		for _, d in ipairs({ "up", "down", "left", "right" }) do
			local o = pad.links[b] and pad.links[b][d]
			if pad.isWrap and pad.isWrap(o) then o = o() end
			if type(o) == "table" and not mine[o] then out[#out + 1] = d end
		end
	end
	return out, mine
end
for _, skin in ipairs({ "modern", "classic" }) do
	local L = " (" .. skin .. ")"
	local n, M, pad, N = S.boot({ skin = skin })
	local C, V, Pp = n.Controller, n.Window.main, n.Popups
	C:Link(V, true); S.settle(M)
	pad.select(V.frame, C:FirstItem(V)); S.settle(M)
	check(pad.focused == V.frame, "(setup) your bags have the gamepad" .. L)
	Pp:OpenFilters(V, "browse"); S.settle(M)
	local f = Pp.filter
	check(f:GetParent() ~= V.frame, "Filters is a window of its own, not inside the bags window" .. L)
	check(pad.focused == f and pad.current == f.checks[1], "opened, it has the gamepad, on its first choice" .. L)
	check(f.ctlWindow == true and f.ctlStripKind == "window", "handed over as BagSmith's other windows are" .. L)
	local w = stripWords(pad, f)
	check(has(w, "PAD1 Select") and has(w, "PADLTRIGGER/PADRTRIGGER Switch Window") and has(w, "PAD2 Close"),
		"its strip: Select, Switch Window, Close" .. L .. " (" .. table.concat(w, ", ") .. ")")
	check(glowing(f), "it glows while it has the gamepad" .. L)
	-- the report: its buttons the bags' too, and its edges leading into the bags
	local inBags = 0
	local _, mine = waysOut(pad, C, f)
	for _, s in ipairs(C:ViewStops(V)) do if mine[s.b] then inBags = inBags + 1 end end
	check(next(mine) ~= nil and inBags == 0, "none of its buttons is the bags' (" .. inBags .. ")" .. L)
	C:Link(V, true); S.settle(M)
	local out = waysOut(pad, C, f)
	check(#out == 0, "the bags linked again: no press leads out of Filters into the bags (" .. table.concat(out, ", ") .. ")" .. L)
	pad.click(f.checks[2]); S.settle(M)   -- a filter changed: the bags filter and are linked again
	C:Link(V, true); S.settle(M)
	out = waysOut(pad, C, f)
	check(#out == 0 and pad.focused == f, "a filter changed: still none, Filters still has the gamepad" .. L)
	S.check("Filters" .. L, N, f, f.checks[1])
	-- the triggers, both ways
	local side = beside(f, V.frame)
	check(side ~= nil, "Filters stands beside the bags, not over them" .. L)
	local toBags = side == "left" and "right" or "left"
	check(pad.trigger(toBags) and pad.focused == V.frame, "a trigger: the bags" .. L)
	check(jumpHint(f, side) and not glowing(f), "Filters shows the trigger back to it, unlit" .. L)
	check(pad.trigger(side) and pad.focused == f and glowing(f), "the other trigger: Filters again (switching to it works)" .. L)
	pad.back(f); S.settle(M)
	check(not f:IsShown() and pad.focused == V.frame, "Back closes it, the gamepad back on the bags" .. L)
	check((n.errors or 0) == 0, "no errors" .. L)
end

-- its place
do
	local n, M, pad = S.boot({ skin = "modern" })
	local V, Pp = n.Window.main, n.Popups
	local win = V.frame
	local function at(x)   -- the bags' top left at x
		win:ClearAllPoints(); win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, 700); S.settle(M)
	end
	local function open() Pp:OpenFilters(V, "browse"); S.settle(M); return Pp.filter end
	local sw = UIParent:GetWidth()
	at(sw - (win:GetWidth() or 540) - 40)
	local f = open()
	check(beside(f, win) == "left", "bags at the screen's right: Filters to their left")
	check(math.abs((f:GetTop() or 0) - (win:GetTop() or -1)) < 1, "top to top with the bags")
	check(math.abs((win:GetLeft() - f:GetRight()) - Pp.FILTERS_GAP) < 1, "a small gap between them")
	f:Hide(); S.settle(M)
	at(40)
	f = open()
	check(beside(f, win) == "right", "bags at the screen's left: to their right")
	f:Hide(); S.settle(M)
	-- the side with more room when both fit
	at(math.floor((sw - (win:GetWidth() or 540)) / 2) + 30)
	f = open()
	check(beside(f, win) == "left", "both sides fit: the one with more room (left)")
	f:Hide(); S.settle(M)
	-- past the tabs standing on that side
	at(sw - (win:GetWidth() or 540) - 40)
	local tp = V.TabsPast
	V.TabsPast = function(_, s) return s == "left" and 36 or 0 end
	f = open()
	check(math.abs((win:GetLeft() - f:GetRight()) - (Pp.FILTERS_GAP + 36)) < 1, "past the bags' tabs on that side")
	V.TabsPast = tp
	f:Hide(); S.settle(M)
	-- past the Currency Drawer when it's open there; opening it moves Filters along
	f = open()
	n.Drawer.side = nil
	n.db.side = "left"; n.Drawer:Show(); S.settle(M)
	local d = n.Drawer.frame
	check(d:IsShown() and n.Drawer.side == "left", "(setup) the Currency Drawer open on the bags' left")
	check(f:GetRight() <= d:GetLeft() + 0.5, "the drawer opened: Filters moves past it, not over it")
	n.Drawer:Hide(); S.settle(M)
	check(math.abs((win:GetLeft() - f:GetRight()) - Pp.FILTERS_GAP) < 1, "the drawer closed: beside the bags again")
	f:Hide(); S.settle(M)
	-- moved by the player: kept
	f = open()
	f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 500); f.moved = true
	f:Hide(); S.settle(M)
	f = open()
	check(math.abs((f:GetLeft() or 0) - 100) < 1, "moved by the player: it opens where they put it")
	f.moved = nil
	f:Hide(); S.settle(M)
	-- drawn at the bags' Scale, as it was inside them
	-- (the mock keeps a scale set and doesn't read it back: the game's GetScale, as the window's own)
	win.GetScale = function(self) return self.scale or 1 end
	n.db.scale = 0.8; n:Fire("SETTINGS_CHANGED", "scale"); V:ApplySize(); S.settle(M)
	f = open()
	check(math.abs((f.scale or 1) - 0.8) < 0.001 and math.abs((f.scale or 1) - win:GetScale()) < 0.001, "drawn at the bags' Scale")
	n.db.scale = 1; V:ApplySize(); n:Fire("SETTINGS_CHANGED", "scale"); S.settle(M)
	check(math.abs((f.scale or 0) - 1) < 0.001 and beside(f, win) ~= nil, "Scale changed while open: it follows, still beside")
	-- closes with its window, and doesn't come back on its own
	win:Hide(); S.settle(M)
	check(not f:IsShown(), "the bags closed: Filters closes with them")
	n.Window:Show(); S.settle(M)
	check(not f:IsShown(), "the bags opened again: Filters stays closed until asked for")
	check((n.errors or 0) == 0, "its place: no errors")
end
-- the bank's Filters: beside the bank, and closed with it while your bags stay open
do
	local n, M = S.boot({ skin = "modern" })
	M.fire("BANKFRAME_OPENED"); S.settle(M)
	local main, bank, Pp = n.Window.main, n.Window.bank, n.Popups
	check(bank and bank.frame:IsShown() and main.frame:IsShown(), "(setup) the bank open beside your bags")
	Pp:OpenFilters(bank, "browse"); S.settle(M)
	local bf = Pp.filters[bank]
	check(bf and bf:IsShown() and bf:GetParent() ~= bank.frame, "the bank's Filters: a window of its own")
	check(beside(bf, bank.frame) ~= nil, "beside the bank, not over it")
	bank:Hide(); S.settle(M)   -- (the bank's window on its own: leaving the banker closes your bags too, and they close every Filters)
	check(not bank.frame:IsShown() and main.frame:IsShown(), "(setup) the bank's window closed, your bags still open")
	check(not bf:IsShown(), "the bank's Filters closes with the bank")
	check((n.errors or 0) == 0, "the bank's Filters: no errors")
end
-- with the mouse (no gamepad)
do
	local n, M = boot("classic")
	n.Window:Show(); settle(M)
	local V = n.Window.main
	n.Popups:OpenFilters(V, "browse"); settle(M)
	local f = n.Popups.filter
	check(f:IsShown() and f:GetParent() ~= V.frame, "with the mouse: Filters opens, a window of its own")
	n.Popups:ToggleFilters(V); settle(M)
	check(not f:IsShown(), "the Filter button closes it again")
	check((n.errors or 0) == 0, "with the mouse: no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	-- (by design since 2.5.0-beta33: on to the next beta)
	local b = tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)") or "") or 0
	check(RELEASED_25 or b >= 32, "the version: 2.5.0-beta32 or later")   -- (by design since 2.5.0: RELEASED_25)
end
