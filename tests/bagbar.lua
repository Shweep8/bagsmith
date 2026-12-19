-- tests/bagbar.lua (2.7.3-beta1): the game's bag bar, and a mouse click on BagSmith's Blizzard's Bags button as the game
-- routes it. Facts from the game's own source, in this file's words:
--   * the bag bar's buttons are MainMenuBarBackpackButton, CharacterBag0Slot to CharacterBag3Slot and
--     CharacterReagentBag0Slot; a plain click on one is ToggleBag(its bag); with a modifier held it is the open-all
--     toggle instead; with an item on the pointer the item goes into the bag and nothing is toggled;
--   * a secure button of type "macro" runs its macrotext, a line at a time; a line "/click [conditions] Name" clicks
--     that button when the conditions hold (nomod: no modifier held; nocombat: not in combat);
--   * a mouse click goes to the topmost frame under the pointer; a button's PreClick runs before the game acts on the
--     click and its PostClick after.
-- The set's own stand-ins for ToggleBag and ToggleAllBags are what the buttons call (asked at the click, so BagSmith's
-- hooks on them are in the way as in the game).
--   local BAR = dofile("tests/bagbar.lua")(M, { without = { CharacterReagentBag0Slot = true }, frame = fn })
--   o.without: names the client does not have; o.frame(fn): runs fn as one press of the set's own clock (its lines
--   are one frame's work in the game).
return function(M, o)
	o = o or {}
	local B = { clicks = {}, put = 0 }
	_G.BagSmithBlizzardBagsClick = nil   -- (BagSmith's secure button from an earlier boot in the same set is not this game's)
	B.BAGS = { MainMenuBarBackpackButton = 0, CharacterBag0Slot = 1, CharacterBag1Slot = 2, CharacterBag2Slot = 3, CharacterBag3Slot = 4, CharacterReagentBag0Slot = 5 }
	for name, bag in pairs(B.BAGS) do
		_G[name] = nil
		if not (o.without and o.without[name]) then
			local b = CreateFrame("Button", name, UIParent)
			b.Click = function()
				B.clicks[#B.clicks + 1] = name
				if IsModifiedClick() then if type(ToggleAllBags) == "function" then ToggleAllBags() end return end
				if CursorHasItem() then B.put = B.put + 1; return end
				ToggleBag(bag)
			end
		end
	end
	local function asOnePress(fn) if o.frame then o.frame(fn) else fn() end end
	-- The game acting on a click of a secure button.
	function B.secureClick(b)
		asOnePress(function()
			local pre, post = b:GetScript("PreClick"), b:GetScript("PostClick")
			if pre then pre(b, "LeftButton", false) end
			if b:GetAttribute("type") == "macro" then
				for line in tostring(b:GetAttribute("macrotext") or ""):gmatch("[^\n]+") do
					local conds, name = line:match("^/click%s+%[([^%]]*)%]%s+(%S+)$")
					if not conds then conds, name = "", line:match("^/click%s+(%S+)$") end
					if not name then error("a macro line this stand-in does not know: " .. line) end
					local ok = true
					for c in conds:gmatch("[^,]+") do
						if c == "nomod" then ok = ok and not IsModifiedClick()
						elseif c == "nocombat" then ok = ok and not M.combat
						else error("a macro condition this stand-in does not know: " .. c) end
					end
					local target = ok and _G[name]
					if type(target) == "table" and target.Click then target:Click("LeftButton", false) end
				end
			end
			if post then post(b, "LeftButton", false) end
		end)
	end
	-- The pointer comes onto a button of BagSmith's and the mouse button is pressed and let go.
	function B.mouseClick(visible)
		if not visible.GetRect then visible.GetRect = function(self) return 100, 500, self:GetWidth() or 24, self:GetHeight() or 24 end end
		local enter = visible:GetScript("OnEnter")
		if enter then enter(visible) end
		local s = _G.BagSmithBlizzardBagsClick
		if s and s:IsShown() and s.over == visible then B.secureClick(s)
		else asOnePress(function() visible:GetScript("OnClick")(visible, "LeftButton") end) end
	end
	-- Only the pointer coming onto it, and leaving it.
	function B.hover(visible)
		if not visible.GetRect then visible.GetRect = function(self) return 100, 500, self:GetWidth() or 24, self:GetHeight() or 24 end end
		local enter = visible:GetScript("OnEnter")
		if enter then enter(visible) end
		return _G.BagSmithBlizzardBagsClick
	end
	function B.leave()
		local s = _G.BagSmithBlizzardBagsClick
		local off = s and s:IsShown() and s:GetScript("OnLeave")
		if off then off(s) end
	end
	return B
end
