-- ======== 2.7.2 (Shweep, 17 Dec US Eastern, after beta6: "all tested well, approve production") ========
-- The release: beta6, after six betas. Sections take less room (beta1); with 'Show Section Values' on, a section's
-- values get a line of their own under its name where they have no room beside it (beta2); a What's New card for the
-- patch, on his word (beta3); Blizzard's own bags keep their size beside BagSmith's bank window, a player's report
-- (beta4: the game's hidden bank window is no longer shrunk; beta3's first try, which only moved it, did not work in
-- his game); and after the 'Blizzard's Bags' button the bag key brings BagSmith back (beta6: a visit ends when the
-- main bags close; he had approved production on beta4 and stopped it for this, and beta5's narrower way he turned
-- down). This set pins the release itself: the version, the changelog's 2.7.2 section as shipped, the card, and what
-- someone updating from 2.7.1 finds. No code changed between beta6 and the release.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.2" or ver:find("^2%.7%.[3-9]%d*$") or ver:find("^2%.7%.[3-9]%d*%-beta%d+$") or ver:find("^2%.7%.%d%d+") or ver:find("^2%.[8-9]") or ver:find("^2%.%d%d") or ver:find("^[3-9]%."),
	"the TOC's version is 2.7.2, not a beta (or a later release, or a later patch's beta): " .. ver)
check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")

------------------------------------------------------------------------
-- The changelog's 2.7.2 section, as shipped
------------------------------------------------------------------------
local log = slurp("BagSmith/CHANGELOG.md")
local top = ("\n" .. log):match("\n## 2%.7%.2\n(.-)\n## 2%.7%.1\n")
check(top ~= nil and not log:find("## 2%.7%.2%-beta") and not log:find("## 2%.7%.1%-beta"), "one 2.7.2 section, right above 2.7.1, no beta sections")
top = "\n" .. (top or "")
local ch, fx = top:find("\nChanged:\n", 1, true), top:find("\nFixed:\n", 1, true)
check(ch and fx and ch < fx and not top:find("\nNew:\n", 1, true), "Changed, then Fixed (a patch: nothing under New)")
check(not top:find("Heads up", 1, true), "no Heads up list: what changes for someone who updates is the Changed entries themselves")
local function count(a, b) local c = 0; for _ in top:sub(a, b):gmatch("\n%- ") do c = c + 1 end return c end
check(ch and fx and count(ch, fx) == 3 and count(fx, #top) == 2, ("three changed, two fixed (%d, %d)"):format(ch and fx and count(ch, fx) or -1, ch and fx and count(fx, #top) or -1))
local flat = top:gsub("\n  ", " ")
for _, s in ipairs({
	"\n- Sections take up less room, so more of your items fit in the same window.",
	"Section headers are shorter whenever their values fit on one line, show as a coin, or are turned off. They keep their old height only while V sits above AH.",
	"There is also a little less space under each section's icons, between rows of sections in 'Compact View', and between sections that sit side by side.",
	"\n- With 'Show Section Values' on, a section's values now get a line of their own under its name when there is no room for them beside it, instead of shrinking to a coin.",
	"Headers are a little taller while they show that line. The coin is now for 'Compact View', and for columns too narrow for even that line.",
	"The help for 'Show Section Values' in Settings says so too.",
	"\n- What's New has a card for this update, on its own button under the 2.7 tab.",
	"\n- Blizzard's own bags no longer open smaller at the bank while BagSmith's bank window is open.",
	"This happened if you use Blizzard's bags, with 'Open with the Bag Keybind' off or through the 'Blizzard's Bags' button, and have 'Replace the Bank Window' on.",
	"\n- After the 'Blizzard's Bags' button, closing Blizzard's bags with your bag key now brings BagSmith back.",
	"With Blizzard's bags combined, the reagent bag's own window stayed open, since that key doesn't close it, and the key kept opening Blizzard's bags until you closed them another way.",
	"Now BagSmith is back as soon as the main bags close, and any other window of Blizzard's bags is put away with them.",
}) do check(flat:find(s, 1, true) ~= nil, "the entry: " .. s:gsub("^\n%- ", ""):sub(1, 60)) end
local long, dash, gt = false, false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	if line:find("^%s*>") then gt = true end
end
check(not long and not dash and not gt, "no line over 116 characters, no em or en dashes, none starting with >")
check(not flat:find("'Settings", 1, true) and not flat:find("\"Settings", 1, true), "Settings paths not quoted")
check(not flat:find("in a fight", 1, true) and not flat:find("add%-on") and not flat:find("game's bags", 1, true) and not flat:find("pixel", 1, true), "the words players know: addon, Blizzard's bags, no talk of pixels")
for _, name in ipairs({ "Show Section Values", "Compact View", "Open with the Bag Keybind", "Blizzard's Bags", "Replace the Bank Window" }) do
	local _, named = flat:gsub(name, "")
	local _, quoted = flat:gsub("'" .. name .. "'", "")
	check(named >= 1 and named == quoted, "'" .. name .. "' is in single quotes each time it is named (" .. quoted .. " of " .. named .. ")")
end

------------------------------------------------------------------------
-- What's New: the patch's card
------------------------------------------------------------------------
local ITEMS = {
	"|cfffac775More Room for Your Items:|r sections take up less room, so more of your items fit in the same window. Section headers are shorter, and there is a little less space around each section.",
	"|cfffac775Section Values on Their Own Line:|r with 'Show Section Values' on, a section's values now get a line of their own under its name when there is no room beside it, instead of shrinking to a coin. In 'Compact View' the header still shows the coin: hover or click it for the values. Prefer the shortest headers? Turn the values off in Settings > Sections.",
	"|cfffac775Blizzard's Bags at the Bank:|r if you use Blizzard's own bags with BagSmith's bank window, they no longer open smaller while the bank is open.",
	"|cfffac775Back to BagSmith with Your Bag Key:|r after the 'Blizzard's Bags' button, closing Blizzard's bags with your bag key now always brings BagSmith back.",
}
local function boot(seen, prof)
	package.loaded.mock = nil
	package.loaded.layout = nil
	local M = require("mock")
	dofile("tests/layout.lua").install(M)
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = seen, whatsNewButtonSeen = seen, quickOffered = true }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.2"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
do
	local n, M = boot("2.7.1")
	local WN = n.WhatsNew
	local card = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.2" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.3-beta2: 2.7.3's card above it)
	check(card.v == "2.7.2" and card.heading == "BagSmith 2.7.2" and #card.items == 4, "the 2.7.2 card: four items")
	for i, want in ipairs(ITEMS) do check(card.items[i] == want, "item " .. i .. ", as shipped: " .. tostring(card.items[i]):sub(1, 70)) end
	check(card.opens == nil and card.note == nil and card.art == nil, "an update's card: no note, no picture, and it does not open by itself")
	local tabs = WN:Tabs()
	check(tabs[1].primary.v == "2.7.0" and tabs[1].heading == "A Holiday Gift - One More Update" and #tabs[1].patches == 1 and tabs[1].patches[1] == card, "it sits on its own button under the 2.7 tab, which still reads as 2.7's card")
	check(not WN:Pending() and WN:UnseenOpener() == nil, "someone updating from 2.7.1 is shown no card by itself")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), "the bags open: no card")
	check(WN:PatchNew(card) == true and WN:ButtonNew() == true, "NEW on its button and on Settings' What's New button, until it is opened")
	WN:ShowLatest(); M.runTimers(); WN:SelectPatch(1); M.runTimers()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.sub == 1 and WN:PatchNew(card) == false, "opened: its notes show, and its NEW is cleared")
	WN:Close(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
	local n6 = boot("2.6.0")
	check(n6.WhatsNew:Pending() and n6.WhatsNew:UnseenReleases()[1].v == "2.7.0", "someone coming straight from 2.6.0 still sees the 2.7 card once")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- What someone updating from 2.7.1 finds
------------------------------------------------------------------------
do
	local n, M = boot("2.7.1")
	local View, Bank, P = n.View, n.Bank, n.SettingsPanel
	-- sections
	check(View.LaneHeight(nil) == 20 and View.LaneHeight("stacked") == 26 and View.LaneHeight("under") == 34, "a section's header: 20, 26 while V sits over AH, 34 with the values on a line under the name")
	local pad = View.SECTION_PAD
	check(pad.air == 4 and pad.under == 0 and pad.rows == 4 and pad.side == 14, "the room around a section: 4 under its header, none more under its icons, 4 between Compact View's rows, 14 side by side")
	check(n.db.sectionValues == true, "'Show Section Values' is on, as it always started")
	local settings = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/SettingsPanel.lua"))
	check(settings:find("In 'Compact View' the header shows a coin %s instead: hover or click it for the values.", 1, true) ~= nil and not settings:match('\n%s*self:Check%("sectionValues"[^\n]*At smaller widths'), "its help says where the coin is")
	-- nothing new in Settings: the NEW list is as 2.7.1 left it
	check(P.NEW.release ~= "2.7" and P.NEW.added["2.7.1"] == nil and P.NEW.added["2.7.2"] == nil, "Settings' NEW list is a later release's now (2.7.2 added no setting)")   -- (by design since 2.8.0-beta1: each release's NEW list replaces the last; it is 2.8's now)
	-- the game's hidden bank window
	check(Bank.TINY == nil and Bank.savedScale == nil and Bank.WATCH == 0 and Bank.SIDE[1] == "TOPRIGHT" and Bank.SIDE[2] == "BOTTOMLEFT", "the game's hidden bank window: no shrunk size, kept off the bottom left, looked at every frame")
	local BF = BankFrame
	local scaled = 0
	BF.scaleNow = 1
	BF.SetScale = function(self, s) self.scaleNow = s; scaled = scaled + 1 end
	BF.GetScale = function(self) return self.scaleNow end
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	for _ = 1, 20 do M.tick() end
	local p, _, rp, x = BF:GetPoint(1)
	check(Bank.concealed and p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -4000 and scaled == 0 and BF.scaleNow == 1 and BF:GetAlpha() == 0, "at the bank: see-through, off the screen, and its scale never set")
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	p, _, _, x = BF:GetPoint(1)
	check(not Bank.concealed and p == "TOPLEFT" and x == 16 and scaled == 0, "the bank closed: back where the game had it")
	check(not slurp("BagSmith/Frames/Bank.lua"):find("SetScale", 1, true), "the bank code sets no scale")
	-- a visit to Blizzard's bags
	local H = n.Hooks
	local hooks = slurp("BagSmith/Core/Hooks.lua"):gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	check(type(H.BlizzardMainBagsShown) == "function" and type(H.VisitDone) == "function" and H.VisitOpener == nil and n.KeyBinds.MainBagAction == nil, "a visit to Blizzard's bags ends on the main bags closing (and beta5's other way is not in the release)")
	-- (by design since 2.7.3-beta1) 2.7.2 shipped with BagSmith calling the game's open-all for the click; that call's marks
	-- reached every item right-click after a bank visit, so the click presses the game's own bag bar buttons instead
	check(select(2, hooks:gsub("pcall%(OpenAllBags%)", "")) == 0 and not hooks:find("OpenBackpack", 1, true) and hooks:find('Hooks.CLICK_REAGENT = "CharacterReagentBag0Slot"', 1, true) ~= nil, "the button's click opens every one of Blizzard's bags, by the game's own bag bar buttons, and BagSmith calls none of the game's bag functions")
	check(hooks:find("if padOn() then return not Hooks:BlizzardBagsShown() end", 1, true) ~= nil, "and with a gamepad the visit ends as it always has: every bag closed")
	-- (in behavior: the bag key closed the main bags, and the reagent bag's own window is still open)
	local keepC, keep6, keepOn = _G.ContainerFrameCombinedBags, _G.ContainerFrame6, n.Controller.On
	local function win(id, shown) return { IsShown = function() return shown end, GetID = function() return id end, GetParent = function() return UIParent end } end
	_G.ContainerFrameCombinedBags, _G.ContainerFrame6 = win(0, false), win(5, true)
	n.Controller.On = function() return false end
	check(H:BlizzardBagsShown() == true and H:BlizzardMainBagsShown() == false and H.VisitDone() == true, "with a keyboard, the main bags closed and the reagent bag's window still open: the visit is over")
	n.Controller.On = function() return true end
	check(H.VisitDone() == false, "with a gamepad, the same windows: the visit goes on until every bag is closed")
	n.Controller.On = function() return false end
	_G.ContainerFrameCombinedBags = win(0, true)
	check(H:BlizzardMainBagsShown() == true and H.VisitDone() == false, "the combined window open: the visit goes on")
	_G.ContainerFrameCombinedBags, _G.ContainerFrame6, n.Controller.On = keepC, keep6, keepOn
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end
