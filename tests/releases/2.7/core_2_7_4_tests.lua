-- ======== 2.7.4 (Shweep, 22 Dec US Eastern, after beta1: "all tested well, approve production") ========
-- The release: beta1 with the version set, nothing else. Its one fix, for bags that started flickering and never stopped:
-- core_2_7_4_beta1_tests.lua (the flicker, set off) and core_2_7_4_beta1_record_tests.lua (its parts, and /bs flicker).
-- This set pins the release itself: the version, the changelog's 2.7.4 section as shipped, the card, and what someone
-- updating from 2.7.3 finds.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.4" or ver:find("^2%.7%.[5-9]%d*$") or ver:find("^2%.7%.[5-9]%d*%-beta%d+$") or ver:find("^2%.7%.%d%d+") or ver:find("^2%.[8-9]") or ver:find("^2%.%d%d") or ver:find("^[3-9]%."),
	"the TOC's version is 2.7.4, not a beta (or a later release, or a later patch's beta): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.7.4 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.7%.4\n(.-)\n## 2%.7%.3\n")
check(top ~= nil and not log:find("## 2%.7%.4%-beta"), "one 2.7.4 section, right above 2.7.3, no beta sections")
top = "\n" .. (top or "")
local flat = top:gsub("\n  ", " "):gsub("%s+$", "")
check(flat == "\n\nChanged:\n- What's New has a card for this update, on its own button under the 2.7 tab.\n\nFixed:\n"
	.. "- After you opened your bags, your items could start flickering and not stop until a /reload, most likely with 'Auto Width' on. "
	.. "The scrollbar's space kept coming and going, and your items vanished each time. BagSmith no longer gets stuck going round like that.",
	"one changed, one fixed, word for word")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")

------------------------------------------------------------------------
-- The card, as shipped, and what someone updating finds
------------------------------------------------------------------------
local function boot(seen)
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6 }) do M.sizes[b] = size end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = seen, whatsNewButtonSeen = seen,
		whatsNewPatchSeen = { [seen] = true, ["2.7.2"] = true } }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.4"   -- (the mock has no TOC: the release this card is for)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	return n, M
end
do
	local n, M = boot("2.7.3")
	local WN = n.WhatsNew
	local card = { items = {} }
	for _, x in ipairs(WN.ENTRIES) do if x.v == "2.7.4" then card = x end end
	check(card.heading == "BagSmith 2.7.4" and #card.items == 1 and card.opens == nil and card.note == nil and card.art == nil, "the 2.7.4 card: one item, no note, no picture, and it does not open by itself")
	check(card.items[1] == "|cfffac775No More Flickering Bags:|r after you opened your bags, your items could start flickering and not stop until a /reload. BagSmith no longer gets stuck like that.", "its item, as shipped")
	local tabs = WN:Tabs()
	local at
	for i, p in ipairs(tabs[1].primary.v == "2.7.0" and tabs[1].patches or {}) do if p == card then at = i end end
	check(at and tabs[1].patches[at + 1] and tabs[1].patches[at + 1].v == "2.7.3" and tabs[1].patches[at + 2].v == "2.7.2", "its own button under the 2.7 tab, before 2.7.3's and 2.7.2's")
	check(not WN:Pending() and WN:UnseenOpener() == nil, "someone updating from 2.7.3 is shown no card by itself")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), "the bags open: no card")
	check(WN:PatchNew(card) == true and WN:ButtonNew() == true, "NEW on its button and on Settings' What's New button, until it is opened")
	WN:ShowLatest(); M.runTimers(); WN:SelectPatch(at or 1); M.runTimers()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and WN:PatchNew(card) == false, "opened: its notes show, and its NEW is cleared")
	WN:Close(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
	-- /bs flicker is for testing: it works, and /bs help doesn't list it
	local said, print0 = {}, n.Print
	n.Print = function(_, fmt, ...) said[#said + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
	SlashCmdList.BAGSMITH("help")
	n.Print = print0
	said = table.concat(said, "\n")
	check(said:find("Commands:", 1, true) and not said:find("flicker", 1, true), "/bs help does not list /bs flicker")
	SlashCmdList.BAGSMITH("flicker")
	check(BagSmithFlicker and BagSmithFlicker:IsShown() and BagSmithFlicker.text:find("The list never lost its place; this is now", 1, true), "/bs flicker opens, with nothing gone wrong")
	check((n.errors or 0) == 0, "no errors with it")
	_G.BagSmithDB = nil
	local n6 = boot("2.6.0")
	check(n6.WhatsNew:Pending() and n6.WhatsNew:UnseenReleases()[1].v == "2.7.0", "someone coming straight from 2.6.0 still sees the 2.7 card once")
	_G.BagSmithDB = nil
end
