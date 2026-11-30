-- (by design since 2.0.0-beta5) Settings is being redesigned in 2.0: on a redone page (Item Icons and Automations in
-- this beta) the settings beyond the essentials sit in folded More cards. This set is about those settings, not the
-- fold, so wherever it loads the addon it reads Settings with every More card open (SettingsPanel.moreOpen). The fold
-- itself is tested in tests/releases/2.0/core_2_0_0_beta5_itemicons_tests.lua and core_2_0_0_beta5_automations_tests.lua.
-- ======== 1.9.1-beta5 (Shweep, 18 Nov) ========
-- "can we cleanup these descriptions, especially the warlock one" (and "clear shards button where? that needs context.
-- Also does it auto destroy any that exceed that count?"); and "descriptions in settings like this one where the word
-- wrap seems excessive": beside a wide control, the help runs the full width under it when that makes the row shorter.

local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin } } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta5: every More card open; the note at the top of this file)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel
end
-- a point's y offset, written short ("TOPLEFT", x, y) or long ("TOPLEFT", frame, "TOPLEFT", x, y)
local function py(r) local p = r.points and r.points[1]; if not p then return nil end return type(p[2]) == "number" and p[3] or p[5] end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end

for _, skin in ipairs({ "modern", "classic" }) do
	local S = skin .. ": "
	local n, M, P = boot(skin)
	P:Show(); P:ShowPage("automation"); M.runTimers()
	-- the three help lines
	-- (by design since 1.9.7-beta1: "or at a vendor" joins the exceptions)
	-- (by design since 2.0.0-beta5: on the redone Automations page Clean Up Bags When Opened's help is behind an (i)
	-- after its name, not a line under it; the words are the same)
	check(row(P, "check", "cleanOnOpen").info:IsShown() and row(P, "check", "cleanOnOpen").info.lines[1] == "Tidies your bags each time you open them, except in combat, at the bank or at a vendor.", S .. "Clean Up Bags When Opened: the new help")
	check(row(P, "check", "autoSellJunk").help.text == "Sells your grey and junk-marked items whenever you visit a vendor, grey favorites included. You can buy back the last 12.", S .. "Sell Junk Automatically: the new help")
	-- (by design since 2.0.0-beta6: who it is for is the line under the row and the rest is behind its (i); together
	-- they are the same words, which were one line under the row)
	check(row(P, "step", "shardKeep").info:IsShown() and row(P, "step", "shardKeep").help.text .. " " .. row(P, "step", "shardKeep").info.lines[1] == "|cff8788eeWarlocks|r only. Soul Shards are only cleared when you click Clear Shards (on their section in your bags) or use the Loot Helper, and you always keep this many. Shards in your soul bag count toward it and are never cleared.",
		S .. "Soul Shards to Keep: where Clear Shards is, nothing cleared on its own, the soul bag")
	-- a checkbox row keeps its help beside the box
	-- (by design since 2.0.0-beta5: Clean Up Bags When Opened no longer has a help line to place (it is behind an (i)),
	-- so this reads the page's other checkbox row, Sell Junk Automatically at Vendors, whose help still shows)
	local c = row(P, "check", "autoSellJunk")
	check(c.help:IsShown() and not c.helpBelow and py(c.help) > -30, S .. "a checkbox row: its help beside the box, as before (" .. tostring(py(c.help)) .. ")")

	-- Price Source: the help under the three buttons, the full width
	-- (by design since 1.10.0-beta9: Price Source is Auction Price Source, a list on the Other Addons page, with a help
	-- of one short line; the row this was written for is gone, and the rule is still checked on every row below)
	-- every row that moved its help: below its control, and shorter than beside
	local moved, bad = 0, {}
	for _, page in ipairs({ "general", "look", "window", "icons", "automation", "sorting" }) do
		P:ShowPage(page); M.runTimers()
		for _, pool in ipairs({ "seg", "dropdown", "step", "check" }) do
			for _, w in ipairs(P.pools[pool] or {}) do
				if w:IsShown() and w.helpBelow then
					moved = moved + 1
					if -py(w.help) < 30 then bad[#bad + 1] = tostring(w.key) end
				end
			end
		end
	end
	check(moved >= 1 and #bad == 0, S .. moved .. " rows with their help under the control, none over it" .. (#bad > 0 and (": " .. table.concat(bad, ", ")) or ""))
	P:Hide()
	check((n.errors or 0) == 0, S .. "no errors")
end
