-- ======== 2.5.0-beta5: the build ========
-- Shweep, 9 Dec (US Eastern): "build beta 5", the controller's remaining work but typing (its set:
-- core_2_5_0_beta5_controller_tests.lua), with a post for players in the Discord beta channel. This set pins the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta5" or ver:find("^2%.5%.0%-beta[6-9]") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta5 (or later): " .. ver)
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n") or ""
local flat = top:gsub("\n  ", " ")
check(RELEASED_25 or flat:find("BagSmith's windows work with your gamepad too: Settings, Quick Setup, the Disenchant and Loot Helpers and the rest.", 1, true) ~= nil,   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")   -- (by design since 2.5.0: RELEASED_25)
	"the changelog names BagSmith's windows with the controller")
check(RELEASED_25 or flat:find("On a section or a tab, More Actions opens its own menu, and the right stick scrolls your bags.", 1, true) ~= nil, "and the section and tab menus, and the right stick")   -- (by design since 2.5.0: RELEASED_25)
check(RELEASED_25 or not flat:find("Heads up", 1, true), "no Heads up")   -- (by design since 2.5.0: RELEASED_25)
check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LB", 1, true) and not flat:find("RB", 1, true) and not flat:find("LT", 1, true) and not flat:find("RT", 1, true), "no button letters: the words name the action")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
local said = {}
for _, path in ipairs({ "BagSmith/Core/Controller.lua", "BagSmith/Frames/SectionsUI.lua", "BagSmith/Frames/SettingsPanel.lua", "BagSmith/Frames/QuickSetup.lua" }) do
	for s in slurp(path):gmatch('"([^"\n]*)"') do said[#said + 1] = s end
end
local bad
for _, s in ipairs(said) do if s:find("\226\128\148") or s:find("\226\128\147") then bad = s end end
check(not bad, "no em or en dashes in their strings (" .. tostring(bad) .. ")")
-- every window BagSmith hands to the controller is watched where it's made
local watched = 0
for _, path in ipairs({ "BagSmith/Frames/SettingsPanel.lua", "BagSmith/Frames/WhatsNew.lua", "BagSmith/Frames/SectionsUI.lua", "BagSmith/Frames/IconPicker.lua", "BagSmith/Core/Disenchant.lua", "BagSmith/Core/MakeRoom.lua" }) do
	for _ in slurp(path):gmatch("ns%.Controller:WatchWindow%(f%)") do watched = watched + 1 end
end
-- (by design since 2.5.0-beta14: every window handed over, in these files New Section From This Item, the Disenchant
-- Helper's offer, the Loot Exclusion List and Protected Items too; the others are core_2_5_0_beta14_nav_windows_tests')
check(watched == 11, "eleven windows watched: Settings, What's New, Moved Items, Sections on a Tab, New Section From This Item, the icon picker, the Disenchant Helper, its list and its offer, the Loot Helper and its lists (" .. watched .. ")")
