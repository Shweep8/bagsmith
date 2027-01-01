-- ======== 2.5.0-beta31 (the release candidate): the keyboard's close button; the 2.5 What's New card ========
-- Shweep on beta30 (12 Dec): "can't navigate up to close button in keyboard"; "can I get a what's new written following
-- our rules for it written plainly and with normal spoken and understandable phrasing", its sixth bullet "should be more
-- about Recent section as a Tab in addiion to or instead of"; then "build a beta w/ the keyboard close button fix and
-- the what's new and let's make it a RC".
-- Core/Controller.lua: the Classic frame's X a stop again (C:Keyboard), C:KeyClose, C:KeyLinks (Up from Clear to it, its
-- own ways), C:KeyChosen (the ring round it), the keys strip's Select word Close on it. Frames/WhatsNew.lua: the 2.5
-- card, first in WN.ENTRIES. Modern's keyboard has no X (Back closes it): unchanged.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function keyboard(skin, numbers)
	local n, M, pad, N = S.boot({ skin = skin })
	local V, C = n.Window.main, n.Controller
	if numbers then
		local P = n.SettingsPanel
		P:Show(); settle(M, 3)
	end
	C:TypeIn(V.search); settle(M, 3)
	-- (the mock's UIPanelCloseButton template has no size; the game's is 32 square)
	local x = C:KeyClose(C.kb)
	if x and (x:GetWidth() or 0) == 0 then x:SetSize(32, 32); C:KeyLinks(C.kb); settle(M, 1) end
	return n, M, pad, N, V, C, C.kb
end
local function words(pad, name)
	local out = {}
	for _, c in ipairs(pad.calls or {}) do local w = c:match("^prompt " .. name .. " (.*)$"); if w then out[#out + 1] = w end end
	return out
end

------------------------------------------------------------------------
-- 1. Classic: the keyboard's X, reachable from Clear
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C, kb = keyboard("classic")
	local x = C:KeyClose(kb)
	local clear = kb.clear
	check(kb:IsShown() and x ~= nil and clear and clear:IsShown(), "(setup) Classic: the keyboard open, its frame's X and Clear showing")
	check(not pad.ignored[x] and not x.smartNavigationIgnored, "the X is a stop (it was passed over since beta12)")
	check(pad.go(clear, "up") == x, "Up from Clear: the X above it (it went round to Done)")
	check(pad.go(x, "down") == clear, "Down from the X: back to Clear")
	check(pad.go(x, "left") == C.STAY and pad.go(x, "right") == C.STAY, "Left and Right from the X: held, nothing beside it")
	local up = pad.go(x, "up")
	local function nmk(b) if type(b) ~= "table" then return tostring(b) end return tostring(b.kbId or (b.GetName and b:GetName()) or "a button") end
	check(type(up) == "table" and up ~= x, "Up from the X: round to the bottom of its column (" .. nmk(up) .. ")")
	-- the line rule run again (a choice in the window): the X's ways kept
	C:LinkLines(kb)
	check(pad.go(clear, "up") == x and pad.go(x, "down") == clear and pad.go(x, "left") == C.STAY, "linked again by the line rule: the X's ways kept")
	-- chosen: the ring round it, the strip's Select word Close; off it again, Type
	pad.select(kb, x); settle(M, 2)
	check(kb.onClose == true and kb.ring:IsShown() and kb.ring.points and kb.ring.points[1][2] == x, "the X chosen: the ring round it")
	local strip = kb.ctlStrip
	local typeItem
	for _, it in ipairs(C:StripList("keys", kb)) do if it.id == "Type" then typeItem = it end end
	check(typeItem and type(typeItem.label) == "function" and typeItem.label() == (FRAME_ACTION_CLOSE or "Close"), "on the X, Select says Close")
	pad.select(kb, clear); settle(M, 2)
	check(not kb.onClose and typeItem.label() == C.STRIP_TYPE and kb.chosen == clear, "back on Clear: Type, the ring on Clear")
	-- pressed: the keyboard closes, as Back does
	pad.select(kb, x)
	local click = x:GetScript("OnClick")
	check(click ~= nil, "(setup) the X has its click")
	click(x, "LeftButton"); settle(M, 3)
	check(not kb:IsShown() and not (C.keyboard and C.keyboard.open), "Select on the X: the keyboard closes")
	check((n.errors or 0) == 0, "Classic keyboard: no errors")
end
do
	-- Wrap Around at the Edges off: Up from the X held
	local n, M, pad, N, V, C, kb = keyboard("classic")
	n.db.ctlWrap = false; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 3)
	C:KeyLinks(kb)
	local x = C:KeyClose(kb)
	check(pad.go(x, "up") == C.STAY or pad.go(x, "up") == nil, "Wrap Around off: Up from the X goes nowhere")
	check(pad.go(kb.clear, "up") == x, "and Up from Clear still to the X")
end

do
	-- the look changed to Modern with the keyboard open: the X hidden, no longer a stop; Clear's Up round to Done again
	local n, M, pad, N, V, C, kb = keyboard("classic")
	local x = C:KeyClose(kb)
	check(x ~= nil and pad.go(kb.clear, "up") == x, "(setup) Classic, Up from Clear to the X")
	n.db.skin = "modern"; n:Fire("SETTINGS_CHANGED", "skin"); settle(M, 3)
	C:KeyLinks(kb)
	check(not x:IsShown() and C:KeyClose(kb) == nil, "changed to Modern: the X hidden, no stop of its own")
	local up = pad.go(kb.clear, "up")
	check(up ~= x and up ~= nil and up ~= C.STAY, "and Up from Clear round to Done again, not to the hidden X")
end

------------------------------------------------------------------------
-- 2. Modern: no X, as before
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C, kb = keyboard("modern")
	check(C:KeyClose(kb) == nil, "Modern: the keyboard has no X (Back closes it)")
	local up = pad.go(kb.clear, "up")
	check(up ~= nil and up ~= C.STAY, "Up from Clear: round to Done, as before")
end

------------------------------------------------------------------------
-- 3. The 2.5 What's New card
------------------------------------------------------------------------
local function bootWN(seen, version, skin)
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = seen }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if version then n.version = version end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
do
	local n = bootWN("2.4.1", "2.5.0-beta31")
	local WN = n.WhatsNew
	local card = WN:Latest()[1] or {}
	check((WN.ENTRIES[1].v == "2.5.0" or WN.ENTRIES[2].v == "2.5.0" or WN.ENTRIES[3].v == "2.5.0" or WN.ENTRIES[4].v == "2.5.0" or WN.ENTRIES[5].v == "2.5.0" or WN.ENTRIES[6].v == "2.5.0" or WN.ENTRIES[7].v == "2.5.0") and card.v == "2.5.0" and card.heading == "BagSmith 2.5", "the 2.5 card leads")   -- (by design since 2.7.3-beta2: 2.7.3's update one more above it)   -- (by design since 2.6.0-beta5: the 2.6 card is above it in the list; for someone on 2.5 the 2.5 card still leads)   -- (by design since 2.6.1-beta1: and 2.6.1's update above that)   -- (by design since 2.7.5: 2.7.5's update one more above it)
	check(#(card.items or {}) == 9, "nine bullets (" .. #(card.items or {}) .. ")")
	check(WN:Pending() and WN:UnseenReleases()[1].v == "2.5.0", "someone updating from 2.4.1 sees it once, the beta counting as 2.5.0")
	local items = table.concat(card.items or {}, "\n")
	local titles = {}
	for t in items:gmatch("|cfffac775(.-):|r") do titles[#titles + 1] = t end
	check(table.concat(titles, " | ") == "Gamepad Support, Built In | Type With Your Gamepad | Move and Resize With Your Gamepad | Gamepad Settings | Everything in One Grid on All | Recent Items as a Tab | Library Books Get Their Own Section | Custom Sections Can Check Tooltips | A Shorter Item Menu",
		"its titles, in gold, in order (" .. table.concat(titles, " | ") .. ")")
	check(items:find("You don't need the separate BagSmith Gamepad add-on anymore.", 1, true) ~= nil, "the companion no longer needed")
	-- (by design since 2.5.0-beta33: the names a player turns on or picks in single quotes, 'Recent Items' among them)
	check(items:find("use it alongside the 'Recent Items' section, or turn the section off and keep just the tab", 1, true) ~= nil, "the sixth: Recent as a tab, alongside or instead of the section")
	check(select(2, items:gsub("Thanks, Teozard!", "")) == 2, "Teozard thanked for both of theirs")
	check(not items:find("\226\128\148") and not items:find("\226\128\147"), "no em or en dashes")
	local plain = items:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	check(not plain:find("[Cc]ontroller [^U]") and not plain:find("[Cc]ontrollers"), "gamepad, not controller (the game's Controller UI kept)")
	-- (the word "A", as in A Shorter Item Menu, is a word; a button letter would stand alone or before "button")
	local bad = {}
	for _, w in ipairs({ "B", "X", "Y", "LB", "RB", "LT", "RT" }) do if plain:find("%f[%w]" .. w .. "%f[%W]") then bad[#bad + 1] = w end end
	if plain:find("%f[%w]A%f[%W][%p]") or plain:find("%f[%w]A button") or plain:find("press A%f[%W]") then bad[#bad + 1] = "A" end
	check(#bad == 0, "no button letters (" .. table.concat(bad, ", ") .. ")")
	-- every direction a link to its place in Settings
	local said = select(2, items:gsub("Settings > ", ""))
	local linked = WN.Linkify(items)
	local links = {}
	for key, heading in linked:gmatch("|Hbagsmith:settings:([%w]+):([^|]*)|h") do links[#links + 1] = key .. (heading ~= "" and ("/" .. heading) or "") end
	check(said == 5 and #links == 5, "each of its five directions is a link (" .. said .. " said, " .. table.concat(links, ", ") .. ")")
	check(table.concat(links, ", ") == "window, window/Gamepad, sections, dynamic, custom", "to Windows, Windows' Gamepad card, Sections, Dynamic Sections and Custom Sections (" .. table.concat(links, ", ") .. ")")
	local P = n.SettingsPanel
	local pages = {}
	for _, p in ipairs(P:PageLabels()) do pages[p[1]] = true end
	check(pages.window and pages.sections and pages.dynamic and pages.custom, "(those pages are Settings' own)")
	-- the tabs: the last five releases, 2.5 first
	local tabs = WN:Tabs()
	check(#tabs == 5 and tabs[1].v == "2.5.0" and tabs[5].v == "2.1.0", "the card's tabs: 2.5 to 2.1 (" .. tostring(tabs[1] and tabs[1].v) .. " to " .. tostring(tabs[#tabs] and tabs[#tabs].v) .. ")")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- someone who has seen 2.5 doesn't again
	local n2 = bootWN("2.5.0", "2.5.0-beta31")
	check(not n2.WhatsNew:Pending(), "2.5 already seen: no card")
	local n3 = bootWN("2.4.1", "2.4.1")
	check(n3.WhatsNew:Latest()[1].v == "2.4.0", "on 2.4.1 the 2.5 card isn't shown (it isn't out yet there)")
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- opened, in both looks: on 2.5's tab, every bullet drawn, the card on the screen, the body scrolling if need be
	local n, M = bootWN("2.4.1", "2.5.0-beta31", skin)
	n.WhatsNew:ShowLatest(); for _ = 1, 3 do M.runTimers() end
	local f = _G.BagSmithWhatsNew
	check(f and f:IsShown() and f.sel == 1, skin .. ": the card opens on 2.5's tab")
	local h = f and f:GetHeight() or 0
	local screen = UIParent:GetHeight() or 768
	check(h > 0 and h <= screen, skin .. ": the card fits on the screen (" .. h .. " of " .. screen .. ")")
	check(f and (f.contentH or 0) > 0 and ((f.contentH or 0) <= (f.bodyH or 0) + 0.5 or (f.body.ScrollBar == nil or f.body.ScrollBar:IsShown() ~= false)), skin .. ": its bullets fit, or the body scrolls to them")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("In the Classic look, the keyboard wears the same window frame as your bags, and Up from Clear reaches its close button.", 1, true) ~= nil, "the notes: the keyboard's close button")   -- (by design since 2.5.0: RELEASED_25)
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 31, "the version: 2.5.0-beta31 (or a later beta)")   -- (by design since 2.5.0-beta32: on to the revised candidate)   -- (by design since 2.5.0: RELEASED_25)
end
