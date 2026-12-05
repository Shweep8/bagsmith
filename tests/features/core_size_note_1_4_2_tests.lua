-- (by design since 2.0.0-beta5) Settings is being redesigned in 2.0: on a redone page (Item Icons and Automations in
-- this beta) the settings beyond the essentials sit in folded More cards. This set is about those settings, not the
-- fold, so wherever it loads the addon it reads Settings with every More card open (SettingsPanel.moreOpen). The fold
-- itself is tested in tests/releases/2.0/core_2_0_0_beta5_itemicons_tests.lua and core_2_0_0_beta5_automations_tests.lua.
;(function()
	-- 1.4.2-beta3 (Shweep's feedback): Style > Size explains, with a small info icon on Icon Size, that cooldown times
	-- show only when they fit inside an icon (the only thing that hides at small sizes).
	for _, skin in ipairs({ "modern", "classic" }) do
		package.loaded.mock = nil
		local M = require("mock")
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin } } }
		local n = M.loadAddon("BagSmith")
		if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta5: every More card open; the note at the top of this file)
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		local P = n.SettingsPanel
		P:Show(); P:ShowPage("icons")   -- (1.5.0: Icon Size moved to the Item Icons page)
		local iconRow, others = nil, 0
		for _, w in ipairs(P.pools.step) do
			if w:IsShown() then
				if w.key == "iconSize" then iconRow = w elseif w.info and w.info:IsShown() then others = others + 1 end
			end
		end
		check(iconRow and iconRow.info and iconRow.info:IsShown(), skin .. ": Icon Size has an info icon")
		local lines = iconRow and iconRow.info.lines or {}
		check(iconRow and iconRow.info.title == "Smaller icons" and (lines[1] or ""):find("only when they fit.", 1, true) and (lines[1] or ""):find("the dark sweep still shows the cooldown", 1, true) and (lines[1] or ""):find("List rows work the same way", 1, true), skin .. ": its tooltip explains cooldown times at small sizes")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #2)
		check((lines[2] or ""):find("game's own option for cooldown numbers", 1, true), skin .. ": and that they follow the game's option")
		check(others == 0, skin .. ": the other size rows (Scale, Row Height) have no info icon")
		-- the settings search finds it from "cooldown"
		local box = P.frame.search
		box:SetText("cooldown"); box:GetScript("OnTextChanged")(box, true)
		local found = false
		for _, w in ipairs(P.pools.step) do if w:IsShown() and w.key == "iconSize" then found = true end end
		check(found, skin .. ": searching for \"cooldown\" finds the Icon Size row")
		box:SetText(""); box:GetScript("OnTextChanged")(box, true)
		P:Hide()
	end
end)()
