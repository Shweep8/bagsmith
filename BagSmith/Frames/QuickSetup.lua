local ADDON, ns = ...
-- (2.0.0-beta9) Quick Setup: a few quick picks for someone new, and for anyone who wants to run through the main
-- choices again. It runs in the Settings window, in that window's place and skin: the page list, the search and
-- the footer's buttons step aside, the left 70% shows one step at a time, and the right 30% is Your Setup, the
-- list of steps with what each is set to.
--
-- Shweep's brief (30 Nov): "includes a majority of the skeletons if not all of them, it has a progress bar of
-- sorts, so it doesn't feel endless, and that you can skip out of it at any time and keep what you did so far";
-- "an optional place (maybe a link in a corner) to upload a profile and as such skip past onboarding"; "loading it
-- should default to what you already have configured if you are not new to it"; "the first page should have a
-- reset to defaults ... w/ a warning of course"; "Layout A"; "want to differentiate skipping to next step and
-- skipping out of onboarding"; "All the words used need to be player friendly ... and match what's in settings
-- always now and in future".
--
-- How it keeps those:
--   * Every pick is saved the moment it is clicked, as in Settings: a step's rows ARE Settings' rows (Panel.ROWS,
--     drawn by Panel:Row), with the same names, choices, help and drawings. Nothing is applied at the end, so
--     leaving at any point keeps what was picked.
--   * A step is one entry of QS.STEPS: its name, its question, one line, and the ids of its rows. Adding a setting
--     later is one id here (and its row in Panel.ROWS if it is not there yet).
--   * The demo is the player's own bags, opened beside the window.
local Panel = ns.SettingsPanel
local Skins = ns.Skins
local QS = {}
ns.QuickSetup = QS

QS.TITLE = "BagSmith Quick Setup"
QS.SETUP_W = 172   -- the Your Setup column: what the window has to the right of a page as wide as Settings' own
QS.BAR_H = 3

-- The steps. name: the step in the Your Setup column. ask and line: its question and the one line under it (the
-- 1.12 mockup's words where it had them). rows: Settings' rows, by their ids in Panel.ROWS. says: the rows whose
-- choice the column shows under the step's name.
QS.STEPS = {
	{ name = "Skin", ask = "Pick a look", line = "Modern is flat and quiet. Classic matches the game's own windows.",
		rows = { "skin" }, says = { "skin" } },
	{ name = "View", ask = "How should your bags open?", line = "A list with details beside each item, or a grid of icons. This is only where they start: the view button at the top of your bags switches any time.",
		rows = { "view", "iconLayout" }, says = { "view" } },
	{ name = "Windows", ask = "How big should the window be?", line = "It can hug your items, or stay the size you drag it to.",
		rows = { "sizeMode", "side" }, says = { "sizeMode" } },
	{ name = "Sections", ask = "How should your items be grouped?", line = "All together, in sections like Gear and Consumables, or by the bag they are in.",
		rows = { "grp", "reagent", "pinnedHighlight" }, says = { "grp" } },
	{ name = "Item Icons", ask = "What should item icons show?", line = "A frame in the color of an item's rarity, and a gold one on quest items.",
		rows = { "border", "questFrame", "borderWeight" }, says = { "border" } },
	{ name = "Sheet Tabs", ask = "Where should your tabs go?", line = "Tabs switch between your sheets, like All, Gear and Consumables.",
		rows = { "tabStyle", "tabPosition", "tabBottom" }, says = { "tabStyle", "tabPosition" } },
	{ name = "A Few More", ask = "A few more questions", line = "These are about what BagSmith does for you. Each one stays as it is until you change it.",
		rows = { "sort", "autoSellJunk", "openAt", "minimap" } },
}
QS.WELCOME = {
	ask = "Welcome to BagSmith",
	lines = {
		"A few quick picks and your bags are set up the way you like. Each one shows you what it looks like, and your bags are open next to this window so you can watch them change.",
		"Stop whenever you like. What you picked is kept, and everything here is in Settings too.",
	},
	-- only for someone who has used BagSmith before: every step opens on what they have
	again = "You've used BagSmith before, so each step starts on what you have now. Change what you like and skip the rest.",
}
QS.DONE = {
	ask = "You're all set",
	line = "Run Quick Setup again any time from the top of Settings. Everything else is in Settings when you want it.",
	imported = "Your imported profile, %s, is in use.",
}
QS.BUTTONS = {
	exit = "Exit Quick Setup", import = "Have a profile code? Import it", reset = "Reset to Defaults",
	back = "Back", skip = "Skip Step", next = "Next", start = "Start", done = "Done", settings = "Open Settings",
}
QS.TIPS = {
	exit = "Closes Quick Setup. What you picked so far is kept.",
	skip = "Leaves this step as it is and goes to the next.",
	import = "Paste a profile code someone gave you, and use that profile instead of setting up here.",
}

-- step 0 is the welcome, 1 to #STEPS the steps, #STEPS + 1 the last page
QS.step = 0
QS.picked = {}   -- [step] = true once it was left with Next (a step left with Skip Step is not marked)

-- "You can change these any time in Settings, under Windows and Style.": the pages the step's rows live on, by
-- their names in Settings' own list.
function QS.Where(step)
	local names, seen = {}, {}
	for _, id in ipairs(step.rows) do
		local page = Panel.RowPage(id)
		if page and not seen[page] then seen[page] = true; names[#names + 1] = page end
	end
	if #names == 0 then return nil end
	local list = names[1]
	if #names == 2 then list = names[1] .. " and " .. names[2]
	elseif #names > 2 then list = table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names] end
	return ("You can change %s any time in Settings, under %s."):format(#step.rows == 1 and "this" or "these", list)
end
-- What a step is set to, for the column: its rows' choices in their own words ("Names, Bottom").
function QS.Says(step)
	local t = {}
	for _, id in ipairs(step.says or {}) do local v = Panel.RowValue(id); if v then t[#t + 1] = v end end
	return table.concat(t, ", ")
end

------------------------------------------------------------------------
-- The page: one step, drawn with Settings' own rows
------------------------------------------------------------------------
function QS:Draw(P, db)
	local n = #QS.STEPS
	local f = P.frame
	if self.step <= 0 then
		f.sub:SetText(("%d quick steps"):format(n))
		P:PageTitle(QS.WELCOME.ask)
		for _, line in ipairs(QS.WELCOME.lines) do P:Text(line) end
		if not QS.new then P:Text(QS.WELCOME.again, "text") end
	elseif self.step > n then
		f.sub:SetText("")
		P:PageTitle(QS.DONE.ask)
		if self.importedName then P:Text(QS.DONE.imported:format(self.importedName), "text") end
		P:Text(QS.DONE.line)
	else
		local s = QS.STEPS[self.step]
		f.sub:SetText(("Step %d of %d"):format(self.step, n))
		P:PageTitle(s.ask)
		P:Text(s.line)
		P:Card(s.name)
		for _, id in ipairs(s.rows) do P:Row(id) end
		P:CloseCard()
		local where = QS.Where(s)
		if where then P:Text(where) end
	end
	self:Sync()
end

------------------------------------------------------------------------
-- The window's own pieces: the column, the progress bar, the footer's buttons
------------------------------------------------------------------------
local function fs(parent, template)
	local t = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
	t:SetJustifyH("LEFT")
	return t
end
local function fit(b) b:SetWidth(math.max(56, math.ceil(b.label:GetStringWidth() or 0) + 22)) end

function QS:Build()
	if self.built then return end
	local f = Panel.frame
	self.built = true
	-- Your Setup, down the right side
	local col = CreateFrame("Frame", nil, f)
	col.line = col:CreateTexture(nil, "ARTWORK"); col.line:SetWidth(1)
	col.line:SetPoint("TOPLEFT", -10, 0); col.line:SetPoint("BOTTOMLEFT", -10, 0)
	col.head = fs(col, "GameFontNormalSmall"); col.head:SetPoint("TOPLEFT", 8, -10); col.head:SetText("Your Setup")
	col.rows = {}
	for i, step in ipairs(QS.STEPS) do
		local b = CreateFrame("Button", nil, col)
		b:SetHeight(34); b:SetPoint("TOPLEFT", 0, -(32 + (i - 1) * 36)); b:SetPoint("RIGHT", col, "RIGHT", 0, 0)
		b.bar = b:CreateTexture(nil, "ARTWORK"); b.bar:SetTexture("Interface\\Buttons\\WHITE8X8"); b.bar:SetWidth(3)
		b.bar:SetPoint("TOPLEFT", 0, -3); b.bar:SetPoint("BOTTOMLEFT", 0, 3)
		b.wash = b:CreateTexture(nil, "BACKGROUND"); b.wash:SetAllPoints(); b.wash:SetTexture("Interface\\Buttons\\WHITE8X8")
		-- a small mark before the name of a step that was gone through with Next
		b.mark = b:CreateTexture(nil, "ARTWORK"); b.mark:SetTexture("Interface\\Buttons\\WHITE8X8"); b.mark:SetSize(5, 5)
		b.mark:SetPoint("TOPLEFT", 9, -9)
		b.name = fs(b); b.name:SetPoint("TOPLEFT", 20, -4)
		b.value = fs(b, "GameFontHighlightSmall"); b.value:SetPoint("TOPLEFT", 20, -18)
		b:SetHighlightTexture("Interface\\Buttons\\WHITE8X8"); b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.05)
		b.step = i
		b:SetScript("OnClick", function(btn) QS:Go(btn.step) end)
		col.rows[i] = b
	end
	self.col = col
	-- the progress bar, under the header's line and across the window
	local bar = CreateFrame("Frame", nil, f)
	bar:SetHeight(QS.BAR_H)
	bar.track = bar:CreateTexture(nil, "BACKGROUND"); bar.track:SetAllPoints(); bar.track:SetTexture("Interface\\Buttons\\WHITE8X8")
	bar.fill = bar:CreateTexture(nil, "ARTWORK"); bar.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
	bar.fill:SetPoint("TOPLEFT"); bar.fill:SetPoint("BOTTOMLEFT")
	self.bar = bar
	-- the footer: leaving on the left, moving on the right
	local foot = f.foot
	local B = {}
	local function button(key, onClick)
		local b = ns.TextButton(foot, QS.BUTTONS[key], 60, onClick)
		b:SetHeight(22); b.tip = QS.TIPS[key]; b.key = key
		B[key] = b
		return b
	end
	button("exit", function() QS:Exit() end)
	button("import", function() QS:Import() end)
	button("reset", function(btn) Panel.ResetToDefaults(btn) end)
	button("next", function() QS:Next() end)
	button("skip", function() QS:Skip() end)
	button("back", function() QS:Back() end)
	button("settings", function() QS:OpenSettings() end)
	self.buttons = B
end

-- Settings' own pieces step aside while Quick Setup runs, and come back as they were when it ends.
function QS:Chrome(on)
	local f = Panel.frame
	if not f then return end
	self:Build()
	local nav, scroll, shade = Panel.nav, Panel.scroll, f.headShade
	local FOOT = Panel.FOOT_H + 12
	nav:SetShown(not on)
	f.search:SetShown(not on)
	f.version:SetShown(not on); f.whatsNew:SetShown(not on); f.about:SetShown(not on)
	scroll:ClearAllPoints()
	if on then
		-- the page starts where the list did; the column takes the right
		scroll:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0)
		scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(34 + QS.SETUP_W + 14), FOOT)
		self.col:ClearAllPoints()
		self.col:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 36, 0)
		self.col:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, FOOT)
		self.bar:ClearAllPoints()
		self.bar:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0)
		self.bar:SetWidth(Panel.WIN_W - 24)
		self.bar:SetFrameLevel(scroll:GetFrameLevel() + 55)
	else
		scroll:SetPoint("TOPLEFT", nav, "TOPRIGHT", 16, 0)
		scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, FOOT)
	end
	if shade then
		-- the header's line and its shadow span the page and, while Quick Setup runs, the column too
		shade:ClearAllPoints()
		shade:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 1)
		shade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", on and (36 + QS.SETUP_W) or 22, 1)
		shade.fade:ClearAllPoints()
		if on then shade.fade:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0) else shade.fade:SetPoint("TOPLEFT", nav, "TOPRIGHT", 1, 0) end
		shade.fade:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
	end
	self.col:SetShown(on); self.bar:SetShown(on)
	for _, b in pairs(self.buttons) do b:Hide() end
	f.title:SetText(on and QS.TITLE or "BagSmith Settings")
	-- the Classic skin's own title strip says the same
	if ns.Classic and ns.Classic.IsOn and ns.Classic.IsOn() and Panel.classicSpec then
		ns.Classic:Dress(f, Panel.classicSpec, true)
		f.search:SetShown(not on)
	end
end

-- The column, the bar and the buttons, as the step in hand has them.
function QS:Sync()
	if not self.built then return end
	local n = #QS.STEPS
	local step = self.step
	local ar, ag, ab = Skins:Accent()
	local lr, lg, lb = Skins:Color("line")
	-- Your Setup
	self.col.line:SetColorTexture(lr, lg, lb)
	self.col.head:SetTextColor(Skins:Color("muted"))
	for i, b in ipairs(self.col.rows) do
		local here = i == step
		local picked = self.picked[i] and not here
		b.name:SetText(QS.STEPS[i].name)
		b.value:SetText(QS.Says(QS.STEPS[i]))
		b.bar:SetShown(here); b.bar:SetVertexColor(ar, ag, ab, 1)
		b.wash:SetVertexColor(ar, ag, ab, here and 0.08 or 0)
		b.mark:SetShown(picked); b.mark:SetVertexColor(ar, ag, ab, 1)
		b.name:SetTextColor(Skins:Color(here and "heading" or "text"))
		b.value:SetTextColor(Skins:Color("muted"))
		b.here, b.picked = here, picked and true or false
	end
	-- the bar: how far along. Empty on the welcome, a seventh for each step reached, full on the last page.
	local done = math.max(0, math.min(n, step))
	self.bar.track:SetVertexColor(1, 1, 1, 0.06)
	self.bar.fill:SetVertexColor(ar, ag, ab, 1)
	self.bar.fill:SetWidth(math.max(0.001, (Panel.WIN_W - 24) * (done / n)))
	self.bar.fill:SetShown(done > 0)
	self.bar.done, self.bar.of = done, n
	-- the buttons: leaving at the left, moving on at the right
	local B = self.buttons
	for _, b in pairs(B) do b:Hide(); b:ClearAllPoints() end
	local foot = Panel.frame.foot
	local function left(b, after)
		fit(b)
		if after then b:SetPoint("LEFT", after, "RIGHT", 6, 0) else b:SetPoint("LEFT", foot, "LEFT", 0, -1) end
		b:Show()
		return b
	end
	local function right(b, before)
		fit(b)
		if before then b:SetPoint("RIGHT", before, "LEFT", -6, 0) else b:SetPoint("RIGHT", foot, "RIGHT", 0, -1) end
		b:Show()
		return b
	end
	local exit = left(B.exit)
	if step <= 0 then
		left(B.reset, left(B.import, exit))
		B.next.label:SetText(QS.BUTTONS.start); right(B.next)
	elseif step > n then
		B.next.label:SetText(QS.BUTTONS.done)
		right(B.back, right(B.settings, right(B.next)))
	else
		B.next.label:SetText(QS.BUTTONS.next)
		right(B.back, right(B.skip, right(B.next)))
	end
	if ns.Classic then ns.Classic:DressButtons(Panel.frame) end
end

------------------------------------------------------------------------
-- Opening, moving through it, leaving
------------------------------------------------------------------------
function QS:Open(auto)
	Panel:Create()
	local f = Panel.frame
	-- a search under way in Settings ends
	if Panel.query then Panel.query = nil; if f.search then f.search:SetText("") end end
	Panel.wizard = self
	self.step, self.picked, self.importedName = 0, {}, nil
	self.opened = auto and "auto" or "hand"
	Panel:ApplyPosition()
	self:Chrome(true)
	f:Show()
	if f.Raise then f:Raise() end
	if Panel.scroll then Panel.scroll:SetVerticalScroll(0) end
	Panel:Refresh()
	-- the demo: the player's own bags, open beside it
	local main = ns.Window and ns.Window.main
	if main and main.Show and not (main.IsShown and main:IsShown()) then main:Show() end
	self:Beside()
end
-- The Settings button's and the slash command's way in.
function Panel:QuickSetup() QS:Open() end

-- Where both windows start in the same place (a first install: nothing has been dragged yet), Quick Setup moves
-- left of the bags for this showing so they stand side by side. A window the player has placed is left alone, and
-- nothing is saved.
function QS:Beside()
	local f = Panel.frame
	local main = ns.Window and ns.Window.main
	local bags = main and (main.frame or main)
	if not (f and bags and bags.GetLeft and f.GetLeft) then return end
	local bl, br, fl, fr = bags:GetLeft(), bags:GetRight(), f:GetLeft(), f:GetRight()
	local fb = f:GetBottom()
	if not (bl and br and fl and fr and fb) then return end
	-- the bags are drawn at BagSmith's Scale and this window is not: both in the screen's own units
	local ui = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
	local bs = ((bags.GetEffectiveScale and bags:GetEffectiveScale()) or ui) / ui
	local ws = ((f.GetEffectiveScale and f:GetEffectiveScale()) or ui) / ui
	bl, br, fl, fr, fb = bl * bs, br * bs, fl * ws, fr * ws, fb * ws
	if fr <= bl or fl >= br then return end   -- already side by side
	local to = bl - 12 - (fr - fl)
	if to < 8 then return end   -- no room to the left of the bags: leave it, the player can drag either
	f:ClearAllPoints()
	f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", to, fb)
	self.movedBeside = true
end

function QS:Go(step)
	if Panel.wizard ~= self then return end
	self.step = math.max(0, math.min(#QS.STEPS + 1, step))
	if Panel.scroll then Panel.scroll:SetVerticalScroll(0) end
	Panel:Refresh()
end
-- Next: this step is done. Skip Step: it is left as it is. Both go on to the one after.
function QS:Next()
	if self.step > #QS.STEPS then return self:Exit() end
	if self.step >= 1 then self.picked[self.step] = true end
	self:Go(self.step + 1)
end
function QS:Skip()
	if self.step >= 1 and self.step <= #QS.STEPS then self.picked[self.step] = nil end
	self:Go(self.step + 1)
end
function QS:Back() self:Go(self.step - 1) end

-- Leaving Quick Setup for good: the window closes. Everything picked is already saved.
function QS:Exit() Panel:Hide() end
-- Quick Setup ends and the window is Settings again (the window's own doing when it closes, or Settings asked for).
function QS:Leave()
	if Panel.wizard ~= self then return end
	Panel.wizard = nil
	ns.ShareWindowImported = nil   -- an import box left open no longer ends in Quick Setup
	self:Chrome(false)
	if self.movedBeside then self.movedBeside = nil; Panel:ApplyPosition() end
end
function QS:OpenSettings()
	Panel:Show()   -- (Settings asked for: Quick Setup steps aside there)
end

-- A profile code in place of setting up: the import box Settings has, and the profile it makes taken into use.
function QS:Import()
	if not ns.ShareWindow then return end
	ns.ShareWindow("import")
	ns.ShareWindowImported = function(name)
		local ok, err = ns.Profiles:Use(name)
		if ok == false then ns:Print(err) return end
		ns:Print("Imported the profile \"%s\" and switched to it.", name)
		if Panel.wizard == QS then
			QS.importedName = name
			QS:Go(#QS.STEPS + 1)
		end
	end
end

-- Settings changed under it (a pick, a reset, another profile): the page redraws through Settings' own refresh,
-- which draws the step in hand.

------------------------------------------------------------------------
-- By itself, once, for someone new
------------------------------------------------------------------------
local function offer()
	if type(BagSmithDB) ~= "table" or BagSmithDB.quickOffered ~= false then return end
	if InCombatLockdown and InCombatLockdown() then QS.afterCombat = true return end
	BagSmithDB.quickOffered = true
	QS:Open(true)
end
ns:OnSignal("ADDON_READY", function()
	-- someone new: no saved data before this login, or Quick Setup never got to open for them
	QS.new = type(BagSmithDB) == "table" and BagSmithDB.quickOffered == false
end)
ns:On("PLAYER_ENTERING_WORLD", function()
	if QS.asked or not QS.new then return end
	QS.asked = true
	if C_Timer and C_Timer.After then C_Timer.After(2, offer) else offer() end
end)
ns:On("PLAYER_REGEN_ENABLED", function()
	if QS.afterCombat then QS.afterCombat = nil; offer() end
end)
