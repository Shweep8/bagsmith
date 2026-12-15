-- ======== 2.6.0 (Shweep, 15 Dec US Eastern: "approve production") ========
-- The release: beta7, after seven betas. Other characters' bags and bank bags on the bag bar (a player's question: who
-- needs the bag that just dropped), the bank window's own character picker and its link button, Library Books by item
-- ID, Modern's gamepad outline, What's New on 'Got It', the ItemTree bridge, /bs perf, the refill in place when nothing
-- moves, and the fixes of the self-audit Shweep allowed in place of an outside one ("not this one - feel free to self
-- audit tho"). This set pins the release itself: the version, the changelog's 2.6.0 section as shipped, and the 2.6
-- What's New card in Shweep's words. No code changed between beta7 and the release.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.6.0" or ver:find("^2%.6%.[1-9]%d*$") or ver:find("^2%.6%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[7-9]") or ver:find("^[3-9]%."), "the TOC's version is 2.6.0, not a beta (or a later release, or a later patch's beta): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.6.0 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.6%.0\n(.-)\n## 2%.5%.3\n")
check(top ~= nil and not log:find("## 2%.6%.0%-beta"), "one 2.6.0 section, right above 2.5.3, no beta sections")
check(log:find("\n## 2%.5%.3\n.-\n## 2%.5%.2\n.-\n## 2%.5%.1\n.-\n## 2%.5%.0\n") ~= nil, "the three hotfixes' sections under it, in order")
top = "\n" .. (top or "")
local nw, ch, fx = top:find("\nNew:\n", 1, true), top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
check(nw and ch and fx and nw < ch and ch < fx, "New, Changed, Fixed")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(count(nw, ch) == 3 and count(ch, fx) == 7 and count(fx, #top) == 4,
	("three new, seven changed, four fixed (%d, %d, %d)"):format(count(nw, ch), count(ch, fx), count(fx, #top)))
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"\n- See which bags your other characters have equipped, not only what's in them: pick a character in the top left",
	"Their bank bags show the same way on the 'Bank' tab of your bags, and in the bank window when you're at the bank",
	"BagSmith finds them in the game's own list of bags, quietly and never in combat.",
	"\n- The bank window has a character picker of its own.",
	"The link button beside it lets the bank window pick its own character instead",
	"\n- /bs perf shows how long BagSmith takes to read your bags, to draw your bags window and to settle its item borders",
	"\n- 'Library Books' now finds Forever's library books by their item IDs, so all 40 go in it",
	"\n- With a gamepad in the Modern look, the window you're on glows with a simple outline along its edge",
	"\n- In the Classic look, the bank window keeps a row under its title for its new character picker",
	"\n- BagSmith now says \"in combat\" everywhere it used to say \"in a fight\".",
	"\n- Ready for ItemTree: once ItemTree treats BagSmith's windows as bags",
	"\n- With a gamepad, What's New takes the gamepad as it opens, on its 'Got It' button",
	"\n- Less redrawing: when a stack's count changes and nothing moves, like loot landing on a stack you already have",
	"\n- A bag you take off your bag bar no longer shows up in 'Recent Items' as if you'd just found it.",
	"\n- With Sharpie's Gear Judge, BagSmith asks about upgrades for gear only again.",
	"\n- Clean Up from the bank window no longer sorts your own bags and bank while that window shows another character's bank.",
	"Its broom is greyed there and says why.",
	"\n- If the bank closes while you're in combat, BagSmith's bank window now closes when combat ends.",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:gsub("^\n%- ", ""):sub(1, 60)) end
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
check(#letters == 0, "no shoulder-button letters (" .. table.concat(letters, ", ") .. ")")
check(not flat:find("'Settings", 1, true) and not flat:find("GamePad", 1, true), "Settings paths not quoted, \"gamepad\" with a small p")
check(select(2, flat:gsub("in a fight", "")) == 1, "\"in a fight\" only where the entry about it quotes it")

------------------------------------------------------------------------
-- What's New: the 2.6 card, as shipped
------------------------------------------------------------------------
package.loaded.mock = nil
local M = require("mock")
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.5.3" }
_G.BagSmithWhatsNew = nil
local n = M.loadAddon("BagSmith")
n.version = "2.6.0"
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local card = n.WhatsNew:Latest()[1] or {}
check(card.v == "2.6.0" and card.heading == "BagSmith 2.6" and #(card.items or {}) == 5, "the 2.6 card leads, five items")
check(n.WhatsNew:Pending() and n.WhatsNew:UnseenReleases()[1].v == "2.6.0", "someone updating from 2.5.3 sees it once")
local items = table.concat(card.items or {}, "\n")
local titles = {}
for t in items:gmatch("|cfffac775(.-):|r") do titles[#titles + 1] = t end
check(table.concat(titles, " | ") == "See the Bags Your Alts Have Equipped | A Character Picker on Your Bank | Library Books in Any Language | A Cleaner Gamepad Highlight | Less Redrawing",
	"its titles (" .. table.concat(titles, " | ") .. ")")
for _, s in ipairs({
	"you could already see what's in an alt's bags. Now you can see the bags themselves: with the bag bar open (the center button in the footer), pick an alt in the top left dropdown and each bag they have equipped shows, so you know who needs the next bag you find. Their bank bags show on the 'Bank' tab too.",
	"the bank window has its own alt picker now. The link button beside it keeps your bank on the same alt as your bags, or unlink it so your bank can pick its own.",
	"the built-in 'Library Books' section now holds all currently known library books, whatever language your game is in. It falls back to tooltip data if needed.",
	"in the Modern look, the window your gamepad is on glows with a simple outline, in the color you picked in the game's gamepad settings.",
	"when a stack's count changes and nothing moves, like loot landing on a stack you already have, BagSmith updates those items in place instead of a full bag refresh.",
}) do check(items:find(s, 1, true) ~= nil, "its words as shipped: " .. s:sub(1, 50)) end
check(not items:find("\226\128\148") and not items:find("\226\128\147") and not items:find(" - ", 1, true), "no dashes")
check(not items:find("/bs perf", 1, true), "/bs perf is the changelog's, not the card's")
-- someone who saw the card in a beta doesn't get it again
BagSmithDB.whatsNewSeen = "2.6.0"
check(not n.WhatsNew:Pending(), "a tester who saw it in a beta isn't shown it again")
check((n.errors or 0) == 0, "no errors")
