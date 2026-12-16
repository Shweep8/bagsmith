-- ======== 2.7.0 (Shweep, 16 Dec US Eastern: "italics work, approve production") ========
-- The release: beta10, after ten betas. A holiday gift for gamepad players: Bind to Action Bar without leaving
-- BagSmith, a chooser laid out as the game's own bar. A button for Blizzard's bags, one press for everyone. The loot
-- window in front of the bags, the game's own and other addons'. The Disenchant Helper counting every disenchant. An
-- icon on every entry of an item's menu. The What's New window wider, its scrollbar inside it, its note in italics from
-- the first moment. There was no 2.6.1: its three betas are part of this. This set pins the release itself: the
-- version, the changelog's 2.7.0 section as shipped, and the 2.7 What's New card in Shweep's words. No code changed
-- between beta10 and the release.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.0" or ver:find("^2%.7%.[1-9]%d*$") or ver:find("^2%.7%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[8-9]") or ver:find("^[3-9]%."), "the TOC's version is 2.7.0, not a beta (or a later release, or a later patch's beta): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.7.0 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.7%.0\n(.-)\n## 2%.6%.0\n")
check(top ~= nil and not log:find("## 2%.7%.0%-beta") and not log:find("## 2%.6%.1"), "one 2.7.0 section, right above 2.6.0, no beta sections and no 2.6.1")
top = "\n" .. (top or "")
local nw, ch = top:find("\nNew:\n", 1, true), top:find("\nChanged:\n", 1, true)
check(nw and ch and nw < ch and not top:find("\nFixed:\n", 1, true), "New, then Changed (nothing in 2.6.0 that 2.7.0 fixes)")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(nw and ch and count(nw, ch) == 2 and count(ch, #top) == 4, ("two new, four changed (%d, %d)"):format(nw and ch and count(nw, ch) or -1, nw and ch and count(ch, #top) or -1))
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"\n- With a gamepad, put anything you can use on your action bar without leaving BagSmith: press Y on it and pick 'Bind to Action Bar', then press the button you want it on.",
	"You see your whole bar while you choose, it asks before replacing anything, and X takes back the last change. It can't be used in combat.",
	"\n- A button for Blizzard's bags, at the top right of your bags beside 'Global Inventory'. Click it and Blizzard's own bags open this once, for the few things only they can do.",
	"Close them and BagSmith is back, and 'Open with the Bag Keybind' stays just as you set it. It can't be used in combat.",
	"To hide the button, turn on 'Hide the Blizzard's Bags Button' in Settings > General.",
	"\n- The loot window now stays in front of your bags, whether it is the game's own or another addon's. If the two share a spot on your screen, your loot is always in plain view.",
	"\n- The Disenchant Helper now counts every disenchant, not only the ones started with its 'Disenchant' button. Disenchant something straight from your bags and it still learns from the result.",
	"\n- Every entry in an item's menu has its own icon now, so each one is quicker to spot.",
	"\n- The What's New window is wider, so each update's notes take fewer lines. When notes are long enough to scroll, the scrollbar now sits inside the window, beside them.",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:gsub("^\n%- ", ""):sub(1, 60)) end
local long, dash, gt = false, false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	if line:find("^%s*>") then gt = true end
end
check(not long and not dash and not gt, "no line over 116 characters, no em or en dashes, none starting with >")
check(not flat:find("'Settings", 1, true) and not flat:find("GamePad", 1, true) and not flat:find("Gamepad", 1, true), "Settings paths not quoted, \"gamepad\" with a small p")
check(not flat:find("in a fight", 1, true) and not flat:find("add%-on") and not flat:find("game's bags", 1, true), "\"in combat\", \"addon\", \"Blizzard's bags\": the words players know")
local letters = {}
for _, w in ipairs({ "LT", "RT", "LB", "RB" }) do if flat:find("%f[%w]" .. w .. "%f[%W]") then letters[#letters + 1] = w end end
check(#letters == 0, "no shoulder-button letters in the changelog (" .. table.concat(letters, ", ") .. ")")

------------------------------------------------------------------------
-- What's New: the 2.7 card, as shipped
------------------------------------------------------------------------
package.loaded.mock = nil
local M = require("mock")
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.6.0" }
_G.BagSmithWhatsNew = nil
local n = M.loadAddon("BagSmith")
n.version = "2.7.0"
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local WN = n.WhatsNew
local card = WN:Latest()[1] or {}
check(card.v == "2.7.0" and card.heading == "A Holiday Gift - One More Update" and #(card.items or {}) == 6 and card.opens == nil, "the 2.7 card leads, under Shweep's heading, six items, opening by itself as a release's does")
check(WN:Pending() and WN:UnseenReleases()[1].v == "2.7.0", "someone updating from 2.6.0 sees it once")
local items = table.concat(card.items or {}, "\n")
local titles = {}
for t in items:gmatch("|cfffac775(.-):|r") do titles[#titles + 1] = t end
check(table.concat(titles, " | ") == "Bind to Action Bar | See Before You Choose | A Button for Blizzard's Bags | Your Loot in Plain View | Every Disenchant Counts | Icons in the Item Menu",
	"its titles (" .. table.concat(titles, " | ") .. ")")
for _, s in ipairs({
	"with a gamepad, press Y on something you can use and pick 'Bind to Action Bar'. Press the button you want it on, and it's there.",
	"the chooser shows your whole bar, so free buttons are easy to find. It asks before replacing anything, and X takes back the last change.",
	"for the few other things only Blizzard's bags can do, click the new button at the top right of your bags and Blizzard's own bags open this once. Close them and BagSmith is back, with 'Open with the Bag Keybind' left just as you set it. To hide the button, turn on 'Hide the Blizzard's Bags Button' in Settings > General.",
	"the loot window now stays in front of your bags, whether it's the game's own or another addon's. If the two share a spot on your screen, your loot is never hidden.",
	"the Disenchant Helper now counts items you disenchant yourself, not only the ones started with its 'Disenchant' button, and it learns from them too.",
	"every entry in an item's menu has its own icon now, so each one is quicker to spot.",
}) do check(items:find(s, 1, true) ~= nil, "its words as shipped: " .. s:sub(1, 50)) end
check(card.note == "Why a button for Blizzard's bags? Blizzard blocks addons from starting certain actions, so there are still a few things BagSmith's bags can't do for you. The button is there for those times. And since Blizzard was blocking us from using their Bind to Action Bar UI, we just shrugged and built our own. Think of this update as a holiday gift for everyone who plays with a gamepad, and the 'real' final update before the holiday break. Happy holidays!",
	"its note, word for word")
check(card.art and card.art.file == "Interface\\AddOns\\BagSmith\\Media\\ui-blizzard-bags-large.tga" and card.art.caption == "The new 'Blizzard's Bags' button, at the top right of your bags beside 'Global Inventory'.", "its picture, and where the button is")
check(card.remind and card.remind.before == "2.6.0" and card.remind.text == "|cfffac775New to 2.6?|r Click the 2.6 tab above for everything else that's new, like seeing the bags your alts have equipped.", "and, for someone who never saw 2.6's card, where to find it")
local all = items .. "\n" .. tostring(card.note) .. "\n" .. tostring(card.art and card.art.caption)
check(not all:find("\226\128\148") and not all:find("\226\128\147"), "no em or en dashes on the card")
check(not all:find("add%-on") and not all:find("in a fight", 1, true) and not all:find("Gamepad", 1, true), "addon, in combat, gamepad: the words players know")
check(WN.Linkify(card.items[3]):find(WN.LINK_COLOR, 1, true) ~= nil, "Settings > General on the card is a link")
-- the card's window
local src = slurp("BagSmith/Frames/WhatsNew.lua")
check(src:find("local WIDTH, PAD, LOGO = 612, 16, 32", 1, true) ~= nil and WN.MAX_BODY == 360, "the card is 612 wide, its notes' room at most 360 tall")
check(WN.NOTE_FONT == "Interface\\AddOns\\BagSmith\\Media\\Fonts\\Inter-Italic.ttf" and #slurp("BagSmith/Media/Fonts/Inter-Italic.ttf") > 20000, "the note's italic file ships with the addon")
-- someone who saw the card in a beta doesn't get it again
BagSmithDB.whatsNewSeen = "2.7.0"
check(not WN:Pending(), "a tester who saw it in a beta isn't shown it again")
check((n.errors or 0) == 0, "no errors")
