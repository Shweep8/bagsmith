-- ======== 2.0.0-beta21 (Shweep, 1 Dec) ========
-- His word on beta20: "seems odd that merge is the only one that changes color of those 3"; then "build". Of the three
-- icon buttons at the toolbar's right end, only Merge Stacks lit when on (gold in Modern; pushed in with a white icon
-- in Classic). Since beta19 it has two pictures, as its neighbours do, so it no longer lights: two boxes side by side
-- when off, overlapping when on, in the colour its neighbours wear.
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	local p = { skin = skin }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	ToggleAllBags(); M.runTimers()
	return n, M, n.Window.main
end
local function click(M, b) b:GetScript("OnClick")(b, "LeftButton"); M.runTimers() end
local function same(a, b) return a and b and a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
for _, skin in ipairs({ "modern", "classic" }) do
	for _, start in ipairs({ false, true }) do
		local n, M, V = boot(skin, { view = "list", mergeStacks = start, grp = "type" })
		local B, T, L = V.btnMergeIcon, V.btnLanes, V.btnViewIcon
		local label = skin .. (start and " (saved on)" or " (saved off)")
		for step = 1, 3 do
			local on = n.db.mergeStacks == true
			check(B.tex.texture == MEDIA .. (on and "ui-merge.tga" or "ui-merge-off.tga"), label .. ": " .. (on and "on: two boxes overlapping" or "off: two boxes side by side"))
			check(not B.active, label .. ": " .. (on and "on" or "off") .. ": not lit")
			check(same(B.tex.color, T.tex.color) and same(B.tex.color, L.tex.color), label .. ": " .. (on and "on" or "off") .. ": the colour of the arrows and List / Icons beside it")
			if skin == "classic" then
				check(B.squareBg.texture == "Interface\\Buttons\\UI-SquareButton-Up" and B.squareBg.texture == T.squareBg.texture, label .. ": " .. (on and "on" or "off") .. ": raised, as the square buttons beside it")
			end
			check(B.tipSub() == (on and "On: each item shows once, with its total count" or "Off: click to show each item once, with its total count"), label .. ": its tooltip says on or off")
			if step < 3 then click(M, B); check(n.db.mergeStacks == not on, label .. ": a click switches it") end
		end
		-- Global Inventory greys it, as before
		V:SetGlobal(true); M.runTimers()
		check(B.offReason ~= nil and not B.active, label .. ": greyed in Global Inventory, not lit")
		V:SetGlobal(false); M.runTimers()
		-- a change of skin keeps it so
		n:Set("skin", skin == "modern" and "classic" or "modern"); M.runTimers()
		check(not B.active and same(B.tex.color, T.tex.color), label .. ": after a change of skin, still unlit, as its neighbours")
		check((n.errors or 0) == 0, label .. ": no errors")
	end
end
-- the top row's buttons that light still do: the Travel Mode signpost
do
	local n, M, V = boot("modern", {})
	n:ToggleTravel(); M.runTimers()
	check(V.btnTravel.active == true, "the Travel Mode signpost still lights while Travel Mode is on")
end
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("## Version: ([^\r\n]+)")
local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
check((beta and beta >= 21) or final, "the TOC is at 2.0.0-beta21 or later (the exact version is pinned in tests/run.lua)")
