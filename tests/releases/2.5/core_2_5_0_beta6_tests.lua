-- ======== 2.5.0-beta6: the build ========
-- Shweep, 10 Dec (US Eastern): "go with your picks, build", on a tester's three controller reports on beta5 (its set:
-- core_2_5_0_beta6_controller_tests.lua). This set pins the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta6" or ver:find("^2%.5%.0%-beta[7-9]") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta6 (or later): " .. ver)
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n") or ""
local flat = top:gsub("\n  ", " ")
check(RELEASED_25 or flat:find("While you hold an item, Use puts it down in a free slot, in any view.", 1, true) ~= nil, "the changelog: Use puts down an item you hold")   -- (by design since 2.5.0: RELEASED_25)
check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LB", 1, true) and not flat:find("RB", 1, true), "no button letters: the words name the action")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
-- the menu never opens the game's own split box (the game refused it once anything had moved)
local sections = slurp("BagSmith/Frames/SectionsUI.lua")
check(not sections:find("OpenStackSplitFrame", 1, true) and not sections:find("function S:OpenSplit", 1, true), "the controller's menu never opens the game's split box")
-- every Classic art laid over a control is marked, for the controller to pass over
local marks = 0
for _, path in ipairs({ "BagSmith/Frames/View.lua", "BagSmith/Frames/Classic.lua" }) do
	for _ in slurp(path):gmatch("art%.bsArt = true") do marks = marks + 1 end
end
check(marks == 4, "four kinds of Classic art marked: the toolbar's buttons, the Sections choices, the character picker, a dropdown (" .. marks .. ")")
local said = {}
for _, path in ipairs({ "BagSmith/Core/Controller.lua", "BagSmith/Frames/SectionsUI.lua", "BagSmith/Frames/Drop.lua" }) do
	for s in slurp(path):gmatch('"([^"\n]*)"') do said[#said + 1] = s end
end
local bad
for _, s in ipairs(said) do if s:find("\226\128\148") or s:find("\226\128\147") then bad = s end end
check(not bad, "no em or en dashes in their strings (" .. tostring(bad) .. ")")
