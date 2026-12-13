-- ======== 2.5.0 (Shweep, 13 Dec US Eastern: "build production") ========
-- The release: beta34, the release candidate (beta31 to beta34: the What's New card, the keyboard's close button, NEW on
-- the Gamepad card, the 'Show Input Legend' note, Filters beside the bags, the card's quoted names, the ways into the
-- list as it shows when pressed), after thirty betas of gamepad support built into BagSmith, with Teozard's two
-- (All Tab Shows Combined, Recent Tab), Library Books and the Tooltip rule. This set pins the release itself: the
-- version, the changelog's 2.5.0 section as shipped (consolidated at production, its Heads up list, the names in
-- single quotes), and the 2.5 What's New card. Not audited.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0" or ver:find("^2%.5%.[1-9]%d*$") or ver:find("^2%.5%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0, not a beta (or a later release, or a later patch's beta): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.5.0 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n")
check(top ~= nil and not log:find("## 2%.5%.0%-beta"), "one 2.5.0 section, right above 2.4.1, no beta sections")
top = "\n" .. (top or "")
local hu, nw, ch, fx = top:find("\n*Heads up:*\n", 1, true), top:find("\nNew:\n", 1, true), top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
check(hu and nw and ch and fx and hu < nw and nw < ch and ch < fx, "Heads up, New, Changed, Fixed")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(count(hu, nw) == 4 and count(nw, ch) == 9 and count(ch, fx) == 7 and count(fx, #top) == 2,
	("four heads up, nine new, seven changed, two fixed (%d, %d, %d, %d)"):format(count(hu, nw), count(nw, ch), count(ch, fx), count(fx, #top)))
-- the Heads up list in italics, each line of it
local headsOk = true
for item in top:sub(hu, nw):gmatch("\n(%- %*.-%*)\n") do if not item:find("%*$") then headsOk = false end end
for item in top:sub(hu, nw):gmatch("\n%- ([^*][^\n]*)") do headsOk = false end
check(headsOk, "the Heads up list in italics, its heading too")
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"With the game's 'Controller UI' on, BagSmith now works with your gamepad by itself",
	"Your bags close when a fight starts",
	"'Move to Section' is one row now",
	"Quality is called 'Rarity' everywhere now",
	"The Filters window opens beside your bags now, instead of on top of them.",
	"\n- Gamepad support, built in.",
	"\n- BagSmith's own windows work with your gamepad too",
	"\n- Type with your gamepad",
	"\n- Move and size your bags with your gamepad: choose 'Move & Size' from 'More Actions'",
	"\n- Settings > Windows > Gamepad shows what each button does",
	"'Show Input Legend'",
	"\n- 'All Tab Shows Combined', in Settings > Sections",
	"\n- 'Recent Tab', in Settings > Dynamic Sections",
	"Thanks to Teozard!",
	"\n- Library Books: a section of its own",
	"\n- Your own sections can look at an item's tooltip: add a 'Tooltip' rule in Settings > Custom Sections",
	"\"library's collection\"",
	"\n- About & Support has a Special Thanks: legendiguess",
	"\n- The Filters window opens beside your bags, on whichever side has room",
	"dressing-room cursor",
	"\n- New installs start with narrower bags",
	"\n- Global Inventory shows a Loading line",
	"\n- The 'Combined', 'By Section' and 'By Bag' buttons along the top of your bags grow to fit their words",
	"\n- In Icons view, your bags could go blank after switching tabs",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:gsub("^\n%- ", ""):sub(1, 60)) end
check(select(2, flat:gsub("Thanks to Teozard!", "")) == 2, "Teozard thanked for both of theirs")
-- the rules for every line
local long, dash, gt = false, false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	if line:find("^%s*>") then gt = true end
end
check(not long and not dash and not gt, "no line over 116 characters, no em or en dashes, none starting with >")
local letters = {}
for _, w in ipairs({ "LT", "RT", "LB", "RB" }) do if flat:find("%f[%w]" .. w .. "%f[%W]") then letters[#letters + 1] = w end end
for _, w in ipairs({ "A", "B", "X", "Y" }) do if flat:find("[%s%(]" .. w .. "[%s%.,;:%)]") then letters[#letters + 1] = w end end
check(#letters == 0, "no button letters (" .. table.concat(letters, ", ") .. ")")
check(flat:find("dressing-room cursor", 1, true) and not top:find("dressing%-room\n"), "\"dressing-room cursor\" on one line")
check(not flat:find("'Settings", 1, true), "Settings paths not quoted")

------------------------------------------------------------------------
-- What's New: the 2.5 card, as shipped
------------------------------------------------------------------------
package.loaded.mock = nil
local M = require("mock")
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.1" }
_G.BagSmithWhatsNew = nil
local n = M.loadAddon("BagSmith")
n.version = "2.5.0"
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local card = n.WhatsNew:Latest()[1] or {}
check(card.v == "2.5.0" and card.heading == "BagSmith 2.5" and #(card.items or {}) == 9, "the 2.5 card leads, nine bullets")
check(n.WhatsNew:Pending() and n.WhatsNew:UnseenReleases()[1].v == "2.5.0", "someone updating from 2.4.1 sees it once")
local items = table.concat(card.items or {}, "\n")
check(items:find("turn on the game's 'Controller UI'", 1, true) and items:find("turn on 'All Tab Shows Combined' in Settings > Sections", 1, true)
	and items:find("Turn on 'Recent Tab' in Settings > Dynamic Sections", 1, true), "its words as shipped, the names in single quotes")
check(not items:find("\226\128\148") and not items:find("\226\128\147"), "no em or en dashes")
check((n.errors or 0) == 0, "no errors")
