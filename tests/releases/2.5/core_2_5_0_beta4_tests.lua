-- ======== 2.5.0-beta4: the build ========
-- Shweep, 9 Dec (US Eastern): "build", after asking "can we do all in one beta?": beta3's feedback round (every menu
-- with the controller, the section list scrolling as you move, the speech bubble, the choice kept where you pressed, B
-- cancelling a spell waiting for an item, Filters and the yes/no question) and the new items (Split Stack, Disenchant,
-- Feed Pet and Destroy in the menu, moving between the bank and the bags, List view, Settings' Controller card), all but
-- typing (their sets: core_2_5_0_beta4_controller_menus_tests.lua and core_2_5_0_beta4_controller_tests.lua). This set
-- pins the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta4" or ver:find("^2%.5%.0%-beta[5-9]") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta4 (or later): " .. ver)
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n") or ""
local flat = top:gsub("\n  ", " ")
check(RELEASED_25 or flat:find("With a gamepad, More Actions can also split a stack, disenchant an item, feed your pet or destroy an item, and your gamepad works in all of BagSmith's menus, in Filters and in its questions.", 1, true) ~= nil,   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")   -- (by design since 2.5.0: RELEASED_25)
	"the changelog names the menu's new entries, and the menus, Filters and questions")
check(RELEASED_25 or flat:find("The triggers move between your bags, your bank and the game's other open windows.", 1, true) ~= nil, "and moving between windows")   -- (by design since 2.5.0: RELEASED_25)
check(RELEASED_25 or flat:find("Settings > Windows > Gamepad says what each button does.", 1, true) ~= nil, "and the Settings card")   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")   -- (by design since 2.5.0: RELEASED_25)
check(RELEASED_25 or not flat:find("Heads up", 1, true), "no Heads up (two new picture files: Forever reads new files on /reload)")   -- (by design since 2.5.0: RELEASED_25)
check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LB", 1, true) and not flat:find("RB", 1, true) and not flat:find("LT", 1, true) and not flat:find("RT", 1, true), "no button letters: the words name the action")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
-- the words players read in the menu, the prompts and the card
local said = {}
for _, path in ipairs({ "BagSmith/Core/Controller.lua", "BagSmith/Frames/SectionsUI.lua", "BagSmith/Frames/SettingsPanel.lua" }) do
	for s in slurp(path):gmatch('"([^"\n]*)"') do said[#said + 1] = s end
end
local bad
for _, s in ipairs(said) do if s:find("\226\128\148") or s:find("\226\128\147") then bad = s end end
check(not bad, "no em or en dashes in their strings (" .. tostring(bad) .. ")")
-- the two pictures, as BagSmith's other icons are: 64 by 64, 32-bit, white
for _, name in ipairs({ "ui-chat", "ui-controller" }) do
	local head = slurp("BagSmith/Media/" .. name .. ".tga"):sub(1, 18)
	local w = head:byte(13) + head:byte(14) * 256
	local h = head:byte(15) + head:byte(16) * 256
	check(w == 64 and h == 64 and head:byte(17) == 32, name .. ".tga: 64 by 64, 32-bit")
end
