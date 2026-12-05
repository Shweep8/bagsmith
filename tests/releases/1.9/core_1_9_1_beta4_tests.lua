-- (by design since 2.0.0-beta5) Settings is being redesigned in 2.0: on a redone page (Item Icons and Automations in
-- this beta) the settings beyond the essentials sit in folded More cards. This set is about those settings, not the
-- fold, so wherever it loads the addon it reads Settings with every More card open (SettingsPanel.moreOpen). The fold
-- itself is tested in tests/releases/2.0/core_2_0_0_beta5_itemicons_tests.lua and core_2_0_0_beta5_automations_tests.lua.
-- ======== 1.9.1-beta4 (Shweep, 18 Nov) ========
-- "in automation please move BagScleanup, Vendors and Warlock to be first 3 followed by Travel Mode and then prompts":
-- Settings > Automations reads Bag Cleanup, Vendors, Clear Soul Shards, Auto Travel Mode, Prompts. Nothing else moves.

for _, skin in ipairs({ "modern", "classic" }) do
	local S = skin .. ": "
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin } } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta5: every More card open; the note at the top of this file)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); P:ShowPage("automation"); M.runTimers()
	local heads = {}
	for _, h in ipairs(P.pools.head) do if h:IsShown() then heads[#heads + 1] = { text = h.text.text, y = h.points and h.points[1] and h.points[1][5] or 0 } end end
	-- (by design since 2.0.0-beta5: the Automations page is redone to the pattern Shweep settled with the mockup on
	-- 26 Nov. It has no headed cards. What most players set leads the page on a plain card: Clean Up Bags When Opened
	-- and Sell Junk (Bag Cleanup and Vendors, still first), then the places BagSmith opens the bags at and When I Leave
	-- (Auto-Open and Auto-Close, 1.11.0-beta2). The rest is in three More cards, read here in place of the headings,
	-- in the mockup's order: Auto Travel Mode, Prompts, Soul Shards. So Travel Mode is still followed by Prompts, and
	-- the Warlock setting, third on 18 Nov, is now the last card. The six Leave Travel Mode switches are six round
	-- toggles on one row.)
	for _, m in ipairs(P.pools.more or {}) do if m:IsShown() then heads[#heads + 1] = { text = m.title, y = m.points and m.points[1] and m.points[1][5] or 0, more = true } end end
	table.sort(heads, function(a, b) return a.y > b.y end)
	local order, headed = {}, 0
	for _, h in ipairs(heads) do order[#order + 1] = h.text; if not h.more then headed = headed + 1 end end
	-- (by design since 1.11.0-beta2: Auto-Open and Auto-Close joins the page, just above Auto Travel Mode, where he placed it)
	-- (by design since 2.0.0-beta6, Shweep on beta5: "move soul shards back up again"; "third row on top card": the
	-- Warlock setting is the plain card's third row, so third on the page as on 18 Nov, and the folded cards are Auto
	-- Travel Mode and Prompts. Beta5 had it last, in a third card, Soul Shards.)
	check(headed == 0 and table.concat(order, "|") == "Auto Travel Mode|Prompts", S .. "the cards in the order settled on 26 Nov: " .. table.concat(order, "|"))
	-- each section's settings still under its heading (by design since 2.0.0-beta5: on the plain card, or under its More card)
	local function rowY(pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w.points[1][5] end end end
	local function headY(text) for _, h in ipairs(heads) do if h.text == text then return h.y end end end
	-- (by design since 2.0.0-beta5: a Leave Travel Mode switch is a pill; where it sits on the page is where its row of pills does)
	local function pillY(key) for _, w in ipairs(P.pools.toggles or {}) do if w:IsShown() then for _, b in ipairs(w.pills) do if b:IsShown() and b.key == key then return w.points[1][5] end end end end end
	-- (by design since 2.0.0-beta5, as above: the two that led the page still lead it, on the plain card above every More card)
	check(rowY("check", "cleanOnOpen") > rowY("check", "autoSellJunk") and rowY("check", "cleanOnOpen") > headY("Auto Travel Mode"), S .. "Clean Up Bags When Opened first, on the plain card above the cards")
	check(rowY("check", "autoSellJunk") > rowY("seg", "closeOnLeave") and rowY("check", "autoSellJunk") > pillY("autoOpenVendor") and rowY("seg", "closeOnLeave") > headY("Auto Travel Mode") and pillY("autoOpenVendor") > rowY("seg", "closeOnLeave"),
		S .. "Sell Junk Automatically next, then the places BagSmith opens the bags at and When I Leave, just above Auto Travel Mode")
	-- (by design since 2.0.0-beta6, as above: third, right after Sell Junk; beta5 had it under a Soul Shards card, last)
	check(rowY("step", "shardKeep") < rowY("check", "autoSellJunk") and rowY("step", "shardKeep") > pillY("autoOpenVendor") and rowY("step", "shardKeep") > headY("Auto Travel Mode") and rowY("step", "shardKeep") > rowY("check", "autoConfirmRoll"),
		S .. "Soul Shards to Keep third, right after Sell Junk, above the places and every card")
	check(pillY("travelLeaveBank") < headY("Auto Travel Mode") and pillY("travelLeaveTrade") > headY("Prompts") and pillY("travelLeaveGuildBank") == pillY("travelLeaveBank") and pillY("travelLeaveAH") == pillY("travelLeaveBank")
		and pillY("travelLeaveVendor") == pillY("travelLeaveBank") and pillY("travelLeaveTaxi") == pillY("travelLeaveBank") and pillY("travelLeaveTrade") == pillY("travelLeaveBank"), S .. "the six Leave Travel Mode settings under Auto Travel Mode")
	-- (by design since 2.0.0-beta6: Prompts is the last card; a Soul Shards card followed it in beta5)
	check(rowY("check", "autoConfirm") < headY("Prompts") and rowY("check", "autoConfirm") < pillY("travelLeaveBank"), S .. "Auto-Confirm Prompts under Prompts, the last card")
	P:Hide()
	check((n.errors or 0) == 0, S .. "no errors")
end
