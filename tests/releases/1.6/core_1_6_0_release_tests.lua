;(function()
	-- 1.6.0 (production, Shweep's screenshot): the toolbar's "View" label goes with List / Icons to the row's right end,
	-- keeping its 6 px gap, wherever the labels show; narrower windows hide it as before.
	for _, skin in ipairs({ "modern", "classic" }) do
		package.loaded.mock = nil
		local M = require("mock")
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin } } }
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		n.Window:Show(); M.runTimers(); M.runTimers()
		local V = n.Window.main
		-- (by design since 2.0.0-beta18, Shweep: List / Icons "could replace the words when not in travel mode (both places a
		-- square button)") The View label and its List / Icons group are gone: List / Icons is its icon button, which is the
		-- toolbar's last control and ends at the row's right end, as the group did. The one label left, Sections, still
		-- hides in a narrow toolbar.
		local lbl
		for _, it in ipairs(V.toolItems) do if it.isLabel and it.frame.text == "View" then lbl = it end end
		check(lbl == nil and V.toolItems[#V.toolItems].frame == V.btnViewIcon, skin .. ": (setup) no View label; List / Icons is the toolbar's last control")
		local function x(f) return select(4, f:GetPoint(1)) end
		for _, W in ipairs({ 700, 900, 1100 }) do
			V.tools.w = W; V:LayoutTools()
			local who = ("%s, a %d px toolbar"):format(skin, W)
			check(V.toolsLevel == 0, who .. ": (setup) the full toolbar")
			check(x(V.btnViewIcon) + V.btnViewIcon:GetWidth() == W, who .. ": List / Icons ends at the row's right end")
			check(x(V.btnViewIcon) > x(V.btnMergeIcon) + V.btnMergeIcon:GetWidth(), who .. ": and stands clear of Merge Stacks")
		end
		local sections
		for _, it in ipairs(V.toolItems) do if it.isLabel then sections = it end end
		V.tools.w = V:ToolsTotal(0) - 1; V:LayoutTools()
		check(V.toolsLevel >= 1 and sections and not sections.frame:IsShown(), skin .. ", a narrow toolbar: the label is hidden, as before")
	end
end)()
