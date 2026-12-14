-- ======== 2.5.0-beta1: the build ========
-- The first beta of 2.5 (Shweep, 7 Dec US Eastern: "yes to all your picks, build beta1"; and "in beta 1 also remove info
-- about gamepad plug within plugin area"): controller support, built in (its sets: core_2_5_0_beta1_controller_tests.lua
-- and core_2_5_0_beta1_controller_grid_tests.lua). This set pins the build: the version, the changelog's 2.5.0
-- section (no Heads up: Forever reads new files on /reload, found 8 Dec), and the Gamepad companion's retirement in Settings > Plugins and /bs gamepad.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta1" or ver:find("^2%.5%.0%-beta[2-9]") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta1 (or later): " .. ver)
check(toc:find("\nCore\\Hooks.lua\nCore\\Controller.lua\n", 1, true) ~= nil, "the new file in the TOC, right after Core\\Hooks.lua")

------------------------------------------------------------------------
-- The changelog's 2.5.0 section
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## 2%.4%.1\n")   -- (by design since 2.4.1 came into dev: the hotfix sits between)
check(top ~= nil and ("\n" .. log):find("\n## 2%.5%.0\n") and not log:find("## 2%.5%.0%-beta"), "one 2.5.0 section, at the top, right above 2.4.1, no beta sections")   -- (by design since 2.6.0-beta1: under a later release's section)
top = "\n" .. (top or "")
-- (by design since 8 Dec: Shweep's test, 2.5.0-beta1 dropped over 2.4.1 in a running game and only reloaded, found the
-- new file read ("Files not read: none"): Forever reads an addon's new files on /reload, so no restart to ask for)
check(RELEASED_25 or not top:find("Heads up", 1, true) and not top:find("Restart the game", 1, true), "no Heads up: a new file needs no restart on Forever")   -- (by design since 2.5.0: RELEASED_25)
local nw = top:find("\nNew:\n", 1, true)
local count = 0
-- (by design since 2.5.0-beta3: a Changed list follows New (Rarity everywhere); only New's own block is counted)
if nw then for _ in ((top:sub(nw + 1) .. "\n\n"):match("^(.-)\n\n")):gmatch("\n%- ") do count = count + 1 end end
-- (by design since 2.5.0-beta4: a third entry, the menu's new entries, every menu, the triggers and the Settings card)
-- (by design since 2.5.0-beta10: a fourth, typing with a controller)
-- (by design since 2.5.0-beta12: a fifth, Move & Size with a controller)
check(nw and count == 9, "New: nine entries (" .. count .. ")")   -- (by design since 2.5.0-beta18: Teozard's All Tab Shows Combined and Recent Tab; it was five) (by design since 2.5.0-beta22: Library Books and the Tooltip rule)
local flat = top:gsub("\n  ", " ")
check(RELEASED_25 or flat:find("\n- Gamepad support, built in. Turn on the game's Controller UI", 1, true) and flat:find("The BagSmith Gamepad add-on is no longer needed.", 1, true),   -- (by design since 2.5.0: RELEASED_25)
	"the entry: gamepad support, built in; the companion no longer needed")   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
check(RELEASED_25 or flat:find("\n- With a gamepad, your bags close when a fight starts, since the game won't let an addon's bags work with a gamepad in combat.", 1, true) ~= nil,   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")   -- (by design since 2.5.0: RELEASED_25)
	"the entry: why the bags close in a fight with a controller (Shweep's callout words)")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")

------------------------------------------------------------------------
-- The companion, retired: Settings > Plugins and /bs gamepad
------------------------------------------------------------------------
local panel = slurp("BagSmith/Frames/SettingsPanel.lua")
check(not panel:find("coming soon", 1, true) and panel:find('"No plugins installed yet."', 1, true), "Settings > Plugins: no \"coming soon\" card for the companion; with none installed, \"No plugins installed yet.\"")
package.loaded.mock = nil
local M = require("mock")
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local before = #M.log
SlashCmdList.BAGSMITH("gamepad")
local said = table.concat(M.log, "\n", before + 1)
check(said:find("Gamepad support is built into BagSmith now. Turn on the game's Controller UI, and your bags work with your gamepad.", 1, true) ~= nil, "/bs gamepad: gamepad support is built in")   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
check((n.errors or 0) == 0, "no errors")
