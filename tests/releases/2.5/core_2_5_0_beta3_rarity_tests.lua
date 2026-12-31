-- ======== 2.5.0-beta3: "Rarity" everywhere ========
-- Shweep, 8 Dec: "for next build I noticed we are not consisten w/ using the term rarity and quality interchangably", then
-- "Rarity everywhere". Settings already said Rarity (Open Sorted By, Rarity Frames, Color Item Names by Rarity, Frame
-- Color's help) and Quick Setup too; the toolbar's sort button, the Filter panel, the rule field, the Disenchant
-- Helper, /bs sort's help and the 2.3.2 What's New note said Quality. Now Rarity, all of them; /bs sort quality still works.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

-- every player-facing string in the addon: no "quality" left (code names, comments and the game's own constants aside)
local found = {}
for tline in io.lines("BagSmith/BagSmith.toc") do
	if tline:match("%.lua%s*$") and not tline:match("^#") then
		local path = "BagSmith/" .. tline:gsub("\\", "/"):gsub("%s+$", "")
		local n = 0
		for line in io.lines(path) do
			n = n + 1
			local code = line:gsub("%-%-.*$", "")
			for str in code:gmatch('"([^"]*)"') do
				-- words a player reads (a space, or a capital Quality); code's own names (quality, qualityUnknown) aside
				local words = str:find(" ") or str:find("^Qualit")
				if words and str:find("[Qq]ualit") and not str:find("^ITEM_QUALITY") then found[#found + 1] = path .. ":" .. n .. " " .. str end
			end
		end
	end
end
check(#found == 0, "no player-facing \"quality\" in BagSmith's own words (" .. table.concat(found, " | ") .. ")")

package.loaded.mock = nil
local M = require("mock")
M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", sort = "quality" } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
n.Window:Show(); M.runTimers()
local V = n.Window.main
check(V.btnSort and V.btnSort.label and (V.btnSort.label.text or ""):find("Rarity", 1, true) ~= nil, "the toolbar's sort button: Rarity (" .. tostring(V.btnSort and V.btnSort.label and V.btnSort.label.text) .. ")")
check(n.Rules and n.Rules.KEYS and n.Rules.KEYS.quality and n.Rules.KEYS.quality.label == "Rarity", "a custom section's rule field: Rarity")
check(dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/Popups.lua")):find('heading("Rarity")', 1, true) ~= nil, "the Filter panel's heading: Rarity")
-- /bs sort: rarity works, quality still works, the help says rarity
local function said(text) for _, l in ipairs(M.log) do if l:find(text, 1, true) then return true end end return false end
n.db.sort = "name"
SlashCmdList.BAGSMITH("sort rarity")
check(n.db.sort == "quality" and said("Sorting by rarity."), "/bs sort rarity: sorts by rarity")
n.db.sort = "name"
SlashCmdList.BAGSMITH("sort quality")
check(n.db.sort == "quality", "/bs sort quality still works")
SlashCmdList.BAGSMITH("sort nonsense")
check(said("Sort options: rarity, name, ilvl, newest, oldest."), "the help names rarity")
check((n.errors or 0) == 0, "no errors")
