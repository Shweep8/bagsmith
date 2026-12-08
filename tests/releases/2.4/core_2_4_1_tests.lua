-- ======== 2.4.1 (Shweep, 7 Dec US Eastern: "all tested well, approve production") ========
-- The hotfix: 2.4.1-beta1 as he tried it, plus the version. Keys always in Keys; Prevent Accidental Clicks in Combat on
-- its own (with the one-time migration for profiles with the fade off); Brighten on Mouseover in combat, in Settings and
-- Quick Setup (their set: core_2_4_1_beta1_tests.lua). This set pins the release itself: the version and the changelog's
-- 2.4.1 section as shipped. No What's New entry (patches have none). Not audited.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.4.1" or ver:find("^2%.4%.[2-9]%d*$") or ver:find("^2%.4%.%d%d+$") or ver:find("^2%.[5-9]"), "the TOC's version is 2.4.1, not a beta (or a later release): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.4.1 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.4%.1\n(.-)\n## 2%.4%.0\n")
check(top ~= nil and not log:find("## 2%.4%.1%-beta"), "one 2.4.1 section, right above 2.4.0, no beta sections")
top = "\n" .. (top or "")
check(not top:find("Heads up", 1, true), "no Heads up list: nothing changes for someone who updates and changes nothing (the migration keeps the bags as they were), and no new files")
local nw, ch, fx = top:find("\nNew:\n", 1, true), top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
check(nw and ch and fx and nw < ch and ch < fx, "New, Changed, Fixed")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(count(nw, ch) == 1 and count(ch, fx) == 1 and count(fx, #top) == 2, "one new, one changed, two fixed (" .. count(nw, ch) .. ", " .. count(ch, fx) .. ", " .. count(fx, #top) .. ")")
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"\n- Brighten on Mouseover for combat, in Settings > Windows > Opacity, Fading & Combat and in Quick Setup. While your windows are faded in a fight, pointing at one brings it back to normal.",
	"\n- Prevent Accidental Clicks in Combat now works on its own, with or without Fade in Combat. If you had the fade off, it's turned off too, so your bags work just as before.",
	"\n- Some keys, like the Shadowforge Key, showed in Quest instead of Keys.",
	"\n- Keys could be moved into other sections. They now always stay in Keys.",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:sub(4, 64)) end
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
check(log:find("^## 2%.4%.1\n") ~= nil or log:find("^## 2%.[5-9]%.%d+\n") ~= nil, "it leads the changelog (or a later release does)")   -- (by design since 2.4.1 came into dev: 2.5.0 leads)
