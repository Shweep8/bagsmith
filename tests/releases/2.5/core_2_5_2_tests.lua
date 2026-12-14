-- ======== 2.5.2 (Shweep, 14 Dec US Eastern: "build 2.5.2 prod hotfix", after "I think the alt dropdown may warrant another
-- hotfix btw") ========
-- Shweep on 2.6's betas, the same in 2.5.1: "after opening the alt dropdown and trying to move into it, there is no way to
-- get into it w/ a controller - you are selecting item behind it in the bag". The Characters list was only linked beside
-- the bags (2.5.0-beta25): the game wouldn't step onto its search box from the picker, and the bags gathered its rows with
-- their own items (it's inside their window), so presses led from it to the items behind it.
-- Frames/Popups.lua: the list handed to the game as a pop-up as it opens (C:WatchPopup, first the first character, the
-- "basic" strip; its search box a typing box). Core/Controller.lua: a pop-up handed over inside a window is left out of
-- the window's stops (C:StopsIn).

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- 1. The character list with a controller: handed over as a pop-up, the controller in it, not on the items behind
------------------------------------------------------------------------
-- (Shweep: "after opening the alt dropdown and trying to move into it, there is no way to get into it w/ a controller -
-- you are selecting item behind it in the bag")
do
	local S = dofile("tests/navsweep.lua")
	local n, M, pad, N = S.boot({ skin = "modern" })
	local V, C = n.Window.main, n.Controller
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	for i = 1, 3 do
		local a = {}
		for k, v in pairs(mine) do a[k] = v end
		a.name, a.guid = "Alt" .. i, "Player-1-ALT0000" .. i
		BagSmithDB.cache["Alt" .. i .. " - " .. mine.realm] = a
	end
	S.settle(M, 4)
	check(pad.focused == V.frame, "(setup) the bags have the controller")
	local btn = V.charBtn
	pad.current = btn
	btn:GetScript("OnClick")(btn); S.settle(M, 6)
	local f = n.Popups.chars
	local rows = {}
	for _, r in ipairs(f.rows) do if r:IsShown() then rows[#rows + 1] = r end end
	check(f:IsShown() and #rows >= 4, "(setup) A on the picker: the list, with you and three others")
	check(pad.focused == f, "the list has the controller, not the bags")
	check(pad.current == rows[1], "on the first character")
	local down = pad.go(rows[1], "down")
	check(down == rows[2], "down: the next character (" .. tostring(down and N.name(down)) .. ")")
	local up = pad.go(rows[1], "up")
	check(up == f.search or up == nil or up == C.STAY, "up from the first: its search box, never an item behind (" .. tostring(up and type(up) ~= "function" and N.name(up)) .. ")")
	local leaks = 0
	for _, r in ipairs(rows) do
		for _, d in ipairs({ "up", "down", "left", "right" }) do
			local t = pad.go(r, d)
			if type(t) == "table" and t.rec then leaks = leaks + 1 end
		end
	end
	check(leaks == 0, "no press from a character leads to an item behind the list (" .. leaks .. ")")
	-- and nothing of the bags leads into it while it's open (the triggers can take you back to the bags meanwhile)
	local function inList(b) local p = b; for _ = 1, 8 do if p == f then return true end p = p and p.GetParent and p:GetParent() end return false end
	local into = 0
	for _, st in ipairs(N.stops(V.frame)) do
		if not inList(st.b) then
			for _, d in ipairs({ "up", "down", "left", "right" }) do
				local t = pad.go(st.b, d)
				if type(t) == "table" and inList(t) then into = into + 1 end
			end
		end
	end
	check(into == 0, "no press from the bags leads into the open list (" .. into .. ")")
	check(f.search.OnSmartNavClick ~= nil, "A on its search box opens BagSmith's keyboard")
	-- A on a character: picked, the list closes, the bags have the controller again
	rows[2]:GetScript("OnClick")(rows[2]); S.settle(M, 6)
	check(not f:IsShown() and n.ui.owner ~= nil and pad.focused == V.frame, "A on a character: picked, the list closes, back to the bags")
	-- B closes it too
	V:SetOwner(nil); S.settle(M, 4)
	btn:GetScript("OnClick")(btn); S.settle(M, 6)
	check(f:IsShown() and pad.focused == f, "(setup) open again")
	f.SmartNavigationCloseHandler(); S.settle(M, 6)
	check(not f:IsShown() and pad.focused == V.frame, "B: closed, back to the bags")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. The release
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.5.2" or ver:find("^2%.5%.[3-9]") or ver:find("^2%.[6-9]") or ver:find("^[3-9]%."), "the version: 2.5.2 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.5%.2\n(.-)\n## 2%.5%.1\n")
	check(sec and sec:find("gamepad", 1, true) and sec:find("character", 1, true), "the changelog's 2.5.2 section tells of the character list with a gamepad")
	local long = 0
	for line in ((sec or "") .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(sec and long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
