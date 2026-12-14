-- ======== 2.5.0-beta13: the suggestions' row reached from every key, and Move & Size's strip ========
-- Shweep on beta12, a screenshot of "linen " with two suggestions: "Can't move up to bandage from 7, but I can from 8",
-- then "I mean't to say I can't go left and right between suggestions"; and "not seeeing a button strip in move and
-- size"; then "add both to beta13 and build". Core/Controller.lua: C:KeyLinks (BagSmith's own links: Up from each
-- number key to the suggestion over it, Left and Right along the row, Down back to the keys), KeySuggest keeping each
-- suggestion's place; the Move & Size strip's D-pad prompt on the game's whole-D-pad key (C.KEY_DPAD). tests/controller.lua:
-- the footer refuses a prompt with more than two keys, as the game does.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
package.loaded.mock = nil
local M = require("mock")
M.faithfulEditBox = true
local pad = dofile("tests/controller.lua")(M, { on = true })
M.sizes[0] = 16
M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
n.Window:Show(); for _ = 1, 6 do M.runTimers() end
local C, V = n.Controller, n.Window.main
local function settle() for _ = 1, 4 do M.runTimers() end end
local function has(list, t) for _, x in ipairs(list) do if x == t then return true end end return false end

------------------------------------------------------------------------
-- 1. The row, from every number key, with one to four suggestions
------------------------------------------------------------------------
local host = CreateFrame("Frame", nil, UIParent); host:Show()
local box = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); box:Show()
box.bsSearch = true
local words = { "apple", "apricot", "april", "apex" }
box.bsSuggest = function() return { names = words } end
C:TypingBox(box)
local kb
local digits = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }
local function mid(b) return (b.kbX or 0) + (b.kbW or 0) / 2 end
for count = 1, 4 do
	words = {}
	for i = 1, count do words[i] = ({ "apple", "apricot", "april", "apex" })[i] end
	pad.click(box); kb = C.kb
	C:KeySet("ap")
	local shown = {}
	for _, c in ipairs(kb.chips) do if c:IsShown() then shown[#shown + 1] = c end end
	check(#shown == count, ("(setup) %d suggestion(s) (%d)"):format(count, #shown))
	-- Up from every number key: the suggestion over it, else the nearest
	local reached, right = 0, 0
	for _, id in ipairs(digits) do
		local key = kb.letters[id]
		local up = pad.go(key, "up")
		local isChip = false
		for _, c in ipairs(shown) do if up == c then isChip = true end end
		if isChip then
			reached = reached + 1
			local m = mid(key)
			local best, bd
			for _, c in ipairs(shown) do local d = math.abs(mid(c) - m); if not bd or d < bd then best, bd = c, d end end
			local covers = m >= up.kbX and m <= up.kbX + up.kbW
			if covers or up == best then right = right + 1 end
		end
	end
	check(reached == 10 and right == 10, ("%d suggestion(s): Up from all ten number keys reaches the one over it (%d, %d)"):format(count, reached, right))
	-- along the row, staying put at its ends
	-- (by design since 2.5.0-beta24: at its ends round to the other end where nothing lies that way, else held; Up to
	-- the keyboard's Clear, at the line's end)
	local along = true
	for j, c in ipairs(shown) do
		local l, r = pad.go(c, "left"), pad.go(c, "right")
		local okL = l == shown[j - 1] or (j == 1 and (l == C.STAY or l == shown[#shown]))
		local okR = r == shown[j + 1] or (j == #shown and (r == C.STAY or r == shown[1]))
		if not (okL and okR) then along = false end
		if pad.go(c, "up") ~= kb.clear then along = false end
	end
	check(along, ("%d suggestion(s): Left and Right go along the row (round, or held, at its ends); Up goes to Clear"):format(count))
	-- down to the key under its middle
	local back = true
	for _, c in ipairs(shown) do
		local d = pad.go(c, "down")
		local m, best, bd = mid(c), nil, nil
		for _, id in ipairs(digits) do local b = kb.letters[id]; local dd = math.abs(mid(b) - m); if not bd or dd < bd then best, bd = b, dd end end
		if d ~= best then back = false end
	end
	check(back, ("%d suggestion(s): Down goes to the number key under its middle"):format(count))
	pad.back(kb)
end
-- beta12's report, as he had it: two suggestions, 7 up to the second, the second left to the first
words = { "Heavy Linen Bandage", "Linen Bandage" }
pad.click(box); C:KeySet("linen ")
local two = {}
for _, c in ipairs(kb.chips) do if c:IsShown() then two[#two + 1] = c end end
check(#two == 2, "(setup) linen, then two words after it, as on the screenshot (" .. tostring(two[1] and two[1].kbWord) .. ", " .. tostring(two[2] and two[2].kbWord) .. ")")
check(#two == 2 and pad.go(kb.letters["7"], "up") == two[2] and pad.go(kb.letters["8"], "up") == two[2], "two suggestions: 7 and 8 both reach the second (Shweep's screenshot)")
check(pad.go(two[2], "left") == two[1] and pad.go(two[1], "right") == two[2], "the second's Left goes to the first, and back")
-- the row emptied: the links let go
C:KeySet("zzz")
local let = true
-- (by design since 2.5.0-beta24: the number keys' Up goes to Clear, at the line's end)
for _, id in ipairs(digits) do if pad.go(kb.letters[id], "up") ~= kb.clear then let = false end end
for _, c in ipairs(kb.chips) do for _, d in ipairs({ "up", "down", "left", "right" }) do if pad.go(c, d) ~= nil then let = false end end end
check(let, "nothing suggested: the number keys' Up to Clear, the row's links gone")
pad.back(kb)
-- a box with no words, right after a search that had some: none left
words = { "apple", "apricot" }
pad.click(box); C:KeySet("ap")
check(pad.go(kb.letters["1"], "up") ~= nil, "(setup) a search with suggestions: the number keys linked up")
pad.back(kb)
local plain = CreateFrame("EditBox", nil, host, "InputBoxTemplate"); plain:Show()
C:TypingBox(plain); pad.click(plain); C:KeySet("ap")
local none = true
for _, id in ipairs(digits) do if pad.go(kb.letters[id], "up") ~= kb.clear then none = false end end
check(none, "a name box: no suggestions, the number keys' Up to Clear")   -- (by design since 2.5.0-beta24)
pad.back(kb)
-- in a fight, nothing is set (the keyboard closes anyway)
local src = slurp("BagSmith/Core/Controller.lua")
local kl = src:match("function C:KeyLinks%(f%).-\nend")
check(kl and kl:find("if not f or self:Locked() then return end", 1, true), "KeyLinks sets nothing while the game would refuse it (a fight)")
check(kl and not kl:find("CreateFrame", 1, true), "and makes no frame")

------------------------------------------------------------------------
-- 2. Move & Size's strip: the game's whole-D-pad key
------------------------------------------------------------------------
check(C.KEY_DPAD == "DIRPAD", "the game's key for the whole D-pad (GAMEPAD_DPAD)")
local ok = pcall(function()
	local ft = GamepadSharedUtility.CreatePromptedBindingFooter(host, "probe")
	local p = GamepadSharedUtility.CreateExtensiblePromptedBinding({ "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT" }, "probe4")
	p:AddFooterBinding({ label = "x" }); ft:AddPromptedBinding(p); ft:Finalize()
end)
check(not ok, "(the stand-in) a prompt with four keys fails as in the game, so beta12's strip would fail here too")
check(C:MakeStrip(host, "probe2", { { id = "Four", keys = { "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT" }, label = "x" } }) == false, "(the stand-in) MakeStrip gives no strip for it")
for _, kind in ipairs({ "menu", "ask", "basic", "keys", "move" }) do
	local most = 0
	for _, e in ipairs(C:StripList(kind)) do local k = type(e.keys) == "table" and #e.keys or 1; if k > most then most = k end end
	check(most <= 2, kind .. "'s strip: one or two keys a prompt")
end
local f = V.frame
C:MoveSizeStart(V); settle()
local h = V.ctlMove
local strip = h and h.ctlStrip
local w = pad.prompts(strip)
check(strip and h.ctlStripShown and #w == 5 and has(w, "DIRPAD Move") and has(w, "PAD4 Size") and has(w, "PAD3 Reset") and has(w, "PAD1 Done") and has(w, "PAD2 Back"),
	"Move & Size: its strip, all five (" .. table.concat(w, "; ") .. ")")
pad.press("PAD4"); pad.release("PAD4")
check(has(pad.prompts(strip), "DIRPAD Size"), "sizing: the D-pad says Size")
pad.press("PAD2"); pad.release("PAD2"); settle()
check(not C:MovingSizing() and f:IsShown(), "(B ends it)")

------------------------------------------------------------------------
-- 3. The build
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
check((tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)\n") or 0) >= 13) or toc:find("## Version: 2%.5%.%d+\n") or toc:find("## Version: 2%.[6-9]") or toc:find("## Version: [3-9]%."), "the version: 2.5.0-beta13 or later")   -- (by design since 2.6.0-beta1: a later release too)   -- (by design since 2.5.0-beta20: any later beta, beta20 and on too)
