-- ======== 2.7.1 (Shweep, 16 Dec US Eastern, after beta2: "all tested well, approve production") ========
-- The release: beta2, after two betas, for gamepad players. With a gamepad, View is the game's again unless 'View
-- Button Opens Search' is on; Settings' pages go row by row; the on-screen keyboard has its focus outline and sits
-- under the game's pointer; and Settings marks what 2.7 added with its NEW tags again. This set pins the release
-- itself: the version, the changelog's 2.7.1 section as shipped, no What's New card for the patch (Shweep: "we can
-- just leave the button change to a changelog entry"), and what someone updating from 2.7.0 finds. No code changed
-- between beta2 and the release.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.1" or ver:find("^2%.7%.[2-9]%d*$") or ver:find("^2%.7%.[2-9]%d*%-beta%d+$") or ver:find("^2%.7%.%d%d+") or ver:find("^2%.[8-9]") or ver:find("^2%.%d%d") or ver:find("^[3-9]%."),
	"the TOC's version is 2.7.1, not a beta (or a later release, or a later patch's beta): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.7.1 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.7%.1\n(.-)\n## 2%.7%.0\n")
check(top ~= nil and not log:find("## 2%.7%.1%-beta") and not log:find("## 2%.7%.0%-beta"), "one 2.7.1 section, right above 2.7.0, no beta sections")
top = "\n" .. (top or "")
local ch, fx = top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
check(ch and fx and ch < fx and not top:find("\nNew:\n", 1, true), "Changed, then Fixed (a patch: nothing under New)")
check(not top:find("Heads up", 1, true), "no Heads up list: the View change is the Changed entry, by Shweep's word")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(ch and fx and count(ch, fx) == 1 and count(fx, #top) == 4, ("one changed, four fixed (%d, %d)"):format(ch and fx and count(ch, fx) or -1, ch and fx and count(fx, #top) or -1))
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"\n- With a gamepad, the View button now does what it does everywhere else in the game: it moves your gamepad between the interface and your character.",
	"BagSmith used to open your bags' search with it. To get that back, turn on 'View Button Opens Search' in Settings > Windows > Gamepad.",
	"Picking a search box still opens the on-screen keyboard either way, and the card there now lists View with the other buttons.",
	"\n- With a gamepad in Settings, Up and Down now go through a page row by row, all the way to its end, before they reach the buttons at the bottom of the window.",
	"On a long page or a list of search results, they used to jump to those buttons from the last row in view.",
	"\n- Settings marks what's new again. What 2.7 added now wears its NEW tag: 'Hide the Blizzard's Bags Button' in Settings > General, and 'View Button Opens Search'.",
	"\n- With a gamepad, BagSmith's on-screen keyboard now has the same focus outline as its other windows while you type.",
	"\n- In the Classic look, the gamepad's pointer now shows over the keyboard's frame instead of hiding under its border.",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:gsub("^\n%- ", ""):sub(1, 60)) end
local long, dash, gt = false, false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	if line:find("^%s*>") then gt = true end
end
check(not long and not dash and not gt, "no line over 116 characters, no em or en dashes, none starting with >")
check(not flat:find("'Settings", 1, true) and not flat:find("\"Settings", 1, true), "Settings paths not quoted")
check(not flat:find("GamePad", 1, true) and not flat:gsub("Settings > Windows > Gamepad", ""):find("Gamepad", 1, true), "\"gamepad\" with a small p (but for the Gamepad card's own name)")
check(not flat:find("in a fight", 1, true) and not flat:find("add%-on") and not flat:find("game's bags", 1, true) and not flat:find("[Cc]ontroller"), "the words players know: in combat, addon, Blizzard's bags, gamepad")
local _, named = flat:gsub("View Button Opens Search", "")
local _, quoted = flat:gsub("'View Button Opens Search'", "")
check(named == 2 and quoted == 2, "the switch is named twice, each time in single quotes")

------------------------------------------------------------------------
-- What's New: no card for the patch
------------------------------------------------------------------------
local function boot(seen, extra)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = seen, quickOffered = true }
	for k, v in pairs(extra or {}) do _G.BagSmithDB[k] = v end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.1"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, pad
end
do
	local n = boot("2.7.0")
	local WN = n.WhatsNew
	local card = WN:Latest()[1] or {}
	check(card.v == "2.7.0" and card.heading == "A Holiday Gift - One More Update", "the 2.7 card still leads What's New (no 2.7.1 card)")
	check(not slurp("BagSmith/Frames/WhatsNew.lua"):find('v = "2.7.1"', 1, true), "no entry for 2.7.1 in the card's list")
	check(not WN:Pending(), "someone updating from 2.7.0 is shown no card for the patch")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
	local n6 = boot("2.6.0")
	check(n6.WhatsNew:Pending() and n6.WhatsNew:UnseenReleases()[1].v == "2.7.0", "someone coming straight from 2.6.0 still sees the 2.7 card once")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- What someone updating from 2.7.0 finds
------------------------------------------------------------------------
do
	local n, M, pad = boot("2.7.0")
	local C, P = n.Controller, n.SettingsPanel
	check(n.db.ctlViewSearch == false and C:ViewSearches() == false, "View Button Opens Search is off: with a gamepad, View is the game's")
	check(P.ROWS.ctlViewSearch and P.ROWS.ctlViewSearch.label == "View Button Opens Search" and P.ROWS.ctlViewSearch.page == "window", "its switch is on Windows")
	check(#P.CONTROLLER_BUTTONS == 7 and P.CONTROLLER_BUTTONS[7][1] == "View", "the Gamepad card lists View with the other buttons")
	check(P.NEW.release ~= "2.7", "Settings' NEW list was 2.7's, and is a later release's now")   -- (by design since 2.8.0-beta1: each release's NEW list replaces the last; it is 2.8's now)
	check(P.NEW.keys.hideBlizzBagsBtn == nil and P.NEW.added["2.7.1"] == nil, "without 2.7's settings")
	P:Show(); for _ = 1, 4 do M.runTimers() end
	check(not P:NewPage("general") and not P:NewPage("window"), "General and Windows wear no NEW tag for what 2.7 added (what they did in 2.7 is in the 2.7.1-beta2 set)")
	check(not P:IsNew("keys", "hideBlizzBagsBtn") and not P:IsNew("keys", "ctlViewSearch") and not P:IsNew("keys", "ctlWrap"), "nor do the two settings it added")
	check(P.frame.ctlPage == true, "Settings asks for its pages row by row with a gamepad")
	check(C.KB_STRATA == "FULLSCREEN_DIALOG", "the on-screen keyboard is one layer under the game's pointer")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end
