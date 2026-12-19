-- ======== 2.7.2-beta3: Blizzard's own bags at BagSmith's bank, and a What's New card for the patch ========
-- A player's report through Shweep (17 Dec): Blizzard's own bags beside BagSmith's bank window, "all my bags are tiny
-- like they are all scaled down to 70% or something even though the scale setting says 100%", "They are rendering fine
-- without the bank window open"; Shweep: "this is due to me hiding the games bank bag and you showing the games bags".
-- The game lays out its own bag windows by its bank window while that is shown: a column of them may not stand left of
-- the bank window's right edge (less 25), and when one would, all of them are drawn smaller, down to three quarters.
-- BagSmith kept the game's hidden bank window off the screen's bottom right, so that edge was right of everything.
-- Frames/Bank.lua: Bank.SIDE, Bank:Hold: off the screen's bottom left.
-- And Shweep: "let's have a card now for this in what's new w/ everything in this patch". Frames/WhatsNew.lua.
--   1. Where the game's hidden bank window is kept, and what the game's bag layout makes of it.
--   2. The 2.7.2 card: its words, its place under 2.7's tab, NEW on its button, never opening by itself.
--   3. The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(db, prof)
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6, [6] = 10, [7] = 12, [8] = 14 }) do M.sizes[b] = size end
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "9.9.9" }
	for k, v in pairs(db or {}) do _G.BagSmithDB[k] = v end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.2"   -- (the mock has no TOC: the release this card is for)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	return n, M
end
-- the game's rule for its own bags, in this file's words: with its bank window shown, they are drawn smaller when
-- the leftmost column of them would stand left of the bank window's right edge less 25
local function gameShrinks(bankRight, leftmost) return leftmost < bankRight - 25 end
-- where a frame's right edge is, in its own units, from the one point it is held by (the screen W wide in those units)
local function rightEdge(f, W)
	local p, _, rp, x = f:GetPoint(1)
	local at = (rp:find("RIGHT") and W or (rp:find("LEFT") and 0 or W / 2)) + x
	if p:find("RIGHT") then return at elseif p:find("LEFT") then return at + (f:GetWidth() or 0) end
	return at + (f:GetWidth() or 0) / 2
end

------------------------------------------------------------------------
-- 1. The game's hidden bank window
------------------------------------------------------------------------
do
	local n, M = boot()
	local Bank = n.Bank
	local BF = BankFrame
	BF.scaleNow = 1
	BF.SetScale = function(self, s) self.scaleNow = s end
	BF.GetScale = function(self) return self.scaleNow end
	BF:SetSize(384, 512)
	-- (by design since 2.7.2-beta4, Shweep on beta3: "they are still smaller at bank if you use blizz bags and open bank":
	-- the place was not the cause, the shrink was, and the window is no longer shrunk: no Bank.TINY, its scale never
	-- set. The place off the bottom left stays. The 2.7.2-beta4 set has the rule as the game applies it.)
	check(type(Bank.SIDE) == "table" and Bank.SIDE[1] == "TOPRIGHT" and Bank.SIDE[2] == "BOTTOMLEFT" and Bank.SIDE[3] == -1 and Bank.AWAY == 4000 and Bank.TINY == nil,
		"Bank.SIDE: the hidden window's top right corner at the screen's bottom left, and off to the left of it; 4000 away")
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)   -- (the game's place for it)
	local W = 1366   -- (the screen's width; the window's own units are the screen's, its scale being untouched)
	check(not gameShrinks(rightEdge(BF, 1366), 1366 - 60 - 2 * 190), "(the rule, with the game's own bank window at its place and two columns of bags beside it: full size)")
	check(gameShrinks(rightEdge(BF, 1366), 300), "(and with a column of bags that would stand on it: smaller)")
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	check(Bank.concealed == true, "(setup) at the bank, BagSmith standing in: the game's window concealed")
	local p, rel, rp, x, y = BF:GetPoint(1)
	check(p == "TOPRIGHT" and rel == UIParent and rp == "BOTTOMLEFT" and x == -4000 and y == -4000, ("it is held by its top right corner, 4000 left of and below the screen's bottom left (%s, %s, %s, %s)"):format(tostring(p), tostring(rp), tostring(x), tostring(y)))
	check(BF.scaleNow == 1 and BF:GetAlpha() == 0, "see-through, as before, and at its own size")
	check(BF:GetNumPoints() == 1, "by that one point")
	local right = rightEdge(BF, W)
	check(right == -4000 and right < 0, "so its right edge is left of the whole screen (" .. tostring(right) .. ")")
	-- what the game's bag layout makes of it: no column of bags, wherever it stands on the screen, is left of that edge
	local never = true
	for _, leftmost in ipairs({ 1366 - 60, 1366 - 60 - 190, 1366 - 60 - 4 * 190, 400, 0 }) do if gameShrinks(right, leftmost) then never = false end end
	check(never, "no column of the game's bags counts as standing on the bank window: they keep their size")
	-- as it was: off the bottom right, every column counted
	local old = W + 4000 + 384
	check(gameShrinks(old, 1366 - 60) and gameShrinks(old, 0), "(from off the bottom right, as it was, every column counted: every bag at three quarters)")
	-- the game puts it back at its place: off the left again a moment later, not off the right
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116); BF:SetScale(1)
	for _ = 1, 15 do M.tick() end
	p, rel, rp, x, y = BF:GetPoint(1)
	check(p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -4000 and y == -4000 and BF.scaleNow == 1, "the game put it back: off the bottom left again a moment later")
	-- something else left it off the bottom right (an older BagSmith's place, kept through a reload): moved over
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 4000, -4000)
	for _ = 1, 15 do M.tick() end
	p, rel, rp, x = BF:GetPoint(1)
	check(p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -4000, "found off the bottom right: moved to the bottom left")
	-- held by the right corner but at the wrong screen corner: moved too
	BF:ClearAllPoints(); BF:SetPoint("TOPRIGHT", UIParent, "BOTTOMRIGHT", -4000, -4000)
	for _ = 1, 15 do M.tick() end
	p, rel, rp, x = BF:GetPoint(1)
	check(p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -4000, "held at the screen's other corner: moved to the bottom left")
	-- at the right screen corner and distance but held by its other corner (its right edge then a window's width
	-- further right): held by the top right again
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", -4000, -4000)
	for _ = 1, 15 do M.tick() end
	p, rel, rp, x = BF:GetPoint(1)
	check(p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -4000, "held by its top left corner there: held by its top right again")
	-- in place already: left alone (no point set again every fifth of a second)
	local sets = 0
	local realSet = BF.SetPoint
	BF.SetPoint = function(self, ...) sets = sets + 1; return realSet(self, ...) end
	for _ = 1, 30 do M.tick() end
	check(sets == 0, "in place already: not placed again (" .. sets .. ")")
	BF.SetPoint = realSet
	-- never moved in combat, and moved once it ends
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
	M.combat = true
	for _ = 1, 15 do M.tick() end
	p = BF:GetPoint(1)
	check(p == "TOPLEFT", "in combat: left where the game put it")
	M.combat = false
	for _ = 1, 15 do M.tick() end
	p, rel, rp, x = BF:GetPoint(1)
	check(p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -4000, "after combat: off the bottom left again")
	-- leaving the bank: as the game had it
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	p, rel, rp, x, y = BF:GetPoint(1)
	check(not Bank.concealed and p == "TOPLEFT" and rp == "TOPLEFT" and x == 16 and y == -116 and BF.scaleNow == 1 and BF:GetAlpha() == 1, "the bank closed: the game's window back at its own place and size")
	-- 'Replace the Bank Window' off: never touched
	n:Set("replaceBank", false); M.runTimers()
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	p, rel, rp, x, y = BF:GetPoint(1)
	check(not Bank.concealed and p == "TOPLEFT" and x == 16 and y == -116 and BF.scaleNow == 1, "with 'Replace the Bank Window' off: the game's bank window is left where it is")
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
	local src = slurp("BagSmith/Frames/Bank.lua")
	check(not src:find('SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", Bank.AWAY', 1, true) and src:find("BankFrame:SetPoint(side[1], UIParent, side[2], side[3] * Bank.AWAY, -Bank.AWAY)", 1, true), "the source: one place it is sent to, by Bank.SIDE")
	check(not src:find("ContainerFrame", 1, true), "BagSmith's bank code does not touch the game's bag windows: it only stops giving the game a reason to shrink them")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. The 2.7.2 card
------------------------------------------------------------------------
local ITEMS = {
	"|cfffac775More Room for Your Items:|r sections take up less room, so more of your items fit in the same window. Section headers are shorter, and there is a little less space around each section.",
	"|cfffac775Section Values on Their Own Line:|r with 'Show Section Values' on, a section's values now get a line of their own under its name when there is no room beside it, instead of shrinking to a coin. In 'Compact View' the header still shows the coin: hover or click it for the values. Prefer the shortest headers? Turn the values off in Settings > Sections.",
	"|cfffac775Blizzard's Bags at the Bank:|r if you use Blizzard's own bags with BagSmith's bank window, they no longer open smaller while the bank is open.",
}
do
	local n = boot()
	local WN = n.WhatsNew
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.2" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.3-beta2: 2.7.3's card above it)
	local at = 0; for i, x in ipairs(WN.ENTRIES) do if x == e then at = i end end
	check(e.v == "2.7.2" and e.heading == "BagSmith 2.7.2" and WN.ENTRIES[at + 1] and WN.ENTRIES[at + 1].v == "2.7.0", "2.7.2's entry, right above 2.7.0's")   -- (by design since 2.7.3-beta2: no longer the newest)
	check(#e.items == 4, "four items: everything in the patch (" .. #e.items .. ")")   -- (by design since 2.7.2-beta5: the patch's last fix has its item too, after these three)
	for i, want in ipairs(ITEMS) do check(e.items[i] == want, "item " .. i .. ", word for word: " .. tostring(e.items[i])) end
	check(e.opens == nil and e.note == nil and e.art == nil and e.remind == nil, "an ordinary update's card: it does not open by itself, and has no note, picture or reminder")
	local text = table.concat(e.items, " ")
	check(not text:find("\226\128\148") and not text:find("\226\128\147") and not text:find(" %- "), "no dashes")
	for i, t in ipairs(e.items) do
		check(t:find("^|cfffac775[A-Z][^|]-:|r %l") ~= nil, "item " .. i .. ": a title in the cards' gold, then its words from a small letter")
	end
	check(text:find("'Show Section Values'", 1, true) and text:find("'Compact View'", 1, true) and not text:find("'Settings", 1, true) and not text:find('"', 1, true), "what a player turns on or picks is in single quotes; the Settings path is not")
	check(not text:find("add%-on") and not text:find("pixel", 1, true) and not text:find("in a fight", 1, true), "the words players know")
	check(select(2, text:gsub("Settings > ", "")) == 1 and text:find("Settings > Sections.", 1, true), "one direction into Settings: Settings > Sections")
	-- where it sits: an update under 2.7's tab
	local tabs = WN:Tabs()
	check(tabs[1].primary.v == "2.7.0" and #tabs[1].patches == 1 and tabs[1].patches[1] == e, "it is an update under the 2.7 tab, the only one")
	check(tabs[1].v == "2.7.0" and tabs[1].heading == "A Holiday Gift - One More Update", "the tab itself still reads as 2.7's own card")
	_G.BagSmithDB = nil
end
for _, skin in ipairs({ "modern", "classic" }) do
	local S = skin .. ": "
	-- someone updating from 2.7.1: nothing opens by itself; NEW says there is something to read
	local n, M = boot({ whatsNewSeen = "2.7.1", whatsNewButtonSeen = "2.7.1" }, { skin = skin })
	local WN = n.WhatsNew
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.2" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.3-beta2: 2.7.3's card above it)
	check(#WN:UnseenReleases() == 0 and WN:UnseenOpener() == nil and not WN:Pending(), S .. "updating from 2.7.1: nothing is waiting to open")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), S .. "the bags open: the card does not")
	check(WN:PatchNew(e) == true and WN:ButtonNew() == true, S .. "NEW on the update's button, and on Settings' What's New button")
	-- opened by hand: 2.7's tab; then the update's own button
	WN:ShowLatest(); M.runTimers()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.entries[f.sel].v == "2.7.0" and f.sub == nil, S .. "opened from Settings: on the 2.7 tab, on 2.7's own notes")
	WN:SelectPatch(1); M.runTimers()
	check(f.sub == 1 and f.entries[f.sel].patches[f.sub].v == "2.7.2", S .. "its button: 2.7.2's notes")
	local shown = {}
	for _, l in ipairs(f.lines or {}) do if l:IsShown() and l.text then shown[#shown + 1] = l.text end end
	local all = table.concat(shown, "\n")
	check(all:find("More Room for Your Items", 1, true) and all:find("Section Values on Their Own Line", 1, true) and all:find("Blizzard's Bags at the Bank", 1, true), S .. "all three items are on the card")
	check(not all:find("Bind to Action Bar", 1, true), S .. "and 2.7's own are not, while it shows")
	check(not (f.note and f.note:IsShown() and (f.note.text or "") ~= ""), S .. "no note under them")
	check(BagSmithDB.whatsNewPatchSeen and BagSmithDB.whatsNewPatchSeen["2.7.2"] == true and WN:PatchNew(e) == false, S .. "opening it clears its NEW")
	WN:Close(); M.runTimers()
	check((n.errors or 0) == 0, S .. "no errors")
	_G.BagSmithDB = nil
	-- someone updating from 2.6: 2.7's card opens by itself, as before, with the update a button away
	n, M = boot({ whatsNewSeen = "2.6.0" }, { skin = skin })
	WN = n.WhatsNew
	check(#WN:UnseenReleases() == 1 and WN:Pending(), S .. "updating from 2.6: 2.7's card is waiting")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	f = BagSmithWhatsNew
	check(f and f:IsShown() and f.entries[f.sel].v == "2.7.0" and f.sub == nil, S .. "it opens on 2.7's own notes, not on the update's")
	check(WN:PatchNew((function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.2" then return x end end return { items = {} } end)(WN)) == true, S .. "with NEW on the update's button")
	WN:Close(); M.runTimers()
	check(WN:PatchNew((function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.2" then return x end end return { items = {} } end)(WN)) == false, S .. "closing the card counts the update as seen too, as for every update")
	check((n.errors or 0) == 0, S .. "no errors")
	_G.BagSmithDB = nil
end
do
	-- a first install: nothing
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = nil
	_G.BagSmithDB = nil
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.2"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()) and not n.WhatsNew:Pending(), "a first install: no card, nothing waiting")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 3. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 2 or (patch == 2 and (beta == nil or beta >= 3)))))))
	check(later, "the version: 2.7.2-beta3 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.2\n(.-)\n## 2%.7%.1\n") or ""
	check(sec ~= "", "the changelog has a 2.7.2 section, right above 2.7.1")
	local flat = sec:gsub("\n  ", " ")
	local changed, fixed = flat:match("Changed:\n(.-)\n\nFixed:\n(.*)$")
	check(changed ~= nil and fixed ~= nil, "Changed, then Fixed")
	changed, fixed = changed or "", fixed or ""
	check(fixed:find("- Blizzard's own bags no longer open smaller at the bank while BagSmith's bank window is open.", 1, true) ~= nil, "Fixed: Blizzard's own bags at the bank")
	check(fixed:find("'Open with the Bag Keybind' off", 1, true) and fixed:find("the 'Blizzard's Bags' button", 1, true) and fixed:find("'Replace the Bank Window' on", 1, true), "and who it happened to, by the settings' own names in single quotes")
	check(select(2, ("\n" .. fixed):gsub("\n%- ", "")) == 2, "two fixes")   -- (by design since 2.7.2-beta5: the bag key after the Blizzard's Bags button)
	check(changed:find("- What's New has a card for this update, on its own button under the 2.7 tab.", 1, true) ~= nil and select(2, ("\n" .. changed):gsub("\n%- ", "")) == 3, "Changed: the card told of, with the two entries of the betas before")
	local long, dash = false, false
	for line in (sec .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no dashes")
	check(not flat:find("'Settings", 1, true) and not flat:find("in a fight", 1, true) and not flat:find("add%-on") and not flat:find("pixel", 1, true), "the words players know")
	-- nothing new in Settings: no NEW tag owed
	check(not slurp("BagSmith/Frames/SettingsPanel.lua"):find('["2.7.2"]', 1, true), "nothing added to Settings in 2.7.2")
end
