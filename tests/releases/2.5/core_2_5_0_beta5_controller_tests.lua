-- ======== 2.5.0-beta5: controller support, what was left (but typing) ========
-- Shweep (9 Dec): "build beta 5", the controller's remaining work but typing: BagSmith's windows with the controller
-- (Settings with Quick Setup, the Helpers, What's New and the rest), Y on a section header and on a tab (their own
-- menus), Select saying Open or Close on a header, Use saying Deposit, Withdraw, Open or Read, the right stick
-- scrolling the list, the controller's fight rule in Settings' In Combat group and Quick Setup's Combat step, the
-- prompt strip above the window when there's no room below, and Put on Action Bar (Core/Controller.lua: MoreKind,
-- WatchWindow, StickScrolling, PlacePrompts; Frames/Scroll.lua; Frames/SettingsPanel.lua and QuickSetup.lua:
-- ControllerCombatNote; Frames/SectionsUI.lua: ControllerActions).

local function boot(prof)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	pad.scrollFrames = {}
	pad.sn.SetScrollFrameForFrame = function(_, frame, sf) pad.scrollFrames[frame] = sf end
	M.sizes[0] = 16
	for i = 1, 5 do M.put(0, i, { id = 3000 + i, name = "Cloth" .. i, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 6, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 7, { id = 2589, name = "Linen Bandage", q = 1, count = 3, stack = 20, class = 0, subclass = 8, type = "Consumable", sub = "Bandage", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 4 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function logged(pad, s) for _, c in ipairs(pad.calls) do if c == s then return true end end return false end
local function shownIn(pad, f) for _, x in ipairs(pad.shown) do if x == f then return true end end return false end
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
local function rowText(r) return ((r.text and r.text:GetText()) or ""):gsub("^%s+", "") end
local function row(m, s) for _, r in ipairs(m.rows) do if r:IsShown() and rowText(r) == s then return r end end end

------------------------------------------------------------------------
-- 1. Y on a section header: that section's own menu; Select says Open or Close
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V = n.Controller, n.Window.main
local head
for _, b in ipairs(V.used) do if b:IsShown() and not b.rec and b.laneId ~= nil and b.laneId ~= "" and b.laneId ~= "~all" then head = b; break end end
pad.select(V.frame, head)
check(pad.bindings.PAD4 and pad.bindings.PAD4.name == C.MORE_BUTTON and pad.bindings.PAD3 == nil, "on a section's header: Y is bound (its menu), Use is not")
pad.press("PAD4")
local m = n.menuFrame
check(m:IsShown() and m.ctlOpen and pad.focused == m and m.points[1] and m.points[1][2] == head, "Y: the section's own menu, beside the header, with the controller")
local list = {}
for _, r in ipairs(m.rows) do if r:IsShown() then list[#list + 1] = rowText(r) end end
check(list[1] == n.Sections:Label(head.laneId), "its title: the section's name (" .. tostring(list[1]) .. ")")
pad.back(m)
check(pad.focused == V.frame and pad.current == head, "B: back on the header")
local ft = V.ctlPrompts
local function says(key) for _, s in ipairs(pad.prompts(ft)) do if s:find("^" .. key .. " ") then return s:sub(#key + 2) end end end
check(says("PAD1") == "Close" and says("PAD4") == "More Actions", "the prompts on an open section: Select says Close, More Actions its menu")
head:GetScript("OnClick")(head, "LeftButton"); settle(M)
for _, b in ipairs(V.used) do if b:IsShown() and not b.rec and b.laneId == head.laneId then head = b end end
pad.select(V.frame, head)
check(says("PAD1") == "Open", "folded: Select says Open")
head:GetScript("OnClick")(head, "LeftButton"); settle(M)   -- (open again)
check(find(V, 117) ~= nil, "(setup) the section open again")
pad.select(V.frame, find(V, 117))
check(says("PAD1") == "Select", "on an item: Select")

------------------------------------------------------------------------
-- 2. Use's word for what it does
------------------------------------------------------------------------
local jerky = find(V, 117)
pad.select(V.frame, jerky)
local realInfo = C_Container.GetContainerItemInfo
local extra = {}
C_Container.GetContainerItemInfo = function(bag, slot)
	local info = realInfo(bag, slot)
	if info then for k, v in pairs(extra) do info[k] = v end end
	return info
end
extra.hasLoot = true
check(C.UseLabel() == "Open", "an item with loot in it: Open")
extra.hasLoot, extra.isReadable = nil, true
check(C.UseLabel() == "Read", "one with words to read: Read")
extra.isReadable = nil
C_Container.GetContainerItemInfo = realInfo
local realBank = n.Window.bank
local fakeBank = { frame = { IsShown = function() return true end } }
n.Window.bank = fakeBank
check(C.UseLabel() == "Deposit", "the bank open, a bag item: Deposit")
local was = jerky.inView
jerky.inView = fakeBank
check(C.UseLabel() == "Withdraw", "a bank item: Withdraw")
jerky.inView, n.Window.bank = was, realBank
_G.MerchantFrame = { IsShown = function() return true end }
check(C.UseLabel() == "Sell", "at a vendor: still Sell")
_G.MerchantFrame = nil

------------------------------------------------------------------------
-- 3. The prompt strip above the window when there's no room below
------------------------------------------------------------------------
local realBottom = V.frame.GetBottom
V.frame.GetBottom = function() return 10 end
V.ctlPromptsRel = nil
C:PlacePrompts(V)
local p1 = ft.legend.points[1]
check(p1 and p1[1] == "BOTTOMLEFT" and p1[2] == V.frame and p1[3] == "TOPLEFT" and p1[5] == C.PROMPT_GAP, "the window near the screen's bottom: the strip sits above it")
V.frame.GetBottom = realBottom
C:PlacePrompts(V)
p1 = ft.legend.points[1]
check(p1 and p1[1] == "TOPLEFT" and p1[3] == "BOTTOMLEFT", "room again: back under it")

------------------------------------------------------------------------
-- 4. The right stick scrolls the list, and it stays where it's put
------------------------------------------------------------------------
check(pad.scrollFrames[V.frame] == V.scroll, "the game is told the bags' list is what the right stick scrolls")
V.ScrollRange = function() return 1000 end
V.trustedScroll, V.lastScroll, V.userScrollAt = 0, 0, -100   -- (no wheel or controller move just before)
V.frame.IsMouseOver = function() return true end   -- (the guard protects the list from the game's own moves under the pointer)
V.scroll:SetVerticalScroll(120); V:OnScrollMoved(120)
check(V.scroll:GetVerticalScroll() == 0, "(setup) a move the game made by itself is put back, as ever")
local SN = pad.sn
SN.rightStickScrolling, SN.scrollSpeed, SN.activeInfo = true, 300, { currentScrollFrame = V.scroll }
check(C:StickScrolling(V), "the right stick scrolling the bags' list: seen")
V.scroll:SetVerticalScroll(120); V:OnScrollMoved(120)
check(V.scroll:GetVerticalScroll() == 120 and V.trustedScroll == 120, "the right stick's move: kept, as a wheel turn")
SN.rightStickScrolling, SN.scrollSpeed, SN.activeInfo = nil, nil, nil
V.frame.IsMouseOver = nil; V.ScrollRange = nil

------------------------------------------------------------------------
-- 5. Put on Action Bar: the game's own way, for an item with a use
------------------------------------------------------------------------
local bound
_G.GamepadActionBarEditFrame = { BindItem = function(_, id) bound = id end }
local realSpell = C_Item.GetItemSpell
C_Item.GetItemSpell = function(id) if id == 117 then return "Food", 1 end end
pad.select(V.frame, find(V, 117))
pad.press("PAD4")
local bar = row(n.menuFrame, "Put on Action Bar")
check(bar ~= nil, "food: Put on Action Bar")
bar:GetScript("OnClick")(bar, "LeftButton")
check(bound == 117 and not n.menuFrame:IsShown(), "it hands the item to the game's action bar editing")
pad.select(V.frame, find(V, 3001))
pad.press("PAD4")
check(not row(n.menuFrame, "Put on Action Bar"), "cloth (nothing to use): none")
pad.back(n.menuFrame)
local printed
local realPrint = n.Print
n.Print = function(self, fmt, ...) printed = select("#", ...) > 0 and fmt:format(...) or fmt end
_G.GamepadActionBarEditFrame = { BindItem = function() error("blocked") end }
pad.select(V.frame, find(V, 117))
pad.press("PAD4")
local bar2 = row(n.menuFrame, "Put on Action Bar")
bar2:GetScript("OnClick")(bar2, "LeftButton")
check(printed and printed:find("didn't let BagSmith's menu do that", 1, true), "refused by the game: a plain word in chat")
n.Print = realPrint
_G.GamepadActionBarEditFrame, C_Item.GetItemSpell = nil, realSpell
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 6. BagSmith's windows with the controller: Settings (and Quick Setup), What's New
------------------------------------------------------------------------
local P = n.SettingsPanel
pad.calls = {}
P:Show()
local sf = P.frame
local search = sf.search
-- (by design since 2.5.0-beta10: typing came; A on it opens BagSmith's keyboard)
check(search and not pad.ignored[search] and search.OnSmartNavClick ~= nil, "its search box is a stop the moment it opens: A opens the keyboard")
M.runTimers()
check(sf:IsShown() and sf.ctlOpen and logged(pad, "shown BagSmithSettings popup") and pad.focused == sf, "Settings: handed to the controller")
local before = pad.refreshes
M.runTimers(); M.runTimers()
check(pad.refreshes > before, "while it has the controller, its buttons are found again as it changes")
pad.back(sf)
check(not sf:IsShown() and not shownIn(pad, sf) and pad.focused == V.frame, "B: Settings closes, back on the bags")
-- opened while the controller isn't in the bags (a slash command): handed over all the same
C:UnbindKeys(); C.boundView = nil
P:Show(); M.runTimers()
check(sf.ctlOpen and pad.focused == sf, "opened from elsewhere: still the controller's")
P:Hide(); M.runTimers()
C:BindKeys(V)
-- the fight rule in the In Combat group, with the Controller UI on
P:Show(); M.runTimers(); P:ShowPage("window"); P:OpenMore("window/Opacity, Fading & Combat", true); P:Refresh(); M.runTimers()
local note
for _, w in ipairs(P.pools.mininote or {}) do if w:IsShown() and w.label == "With a Controller" then note = w end end
check(note and note.text.text == C.COMBAT_NOTE and note.title.textColor[1] == P.CONTROLLER_COLOR[1], "Settings' In Combat: the controller's fight rule, in lavender")
local realOn = InputUtil.IsGamepadUIEnabled
InputUtil.IsGamepadUIEnabled = function() return false end
P:Refresh(); M.runTimers()
note = nil
for _, w in ipairs(P.pools.mininote or {}) do if w:IsShown() and w.label == "With a Controller" then note = w end end
check(not note, "the Controller UI off: not there")
InputUtil.IsGamepadUIEnabled = realOn
P:Hide(); M.runTimers()
-- Quick Setup's Combat step
local QS = n.QuickSetup
local at
for i, s in ipairs(QS.STEPS) do if s.key == "combat" then at = i end end
QS:Open(false); M.runTimers(); QS:Go(at); M.runTimers()
note = nil
for _, w in ipairs(P.pools.mininote or {}) do if w:IsShown() and w.label == "With a Controller" then note = w end end
check(note ~= nil and sf.ctlOpen, "Quick Setup's Combat step: the rule too, and Quick Setup is the controller's (it's Settings' window)")
P:Hide(); M.runTimers()
-- What's New
if n.WhatsNew and n.WhatsNew.ShowLatest then
	n.WhatsNew:ShowLatest(); M.runTimers()
	local w = _G.BagSmithWhatsNew
	check(w and w:IsShown() and w.ctlOpen, "What's New: the controller's")
	if w then pad.back(w) end
	check(not (w and w:IsShown()), "B closes it")
end
-- the rest of BagSmith's windows: each the controller's when it opens, and B closes it
local others = {
	{ "the Disenchant Helper", function() n.db.deEnabled = true; _G.IsSpellKnown = function(id) return id == 13262 end; n.Disenchant:Show(); _G.IsSpellKnown = nil end, "BagSmithDisenchant" },
	{ "its DE Exclusion List", function() n.Disenchant:ManageNever() end, "BagSmithDisenchantNever" },
	{ "the Loot Helper", function() n.MakeRoom:Show() end, "BagSmithMakeRoom" },
	{ "Moved Items", function() local w = n.Sections:MovedWindow(); w:Show() end, "BagSmithMovedItems" },
	{ "Sections on a Tab", function() n.Sections:OpenSheetSections("All") end, "BagSmithSheetSections" },
	{ "the icon picker", function() n.IconPicker:Open("All", V) end, "BagSmithIconPicker" },
}
for _, o in ipairs(others) do
	local ok, err = pcall(o[2]); M.runTimers()
	local w = _G[o[3]]
	check(ok and w and w:IsShown() and w.ctlOpen and pad.focused == w, o[1] .. ": the controller's (" .. tostring(err or "") .. ")")
	if w and w:IsShown() then pad.back(w) end
	check(not (w and w:IsShown()) and not shownIn(pad, w), o[1] .. ": B closes it, and the game is told")
end
-- a fight: the windows close as the bags do, before the game's lock
P:Show(); M.runTimers()
pad.calls = {}
pad.fight(true); settle(M)
local refused
for _, c in ipairs(pad.calls) do if c:find("^BLOCKED") then refused = c end end
check(not sf:IsShown() and not refused, "a fight starts: Settings closes with the bags, nothing refused")
pad.fight(false); settle(M)
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 7. Y on a tab: the tab's own menu
------------------------------------------------------------------------
do
	local n2, M2, pad2 = boot({ tabStyle = "text", tabPosition = "bottom", tabBottom = "below", tabsCollapsible = false })
	local C2, V2 = n2.Controller, n2.Window.main
	local tab
	for _, b in ipairs(V2.tabButtons or {}) do if b:IsShown() and b.sheet ~= nil then tab = b; break end end
	check(tab ~= nil, "(setup) a tab")
	pad2.select(V2.frame, tab)
	check(pad2.bindings.PAD4 ~= nil, "on a tab: Y is bound (its menu)")
	pad2.press("PAD4")
	check(n2.menuFrame:IsShown() and n2.menuFrame.ctlOpen and pad2.focused == n2.menuFrame, "Y: the tab's own menu, with the controller")
	pad2.back(n2.menuFrame)
	check(pad2.focused == V2.frame and pad2.current == tab, "B: back on the tab")
	check((n2.errors or 0) == 0, "no errors")
end
