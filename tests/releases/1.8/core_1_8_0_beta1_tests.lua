-- (by design since 2.0.0-beta1) Settings was redesigned in 2.0: on Style and Windows the settings beyond the essentials
-- sit in folded More cards. This set is about those settings, not the fold, so wherever it loads the addon it reads
-- Settings with every More card open (SettingsPanel.moreOpen). The fold itself, closed by default, is tested in
-- tests/releases/2.0/core_2_0_0_beta1_tests.lua.
;(function()
	-- ======== 1.8.0-beta1: Text Size and Font (Shweep's plan of 10 Nov) ========
	-- The item text in the bags, bank and bag windows and the Loot and Disenchant Helpers is made from BagSmith's own
	-- copies of the game's font templates (ns.Fonts), scaled by Text Size (80% to 150%) and, with Font, set in a face
	-- another addon shares through LibSharedMedia. Window chrome, Settings and What's New stay at the game's size.
	local function fontObj(name, path, size, flags)
		local f = { name = name }
		function f:SetFont(p, s, fl) self.path, self.size, self.flags = p, s, fl end
		function f:GetFont() return self.path, self.size, self.flags end
		function f:CopyFontObject(o) self.path, self.size, self.flags = o:GetFont(); self.copied = o end
		if path then f:SetFont(path, size, flags) end
		_G[name] = f
		return f
	end
	_G.CreateFont = function(name) return fontObj(name) end
	local FRIZ = "Fonts\\FRIZQT__.TTF"
	fontObj("GameFontHighlightSmall", FRIZ, 10, ""); fontObj("GameFontHighlight", FRIZ, 12, ""); fontObj("GameFontNormal", FRIZ, 12, "")
	fontObj("GameFontNormalSmall", FRIZ, 10, ""); fontObj("GameFontNormalLarge", FRIZ, 16, ""); fontObj("GameFontHighlightLarge", FRIZ, 14, "")
	fontObj("GameFontNormalHuge", FRIZ, 20, ""); fontObj("NumberFontNormal", FRIZ, 14, "OUTLINE")

	for _, skin in ipairs({ "modern", "classic" }) do
		package.loaded.mock = nil
		local M = require("mock")
		for s = 1, 4 do M.put(0, s, { id = 9900 + s, name = "Item" .. s, q = 2, class = 15, subclass = 0, price = 1 }) end
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin, view = "list", rowHeight = 20 } } }
		local n = M.loadAddon("BagSmith")
		if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
		-- (1.8.0-beta2) LibSharedMedia is bundled; another addon shares two fonts through it
		local LSM = LibStub("LibSharedMedia-3.0")
		LSM:Register("font", "Nice Serif", "Interface\\AddOns\\Other\\nice.ttf")
		LSM:Register("font", "Plain Sans", "Interface\\AddOns\\Other\\plain.ttf")
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		ToggleAllBags(); M.runTimers()
		local F = n.Fonts
		local S = skin .. ": "
		local small = _G.BagSmithFont_GameFontHighlightSmall
		check(F:Name("GameFontHighlightSmall") == "BagSmithFont_GameFontHighlightSmall" and small and small.copied == nil,
			S .. "the item text's font is BagSmith's own, made from the game's (by design since 1.8.0-beta19: never CopyFontObject)")
		check(F:Name("NumberFontNormal") == "NumberFontNormal" and F:Name("ChatFontNormal") == "ChatFontNormal", S .. "the icons' number fonts (and anything else) stay the game's")
		check(small.size == 10 and small.path == FRIZ, S .. "at 100%: the game's size and face")
		check(F:RowNeed() == 20, S .. "a List row needs 20 px at 100% (under every Row Height, so nothing changes)")
		-- Text Size
		local main = n.Window.main
		local function rowH() for _, b in ipairs(main.used or {}) do if b:IsShown() and b.hasItem then return b.h end end end
		local h100 = rowH()
		n:Set("textScale", 1.5); M.runTimers()
		check(small.size == 15 and _G.BagSmithFont_GameFontNormal.size == 18, S .. "150%: 10 px becomes 15, 12 becomes 18")
		check(F:RowNeed() == 25 and rowH() == 25 and h100 == 20, S .. "List rows grow to fit (20 to 25 px; " .. tostring(h100) .. " to " .. tostring(rowH()) .. ")")
		n:Set("rowHeight", 30); M.runTimers()
		check(rowH() == 30, S .. "a larger Row Height still applies")
		n:Set("rowHeight", 20)
		n:Set("textScale", 0.8); M.runTimers()
		check(small.size == 8 and rowH() == 20, S .. "80%: smaller text, rows keep their Row Height")
		n:Set("textScale", 3); check(n.db.textScale == 1.5, S .. "past 150% is held at 150%")
		n:Set("textScale", 0.2); check(n.db.textScale == 0.8, S .. "under 80% at 80%")
		n:Set("textScale", 1)
		-- Font
		n:Set("fontName", "Nice Serif"); M.runTimers()
		check(small.path == "Interface\\AddOns\\Other\\nice.ttf" and small.size == 10 and _G.BagSmithFont_GameFontNormal.path == "Interface\\AddOns\\Other\\nice.ttf",
			S .. "a shared font: every copy takes its face, at its own size")
		n:Set("fontName", "Gone Font"); M.runTimers()
		check(small.path == FRIZ, S .. "a font that isn't shared any more: the game's face")
		n:Set("fontName", ""); M.runTimers()
		check(small.path == FRIZ, S .. "Default Font: the game's face")
		-- (1.8.0-beta2) BagSmith's own fonts are shared through LibSharedMedia
		check(LSM:Fetch("font", "Noto Sans", true) == "Interface\\AddOns\\BagSmith\\Media\\Fonts\\NotoSans-Regular.ttf"
			and LSM:Fetch("font", "Roboto Condensed", true) and LSM:Fetch("font", "Inter", true), S .. "BagSmith shares its three fonts through LibSharedMedia")
		local choices = F:Choices()
		local names = {}
		for _, c in ipairs(choices) do names[c.label] = true end
		check(choices[1].label == "Default Font" and names["Noto Sans"] and names["Roboto Condensed"] and names["Inter"] and names["Nice Serif"] and names["Friz Quadrata TT"],
			S .. "Font offers the game's, BagSmith's three, the game's own faces and other addons' (" .. #choices .. ")")
		-- Settings: Style > Size has Text Size and a Font dropdown
		local P = n.SettingsPanel
		P:Show(); P:ShowPage("look"); M.runTimers()
		local stepRow, dropRow
		for _, w in ipairs(P.pools.step) do if w:IsShown() and w.key == "textScale" then stepRow = w end end
		for _, w in ipairs(P.pools.dropdown) do if w:IsShown() and w.key == "fontName" then dropRow = w end end
		-- (by design since 1.9.0-beta9: Item Text Size, Shweep's rename)
		check(stepRow and stepRow.value.text == "100" and stepRow.text.text == "Item Text Size", S .. "Style > Size: Item Text Size, 100%")
		check(dropRow and dropRow.text.text == "Font" and dropRow.btn.label.text == "Default Font", S .. "and a Font dropdown showing Default Font (\"Game Font\" until 1.8.0-beta21, by design)")
		-- (1.8.0-beta2, Shweep: "like our alt selector") Modern: the picker's chevron; Classic: the game's dropdown art
		if skin == "classic" then
			check(dropRow.btn.ddArt and dropRow.btn.ddArt:IsShown() and not dropRow.btn.chev:IsShown() and not (dropRow.btn.classic and dropRow.btn.classic:IsShown()),
				S .. "Classic: the game's dropdown art, not a red button")
		else
			check(dropRow.btn.chev:IsShown() and not (dropRow.btn.ddArt and dropRow.btn.ddArt:IsShown()), S .. "Modern: the picker's chevron")
		end
		-- the button's label records the face it's set to (the mock's text has none)
		local lbl = dropRow.btn.label
		function lbl:SetFont(p, sz, fl) self.fpath, self.fsize = p, sz end
		function lbl:GetFont() return self.fpath or FRIZ, self.fsize or 10, "" end
		dropRow.btn:GetScript("OnClick")(dropRow.btn); M.runTimers()
		local menu = n.menuFrame
		local rows, nice, ticked = 0, nil, nil
		for _, r in ipairs(menu and menu.rows or {}) do
			if r:IsShown() and r.text.text and r.text.text ~= "" then rows = rows + 1 end
			if r:IsShown() and r.text.text == "Nice Serif" then nice = r end
			-- (by design since 1.8.0-beta22: radio marks always show; the chosen one is filled)
			if r:IsShown() and r.check:IsShown() and (not r.radio or (r.check.texCoord and r.check.texCoord[1] == 0.25)) then ticked = r.text.text end
		end
		check(menu and menu:IsShown() and rows >= 3 and ticked == "Default Font", S .. "clicking it opens the menu, Default Font ticked (" .. rows .. " rows)")
		-- (by design since 1.8.0-beta22: twenty at a time, as FlareUI's)
		check((menu.listMax ~= nil) == (#F:Choices() > 20) and rows <= 20, S .. "a long list scrolls inside the menu instead of running off the screen (" .. rows .. " rows shown of " .. #F:Choices() .. ")")
		check(nice, S .. "other addons' fonts are in it")
		nice:GetScript("OnClick")(nice); M.runTimers()
		check(n.db.fontName == "Nice Serif" and not menu:IsShown(), S .. "picking one sets it and closes the menu")
		for _, w in ipairs(P.pools.dropdown) do if w:IsShown() and w.key == "fontName" then dropRow = w end end
		check(dropRow.btn.label.text == "Nice Serif" and dropRow.btn.label.fpath == "Interface\\AddOns\\Other\\nice.ttf", S .. "the dropdown shows the font now in use, in its face")
		n:Set("fontName", ""); M.runTimers()
		for _, w in ipairs(P.pools.dropdown) do if w:IsShown() and w.key == "fontName" then dropRow = w end end
		check(dropRow.btn.label.text == "Default Font" and dropRow.btn.label.fpath == FRIZ, S .. "back to Default Font: the button's face goes back too (beta2's bug: " .. tostring(dropRow.btn.label.fpath) .. ")")
		P:Hide()
		-- a font the client can't load isn't offered
		F.UsableCache = nil
		local probeFail = "Interface\\AddOns\\Other\\broken.ttf"
		LSM:Register("font", "Broken Font", probeFail)
		local realUsable = F.Usable
		F.Usable = function(self, path) if path == probeFail then return false end return realUsable(self, path) end
		local hasBroken = false
		for _, c in ipairs(F:Choices()) do if c.label == "Broken Font" then hasBroken = true end end
		check(not hasBroken, S .. "a font the client can't load isn't offered")
		n:Set("fontName", "Broken Font"); M.runTimers()
		check(small.path == FRIZ, S .. "and if it's the one saved, the game's face is used")
		n:Set("fontName", "")
		F.Usable = realUsable
		-- the Disenchant Helper's item panel (it holds the secure button): grows with the text, never in combat
		do
			local DE = n.Disenchant
			local set = {}
			local f = { cur = { h = 84, GetHeight = function(self) return self.h end, SetHeight = function(self, v) set[#set + 1] = v; self.h = v end } }
			n:Set("textScale", 1.5)
			local realICL = InCombatLockdown
			_G.InCombatLockdown = function() return true end
			DE.ApplyTextSize(f)
			check(#set == 0 and f.cur.h == 84, S .. "in combat the Disenchant Helper's item panel isn't resized (a protected frame)")
			_G.InCombatLockdown = function() return false end
			DE.ApplyTextSize(f)
			check(#set == 1 and f.cur.h == 126, S .. "out of combat it grows with the text: 84 to 126 px at 150%")
			DE.ApplyTextSize(f)
			check(#set == 1, S .. "and isn't set again when it's already right")
			_G.InCombatLockdown = realICL
			n:Set("textScale", 1)
		end
		-- a profile without the settings: the copies follow it
		n:Set("textScale", 1.2); M.runTimers()
		check(small.size == 12, S .. "120%: 12 px")
		n:Set("textScale", 1)
	end
	-- no shared-media library and no font objects: nothing breaks, Font offers the game's only
	_G.CreateFont = nil
	for _, t in ipairs({ "GameFontHighlightSmall", "GameFontHighlight", "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontHighlightLarge", "GameFontNormalHuge", "NumberFontNormal" }) do _G[t] = nil end
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", textScale = 1.5 } } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local ok = pcall(function() ToggleAllBags(); M.runTimers() end)
	check(ok and n.Fonts:Name("GameFontHighlightSmall") == "GameFontHighlightSmall", "without font objects: the game's templates, no error")
	local ch = n.Fonts:Choices()
	check(ch[1].label == "Default Font" and #ch >= 4, "Font still offers the game's and BagSmith's own (" .. #ch .. ")")
end)()
