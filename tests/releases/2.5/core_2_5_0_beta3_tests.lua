-- ======== 2.5.0-beta3: the build ========
-- Shweep, 8 Dec (US Eastern): "build", on the plan for beta3: "Rarity" everywhere players read it, More Actions with a
-- controller (BagSmith's own item menu), and the button prompts under the window (their sets:
-- core_2_5_0_beta3_rarity_tests.lua, core_2_5_0_beta3_controller_more_tests.lua and
-- core_2_5_0_beta3_controller_prompts_tests.lua). This set pins the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta3" or ver:find("^2%.5%.0%-beta[4-9]") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta3 (or later): " .. ver)
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n") or ""
local flat = top:gsub("\n  ", " ")
-- (by design since 2.5.0-beta10: "or a new one", New Section with a controller; and the pop-ups' own prompts)
check(RELEASED_25 or flat:find("More Actions opens an item's menu, to move it to another section or a new one, favorite it, mark it as junk, track it as currency or share it in chat.", 1, true) ~= nil,   -- (by design since 2.5.0: RELEASED_25)
	"the controller entry names More Actions and what its menu does")
check(RELEASED_25 or flat:find("Prompts under the window show what each button does,", 1, true) ~= nil, "and the prompts")   -- (by design since 2.5.0: RELEASED_25)
check(RELEASED_25 or not flat:find("Heads up", 1, true), "no Heads up (no restart needed on Forever)")   -- (by design since 2.5.0: RELEASED_25)
check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LB", 1, true) and not flat:find("RB", 1, true), "no button letters: the words name the action (the plan, item 15)")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
-- the words a player reads in the menu and the prompts
local ctl = dofile("tests/plainwords.lua")(slurp("BagSmith/Core/Controller.lua"))
local secs = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/SectionsUI.lua"))
check(secs:find('S.SHARE = "Share in Chat"', 1, true) and ctl:find('C.SECTIONS_LABEL = "Sections"', 1, true), "the menu's Share in Chat and the shoulders' Sections, in plain words")
local said = {}
for s in (ctl .. secs):gmatch('"([^"\n]*)"') do said[#said + 1] = s end
local bad
for _, s in ipairs(said) do if s:find("\226\128\148") or s:find("\226\128\147") then bad = s end end
check(not bad, "no em or en dashes in their strings")
