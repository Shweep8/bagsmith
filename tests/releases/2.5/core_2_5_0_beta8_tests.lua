-- ======== 2.5.0-beta8: the game's fields left alone, the shoulders kept, Clear Recent reached, the frames parked ========
-- Shweep (10 Dec): "build beta8 with those 4 changes + the small risk resolved", after a tester's reports on beta7
-- (the character screen and the party frames failing after an item moved, "execution tainted by 'BagSmith'"; LB/RB
-- doing nothing on Split Stack's row; Clear Recent out of the D-pad's reach) and an audit of them, with Baganator and
-- BagPad read (ideas only). Every click on one of BagSmith's item buttons (the game's own item button) makes the
-- game's hidden bag window refresh its controller button bar, which read the hasItem BagSmith wrote; that marked the
-- one counter all the game's button bars share. So: BagSmith never writes hasItem or readable on its item buttons, its
-- own flag is filled (Core/Buttons.lua: Fill, Blank, UpdateCursor); the shoulders go through BagSmith's own input
-- catcher, never only a key binding the game can bind over (Core/Controller.lua: Catcher, ShoulderDown, ShoulderUp,
-- CatcherRefresh); /bs taint looks at the game's button bars first (TaintTargets, TaintScan); a section header's own
-- buttons are a row of their own, and in its menu (HeaderRow, LinkHeaderRows; Frames/SectionsUI.lua: SectionMenu);
-- and the game's closed bag frames wait parked, never moved from inside the game's own opening (Core/Hooks.lua:
-- ParkClosed, ParkOnClose, ApplyReplace). And the build.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function boot(prof)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	for i = 1, 4 do M.put(0, i, { id = 3000 + i, name = "Cloth" .. i, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 5, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 6, { id = 9001, name = "A Letter", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local real = C_Container.GetContainerItemInfo
	_G.C_Container.GetContainerItemInfo = function(bag, slot)
		local info = real(bag, slot)
		if info then info.isReadable = (info.itemID == 9001) end
		return info
	end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local toc = slurp("BagSmith/BagSmith.toc")
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
local function headers(V) local out = {}; for _, h in ipairs(V.used) do if h.laneId and h.text and h:IsShown() then out[#out + 1] = h end end return out end
local function lastLog(M) return M.log[#M.log] or "" end
local function tap(pad, key) local kept = pad.press(key); pad.release(key); return kept end
local function rowText(r) return ((r.text and r.text:GetText()) or ""):gsub("^%s+", "") end
local function row(m, s) for _, r in ipairs(m.rows or {}) do if r:IsShown() and rowText(r) == s then return r end end end

------------------------------------------------------------------------
-- 1. The game's hasItem and readable: never written on BagSmith's item buttons
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V, B = n.Controller, n.Window.main, n.Buttons
local function gameFields(list)
	for _, b in ipairs(list or {}) do
		if rawget(b, "hasItem") ~= nil or rawget(b, "readable") ~= nil then return b end
	end
end
local cloth, letter = find(V, 3001), find(V, 9001)
check(cloth and cloth.secure and cloth.filled == true and letter and letter.rec.isReadable, "(setup) items on the game's item buttons, BagSmith's own flag set")
check(gameFields(B.all) == nil and gameFields(B.recent) == nil, "Controller UI on: neither hasItem nor readable on any of BagSmith's item buttons")
pad.switch(false); C:Disable()
M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
check(gameFields(B.all) == nil and find(V, 9001).filled == true, "Controller UI off: none either (the letter too), its own flag still set")
pad.switch(true); C:Enable(); settle(M)
cloth = find(V, 3001)
B:Blank(cloth, { empty = true, bag = 0, slot = 1 })
check(not cloth.filled and rawget(cloth, "hasItem") == nil and rawget(cloth, "readable") == nil, "a blanked slot: its own flag off, the game's fields still never written")
M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
cloth = find(V, 3001)
-- what the game's bag button bar reads off the chosen button: nothing BagSmith wrote
pad.select(V.frame, cloth)
local chosen = _G.SmartNavigation:GetCurrentButton()
check(chosen == cloth and rawget(chosen, "hasItem") == nil and rawget(chosen, "readable") == nil and rawget(chosen, "isBag") == nil and rawget(chosen, "bagID") == nil,
	"the chosen item: the game's bag button bar finds none of its fields written by BagSmith")
-- the cursor from BagSmith's own flag; the cooldown from it too
local inspect, resets = 0, 0
local realMod, realShow, realReset = IsModifiedClick, _G.ShowInspectCursor, _G.ResetCursor
_G.ShowInspectCursor = function() inspect = inspect + 1 end
_G.ResetCursor = function() resets = resets + 1 end
_G.IsModifiedClick = function(k) return k == "DRESSUP" end
B.UpdateCursor(cloth)
check(inspect == 1 and resets == 0, "the try-on key held over an item: the dressing-room cursor, from BagSmith's own flag")
B.UpdateCursor({})
check(inspect == 1 and resets == 1, "over nothing: the ordinary cursor")
_G.IsModifiedClick, _G.ShowInspectCursor, _G.ResetCursor = realMod, realShow, realReset
local asked
local realCd = C_Container.GetContainerItemCooldown
_G.C_Container.GetContainerItemCooldown = function(bag, slot) asked = { bag, slot }; return 0, 0, 1 end
B:Cooldown(cloth)
check(asked and asked[1] == 0 and asked[2] == cloth.rec.slot, "the cooldown swipe still asks for a filled item")
_G.C_Container.GetContainerItemCooldown = realCd
-- the source: neither field written anywhere in BagSmith, nor the game's setters called
local files = {}
for line in slurp("BagSmith/BagSmith.toc"):gmatch("[^\r\n]+") do
	local f = line:match("^([%w_\\/]+%.lua)$")
	if f then files[#files + 1] = "BagSmith/" .. f:gsub("\\", "/") end
end
local bad = {}
for _, path in ipairs(files) do
	local ok, src = pcall(slurp, path)
	if ok and src then
		local ln = 0
		for line in (src .. "\n"):gmatch("([^\n]*)\n") do
			ln = ln + 1
			local code = line:gsub("%-%-.*$", "")
			-- (by design since 2.5.0-beta9: written again in Buttons, only behind Buttons.GameFields, a session that began
			-- without the Controller UI, and cleared there when it's turned on)
			local mouseRule = path == "BagSmith/Core/Buttons.lua" and (code:find("Buttons.GameFields()", 1, true) or code:find("if b.secure then b.hasItem, b.readable = nil, nil end", 1, true))
			if not mouseRule and (code:find("%.hasItem%s*[=,]") or code:find("%.readable%s*[=,]") or code:find("SetHasItem%s*%(") or code:find("SetReadable%s*%(") or code:find("hasItem%s*=")) then
				bad[#bad + 1] = path .. ":" .. ln
			end
		end
	end
end
check(#files > 20 and #bad == 0, "no file of BagSmith's (" .. #files .. ") writes hasItem or readable, or calls the game's setters: " .. table.concat(bad, ", "))
check(not slurp("BagSmith/Core/Buttons.lua"):find("ClearReadable", 1, true) and not slurp("BagSmith/Core/Controller.lua"):find("ClearReadable", 1, true), "beta7's clearing is gone (nothing to clear)")

------------------------------------------------------------------------
-- 2. The shoulders: BagSmith's own catcher has them first
------------------------------------------------------------------------
local f = _G[C.CATCHER]
check(f and f:IsShown() and f:IsGamePadButtonEnabled() and f:GetFrameStrata() == "TOOLTIP", "the bags have the controller: BagSmith's catcher is up, above everything")
local heads = C:SectionHeads(V)
check(#heads >= 2, "(setup) more than one section (" .. #heads .. ")")
pad.select(V.frame, find(V, 3001))
-- the game binds LB and RB over BagSmith's own bindings (its button bars do, whenever they refresh)
local gameClicks = 0
local gameBtn = CreateFrame("Button", "GameFunctionBindingButton_Shoulders", UIParent)
gameBtn:SetScript("OnClick", function() gameClicks = gameClicks + 1 end)
SetOverrideBindingClick(UIParent, true, "PADLSHOULDER", "GameFunctionBindingButton_Shoulders")
SetOverrideBindingClick(UIParent, true, "PADRSHOULDER", "GameFunctionBindingButton_Shoulders")
pad.kept = {}
local before = pad.current
check(tap(pad, "PADRSHOULDER") and pad.current ~= before and pad.current and pad.current.laneId ~= nil and gameClicks == 0,
	"RB with the game's binding on top: still BagSmith's jump to the next section, and the game's never runs")
check(pad.kept[1] == "down PADRSHOULDER" and pad.kept[2] == "up PADRSHOULDER", "the press and its release kept (they don't go on to the game)")
pad.kept = {}
check(tap(pad, "PAD1") == false or pad.kept[1] == nil, "any other button goes on to the game")
check(#pad.kept == 0, "(nothing kept)")
-- Split Stack's row: the amount, with the game's binding on top
pad.select(V.frame, find(V, 3001))
pad.press("PAD4")
local m = n.menuFrame
local r = m and row(m, "Split Stack")
check(r ~= nil, "(setup) the item's menu, with Split Stack")
pad.select(m, r)
SetOverrideBindingClick(UIParent, true, "PADRSHOULDER", "GameFunctionBindingButton_Shoulders")
SetOverrideBindingClick(UIParent, true, "PADLSHOULDER", "GameFunctionBindingButton_Shoulders")
check(f:IsShown() and C:ShoulderUse("PADRSHOULDER") == "split", "the row chosen: the shoulders are the row's (the catcher still up)")
tap(pad, "PADRSHOULDER")
check(r.value:GetText() == "LB  2 of 5  RB" and gameClicks == 0, "RB: one more, even with the game's binding on top (" .. tostring(r.value:GetText()) .. ")")
tap(pad, "PADLSHOULDER")
check(r.value:GetText() == "LB  1 of 5  RB" and gameClicks == 0, "LB: one less")
pad.press("PADRSHOULDER")
check(C.splitHold ~= nil, "held: it keeps stepping")
pad.release("PADRSHOULDER")
check(C.splitHold == nil, "let go: it stops")
-- the menu closed and the bags lose the controller: the catcher steps aside
m:Hide(); settle(M)
C:UnbindKeys(V)
check(not f:IsShown() and not f:IsGamePadButtonEnabled() and f:GetPropagateKeyboardInput(), "nothing of BagSmith's has the controller: the catcher is down, letting everything through")
C:BindKeys(V)
check(f:IsShown(), "the bags have it again: up again")
-- a fight: down before the lock, nothing kept in it
pad.fight(true)
check(not f:IsShown() and f:GetPropagateKeyboardInput(), "a fight: the catcher is down before the lock")
pad.kept = {}
pad.press("PADLSHOULDER")
check(#pad.kept == 0, "in the fight, the shoulders are the game's")
pad.fight(false); settle(M)
n.Window:Show(); for _ = 1, 6 do M.runTimers() end
check(V.frame:IsShown() and f:IsShown(), "(the fight over, the bags open again: the catcher up again)")
-- (from the breaks) the guards for a catcher left up some other way, with nothing of BagSmith's holding the keys
C:UnbindKeys(V); f:Show()
pad.fight(true)
check(not f:IsShown() and f:GetPropagateKeyboardInput(), "a catcher left up some other way: a fight lowers it too")
C.boundView = V; C:CatcherRefresh()
check(not f:IsShown(), "in a fight it's never raised, whatever holds the keys")
C.boundView = nil
pad.fight(false); settle(M)
n.Window:Show(); for _ = 1, 6 do M.runTimers() end
check(V.frame:IsShown() and f:IsShown(), "(and up again after it)")
-- a client that gives frames no controller presses: the bindings still work
C.catcher = false; f:Hide()
pad.select(V.frame, find(V, 3001))
pad.bindings.PADRSHOULDER = nil
C:BindKeys(V)
check(not f:IsShown(), "(no catcher)")
before = pad.current
pad.press("PADRSHOULDER")
check(pad.current ~= before and pad.current and pad.current.laneId ~= nil, "no catcher: BagSmith's own binding still jumps")
C.catcher = f
C:CatcherRefresh()

------------------------------------------------------------------------
-- 3. /bs taint: the game's button bars first
------------------------------------------------------------------------
local marks = setmetatable({}, { __mode = "k" })
local function mark(t, k, owner) marks[t] = marks[t] or {}; marks[t][k] = owner end
_G.issecurevariable = function(t, k)
	if type(t) == "string" then t, k = _G, t end
	local owner = marks[t] and marks[t][k]
	if owner then return false, owner end
	return true
end
_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", UIParent)
ContainerFrameCombinedBags.gamepadFooter = { promptedBindingsActive = {}, bindings = { name = "ContainerFrameCombinedBagsFooter_7" } }
_G.CharacterFrame = _G.CharacterFrame or CreateFrame("Frame", "CharacterFrame", UIParent)
CharacterFrame.leftFooter = { bindings = { name = "CharacterLeftFooter_9" } }
for i = 1, 30 do local k = "Mark" .. i; _G.SmartNavigation[k] = i; mark(_G.SmartNavigation, k, "BagSmith") end
mark(ContainerFrameCombinedBags.gamepadFooter, "promptedBindingsActive", "BagSmith")
mark(CharacterFrame.leftFooter.bindings, "name", "BagSmith")
local found = C:TaintScan()
check(found[1] == "the game's bag window's button bar.promptedBindingsActive (BagSmith)", "the game's bag window's button bar first, even with plenty marked elsewhere (" .. tostring(found[1]) .. ")")
local joined = table.concat(found, " | ")
check(joined:find("the character screen's left button bar.bindings.name (BagSmith)", 1, true) ~= nil, "then the character screen's")
for i = 1, 30 do _G.SmartNavigation["Mark" .. i] = nil end
cloth = find(V, 3001)
local ctx = cloth.buttonContext
cloth.buttonContext = "ButtonContext_ContainerFrameItemButton"
mark(cloth, "buttonContext", "BagSmith")
found = C:TaintScan()
joined = table.concat(found, " | ")
check(joined:find("a BagSmith item button.buttonContext (BagSmith)", 1, true) ~= nil, "one of BagSmith's own item buttons: the game's fields on it, its template's own among them")
cloth.buttonContext = ctx
local at = #M.log
SlashCmdList.BAGSMITH("taint")
check(lastLog(M):find(C.TAINT_MACRO, 1, true) and #M.log > at + 2, "the report ends with how to run it without the chat box's own marks")
_G.issecurevariable = nil
ContainerFrameCombinedBags.gamepadFooter = nil
CharacterFrame.leftFooter = nil

------------------------------------------------------------------------
-- 4. Clear Recent: right of the header's name, and in its menu
------------------------------------------------------------------------
n.RecentRecords = function() return { n.items[1] } end
local cleared = 0
local realClear = n.ClearRecent
n.ClearRecent = function() cleared = cleared + 1 end
n:Set("recentSection", false); settle(M); n:Set("recentSection", true); n:Set("splitViewRecentWide", false); settle(M)
local recent
for _, h in ipairs(headers(V)) do if h.laneId == "~recent" then recent = h end end
check(recent and recent.clearRecent and recent.clearRecent:IsShown(), "(setup) a Recent section with its Clear Recent")
C:Link(V, true)
local cr = recent.clearRecent
local raw = C:Neighbours(C:Elements(V))[recent]
local coin = recent.valCoin and recent.valCoin:IsShown() and recent.valCoin or nil
check(pad.go(recent, "right") == cr, "right from the Recent header: Clear Recent")
check(pad.go(cr, "left") == recent, "left from it: back to the header")
check(pad.go(cr, "right") == (coin or raw.RIGHT), "right again: on to where the header's right led")
check(pad.go(cr, "up") == pad.go(recent, "up") and pad.go(cr, "down") == pad.go(recent, "down") and pad.go(cr, "down") ~= nil, "up and down: where the header's go")
-- a header with two of its own (Clear Shards on a warlock's section, the value coin)
local other
for _, h in ipairs(headers(V)) do if h.laneId ~= "~recent" and not h.clearRecent then other = h; break end end
local shards = n.TextButton(other, "Clear Shards", 86, function() end)
other.clearShards = shards; shards:Show()
local coin2 = CreateFrame("Button", nil, other); coin2:Show(); other.valCoin = coin2
C:Link(V, true)
check(pad.go(other, "right") == shards and pad.go(shards, "right") == coin2 and pad.go(coin2, "left") == shards and pad.go(shards, "left") == other,
	"two of its own: header, Clear Shards, the coin, in a row both ways")
shards:Hide(); coin2:Hide(); C:Link(V, true)
check(pad.go(other, "right") == C:Neighbours(C:Elements(V))[other].RIGHT, "gone again: the header's right as before")
-- the menu
local S = n.Sections
S:SectionMenu("~recent", recent)
m = n.menuFrame
local cr2 = m and row(m, "Clear Recent")
check(cr2 ~= nil, "Recent's menu: Clear Recent")
cr2:GetScript("OnClick")(cr2, "LeftButton")
check(cleared == 1, "and it clears Recent")
if m:IsShown() then m:Hide() end
local showed = 0
local realShards = n.MakeRoom and n.MakeRoom.ShowShards
n.MakeRoom.ShowShards = function() showed = showed + 1 end
shards:Show()
S:SectionMenu(other.laneId, other)
m = n.menuFrame
local cs = m and row(m, "Clear Shards")
check(cs ~= nil, "a section showing Clear Shards: in its menu too")
cs:GetScript("OnClick")(cs, "LeftButton")
check(showed == 1, "and it opens the shards' question")
if m:IsShown() then m:Hide() end
shards:Hide()
S:SectionMenu(other.laneId, other)
check(not row(n.menuFrame, "Clear Shards") and not row(n.menuFrame, "Clear Recent"), "a section without them: neither")
if n.menuFrame:IsShown() then n.menuFrame:Hide() end
n.MakeRoom.ShowShards, n.ClearRecent = realShards, realClear

------------------------------------------------------------------------
-- 5. The game's bag frames: parked while closed, never moved from inside the game's opening
------------------------------------------------------------------------
local H = n.Hooks
check(ContainerFrame5:GetParent() == H.parked and ContainerFrame12:GetParent() == H.parked, "from the start: the game's closed bag frames wait parked")
M.faithfulVisibility = true
UIParent:Show(); ContainerFrameContainer:Show()
local counts = {}
local function watch(fr)
	counts[fr] = { show = 0, hide = 0 }
	fr:SetScript("OnShow", function(x) counts[x].show = counts[x].show + 1 end)
	fr:SetScript("OnHide", function(x) counts[x].hide = counts[x].hide + 1 end)
end
local cf = ContainerFrame7
cf:Hide(); cf:SetParent(ContainerFrameContainer)
watch(cf)
H:ApplyReplace()
check(cf:GetParent() == H.parked and counts[cf].show == 0 and counts[cf].hide == 0, "a closed frame parks without its own show or hide running")
ContainerFrame_GenerateFrame(cf, 16, 0)
check(cf:IsShown() and cf:GetParent() == H.parked and not cf:IsVisible() and counts[cf].show == 0 and counts[cf].hide == 0,
	"the game opens it for the backpack: counted open, never seen, and none of its own show or hide code runs")
cf:Hide()
check(counts[cf].hide == 0 and cf:GetParent() == H.parked, "closed again: nothing runs")
-- the keyring (BagSmith leaves it to the game): out to be seen, back once it closes
ContainerFrame_GenerateFrame(cf, 8, -2)
check(cf:GetParent() == ContainerFrameContainer and cf:IsVisible() and counts[cf].show == 1, "the keyring: the game's own window, shown")
-- its whole window hidden (the client tells each frame in it that it's no longer seen; the mock leaves that to the set)
ContainerFrameContainer:Hide(); cf.scripts.OnHide(cf)
check(counts[cf].hide == 1 and cf:IsShown() and cf:GetParent() == ContainerFrameContainer, "its whole window hidden (it's still open): not parked")
ContainerFrameContainer:Show(); cf.scripts.OnShow(cf)
local s0, h0 = counts[cf].show, counts[cf].hide
cf:Hide()
check(cf:GetParent() == H.parked and counts[cf].hide == h0 + 1, "closed: parked again")
ContainerFrame_GenerateFrame(cf, 16, 1)
check(cf:GetParent() == H.parked and counts[cf].show == s0 and counts[cf].hide == h0 + 1, "then a bag of BagSmith's: nothing runs")
-- the anchor pass over closed frames with an old keyring ID: they stay parked
cf:Hide(); cf:SetID(-2)
UpdateContainerFrameAnchors()
check(cf:GetParent() == H.parked, "the anchor pass: a closed frame stays parked, whatever it last held")
-- the setting off: closed frames back in their place, quietly; on again: parked again
s0, h0 = counts[cf].show, counts[cf].hide
n:Set("replaceBlizzardBags", false)
check(cf:GetParent() == ContainerFrameContainer and not cf:IsShown() and counts[cf].show == s0 and counts[cf].hide == h0, "the setting off: back in their place, quietly")
n:Set("replaceBlizzardBags", true)
check(cf:GetParent() == H.parked and counts[cf].show == s0 and counts[cf].hide == h0, "on again: parked again, quietly")
-- the game's combined window too
local cb = ContainerFrameCombinedBags
cb:Hide(); cb:SetParent(ContainerFrameContainer); watch(cb)
H:ApplyReplace()
check(cb:GetParent() == H.parked and counts[cb].hide == 0, "the game's combined window: parked while closed")
cb.SetBagID = function(self, id) self:SetID(id) end
ContainerFrame_GenerateFrame(cb, 0, 0)
check(cb:IsShown() and not cb:IsVisible() and counts[cb].show == 0 and counts[cb].hide == 0, "opened by the game: never seen, its own code never run")
M.faithfulVisibility = false

------------------------------------------------------------------------
-- 6. The build
------------------------------------------------------------------------
local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.5.0-beta8" or ver:find("^2%.5%.0%-beta9") or ver:find("^2%.5%.0%-beta%d%d") or ver:find("^2%.5%.%d+$") or ver:find("^2%.[6-9]"), "the TOC's version is 2.5.0-beta8 (or later): " .. ver)
local cl = slurp("BagSmith/CHANGELOG.md")
local v25 = cl:match("## 2%.5%.0(.-)\n## 2%.4%.1") or ""
check(RELEASED_25 or v25:find("like Clear Recent", 1, true) and v25:find("dressing-room cursor", 1, true), "2.5.0's notes: Clear Recent in reach, and the cursors given up")   -- (by design since 2.5.0: RELEASED_25)
local said = {}
for _, path in ipairs({ "BagSmith/Core/Controller.lua", "BagSmith/Core/Buttons.lua", "BagSmith/Core/Hooks.lua", "BagSmith/Frames/SectionsUI.lua" }) do
	for s in slurp(path):gmatch('"([^"\n]*)"') do said[#said + 1] = s end
end
local dash = 0
for _, s in ipairs(said) do if s:find("\226\128\148", 1, true) then dash = dash + 1 end end
check(dash == 0, "no em dash in what BagSmith says")
