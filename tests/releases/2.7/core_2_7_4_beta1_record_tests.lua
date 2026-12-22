-- ======== 2.7.4-beta1: one rescue, the list's place, the record of what the window did ========
-- The parts of the flicker's fix, one at a time (what it was, and the fix as a whole: core_2_7_4_beta1_tests.lua), and
-- /bs flicker. Shweep: "how do I test this if I have no clue why it happens?" The window keeps a short record of what it
-- did, since what first sets the flicker off in his game isn't known.
--   1. One rescue.  2. The list's place.  3. The record.  4. The card, the changelog, the build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local T = dofile("tests/truetime.lua")
local FPS, boot = T.FPS, T.boot

------------------------------------------------------------------------
-- 1. One rescue
------------------------------------------------------------------------
do
	local n, M, G, V, frames = boot()
	ToggleAllBags(); frames(70)
	local function low() for _, q in ipairs(V.scroll.points) do if q[1] == "BOTTOMRIGHT" then return q[5] end end end
	local y, chrome, w, h, gen = low(), V.lastChrome, V.frame:GetWidth(), V.frame:GetHeight(), V.layoutGen
	local lost = true
	local valid = V.scroll.IsRectValid
	V.scroll.IsRectValid = function(x) if lost then return false end return valid(x) end
	local redraws, moves, real, sp = {}, 0, V.Refresh, V.scroll.ClearAllPoints
	V.Refresh = function(s, f, why) redraws[#redraws + 1] = why or "asked for"; return real(s, f, why) end
	V.scroll.ClearAllPoints = function(...) moves = moves + 1; return sp(...) end
	V:EnsureListPlaced(1)
	lost = false
	frames(10)
	check(#redraws == 1 and redraws[1] == "placed", "a rescue redraws once (" .. table.concat(redraws, ", ") .. "; on 2.7.3 three times)")
	check(moves == 1 and low() == y + 1, "and moves the list once, 1 px, left there (" .. moves .. " moves)")
	check(V.layoutGen == gen, "it is no real change: a scrollbar just shown stays (2.2.1's rule)")
	check(V.lastChrome == chrome and V.frame:GetWidth() == w and V.frame:GetHeight() == h, "the 1 px isn't counted: the window keeps its size")
	local rescued = #redraws
	V:Refresh(true); frames(5); V:Refresh(true); frames(5)
	check(V.placeNudge == 1 and V.lastChrome == chrome and V.frame:GetHeight() == h and #redraws == rescued + 2, "nor in the redraws after it, while the list stands 1 px off (" .. tostring(V.lastChrome) .. " against " .. tostring(chrome) .. ", " .. (#redraws - rescued) .. " redraws)")
	-- the next one, should it be needed, moves it back
	lost = true
	V:EnsureListPlaced(2)
	lost = false
	check(low() == y and V.placeNudge == nil, "a second rescue moves it back: a real move every time")
	-- closed and opened: in its own place
	lost = true; V:EnsureListPlaced(3); lost = false
	check(low() == y + 1, "(a third: 1 px off again)")
	V.Refresh, V.scroll.ClearAllPoints = nil, sp
	ToggleAllBags(); frames(4); ToggleAllBags(); frames(4)
	check(low() == y and V.placeNudge == nil, "the bags closed and opened again: the list back in its own place")
	-- the canvas waits for the list's place
	lost = true
	local attached, ssc = 0, V.scroll.SetScrollChild
	V.scroll.SetScrollChild = function(...) attached = attached + 1; return ssc(...) end
	V:RefreshCanvas("test"); frames(3)
	check(attached == 0, "the canvas isn't attached again while the list has no place")
	lost = false
	frames(2)
	check(attached == 1, "and is, once, as soon as it has one")
	lost = true
	V:RefreshCanvas("test"); frames(30); lost = false; frames(5)
	check(attached == 1 and V.canvasWaits > n.View.CANVAS_WAITS, "it doesn't wait for ever")
	V.scroll.SetScrollChild = ssc
	check((n.errors or 0) == 0, "one rescue: no errors")
end

------------------------------------------------------------------------
-- 2. The list's place
------------------------------------------------------------------------
do
	local n, M, G, V, frames = boot()
	ToggleAllBags(); frames(30)
	local moves, cap = 0, V.scroll.ClearAllPoints
	V.scroll.ClearAllPoints = function(...) moves = moves + 1; return cap(...) end
	V:PlaceScroll(); V:Refresh(true); V:Refresh(true); frames(3)
	check(moves == 0, "redraws with nothing changed leave the list where it is (" .. moves .. " moves; on 2.7.3 one or two a redraw)")
	V.barHidden = not V.barHidden; V:PlaceScroll()
	check(moves == 1, "the scrollbar's lane taken or given back: placed again")
	V.barHidden = not V.barHidden; V:PlaceScroll()
	n:Set("travelMode", true); n:ToggleTravel(); frames(5)
	check(moves >= 3, "and with what it hangs from changed (Travel Mode)")
	V.scroll.ClearAllPoints = cap
	check(#V.scroll.points == 2, "always by its two corners")
	check((n.errors or 0) == 0, "the list's place: no errors")
end

------------------------------------------------------------------------
-- 3. The record
------------------------------------------------------------------------
do
	local n, M, G, V, frames = boot()
	ToggleAllBags(); frames(70)
	local t = V:TraceText()
	check(t:find("The list never lost its place; this is now", 1, true) and t:find("Window %d+x%d+") and t:find("Scrollbar o", 1, true) and t:find("Above the list: toolbar", 1, true) and t:find("gamepad on", 1, true), "how things are: the sizes, the scrollbar, what the list hangs from, the gamepad")
	check(t:find("the list's checks start (opened)", 1, true) and t:find("redraw %(forced%): items %d+ tall"), "and what the window did: who started the checks, each redraw")
	-- one rescue, and it worked: kept as well, or a fix that works at once would never tell what set it off
	local valid = V.scroll.IsRectValid
	V.scroll.IsRectValid = function() return false end
	V:EnsureListPlaced(1)
	V.scroll.IsRectValid = valid
	frames(5)
	for _ = 1, 40 do V:Refresh(true) end
	t = V:TraceText()
	check(t:find("KEPT from when the list lost its place (try 1)", 1, true) and t:find("NO PLACE for the list (check 1, try 1)", 1, true) and t:find("the list placed again 1 times", 1, true), "one rescue that worked: the lines before it are kept, and counted")
	-- a second one later doesn't take its place; three with nothing changed between, a worse time, do, and are shown later
	-- however much has happened since
	V.scroll.IsRectValid = function() return false end
	V:EnsureListPlaced(2)
	check(V.keptTrace.try == 1 and not V:TraceText():find("(check 2,", 1, true), "the first time is the one kept")
	V:Refresh(true)
	for i = 1, 3 do V:EnsureListPlaced(i); frames(1) end
	V.scroll.IsRectValid = nil
	V.scroll.IsRectValid = function() return true end
	for _ = 1, 40 do V:Refresh(true) end
	t = V:TraceText()
	check(t:find("KEPT from when the list lost its place (try 3)", 1, true) and t:find("NO PLACE for the list (check 3, try 3)", 1, true), "after three rescues in a row: the lines that led there are kept")
	local lines = select(2, t:gsub("\n", "\n")) + 1
	check(lines <= n.View.TRACE_LINES + 5, "one screen of it (" .. lines .. " lines)")
	local wrapped = 0
	for line in (t .. "\n"):gmatch("(.-)\n") do wrapped = wrapped + math.ceil(#line / 105) end
	check(wrapped * 12 <= 600 - 38 - 42, "and it fits its window with the long lines on two (" .. wrapped .. " lines of 12)")
	check(#V.trace <= n.View.TRACE_LINES, "a few lines in memory, never more (" .. #V.trace .. ")")
	check(BagSmithDB.trace == nil and BagSmithCharDB.trace == nil, "nothing of it is saved")
	-- the scrollbar's change, and the size it gives the window
	local L, tall = V.Layout, 100
	V.Layout = function(...) L(...); return tall end
	V:Refresh(true); tall = 2000; V:Refresh(true); frames(2)
	local all = {}
	for _, e in ipairs(V.trace) do all[#all + 1] = e[2] end
	all = table.concat(all, "\n")
	check(all:find("SCROLLBAR on: items 2000 tall, room %d+") and all:find("the list's checks start %(window %d+x%d+ to %d+x%d+%)"), "the scrollbar coming, with the numbers it was decided from, and the window's new size")
	check((V.barTurns or 0) >= 1 and V:TraceText():find("the scrollbar on or off " .. V.barTurns .. " times", 1, true), "and counted")
	V.Layout = nil
	SlashCmdList.BAGSMITH("flicker")
	local f = BagSmithFlicker
	check(f and f:IsShown() and f.text == V:TraceText() and f.edit:GetText() == f.text, "/bs flicker shows it")
	f.close:GetScript("OnClick")(f.close)
	check(not f:IsShown(), "its Close button closes it")
	local other = n.Window.bank
	check(other == nil or other.trace == nil, "the bags window only")
	check((n.errors or 0) == 0, "the record: no errors" .. ((n.errorLog and n.errorLog[1]) and (" (" .. n.errorLog[1] .. ")") or ""))
end

------------------------------------------------------------------------
-- 4. The card, the changelog, the build
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.7.3", whatsNewButtonSeen = "2.7.3", whatsNewPatchSeen = { ["2.7.3"] = true, ["2.7.2"] = true } }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.4"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local WN = n.WhatsNew
	local e
	for _, x in ipairs(WN.ENTRIES) do if x.v == "2.7.4" then e = x end end
	check(e and e.heading == "BagSmith 2.7.4" and #e.items == 1 and e.opens == nil and e.note == nil, "2.7.4's card: one item, not opening by itself")
	check(e and e.items[1] == "|cfffac775No More Flickering Bags:|r after you opened your bags, your items could start flickering and not stop until a /reload. BagSmith no longer gets stuck like that.", "its words")
	local tabs = WN:Tabs()
	check(tabs[1].v == "2.7.0" and tabs[1].patches[1] == e and tabs[1].patches[2].v == "2.7.3" and tabs[1].patches[3].v == "2.7.2", "a button under the 2.7 tab, before 2.7.3's")
	check(not WN:Pending() and WN:PatchNew(e) and WN:ButtonNew(), "someone updating from 2.7.3: nothing opens, NEW says there is something to read")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.4\n(.-)\n## 2%.7%.3\n") or ""
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\n- After you opened your bags, your items could start flickering and not stop until a /reload, most likely with 'Auto Width' on.", 1, true) ~= nil, "the changelog: the flicker, as a player saw it")
	check(flat:find("BagSmith no longer gets stuck going round like that.", 1, true) ~= nil, "and what is so now")
	local long, dash = false, false
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = true end; if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end end
	check(sec ~= "" and not long and not dash and not flat:find("/bs flicker", 1, true), "no line over 116 characters, no dashes, and nothing about the testing command")
	local ver = slurp("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n\r]+)") or ""
	local a, b, c, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	a, b, c, beta = tonumber(a), tonumber(b), tonumber(c), tonumber(beta)
	check(a and (a > 2 or (a == 2 and (b > 7 or (b == 7 and (c > 4 or (c == 4 and (beta == nil or beta >= 1))))))), "the version: 2.7.4-beta1 or later (" .. ver .. ")")
	_G.BagSmithDB = nil
end
