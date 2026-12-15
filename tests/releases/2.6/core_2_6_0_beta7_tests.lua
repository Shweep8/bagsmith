-- ======== 2.6.0 (next beta): /bs perf during a Clean Up says to try again, not to report it ========
-- Shweep's /bs perf in Modern on beta6, within six seconds of a Clean Up: "Redrawing it when nothing moves: not used this
-- time (Clean Up is running). If /bs perf says so again, please report it." Nothing was wrong: while a Clean Up runs
-- (ns.CLEANUP_SECONDS) the bags lay out in full on purpose. Core/Slash.lua: its own line.

local function boot()
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0] = 16
	for i = 1, 5 do M.put(0, i, { id = 2580 + i, name = "Thing " .. i, q = 1, count = i + 1, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 }) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, n.Window.main
end
local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function perf(M)
	local ms = 0
	_G.debugprofilestop = function() ms = ms + 1; return ms end
	local at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	_G.debugprofilestop = nil
	local t = {}
	for i = at, #M.log do t[#t + 1] = plain(M.log[i]) end
	return table.concat(t, " // ")
end
do
	local n, M, V = boot()
	check(n.CLEANUP_SECONDS == 6, "(a Clean Up's window: six seconds)")
	n:NoteCleanup()
	local out = perf(M)
	check(out:find("Redrawing it when nothing moves: not timed while Clean Up is running. Type /bs perf again in a few seconds.", 1, true), "during a Clean Up: it says to try again (" .. out .. ")")
	check(not out:find("please report it", 1, true) and not out:find("Of that:", 1, true), "and asks for no report, and gives no split")
	check(out:find("Drawing your bags window in full:", 1, true) ~= nil, "the full drawing is timed all the same")
	-- once the Clean Up's window has passed, the refill is timed as ever
	M.now = M.now + n.CLEANUP_SECONDS + 1; M.runTimers()
	out = perf(M)
	check(out:find("Redrawing it when nothing moves %(a stack growing%): [%d%.]+ ms on average %(5 times%)%.") and out:find("Of that:", 1, true), "afterwards: the refill's time and its split (" .. out .. ")")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end
