-- ======== 2.6.0-beta7: /bs perf during a Clean Up says to try again; the card's first item is the bags themselves ========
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


------------------------------------------------------------------------
-- 2. The 2.6 card's first item: the bags themselves, not what is in them
------------------------------------------------------------------------
-- (Shweep: "could we somehow convey better we are talking aboiut the bags themself not what is in them.. basically now
-- you can see the actual bags not just what is in them")
do
	local n, M = boot()
	local card = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.6.0" then return x end end return { items = {} } end)()   -- (by design since 2.6.1-beta1: found by its version: 2.6.1's update is above it in the list)
	check(card.v == "2.6.0" and #card.items == 5, "the 2.6 card, five items")
	local first = card.items[1]
	check(first:find("^|cfffac775See the Bags Your Alts Have Equipped:|r "), "its first title names the bags an alt has equipped (" .. first:sub(1, 60) .. ")")
	check(first:find("you could already see what's in an alt's bags. Now you can see the bags themselves:", 1, true), "it says what is new: the bags themselves")
	check(first:find("each bag they have equipped shows, so you know who needs the next bag you find.", 1, true), "and what that is good for")
	check(first:find("(the center button in the footer)", 1, true) and first:find("on the 'Bank' tab too", 1, true), "the footer's button and the 'Bank' tab, as before")
	check(not first:find(" - ", 1, true) and not first:find("\226\128\148"), "no dashes")
	local f = assert(io.open("BagSmith/CHANGELOG.md", "rb")); local log = f:read("*a"); f:close()
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.3\n") or ""
	check(sec:find("- See which bags your other characters have equipped, not only what's in them:", 1, true), "the changelog's first line says the same")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0, "no changelog line longer than 116")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The build
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.0%-beta7\n") or toc:find("\n## Version: 2%.6%.0%-beta[89]") or toc:find("\n## Version: 2%.6%.0%-beta%d%d") or toc:find("\n## Version: 2%.6%.%d+\n") or toc:find("\n## Version: 2%.6%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.0-beta7 or later")   -- (by design since 2.6.1-beta1: a patch's own betas (2.6.1-beta1) are later too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.3\n") or ""
	local fixed = sec:match("\nFixed:\n(.*)$") or ""
	check(fixed:find("- Clean Up from the bank window no longer sorts your own bags and bank while that window shows another character's", 1, true), "the changelog's Fixed: Clean Up from a bank window showing another character")
	check(fixed:find("- If the bank closes while you're in combat, BagSmith's bank window now closes when combat ends.", 1, true), "and the bank closing in combat")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true) and not fixed:find("in a fight", 1, true), "no line longer than 116, no dashes, and the new lines say \"in combat\"")
end
