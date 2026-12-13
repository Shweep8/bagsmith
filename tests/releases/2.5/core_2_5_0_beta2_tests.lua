-- ======== 2.5.0-beta2: the build ========
-- Shweep, 8 Dec (US Eastern): "build", after beta1's "moving to the collapsed tab handle wasn't easy". The tabs and their
-- handle reachable, the shoulder buttons from section to section, Use on the chosen item (their sets:
-- core_2_5_0_beta2_controller_tabs_tests.lua and core_2_5_0_beta2_controller_keys_tests.lua); 2.4.1 merged in from main;
-- no restart Heads up (Forever reads new files on /reload, his test of 8 Dec). This set pins the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta2" or ver:find("^2%.5%.0%-beta[3-9]") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta2 (or later): " .. ver)
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n") or ""
local flat = top:gsub("\n  ", " ")
check(RELEASED_25 or flat:find("pick up, put down and use items, jump from section to section with the shoulder buttons, reach your tabs, and open or close sections.", 1, true) ~= nil,   -- (by design since 2.5.0: RELEASED_25)
	"the controller entry names using items, the shoulder buttons and the tabs")
check(RELEASED_25 or not flat:find("Heads up", 1, true), "no Heads up (no restart needed on Forever)")   -- (by design since 2.5.0: RELEASED_25)
check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LB", 1, true) and not flat:find("RB", 1, true), "no button letters: the words name the action (the plan, item 15)")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
