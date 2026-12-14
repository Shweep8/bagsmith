-- ======== 2.0.0-beta10 (Shweep, 30 Nov): Quick Setup's second pass ========
-- What he said of beta9's Quick Setup, and what this set holds to:
--   "it feel really tall, especially since the first screen is so blank ... usually these kinds of screens are more
--   wide than tall"; "Don't think we need "Exit Quick Setup" since we have close button"; ""have a profile code?
--   import it" and "reset to defaults" maybe should just be bold blue/silver color links? basically Start button needs
--   to stand out"; ""A few more" seems off centered since ones above it are two lines"; "7 quick steps feels like an
--   after thought at the top"; of the three lesser picks, "don't want to remove those"; "don't need "seven quick
--   steps, about a minute"". And: "if you click reload interface when at Skin step (first step) would it kick you out
--   of Step 1 on reload and you lose ability to keep onboarding?" It did.
--   1. A shape of its own while it runs, and Settings' own again by every way out.
--   2. The centered first and last pages, the button that stands out, the links.
--   3. Your Setup, one line a step.
--   4. Quick Setup comes back where it was after a reload of the interface.
--   5. What is kept for that is checked when it loads.
-- (by design since 2.0.0-beta11, on his look at beta10 in the game: the first page has two lines, the same for
-- everyone; the last page's line is his; Back and Skip Step are links; two rows gained a line of help, so the
-- tallest step stands closer to the room it has; and whether someone is new is no longer kept across a reload,
-- since the line of the first page it was for is gone. The checks follow, each with its note.)
-- (What the beta9 set reads of Quick Setup follows the second pass by design, there. beta10's other two sets:
-- core_2_0_0_beta10_tests.lua, the words; core_2_0_0_beta10_beside_tests.lua, the windows beside the bags.)

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
-- The six steps' names as wide as the game draws them: measured on Shweep's screenshot of beta8 (Friz Quadrata at the
-- game's small size, the window at its own scale; "Gear set" and "Default section" from the words they share with
-- "Its gear set" and "Its default section"). The mock's letters are 6 wide each, wider than the game's.
local GAME_W = { ["Gear set"] = 43, Junk = 22, Favorites = 45, ["Moved by hand"] = 77, ["Your sections"] = 66, ["Default section"] = 75 }
local function fresh(greet, gameWidths)
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = greet and true or nil
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetWidth = function(self, w) self.w = w end; return t end
	if gameWidths then
		local fs0 = M.fs
		M.fs = function()
			local s = fs0()
			local w0 = s.GetStringWidth
			s.GetStringWidth = function(self) return GAME_W[tostring(self.text)] or w0(self) end
			return s
		end
	end
	return M
end
local function boot(skin, profile, o)
	o = o or {}
	local M = fresh(o.greet, o.gameWidths)
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	if o.saved == "none" then _G.BagSmithDB = nil
	else _G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.2" } end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, n.QuickSetup
end
-- The interface reloads ("reload") or the player logs out and in again ("login"): the game writes the saved data
-- (PLAYER_LOGOUT), and the addon loads again with it. before: a change to the saved data in between.
local function again(M, how, before, greet)
	M.fire("PLAYER_LOGOUT")
	local db, cdb = _G.BagSmithDB, _G.BagSmithCharDB
	if before then before(db, cdb) end
	local M2 = fresh(greet ~= false)
	M2.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithDB, _G.BagSmithCharDB, _G.BagSmithWhatsNew = db, cdb, nil
	local n = M2.loadAddon("BagSmith")
	M2.fire("ADDON_LOADED", "BagSmith")
	return n, M2, n.SettingsPanel, n.QuickSetup, function(combat)
		M2.combat = combat and true or false
		if how == "reload" then M2.fire("PLAYER_ENTERING_WORLD", false, true) else M2.fire("PLAYER_ENTERING_WORLD", true, false) end
		M2.runTimers(); M2.runTimers()
	end
end
local function click(M, b) b:GetScript("OnClick")(b); M.runTimers() end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
local function sorted(t) table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function texts(P) local t = {}; for _, w in ipairs(sorted(shown(P, "text"))) do t[#t + 1] = w.text.text end; return t end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function mores(P) local t = {}; for _, w in ipairs(sorted(shown(P, "more"))) do t[#t + 1] = w.title end; return table.concat(t, " | "), t end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs((c[4] or 1) - a) < 1e-9) end
local function openAll(P) P.moreOpen = setmetatable({}, { __index = function() return true end }) end
local function nav(P) local t = {}; for _, b in ipairs(P.navButtons) do t[#t + 1] = b.text.text end; return table.concat(t, " | ") end
local function link(QS, key) for _, l in ipairs(QS.center.links) do if l:IsShown() and l.key == key then return l end end end
local function lines(QS) local t = {}; for _, l in ipairs(QS.center.lines) do if l:IsShown() then t[#t + 1] = l end end; return t end
local function column(QS)
	local t = {}
	for _, b in ipairs(QS.col.rows) do t[#t + 1] = (b.here and ">" or (b.picked and "*" or "")) .. b.name.text .. "=" .. tostring(b.value.text) end
	return table.concat(t, "; ")
end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function pt(p, names)
	local t = {}
	for _, x in ipairs(p or {}) do t[#t + 1] = type(x) == "table" and ((x == UIParent and "UIParent") or (names and names[x]) or "frame") or tostring(x) end
	return table.concat(t, ",")
end
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }

------------------------------------------------------------------------
-- 1. Quick Setup: a shape of its own, and Settings' own again
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	P:Show(); M.runTimers()
	local f = P.frame
	check(f:GetWidth() == 757 and f:GetHeight() == 656 and P.WIN_W == 757 and P.WIN_H == 656, skin .. ": (setup) Settings is 757 by 656")
	local at = pt(f.points[1])
	click(M, f.quick)
	check(QS.WIN_W == 820 and QS.WIN_H == 520 and f:GetWidth() == 820 and f:GetHeight() == 520 and QS.WIN_W > QS.WIN_H * 1.5, skin .. ": Quick Setup's window is 820 by 520: wider than tall")
	check((pt(f.points[1]) == at or (QS.movedBeside and f.points[1][4] == 8)) and #f.points == 1, skin .. ": it hangs from the point Settings does, or the screen's left edge: " .. pt(f.points[1]))   -- (by design since 2.5.0-beta20: in the test client both windows overlap with no room left of the bags, so Quick Setup stands at the left edge)
	-- the room a step has, in each skin, and the tallest step
	local room = 520 - (skin == "classic" and 66 or 50) - 46
	local tallest, which = 0, 0
	for i = 1, #QS.STEPS do
		QS:Go(i); M.runTimers()
		local h = f.child:GetHeight()
		if h > tallest then tallest, which = h, i end
		local picks = 0
		for _, w in ipairs(shown(P, "pick")) do picks = picks + 1 end
		check(picks <= 2, skin .. ", step " .. i .. ": no more than two rows of picture cards (" .. picks .. ")")
	end
	-- (by design since 2.0.0-beta11: Rarity Frames and Highlight Pinned Sections each gained a line of help, his asks,
	-- so in the mock the tallest step, Item Icons, is 404 of the 408 the Classic skin leaves; it asked for 16 to spare
	-- until then. The mock's lines are taller and its letters wider than the game's: in his screenshot of beta10 the
	-- Finishing Touches step, 378 here, stands about 344 tall.)
	check(tallest <= room, skin .. ": the tallest step (" .. which .. ", " .. tallest .. ") fits the room it has, " .. room)
	-- every way out gives Settings its size back
	local function isSettings() return P.wizard == nil and f:GetWidth() == 757 and f:GetHeight() == 656 end
	P:Hide(); M.runTimers()
	check(isSettings(), skin .. ": the X: Settings' size again")
	P:Show(); M.runTimers(); click(M, f.quick)
	check(f:GetWidth() == 820, skin .. ": (opened again: its own shape again)")
	QS:Go(#QS.STEPS + 1); M.runTimers()
	click(M, QS.center.go)
	check(isSettings() and not f:IsShown(), skin .. ": Done: Settings' size again")
	P:Show(); M.runTimers(); click(M, f.quick); QS:Go(#QS.STEPS + 1); M.runTimers()
	click(M, link(QS, "settings"))
	check(isSettings() and f:IsShown() and P.nav:IsShown(), skin .. ": Open Settings: the window is Settings, at its size")
	click(M, f.quick)
	P:ShowPage("general"); M.runTimers()
	check(isSettings() and f:IsShown(), skin .. ": a page of Settings asked for: the same")
	click(M, f.quick)
	f:Hide(); M.runTimers()
	check(isSettings(), skin .. ": Esc: the same")
	-- the page list has its room again (it is laid out for the window's height)
	P:Show(); M.runTimers()
	local navShown = 0
	for _, b in ipairs(P.navButtons) do if b:IsShown() then navShown = navShown + 1 end end
	check(navShown >= 15 and nav(P):find("Advanced", 1, true) ~= nil, skin .. ": back in Settings the page list shows (" .. navShown .. ")")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Quick Setup: the centered pages, the button that stands out, the links
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	P:Show(); M.runTimers()
	local f = P.frame
	click(M, f.quick)
	local c = QS.center
	-- over the page's own place, centered, from the top down: the title, the lines, Start, the links
	check(c:IsShown() and c.points[1][1] == "TOPLEFT" and c.points[1][2] == P.scroll and c.points[2][1] == "BOTTOMRIGHT" and c.points[2][2] == P.scroll, skin .. ": the first page lies over the page's own place")
	local t = lines(QS)
	local order = { c.ask, t[1], t[2], c.go, c.sep }   -- (by design since 2.0.0-beta11: two lines, the same for everyone)
	local down, centered = true, true
	for i, w in ipairs(order) do
		if w.points[1][1] ~= "TOP" or w.points[1][2] ~= c or w.points[1][3] ~= "TOP" or (w ~= c.sep and w.points[1][4] ~= 0) then centered = false end
		if i > 1 and not (-w.points[1][5] > -order[i - 1].points[1][5]) then down = false end
	end
	check(#t == 2 and centered and down and c.ask.justifyH == "CENTER" and t[2].justifyH == "CENTER", skin .. ": the title, two lines, Start and the links, each centered under the one before")
	check(t[2].width == 430 and QS.CENTER_W == 430, skin .. ": its lines wrap at 430")
	-- its measure, from the top: the title, 12 under it the lines (8 between them), 18 under them the button, 16 under
	-- it the links; the whole a little above the middle of the page (0.42 of what is left over). Here the page is the
	-- mock's 500 tall, and each of the two lines is one line of text (by design since 2.0.0-beta11: there were three,
	-- the second and third wrapping to two).
	local function down(w) return -w.points[1][5] end
	local tall = 20 + 12 + (14 + 8) + (14 + 8) + 18 + 32 + 16 + 18
	local y0 = math.floor((500 - tall) * 0.42)
	check(c.top == y0 and down(c.ask) == y0 and down(t[1]) == y0 + 32 and down(t[2]) == y0 + 32 + 22,
		skin .. ": the title at " .. y0 .. ", the lines 32 and 54 under it (" .. down(c.ask) .. ", " .. down(t[1]) .. ", " .. down(t[2]) .. ")")
	check(down(c.go) == y0 + 32 + 22 + 22 + 18 and down(c.sep) == down(c.go) + 32 + 16 + 2, skin .. ": Start 18 under the last line, the links 16 under Start (" .. down(c.go) .. ", " .. down(c.sep) .. ")")
	local src = slurp("BagSmith/Frames/QuickSetup.lua")
	-- (what it shows, not its comments, which quote what he asked to drop)
	local said = {}
	for _, v in ipairs(QS.WELCOME.lines) do said[#said + 1] = v end
	said[#said + 1] = QS.WELCOME.again; said[#said + 1] = QS.WELCOME.ask; said[#said + 1] = QS.DONE.line; said[#said + 1] = QS.DONE.ask
	for _, st in ipairs(QS.STEPS) do said[#said + 1] = st.ask; said[#said + 1] = st.line or "" end
	local all = table.concat(said, " | "):lower()
	check(#QS.WELCOME.lines == 2 and not all:find("quick steps", 1, true) and not all:find("about a minute", 1, true) and not all:find("seven", 1, true) and not all:find("nine", 1, true),
		skin .. ": no \"seven quick steps, about a minute\", nor any count of steps, in what it says")
	-- Start: big, and the one thing that stands out
	local go = c.go
	check(go.label.text == "Start" and go:GetWidth() == 170 and go:GetHeight() == 32 and go.primary == true, skin .. ": Start is 170 by 32")
	local ar, ag, ab = n.Skins:Accent()
	if skin == "modern" then
		check(same(go.borderColor, ar, ag, ab, 1), "modern: Start wears the accent color on its edge")
		local bg = go.bgColor
		check(same(bg, ar * 0.32, ag * 0.32, ab * 0.32, 1), "modern: and is filled with it, darkened")
		local hr, hg, hb = n.Skins:Color("heading")
		check(same(go.label.textColor, hr, hg, hb), "modern: its word in the heading color")
		-- under the pointer it brightens and stays the accent's
		go.hover = true; go:SetActive(false)
		bg = go.bgColor
		check(same(bg, ar * 0.44, ag * 0.44, ab * 0.44, 1) and same(go.borderColor, ar, ag, ab, 1), "modern: brighter under the pointer")
		go.hover = false; go:SetActive(false)
		-- the accent color changed under it (Settings > Style, another profile, a reset): Start wears the new one
		n:Set("accent", "33cc66"); M.runTimers()
		local r2, g2, b2 = n.Skins:Accent()
		check(not same({ r2, g2, b2 }, ar, ag, ab) and same(go.borderColor, r2, g2, b2, 1) and same(go.bgColor, r2 * 0.32, g2 * 0.32, b2 * 0.32, 1), "modern: the accent color changed under it: Start wears the new one")
		n:Set("accent", "fac775"); M.runTimers()
		check(same(go.borderColor, ar, ag, ab, 1), "modern: (and the old one again)")
	else
		check(go.classicOn == true and go.classic and go.classic:IsShown() and same(go.label.textColor, 1, 0.82, 0), "classic: Start is the game's own button with gold letters")
	end
	-- the links: words in BagSmith's link blue, the same in both skins; brighter and underlined under the pointer
	local imp, res = link(QS, "import"), link(QS, "reset")
	local lc = P.NEW_COLOR
	check(imp.label.text == "Import a profile code" and res.label.text == "Reset to defaults" and imp.isLink and res.isLink and imp.SetClassic == nil and imp.bgColor == nil and imp.borderColor == nil,
		skin .. ": two plain links, not buttons: " .. tostring(imp.label.text) .. " | " .. tostring(res.label.text))
	check(same(imp.label.textColor, lc[1], lc[2], lc[3]) and same(res.label.textColor, lc[1], lc[2], lc[3]) and not imp.line:IsShown() and lc[1] == 0.55 and lc[2] == 0.78 and lc[3] == 1, skin .. ": in the soft blue of BagSmith's links, not underlined")
	imp:GetScript("OnEnter")(imp)
	check(same(imp.label.textColor, 0.82, 0.92, 1) and imp.line:IsShown(), skin .. ": under the pointer a link brightens and is underlined")
	imp:GetScript("OnLeave")(imp)
	check(same(imp.label.textColor, lc[1], lc[2], lc[3]) and not imp.line:IsShown(), skin .. ": and goes back")
	check(imp.label.fontObject == "GameFontNormal" and res.label.fontObject == "GameFontNormal" and c.go.label.fontObject == "GameFontNormal", skin .. ": the links in the game's bold font, and Start's word in it too")
	check(c.sep.text == "|" and imp:GetWidth() == #"Import a profile code" * 6 + 4 and res:GetWidth() == #"Reset to defaults" * 6 + 4, skin .. ": each link as wide as its words")
	-- the pair is centered as one: the divider stands where the two widths balance
	check(c.sep.points[1][4] == (imp:GetWidth() - res:GetWidth()) / 2, skin .. ": the two links are centered as a pair (" .. tostring(c.sep.points[1][4]) .. ")")
	-- the footer on the first page: nothing to press, no count
	check(not QS.buttons.next:IsShown() and not QS.buttons.back:IsShown() and not QS.buttons.skip:IsShown() and QS.count.text == "" and QS.buttons.exit == nil, skin .. ": the footer is empty on the first page")
	-- a step: the centered page is gone; Next stands out, Back and Skip Step do not
	click(M, go)
	local B = QS.buttons
	check(QS.step == 1 and not c:IsShown() and B.next:IsShown() and B.next.primary == true and B.next.label.text == "Next" and B.next:GetWidth() >= 72, skin .. ": Start goes to step 1, where Next is the button that stands out")
	if skin == "modern" then
		check(same(B.next.borderColor, ar, ag, ab, 1) and not same(B.back.borderColor, ar, ag, ab, 1), "modern: Next wears the accent, Back does not")
	else
		check(same(B.next.label.textColor, 1, 0.82, 0) and not same(B.back.label.textColor, 1, 0.82, 0), "classic: Next has the gold letters, Back does not")
	end
	-- (by design since 2.0.0-beta31, Shweep: "we need to update quick setup w/ collapsable tabs + travel mode setting": ten steps, Collapsible Tabs' own the eighth; it was nine)
	-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth, saying Loot as BagSmith comes)
	check(QS.count.text == "Step 1 of 15" and QS.count:IsShown() and QS.count.points[1][1] == "LEFT" and f.sub.text == "", skin .. ": the count at the footer's left, nothing beside the title")   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps)
	if skin == "modern" then
		n:Set("accent", "33cc66"); M.runTimers()
		local r2, g2, b2 = n.Skins:Accent()
		check(same(B.next.borderColor, r2, g2, b2, 1) and same(B.next.bgColor, r2 * 0.32, g2 * 0.32, b2 * 0.32, 1), "modern: the accent color changed on a step: Next wears the new one")
		n:Set("accent", "fac775"); M.runTimers()
	end
	local mr, mg, mb = n.Skins:Color("muted")
	check(same(QS.count.textColor, mr, mg, mb), skin .. ": the count is quiet")
	-- the skin changed on step 1: Next still stands out in the new one
	local other = skin == "modern" and "classic" or "modern"
	n:Set("skin", other); M.runTimers()
	if other == "classic" then check(B.next.classicOn == true and same(B.next.label.textColor, 1, 0.82, 0), "modern to classic on step 1: Next is the game's button with gold letters")
	else
		local a2, g2, b2 = n.Skins:Accent()
		check(not B.next.classicOn and same(B.next.borderColor, a2, g2, b2, 1), "classic to modern on step 1: Next wears the accent")
	end
	n:Set("skin", skin); M.runTimers()
	-- the last page: Done stands out, Open Settings is a link under its middle, Back alone in the footer
	QS:Go(99); M.runTimers()
	t = lines(QS)
	local set = link(QS, "settings")
	-- (by design since 2.0.0-beta11: the line is his, "you can return to Quick Setup anytime from settings")
	check(c:IsShown() and c.ask.text == "You're all set" and #t == 1 and t[1].text == "You can return to Quick Setup anytime from Settings." and go.label.text == "Done", skin .. ": the last page: " .. tostring(c.ask.text))
	check(set and set.label.text == "Open Settings" and set.points[1][1] == "TOP" and set.points[1][4] == 0 and not c.sep:IsShown() and link(QS, "import") == nil and link(QS, "reset") == nil, skin .. ": Open Settings, a link under Done's middle")
	check(B.back:IsShown() and not B.next:IsShown() and not B.skip:IsShown() and QS.count.text == "", skin .. ": Back alone in the footer")
	-- its measure: one line, so it starts lower; the one link straight under Done
	-- (by design since 2.0.0-beta11: his line for this page is one line of text; the line it had took two)
	local tall2 = 20 + 12 + (14 + 8) + 18 + 32 + 16 + 18
	local y2 = math.floor((500 - tall2) * 0.42)
	check(c.top == y2 and -c.ask.points[1][5] == y2 and -t[1].points[1][5] == y2 + 32 and -go.points[1][5] == y2 + 32 + 22 + 18 and -set.points[1][5] == y2 + 32 + 22 + 18 + 32 + 16,
		skin .. ": the last page from the top: " .. tostring(c.top) .. ", " .. tostring(-t[1].points[1][5]) .. ", " .. tostring(-go.points[1][5]) .. ", " .. tostring(-set.points[1][5]))
	-- Settings again: nothing of the centered page is left
	click(M, set)
	check(P.wizard == nil and not c:IsShown() and not QS.count:IsShown() and not B.back:IsShown(), skin .. ": in Settings again nothing of it shows")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Quick Setup: Your Setup, one line a step
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin, { tabStyle = "icons", tabPosition = "left" })
	P:Show(); M.runTimers(); click(M, P.frame.quick)
	local col = QS.col
	-- (by design since 2.0.0-beta31, Shweep: "we need to update quick setup w/ collapsable tabs + travel mode setting": ten steps, Collapsible Tabs' own the eighth; it was nine)
	-- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth, saying Loot as BagSmith comes)
	check(#col.rows == 15 and QS.ROW_H == 26, skin .. ": a line a step, fifteen")   -- (by design since 2.3.0-beta5, Shweep: "a sub section for item icons in Quick Setup for unusable and Dim Junk"; "update finishing touches too": fifteen steps, Pinned Sections under Sections, Frame Weight and Junk & Unusable under Item Icons, no Finishing Touches; steps found by key here on)   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen, Auto Size the fourth)
	local even, oneLine = true, true
	for i, b in ipairs(col.rows) do
		if b.points[1][1] ~= "TOPLEFT" or b.points[1][3] ~= -(32 + (i - 1) * 26) or b:GetHeight() ~= 24 then even = false end
		-- the name at the left and the choice at the right end of the same line
		-- (by design since 2.0.0-beta31, Shweep: "slightly indented under the first": the two tab steps under Tabs sit
		-- QS.SUB_IN further in)
		if not (b.name.points[1][1] == "LEFT" and b.name.points[1][2] == 20 + (QS.STEPS[i].sub and QS.SUB_IN or 0) and b.value.points[1][1] == "RIGHT" and b.value.points[1][2] == -8 and b.value.justifyH == "RIGHT"
			and b.value.points[2][1] == "LEFT" and b.value.points[2][2] == b.name and b.value.points[2][3] == "RIGHT") then oneLine = false end
	end
	check(even, skin .. ": every step's line is as tall as the next, 26 apart: \"A Few More\" sits like the rest")
	check(oneLine, skin .. ": a step's name at the left and what it is set to at the right of the same line (a long one stops short of the name)")
	-- (by design since 2.0.0-beta26: Tab Position says where and how, "Left, outside")
	-- (by design since 2.0.0-beta31: the tab steps under Tabs are Position and Collapsible, his "prefer collapsible from
	-- folding"; Collapsible says the handle's Off or On)
	check(column(QS) == "Skin=" .. (skin == "classic" and "Classic" or "Modern") .. "; View=List; Windows=Scalable; Auto Size=; Sections=By Section; Pinned Sections=Off; Item Icons=Size 37, Normal; Frame Colors=All; Junk & Unusable=Junk not dimmed, unusable items in red; Tabs=Icons; Position=Left, outside; Collapsible=Off; Combat=Fades, clicks go to the game; Helpers=Loot; A Few More=",   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth, saying Loot as BagSmith comes)   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Auto Size under Windows, nothing said on Scalable)
		skin .. ": what each is set to: " .. column(QS))
	-- the two tab steps follow their rows
	local function nth(key) for i, st in ipairs(QS.STEPS) do if st.key == key then return i end end end   -- (by design since 2.3.0-beta5, Shweep: "a sub section for item icons in Quick Setup for unusable and Dim Junk"; "update finishing touches too": fifteen steps, Pinned Sections under Sections, Frame Weight and Junk & Unusable under Item Icons, no Finishing Touches; steps found by key here on)
	local T, PO = nth("tabs"), nth("position")
	QS:Go(T); M.runTimers()
	click(M, rowOf(P, "tabStyle").cards[1])
	-- (by design since 2.0.0-beta26, Shweep: "maybe we do allow for side tabs with names": names stay on the left, and
	-- step 7 lets them move; until then Names sent the tabs along the bottom and greyed Left and Right)
	check(n.db.tabStyle == "text" and col.rows[T].value.text == "Names" and col.rows[PO].value.text == "Left, outside", skin .. ": Names picked on step 6: the tabs stay on the left, and step 7's line says so")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs and Position the seventh and eighth)
	QS:Go(PO); M.runTimers()
	local pos = rowOf(P, "tabPosition")
	check(pos and not pos.cards[2].off and not pos.cards[3].off and rowOf(P, "tabBottom") ~= nil, skin .. ": step 7 with names on: Left and Right can be chosen, as in Settings")
	click(M, pos.cards[1])
	check(n.db.tabPosition == "bottom" and col.rows[PO].value.text == (skin == "classic" and "Bottom, below" or "Bottom, inside"), skin .. ": (and Bottom picked there moves them: " .. tostring(col.rows[PO].value.text) .. ")")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Position the eighth)
	-- the ninth step's two rows ((by design since 2.0.0-beta31, Shweep: "we need to update quick setup w/ collapsable tabs + travel mode setting": ten steps, Collapsible Tabs' own the eighth; it was nine))
	-- (by design since 2.3.0-beta5: Finishing Touches' two rows each under their step)
	-- (by design since 2.3.0-beta6, Shweep: "what if Frame Weight and Iconsize was the Item Icons step and then Rarity and Quest was under it?"; "Frame Colors?"): Icon Frame Weight on Item Icons, with Icon Size
	local W = nth("icons")
	QS:Go(W); M.runTimers()
	local size = false; for _, w in ipairs(shown(P, "step")) do if w.key == "iconSize" then size = true end end
	check(rowOf(P, "borderWeight") ~= nil and size and col.rows[W].name.text == "Item Icons" and col.rows[W].here, skin .. ": Item Icons holds Icon Size and Icon Frame Weight")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the tenth)
	click(M, rowOf(P, "borderWeight").cards[2])
	check(n.db.borderWeight == "bold" or n.db.borderBold == true or n.SettingsPanel.RowValue("borderWeight") == "Bold", skin .. ": Bold picked there is saved at once")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Quick Setup comes back where it was after a reload of the interface
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = boot(skin)
	P:Show(); M.runTimers(); click(M, P.frame.quick)
	click(M, QS.center.go); click(M, QS.buttons.next); click(M, QS.buttons.skip)   -- step 1 gone through, step 2 skipped
	-- (by design since 2.3.1-beta3, Shweep: "quick setup should disable Auto Size if Scalable is selected previously and
	-- pass it by": Window Size is on Scalable as BagSmith comes; Fit to Items picked on Windows, so Next comes to Auto Size)
	click(M, rowOf(P, "sizeMode").cards[1])
	check(n.db.sizeMode == "auto", skin .. ": (setup) Fit to Items picked on the Windows step")
	click(M, QS.buttons.next)                                                       -- step 3 gone through: on step 4
	check(QS.step == 4 and QS.picked[1] and not QS.picked[2] and QS.picked[3], skin .. ": (setup) on step 4, steps 1 and 3 gone through with Next")
	check(BagSmithCharDB.quickResume == false, skin .. ": nothing is kept while the game is running")
	local n2, M2, P2, QS2, enter = again(M, "reload")
	local kept = BagSmithCharDB.quickResume
	-- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked)
	check(type(kept) == "table" and kept.at == "autosize" and #kept.done == 2 and kept.done[1] == "skin" and kept.done[2] == "windows" and kept.new == nil, skin .. ": the reload keeps the step and the steps gone through, for this character (by design since 2.0.0-beta11: and nothing else)")   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the fourth step is Auto Size)
	check(P2.wizard == nil, skin .. ": (nothing opens before the interface is up)")
	enter()
	check(P2.wizard == QS2 and P2.frame:IsShown() and QS2.step == 4 and QS2.opened == "resume", skin .. ": after the reload Quick Setup is back on step 4")
	check(QS2.col.rows[1].picked == true and QS2.col.rows[2].picked == false and QS2.col.rows[3].picked == true and QS2.col.rows[4].here == true and QS2.count.text == "Step 4 of 15", skin .. ": with its marks: " .. column(QS2))   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth, saying Loot as BagSmith comes)   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps)
	check(P2.frame:GetWidth() == 820 and P2.frame:GetHeight() == 520 and not P2.nav:IsShown() and n2.Window.main:IsShown(), skin .. ": in its own shape, the bags open beside it")
	check(BagSmithCharDB.quickResume == false, skin .. ": what was kept is used once")
	check((n2.errors or 0) == 0, skin .. ": no errors")
	-- a loading screen that is not a reload leaves it as it is
	QS2:Go(6); M2.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Item Icons is the sixth)   -- (by design since 2.3.0-beta5: Pinned Sections is the sixth)
	M2.fire("PLAYER_ENTERING_WORLD", false, false); M2.runTimers(); M2.runTimers()
	check(P2.wizard == QS2 and QS2.step == 6 and BagSmithCharDB.quickResume == false, skin .. ": a loading screen (not a reload) while it runs: nothing moves")
	-- logging out and in again is not a reload: it does not come back
	local n3, M3, P3, QS3, enter3 = again(M2, "login")
	check(type(BagSmithCharDB.quickResume) == "table" and BagSmithCharDB.quickResume.at == "pinned", skin .. ": (logging out keeps it too: the game does not say yet which it is)")
	enter3()
	check(P3.wizard == nil and not (P3.frame and P3.frame:IsShown()) and BagSmithCharDB.quickResume == false, skin .. ": logged out and in again: Quick Setup does not come back, and what was kept is dropped")
	-- closed before the reload: nothing to come back to
	P3:Show(); M3.runTimers(); click(M3, P3.frame.quick); QS3:Go(2); M3.runTimers()
	P3:Hide(); M3.runTimers()
	local n4, M4, P4, QS4, enter4 = again(M3, "reload")
	check(BagSmithCharDB.quickResume == false, skin .. ": closed before the reload: nothing is kept")
	enter4()
	check(P4.wizard == nil and not (P4.frame and P4.frame:IsShown()), skin .. ": and nothing opens")
	-- Settings open (not Quick Setup) at a reload: Settings does not come back either
	P4:Show(); M4.runTimers()
	local n5, M5, P5, QS5, enter5 = again(M4, "reload")
	enter5()
	check(BagSmithCharDB.quickResume == false and P5.wizard == nil and not (P5.frame and P5.frame:IsShown()), skin .. ": Settings open at a reload: nothing is kept and nothing opens")
	check((n5.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the first page, and the last, come back too
	local n, M, P, QS = boot("modern")
	P:Show(); M.runTimers(); click(M, P.frame.quick)
	local n2, M2, P2, QS2, enter = again(M, "reload")
	check(type(BagSmithCharDB.quickResume) == "table" and BagSmithCharDB.quickResume.at == "welcome", "a reload on the first page is kept as that")   -- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked)
	enter()
	check(P2.wizard == QS2 and QS2.step == 0 and QS2.center:IsShown() and QS2.center.ask.text == "Welcome to BagSmith" and #lines(QS2) == 2, "and comes back on the first page")   -- (by design since 2.0.0-beta11: two lines)
	QS2:Go(99); M2.runTimers()
	local n3, M3, P3, QS3, enter3 = again(M2, "reload")
	enter3()
	-- (by design since 2.0.0-beta31: ten steps, so the last page is the eleventh; it was the tenth)
	check(P3.wizard == QS3 and QS3.step == #QS3.STEPS + 1 and QS3.step == 16 and QS3.center.ask.text == "You're all set", "a reload on the last page comes back there")   -- (by design since 2.0.0-beta35, Shweep: "Should we add DE Helper and Loot Helper to Setup": eleven steps, Helpers the tenth, saying Loot as BagSmith comes)   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the fourteenth)
	-- in combat when the interface comes up: it waits for the fight to end
	QS3:Go(3); M3.runTimers()
	local n4, M4, P4, QS4, enter4 = again(M3, "reload")
	enter4(true)
	check(P4.wizard == nil and type(QS4.afterCombat) == "function" and BagSmithCharDB.quickResume == false, "a reload in combat: Quick Setup waits")
	M4.combat = false
	M4.fire("PLAYER_REGEN_ENABLED"); M4.runTimers()
	check(P4.wizard == QS4 and QS4.step == 3 and QS4.afterCombat == nil and P4.frame:IsShown(), "and is back on its step when the fight ends")
	check((n4.errors or 0) == 0, "no errors")
end
do
	-- someone new, whose first Quick Setup opened by itself: after a reload it is still theirs, and is not offered twice
	local n, M, P, QS = boot("modern", nil, { saved = "none", greet = true })
	check(P.wizard == QS and QS.opened == "auto" and QS.new == true and BagSmithDB.quickOffered == true, "(setup) a first install: Quick Setup opened by itself")
	click(M, QS.center.go)
	click(M, rowOf(P, "skin").cards[2])
	check(n.db.skin == "classic" and QS.step == 1, "(setup) Classic picked on step 1, as the question was asked")
	local n2, M2, P2, QS2, enter = again(M, "reload")
	-- (by design since 2.0.0-beta11: whether this is someone new is not kept; the first page no longer has a line for it)
	check(BagSmithCharDB.quickResume.new == nil and BagSmithCharDB.quickResume.at == "skin", "the reload keeps the step, and no longer whether this is someone new")   -- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked)
	enter()
	check(P2.wizard == QS2 and QS2.step == 1 and QS2.opened == "resume" and n2.db.skin == "classic" and rowOf(P2, "skin").cards[2].active == true, "after the reload they are back on step 1, in the Classic skin they picked")
	check(QS2.new == false, "(by design since 2.0.0-beta11: the offer having opened, they are not counted as new after the reload; nothing they see depends on it)")
	click(M2, QS2.buttons.back)
	check(QS2.step == 0 and #lines(QS2) == 2, "so the first page does not tell them they are already set up")
	M2.runTimers(); M2.runTimers()
	check(P2.wizard == QS2 and QS2.step == 0 and QS2.asked == true, "and it is not offered a second time over itself")
	check((n2.errors or 0) == 0, "no errors")
	-- someone new whose first offer never got to open (a fight at login), who opened Quick Setup by hand and reloaded:
	-- it comes back on its step, and the offer that was still owed does not open over it
	do
		local M5 = fresh(true)
		_G.BagSmithDB, _G.BagSmithCharDB, _G.BagSmithWhatsNew = nil, { version = 1, firstSeen = {} }, nil
		local n5 = M5.loadAddon("BagSmith")
		M5.fire("ADDON_LOADED", "BagSmith")
		M5.combat = true
		M5.fire("PLAYER_ENTERING_WORLD", true, false); M5.runTimers(); M5.runTimers()
		local P5, QS5 = n5.SettingsPanel, n5.QuickSetup
		check(P5.wizard == nil and BagSmithDB.quickOffered == false, "(setup) a first login in a fight: the offer waits")
		P5:Show(); M5.runTimers(); click(M5, P5.frame.quick); QS5:Go(3); M5.runTimers()
		-- (by design since 2.0.0-beta23, the beta22 audit's BS20-04: opening Quick Setup by hand uses up the offer to someone
		-- new, so it is no longer owed; it was, and it reset a Quick Setup opened by hand when its moment came)
		check(P5.wizard == QS5 and QS5.step == 3 and BagSmithDB.quickOffered == true, "(setup) opened by hand meanwhile, on step 3; the offer is used up")
		local n6, M6, P6, QS6, enter6 = again(M5, "reload")
		enter6()
		M6.runTimers(); M6.runTimers(); M6.runTimers()
		-- (by design since 2.0.0-beta23, as above: not counted as new after the reload, the offer being used up; it was)
		check(P6.wizard == QS6 and QS6.step == 3 and QS6.opened == "resume" and QS6.new == false, "after the reload it is back on step 3, and the offer still owed does not open over it (step " .. tostring(QS6.step) .. ", " .. tostring(QS6.opened) .. ")")
		check((n6.errors or 0) == 0, "no errors")
	end
	-- with the mock left to itself (its player counts as asked already) a reload still brings Quick Setup back
	local n3, M3, P3, QS3 = boot("modern")
	P3:Show(); M3.runTimers(); click(M3, P3.frame.quick); QS3:Go(6); M3.runTimers()
	local n4, M4, P4, QS4, enter4 = again(M3, "reload", nil, false)
	enter4()
	check(M4.greetNew == nil and P4.wizard == QS4 and QS4.step == 6, "(coming back after a reload does not depend on being greeted)")
end

------------------------------------------------------------------------
-- 5. What is kept is checked when it loads
------------------------------------------------------------------------
do
	local function load(v)
		local n = boot("modern", nil, { cdb = { version = 1, firstSeen = {}, quickResume = v } })
		return BagSmithCharDB.quickResume, n
	end
	-- (the login in boot is not a reload, so whatever loads is dropped once the interface is up: read it before that)
	local function loaded(v)
		local M = fresh(false)
		_G.BagSmithCharDB = { version = 1, firstSeen = {}, quickResume = v }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "1.12.2" }
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith")
		return BagSmithCharDB.quickResume, n, M
	end
	local fresh0 = loaded(nil)
	check(fresh0 == false, "a character with nothing saved: nowhere to come back to")
	-- (by design since 2.0.0-beta11: beta10 also wrote whether this was someone new; one it saved loads without that)
	-- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked)
	local ok = loaded({ at = "sections", done = { "skin", "windows" }, new = true })
	check(type(ok) == "table" and ok.at == "sections" and #ok.done == 2 and ok.done[2] == "windows" and ok.new == nil, "what Quick Setup wrote loads as written (and what beta10 wrote, without its mark for someone new)")
	local older = loaded({ step = 4, picked = { 1, 3 }, new = true })
	check(type(older) == "table" and older.at == "welcome" and #older.done == 0 and older.new == nil and older.step == nil, "a numbered record (beta10 to beta35) loads as the first page, nothing marked")
	for _, bad in ipairs({ "step 3", 3, true, {}, { step = "3" }, { step = 0 / 0 }, { picked = { 1 } } }) do
		local v = loaded(bad)
		check(v == false, "damaged (" .. type(bad) .. "): nowhere to come back to")
	end
	-- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked)
	local odd = loaded({ at = "position", done = { "view", "x y", 2.5, "Skin", "icons" }, new = "yes", extra = "x" })
	check(type(odd) == "table" and odd.at == "position" and table.concat(odd.done, ",") == "view,icons" and odd.new == nil and odd.extra == nil, "a step with a fraction is rounded down; marks that are not step numbers are dropped; nothing else is kept")
	local far = loaded({ step = 999, picked = "all" })
	check(type(far) == "table" and far.at == "welcome" and #far.done == 0, "a step far past the end is held to 50")
	local neg = loaded({ step = -4 })
	check(type(neg) == "table" and neg.at == "welcome", "a step below the first is the first page")
	-- kept, and then the game closes before the interface was ever up (Quick Setup never opened): it is dropped, not
	-- carried to the reload after that
	local held, _, Mh = loaded({ step = 3, picked = { 1 }, new = false })
	Mh.fire("PLAYER_LOGOUT")
	check(type(held) == "table" and BagSmithCharDB.quickResume == false, "kept, then logged out with Quick Setup closed before the interface was up: dropped")
	-- a step this version does not have (a later one had more) opens on the last page; marks past the end are dropped
	-- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the steps' keys, { at, done }, not their numbers; a numbered one brings Quick Setup back on its first page, nothing marked): a key this version does not have opens on the first page; marks it does not know are dropped
	local _, n, M = loaded({ at = "later", done = { "skin", "later" }, new = false })
	M.fire("PLAYER_ENTERING_WORLD", false, true); M.runTimers(); M.runTimers()
	local QS, P = n.QuickSetup, n.SettingsPanel
	check(P.wizard == QS and QS.step == 0 and QS.picked[1] == true and next(QS.picked, 1) == nil, "a step this version does not have: the last page, and no mark for a step that is not there")
	check((n.errors or 0) == 0, "no errors")
	-- the profile does not hold it, and a character cannot share it: it is this character's, in its own saved data
	local inProfile = false
	for _, part in ipairs(n.PROFILE_PARTS) do for _, k in ipairs(part.keys) do if k == "quickResume" then inProfile = true end end end
	check(not inProfile and n.db.quickResume == nil and BagSmithDB.quickResume == nil, "it is no part of a profile or of the account's data")
end
