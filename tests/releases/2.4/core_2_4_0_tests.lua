-- ======== 2.4.0 (Shweep, 7 Dec US Eastern: "approve production") ========
-- The release: beta5 (built on his "build beta 5 - prob be last beta if all tests well") plus one change with no beta of
-- its own, the split window beside the row's icon in List view (its set: core_2_4_0_split_window_tests.lua). Five betas
-- from four players' reports and the testers' answers on each: keys in Recent Items, windows from Settings, splitting
-- with Merge Stacks on, the bag bar's free slots by kind of bag, the Modern looting stutter, a split dropped anywhere,
-- the drop area you can read, a split out of Recent Items and beside its own item. This set pins the release itself: the
-- version, the changelog's 2.4.0 section as shipped, and the 2.4 What's New card. Not audited.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.4.0" or ver:find("^2%.4%.[1-9]%d*$") or ver:find("^2%.4%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[5-9]"), "the TOC's version is 2.4.0, not a beta (or a later release, or a later patch's beta): " .. ver)   -- (by design since 2.4.1-beta1: a patch's beta comes after 2.4.0)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.4.0 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.4%.0\n(.-)\n## 2%.3%.2\n")
check(top ~= nil and not log:find("## 2%.4%.0%-beta"), "one 2.4.0 section, right above 2.3.2, no beta sections")
top = "\n" .. (top or "")
check(not top:find("Heads up", 1, true), "no Heads up list: nothing changes for someone who updates and changes nothing, and no new files")
local nw, ch, fx = top:find("\nNew:\n", 1, true), top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
check(nw and ch and fx and nw < ch and ch < fx, "New, Changed, Fixed")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(count(nw, ch) == 3 and count(ch, fx) == 1 and count(fx, #top) == 6, "three new, one changed, six fixed (" .. count(nw, ch) .. ", " .. count(ch, fx) .. ", " .. count(fx, #top) .. ")")
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"\n- The bag bar now shows your free slots by kind of bag",
	"\n- Keys in Recent Items, in Settings > Dynamic Sections > Recent Items Options.",
	"\n- You can drop a stack you split anywhere in your bags and it goes to a free slot",
	"\n- The drop area you see when you carry an item over your bags is easier to read",
	"\n- Keys you already had could show up in Recent Items again each time you logged in.",
	"\n- With Merge Stacks on, a stack you split was merged right back",
	"\n- A stack you split could show up in Recent Items as if it were new.",
	"\n- In List view, the window for splitting a stack opened at the far right of your bags. It now opens beside the item's icon.",
	"\n- Sections on a Tab and Moved Items opened behind Settings",
	"\n- With your bags open in the Modern look, each item you looted could make the game stutter",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:sub(4, 60)) end
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")

------------------------------------------------------------------------
-- What's New: the 2.4 card, as shipped
------------------------------------------------------------------------
package.loaded.mock = nil
local M = require("mock")
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.3.2" }
_G.BagSmithWhatsNew = nil
local n = M.loadAddon("BagSmith")
n.version = "2.4.0"
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local card = n.WhatsNew:Latest()[1] or {}
check(card.v == "2.4.0" and card.heading == "BagSmith 2.4" and #(card.items or {}) == 4, "the 2.4 card leads, four bullets")
check(n.WhatsNew:Pending() and n.WhatsNew:UnseenReleases()[1].v == "2.4.0", "someone updating from 2.3.2 sees it once")
local items = table.concat(card.items or {}, "\n")
check(items:find("Drop it anywhere in your bags and it goes to a free slot.", 1, true) and items:find("Settings > Dynamic Sections > Recent Items Options", 1, true),
	"its words as shipped: the split bullet, the Keys in Recent Items path")
check(not items:find("\226\128\148") and not items:find("\226\128\147"), "no em or en dashes")
check((n.errors or 0) == 0, "no errors")
