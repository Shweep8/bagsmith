--[[
	Frames/SectionEditor.lua (1.10.0-beta3)

	The rule editor: a custom section's name and its rules on the left, and on the right what those rules would do
	right now, over your bags and bank. Nothing is changed until Save.

	The window works on a draft of the section's rules. The rows themselves, "+ Add a Rule" and the second window where
	a Type or Slot is ticked are Frames/RuleList.lua's (1.10.0-beta4: shared with the Filters window): this file is a
	rule list (E has ns.RuleList's methods) with a window around it. Save turns the draft back into rules
	(Core/Rules.lua) and hands them to Core/Sections.lua, which cleans them like any saved data.
--]]
local ADDON, ns = ...
local L = ns.L
local S = ns.Sections
local Skins = ns.Skins
local E = setmetatable({}, ns.RuleList)
ns.SectionEditor = E

local PAD, LW, RW, GAP, H = 14, 372, 250, 16, 470
local W = PAD + LW + GAP + RW + PAD
local TOP, BOTTOM = 136, 54                 -- above and below the two lists
local RULES_W, SHOWN_W = LW - 22, RW - 22   -- each list, beside its scroll bar
local PREVIEW_MAX = 40
-- (1.10.0-beta13) The line above the foot has two lines' room. A longer note (Save as Section... naming a rule that
-- didn't fit, and what else stayed behind) takes the rest from the rules above it, so the two never overlap.
local NOTE_ROOM = BOTTOM - 27   -- (the line sits 27 above the window's bottom edge; the lists end at BOTTOM)
local function rulesView(f) return H - TOP - BOTTOM - (f.noteExtra or 0) end

local function qualityColor(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 1]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end

------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------
function E:Window()
	local f = self.frame
	if f then return f end
	f = CreateFrame("Frame", "BagSmithSectionEditor", UIParent, "BackdropTemplate")
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta14) with a controller: handed over like the other windows
	f:SetSize(W, H); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
	f:SetToplevel(true)   -- (it opens from Settings, which is in the same layer: a click brings either one forward)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	local function text(parent, template, width)
		local t = (parent or f):CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
		t:SetJustifyH("LEFT"); t:SetJustifyV("TOP")
		if width then t:SetWidth(width) end
		return t
	end
	f.title = text(f, "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 12, -12); f.title:SetText(L["Edit Section"])
	-- the left side: the name, all or any, then the rules
	f.nameLabel = text(f); f.nameLabel:SetPoint("TOPLEFT", PAD, -40); f.nameLabel:SetText(L["Section name"])
	f.edit = CreateFrame("EditBox", "BagSmithSectionEditorName", f, "InputBoxTemplate")
	f.edit:SetHeight(22); f.edit:SetPoint("TOPLEFT", PAD + 6, -56); f.edit:SetWidth(LW - 10)
	f.edit:SetAutoFocus(false); f.edit:SetMaxLetters(40)
	f.edit:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
	f.edit:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
	f.edit:SetScript("OnTextChanged", function(box, user) if user or ns.typedByKeyboard then E:Error("") end end)   -- (2.5.0-beta10) the keyboard's typing too
	f.ask = text(f); f.ask:SetPoint("TOPLEFT", PAD, -90); f.ask:SetText(L["Put an item in this section when it fits"])
	f.all = ns.TextButton(f, L["all of these"], 92, function() E:SetMode("all") end); f.all:SetHeight(20); f.all:SetPoint("TOPLEFT", PAD, -108)
	f.any = ns.TextButton(f, L["any one of these"], 118, function() E:SetMode("any") end); f.any:SetHeight(20); f.any:SetPoint("LEFT", f.all, "RIGHT", 6, 0)
	f.all.tip = L["An item must fit every rule below."]
	f.any.tip = L["An item only has to fit one of the rules below."]
	f.rules = CreateFrame("ScrollFrame", "BagSmithSectionEditorRules", f, "UIPanelScrollFrameTemplate")
	f.rules:SetPoint("TOPLEFT", PAD, -TOP); f.rules:SetSize(RULES_W, H - TOP - BOTTOM)
	f.rulesChild = CreateFrame("Frame", nil, f.rules); f.rulesChild:SetSize(RULES_W, 1); f.rules:SetScrollChild(f.rulesChild)
	ns.WheelStep(f.rules, 40)
	f.rows = {}
	-- the rule list's own parts (Frames/RuleList.lua): where its rows go, and the window its second one belongs to
	self.rows, self.parent, self.width, self.host, self.pickerName = f.rows, f.rulesChild, RULES_W, f, "BagSmithSectionPicker"
	f.add = ns.TextButton(f.rulesChild, L["+ Add a Rule"], 104, function(b) E:AddMenu(b) end); f.add:SetHeight(22)
	-- (2.3.0-beta1, the plain-words pass, batch 10 #2)
	f.hint = text(f.rulesChild, nil, RULES_W - 4); f.hint:SetText(L["Pick two or more on one line and any of them counts."])
	f.order = text(f.rulesChild, nil, RULES_W - 4)
	-- (1.10.0-beta5) Show this section on [every sheet] [only some sheets], then the tabs to tick
	f.scopeLabel = text(f.rulesChild); f.scopeLabel:SetText(L["Show this section on"])
	f.scopeAll = ns.TextButton(f.rulesChild, L["every tab"], 84, function() E:SetScoped(false) end); f.scopeAll:SetHeight(20)
	f.scopeSome = ns.TextButton(f.rulesChild, L["only some tabs"], 116, function() E:SetScoped(true) end); f.scopeSome:SetHeight(20)
	-- (2.3.0-beta1, Shweep: "also want a new setting for sections (hide if empty)") the section's own Show When Empty,
	-- the same choice as its box in Settings > Custom Sections
	f.emptyLabel = text(f.rulesChild); f.emptyLabel:SetText(L["When it's empty"])
	f.emptyShow = ns.TextButton(f.rulesChild, L["show it"], 70, function() E:SetShowEmpty(true) end); f.emptyShow:SetHeight(20)
	f.emptyHide = ns.TextButton(f.rulesChild, L["hide it"], 64, function() E:SetShowEmpty(false) end); f.emptyHide:SetHeight(20)
	f.emptyNote = text(f.rulesChild, nil, RULES_W - 4)
	f.scopeAll.tip = L["This section is on every tab."]
	-- (2.3.0-beta1, the plain-words pass, batch 10 #1)
	f.scopeSome.tip = L["This section is only on the tabs you check. Everywhere else, its items stay in their default section."]
	f.sheetChips = {}
	f.scopeNote = text(f.rulesChild, nil, RULES_W - 4)
	-- the line between the two sides
	f.divider = f:CreateTexture(nil, "ARTWORK"); f.divider:SetSize(1, H - 40 - BOTTOM)
	f.divider:SetPoint("TOPLEFT", PAD + LW + GAP / 2, -40)
	-- the right side: what the rules do
	local rx = PAD + LW + GAP
	f.shownTitle = text(f, "GameFontNormal"); f.shownTitle:SetPoint("TOPLEFT", rx, -40); f.shownTitle:SetText(L["What this does"])
	f.shownSub = text(f); f.shownSub:SetPoint("TOPLEFT", rx, -58); f.shownSub:SetText(L["Looking at your bags and bank"])
	f.shown = CreateFrame("ScrollFrame", "BagSmithSectionEditorShown", f, "UIPanelScrollFrameTemplate")
	f.shown:SetPoint("TOPLEFT", rx, -80); f.shown:SetSize(SHOWN_W, H - 80 - BOTTOM)
	f.shownChild = CreateFrame("Frame", nil, f.shown); f.shownChild:SetSize(SHOWN_W, 1); f.shown:SetScrollChild(f.shownChild)
	ns.WheelStep(f.shown, 40)
	f.lines = {}
	-- the outline around "Fits, but stays somewhere else"
	f.box = CreateFrame("Frame", nil, f.shownChild, "BackdropTemplate")
	f.box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	-- the foot
	f.foot = text(f, nil, LW); f.foot:SetPoint("BOTTOMLEFT", PAD, 12); f.foot:SetText(L["Nothing changes in your bags until you save."])
	-- (two lines' room: what Save as Section... left behind can be a sentence)
	f.err = text(f, nil, LW); f.err:SetPoint("BOTTOMLEFT", PAD, 27); f.err:SetTextColor(1, 0.4, 0.4)
	f.save = ns.TextButton(f, L["Save Section"], 116, function() E:Save() end); f.save:SetHeight(24); f.save:SetPoint("BOTTOMRIGHT", -12, 12)
	f.cancel = ns.TextButton(f, L["Cancel"], 70, function() f:Hide() end); f.cancel:SetHeight(24); f.cancel:SetPoint("RIGHT", f.save, "LEFT", -6, 0)
	self:Shade()   -- while the second window is up, this one waits behind it
	f:SetScript("OnHide", function() f.edit:ClearFocus(); E:ClosePicker() end)
	f.classicSpec = ns.Classic.DialogSpec(f, { restore = function() Skins:ApplyBackdrop(f); local s = Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	Skins:Register(f, function(fr)
		Skins:ApplyBackdrop(fr); local s = Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading)); fr.shownTitle:SetTextColor(unpack(s.heading))
		for _, t in ipairs({ fr.nameLabel, fr.shownSub, fr.hint, fr.order, fr.foot }) do t:SetTextColor(unpack(s.muted)) end
		fr.ask:SetTextColor(unpack(s.text)); fr.scopeLabel:SetTextColor(unpack(s.text))
		fr.divider:SetColorTexture(s.line[1], s.line[2], s.line[3], 1)
		fr.box:SetBackdropColor(0, 0, 0, 0); fr.box:SetBackdropBorderColor(s.line[1], s.line[2], s.line[3], 1)
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		if ns.Classic.DressScrollBar then
			ns.Classic:DressScrollBar(fr.rules, ns.Classic.IsOn()); ns.Classic:DressScrollBar(fr.shown, ns.Classic.IsOn())
		end
		if fr:IsShown() then E:Refresh() end
	end)
	f:Hide()
	-- Escape closes the second window first, if it's up, and this one the next time.
	ns:CloseOnEscape(f, function()
		if E.picker and E.picker:IsShown() then
			E:ClosePicker()
			local proxy = f.bsEscape   -- (the game hid this window's Escape stand-in: the window stays, so it goes back)
			if proxy then proxy.syncing = true; proxy:Show(); proxy.syncing = nil end
			return
		end
		f:Hide()
	end)
	ns:CombatWindow(f)
	self.frame = f
	return f
end

-- (1.10.0-beta5) every sheet, or only some; and a tab ticked or unticked
function E:SetScoped(on)
	local d = self.draft
	if not d then return end
	d.scoped = on and true or false
	self:Changed()
end
function E:ToggleSheet(id)
	local d = self.draft
	if not (d and id) then return end
	d.sheets = d.sheets or {}
	local at
	for i, name in ipairs(d.sheets) do if name == id then at = i end end
	if at then table.remove(d.sheets, at) else d.sheets[#d.sheets + 1] = id end
	self:Changed()
end
-- (1.11.0-beta5, with the beta4 audit's B4-1) One of your sheets was renamed or deleted while a section is being
-- edited: the sheets ticked in the editor follow as the saved sections do, so saving doesn't put the old name back.
-- (1.11.0-beta6, the beta5 re-audit's B5-1) Exactly as they do (S:SheetRenamed), a name your bags and your bank both
-- have included: when one of the two is renamed the other still has the old name, and a ticked old name gains the
-- new one beside it. beta5 returned early there ("still a sheet: nothing to follow"), so Save put the section back
-- on the old name alone. Only a name ticked in the editor is touched, so what the player unticked stays unticked.
function E:SheetListChanged(old, new)
	local d, f = self.draft, self.frame
	if not (d and type(d.sheets) == "table" and f and f:IsShown()) then return end
	local still = S:IsTabChoice(old)             -- the other of a pair still has the name
	local follow = new and S:IsTabChoice(new)    -- a rename (a deletion gives no new name)
	if still and not follow then return end      -- one of a pair deleted: the name is still a sheet, nothing changes
	local changed = false
	for i = #d.sheets, 1, -1 do
		if d.sheets[i] == old then
			if still then table.insert(d.sheets, i + 1, new)
			elseif follow then d.sheets[i] = new
			else table.remove(d.sheets, i) end
			changed = true
		end
	end
	if not changed then return end
	d.sheets = S.CleanSheets(d.sheets) or {}
	self:Refresh()
end
-- The tabs the draft is set to show on, or nil for every sheet.
function E:Sheets()
	local d = self.draft
	return d and d.scoped and S.CleanSheets(d.sheets) or nil
end
function E:SetMode(mode)
	if not self.draft then return end
	self.draft.mode = mode == "any" and "any" or "all"
	self:Refresh()
end
function E:FitNote()
	local f = self.frame
	if not (f and f.rules and f.err) then return end
	local h = (f.err:GetText() or "") ~= "" and math.ceil(f.err:GetStringHeight() or 0) or 0
	local extra = math.max(0, h - NOTE_ROOM)
	if extra == (f.noteExtra or 0) then return end
	f.noteExtra = extra
	f.rules:SetHeight(rulesView(f))
end
function E:Error(text)
	local f = self.frame
	if f then f.err:SetText(text or ""); f.err:SetTextColor(1, 0.4, 0.4); self:FitNote() end
end
-- A word that isn't a mistake (what Save as Section... left behind), in the same place.
function E:Info(text)
	local f = self.frame
	if f then f.err:SetText(text or ""); f.err:SetTextColor(0.95, 0.78, 0.5); self:FitNote() end
end

-- After anything in the draft changed, and after a rule was added (Frames/RuleList.lua calls these).
function E:Changed()
	self:Error("")
	self:Refresh()
end
function E:Added()
	local f = self.frame
	if f and f.rules then f.rules:SetVerticalScroll(math.max(0, (f.rulesHeight or 0) - rulesView(f))) end
end

------------------------------------------------------------------------
-- What the rules do: the list on the right
------------------------------------------------------------------------
local function shownLine(f, i)
	local l = f.lines[i]
	if l then return l end
	l = CreateFrame("Frame", nil, f.shownChild); l:SetSize(SHOWN_W, 20); l:EnableMouse(true)
	l.icon = l:CreateTexture(nil, "ARTWORK"); l.icon:SetSize(18, 18); l.icon:SetPoint("TOPLEFT", 4, -1)
	l.name = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); l.name:SetJustifyH("LEFT"); l.name:SetJustifyV("TOP")
	l.why = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); l.why:SetJustifyH("LEFT"); l.why:SetJustifyV("TOP")
	l.count = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); l.count:SetPoint("TOPRIGHT", -6, -3)
	l:SetScript("OnEnter", function(self)
		if not (self.id and ns.TooltipsOK()) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(self.link or ("item:" .. self.id)); GameTooltip:Show()
	end)
	l:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.lines[i] = l
	return l
end
local function byName(a, b) return (a.name or "") < (b.name or "") end
function E:RefreshShown(s)
	local f, d = self.frame, self.draft
	local R = ns.Rules
	local rules = R.Clean(self:Rules())
	local sheets = self:Sheets()
	local here, elsewhere = S:PreviewRules(rules, d.id, sheets)
	f.shownSub:SetText(sheets and L["Looking at your bags and bank, on %s"]:format(S:SheetsText(sheets)) or L["Looking at your bags and bank"])
	table.sort(here, byName)
	table.sort(elsewhere, function(a, b) return byName(a.rec, b.rec) end)
	self.shown = { here = here, elsewhere = elsewhere, rules = rules }
	local n, y = 0, 0
	local function line(kind, textValue, extra)
		n = n + 1
		local l = shownLine(f, n)
		l.kind, l.id, l.link = kind, nil, nil
		l.icon:Hide(); l.why:Hide(); l.count:Hide()
		l.name:ClearAllPoints(); l.name:SetWordWrap(kind == "note"); l.name:SetText(textValue)
		local h = 20
		if kind == "head" then
			l.name:SetPoint("TOPLEFT", 4, -3); l.name:SetWidth(SHOWN_W - 44); l.name:SetTextColor(unpack(s.heading))
			l.count:SetText(tostring(extra)); l.count:SetTextColor(unpack(s.text)); l.count:Show()
		elseif kind == "note" then
			l.name:SetPoint("TOPLEFT", 6, -2); l.name:SetWidth(SHOWN_W - 12); l.name:SetTextColor(unpack(s.muted))
			h = 6 + math.max(13, math.ceil(l.name:GetStringHeight() or 13))
		else
			local rec = extra.rec
			l.id, l.link = rec.itemID, rec.link
			l.icon:SetTexture(rec.icon); l.icon:Show()
			l.name:SetPoint("TOPLEFT", 28, -3); l.name:SetWidth(SHOWN_W - 34); l.name:SetTextColor(qualityColor(rec.quality))
			if extra.why then
				l.why:ClearAllPoints(); l.why:SetPoint("TOPLEFT", 28, -16); l.why:SetWidth(SHOWN_W - 34); l.why:SetWordWrap(false)
				l.why:SetText(extra.why); l.why:SetTextColor(unpack(s.muted)); l.why:Show()
				h = 32
			end
		end
		l:SetHeight(h); l:ClearAllPoints(); l:SetPoint("TOPLEFT", f.shownChild, "TOPLEFT", 0, -y); l:Show()
		y = y + h
		return l
	end
	-- goes in this section
	line("head", L["Goes in this section"], #here)
	if #here == 0 then
		local usable = 0
		for _, r in ipairs(d.rows) do if self:RowUsable(r) then usable = usable + 1 end end
		local words
		if not rules then words = #d.rows == 0 and L["Nothing goes here yet. Add a rule to fill it by itself."] or L["Nothing goes here yet. Pick something on a rule."]
		elseif d.mode ~= "any" and usable > 1 then words = L["Nothing goes here yet. Pick something else on a rule, or switch to any one of these."]
		else words = L["Nothing in your bags or bank goes here right now."] end
		line("note", words)
	end
	for i = 1, math.min(#here, PREVIEW_MAX) do
		local rec = here[i]
		line("item", rec.name or ("Item " .. tostring(rec.itemID)), { rec = rec })
	end
	if #here > PREVIEW_MAX then line("note", L["and %d more"]:format(#here - PREVIEW_MAX)) end
	-- fits, but stays somewhere else: in its own outline
	y = y + 10
	local top = y
	y = y + 4
	line("head", L["Fits, but stays somewhere else"], #elsewhere)
	if #elsewhere == 0 then line("note", rules and L["Nothing. Everything that fits goes here."] or L["Nothing yet."]) end
	for i = 1, math.min(#elsewhere, PREVIEW_MAX) do
		local e = elsewhere[i]
		line("item", e.rec.name or ("Item " .. tostring(e.rec.itemID)), { rec = e.rec, why = e.why })
	end
	if #elsewhere > PREVIEW_MAX then line("note", L["and %d more"]:format(#elsewhere - PREVIEW_MAX)) end
	y = y + 4
	f.box:ClearAllPoints(); f.box:SetPoint("TOPLEFT", f.shownChild, "TOPLEFT", 0, -top); f.box:SetSize(SHOWN_W, y - top)
	f.box:SetBackdropColor(0, 0, 0, 0); f.box:SetBackdropBorderColor(s.line[1], s.line[2], s.line[3], 1)
	for i = n + 1, #f.lines do f.lines[i]:Hide() end
	f.shownChild:SetHeight(math.max(1, y))
	local view = H - 80 - BOTTOM
	if f.shown.ScrollBar then f.shown.ScrollBar:SetShown(y > view) end
	if (f.shown:GetVerticalScroll() or 0) > math.max(0, y - view) then f.shown:SetVerticalScroll(math.max(0, y - view)) end
end

-- "If an item fits two of your sections, the one higher on your list gets it. Enchanting Mats is above this one."
local function orderNote(d)
	local customs = S:Customs()
	local at = d.id and S:Priority(d.id) or (#customs + 1)
	local above, others = {}, 0
	for i, c in ipairs(customs) do
		if c.id ~= d.id and c.rules then
			others = others + 1
			if i < at then above[#above + 1] = c.name end
		end
	end
	if others == 0 then return "" end
	local words = L["If an item fits two of your sections, the one higher on your list gets it."]
	if #above == 1 then return words .. " " .. L["%s is above this one."]:format(above[1]) end
	if #above > 1 then return words .. " " .. L["%d of your sections are above this one."]:format(#above) end
	return words .. " " .. L["This one is first."]
end

function E:Refresh()
	local f, d = self.frame, self.draft
	if not (f and d and f:IsShown()) then return end
	-- only for the profile and the section it was opened for
	if ns.db ~= self.db or (d.id and not S:Custom(d.id)) then f:Hide() return end
	local s = Skins:Current()
	f.all:SetActive(d.mode ~= "any"); f.any:SetActive(d.mode == "any")
	local y, lists = self:Layout(s)
	f.add:ClearAllPoints(); f.add:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 0, -y)
	f.add:SetAlpha(#d.rows >= ns.Rules.MAX_ROWS and 0.5 or 1)
	y = y + 30
	f.hint:SetShown(lists > 0)
	if lists > 0 then f.hint:ClearAllPoints(); f.hint:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 0, -y); y = y + 16 end
	-- (1.10.0-beta5) where the section shows
	y = y + 8
	f.scopeLabel:ClearAllPoints(); f.scopeLabel:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 0, -(y + 4))
	f.scopeAll:ClearAllPoints(); f.scopeAll:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 124, -y)
	f.scopeSome:ClearAllPoints(); f.scopeSome:SetPoint("LEFT", f.scopeAll, "RIGHT", 6, 0)
	f.scopeAll:SetActive(not d.scoped); f.scopeSome:SetActive(d.scoped and true or false)
	y = y + 26
	local used = 0
	if d.scoped then
		local choices, covered = S:TabChoices(), {}
		for _, t in ipairs(choices) do covered[t.id] = true end
		-- (a sheet it names that isn't one of your tabs any more can still be unticked)
		for _, id in ipairs(d.sheets or {}) do if not covered[id] then choices[#choices + 1] = { id = id, label = S:TabLabel(id) } end end
		local x = 0
		for i, t in ipairs(choices) do
			local c = f.sheetChips[i]
			if not c then
				c = ns.TextButton(f.rulesChild, "", 40, function(b) E:ToggleSheet(b.sheet) end); c:SetHeight(20)
				f.sheetChips[i] = c
			end
			local on = false
			for _, name in ipairs(d.sheets or {}) do if name == t.id then on = true end end
			c.sheet = t.id
			c.label:SetText(t.label)
			c:SetActive(on)
			local w = math.min(RULES_W - 4, math.max(30, math.ceil(c.label:GetStringWidth() or 0) + 16))
			c:SetWidth(w)
			if x > 0 and x + w > RULES_W - 4 then x = 0; y = y + 24 end
			c:ClearAllPoints(); c:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", x, -y); c:Show()
			x = x + w + 4
			used = i
		end
		y = y + 26
		local sheets = self:Sheets()
		-- (2.3.0-beta1, the plain-words pass, batch 10 #1)
		f.scopeNote:SetText(sheets and L["On your other tabs, these items stay in their default section."] or L["Check at least one, or this section shows on every tab."])
		if sheets then f.scopeNote:SetTextColor(unpack(s.muted)) else f.scopeNote:SetTextColor(0.95, 0.6, 0.45) end
		f.scopeNote:ClearAllPoints(); f.scopeNote:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 0, -y)
		y = y + 4 + math.max(13, math.ceil(f.scopeNote:GetStringHeight() or 13))
	end
	f.scopeNote:SetShown(d.scoped and true or false)
	for i = used + 1, #f.sheetChips do f.sheetChips[i]:Hide() end
	-- (2.3.0-beta1) whether it shows while empty, and when the switch over it in Settings keeps it hidden anyway
	y = y + 8
	f.emptyLabel:ClearAllPoints(); f.emptyLabel:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 0, -(y + 4))
	f.emptyShow:ClearAllPoints(); f.emptyShow:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 124, -y)
	f.emptyHide:ClearAllPoints(); f.emptyHide:SetPoint("LEFT", f.emptyShow, "RIGHT", 6, 0)
	f.emptyShow:SetActive(d.showEmpty ~= false); f.emptyHide:SetActive(d.showEmpty == false)
	y = y + 26
	local emptyNote = self:EmptyNote(d)
	f.emptyNote:SetShown(emptyNote ~= nil)
	if emptyNote then
		f.emptyNote:SetText(emptyNote); f.emptyNote:SetTextColor(unpack(s.muted))
		f.emptyNote:ClearAllPoints(); f.emptyNote:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 0, -y)
		y = y + 4 + math.max(13, math.ceil(f.emptyNote:GetStringHeight() or 13))
	end
	local note = orderNote(d)
	f.order:SetShown(note ~= "")
	if note ~= "" then
		f.order:SetText(note); f.order:ClearAllPoints(); f.order:SetPoint("TOPLEFT", f.rulesChild, "TOPLEFT", 0, -(y + 4))
		y = y + 4 + math.max(13, math.ceil(f.order:GetStringHeight() or 13))
	end
	f.rulesHeight = y
	f.rulesChild:SetHeight(math.max(1, y))
	local view = rulesView(f)
	if f.rules.ScrollBar then f.rules.ScrollBar:SetShown(y > view) end
	if (f.rules:GetVerticalScroll() or 0) > math.max(0, y - view) then f.rules:SetVerticalScroll(math.max(0, y - view)) end
	self:RefreshShown(s)
end

------------------------------------------------------------------------
-- Opening and saving
------------------------------------------------------------------------
-- id: the section to edit; nil for a new one. start (1.10.0-beta4, for a new one): { name, rules, note }, what the
-- Filters window's Save as Section... hands over.
function E:Open(id, start)
	if not ns.Rules then return end
	local c = id and S:Custom(id) or nil
	if id and not c then return end
	local f = self:Window()
	self:ClosePicker()
	self.db = ns.db
	if c then start = nil end
	local d = self:DraftFrom(c and c.rules or (start and start.rules))
	d.id = c and c.id or nil
	-- (1.10.0-beta5) the sheets it's set to show on
	d.sheets, d.scoped = {}, false
	d.showEmpty = not (c and c.showEmpty == false)   -- (2.3.0-beta1)
	if c and c.sheets then
		for i, name in ipairs(c.sheets) do d.sheets[i] = name end
		d.scoped = true
	end
	self.draft = d
	self:ClearBoxes()
	f.title:SetText(c and L["Edit Section"] or L["New Section"])
	f.save.label:SetText(c and L["Save Section"] or L["Create Section"])
	f.edit:SetText(c and c.name or (start and start.name) or "")
	self:Error("")
	if start and start.note then self:Info(start.note) end
	f.rules:SetVerticalScroll(0); f.shown:SetVerticalScroll(0)
	if ns.Classic then ns.Classic:RefreshTitle(f) end
	ns:OpenDialog(f, 0, 40)   -- in front of Settings, where it was opened from; (2.4.0-beta1) never over another window there
	if not c then f.edit:SetFocus() end
	self:Refresh()
	return f
end
function E:SetShowEmpty(on)
	if not self.draft then return end
	self.draft.showEmpty = on and true or false
	self:Refresh()
end
-- What the switch over this one in Settings means for it, when that keeps it hidden while empty anyway.
function E:EmptyNote(d)
	if d.showEmpty == false then return nil end
	local pinned = d.id and S:Pinned(d.id)
	if pinned and ns.db.showEmptyPinned == false then return L["Show Empty Pinned Sections is off in Settings, so it stays hidden while it's empty."] end
	if not pinned and not ns.db.showEmptySections then return L["Show Empty Custom Sections is off in Settings, so it stays hidden while it's empty."] end
	return nil
end
function E:Save()
	local f, d = self.frame, self.draft
	if not (f and d) then return end
	if ns.db ~= self.db or (d.id and not S:Custom(d.id)) then f:Hide() return end   -- the profile changed, or the section is gone
	self:Commit()   -- (1.10.0-beta11) a word typed into a Name rule and not yet added counts
	local rules = ns.Rules.Clean(self:Rules())
	local id = d.id
	if id then
		local ok, why = S:Rename(id, f.edit:GetText())
		if not ok then return self:Error(why) end
	else
		local why
		id, why = S:Create(f.edit:GetText())
		if not id then return self:Error(why) end
	end
	if rules or S:Rules(id) then S:SetRules(id, rules) end
	-- (1.10.0-beta5) where it shows: only written when it changes
	local sheets = self:Sheets()
	local now = S:Sheets(id)
	if table.concat(sheets or {}, "\1") ~= table.concat(now or {}, "\1") then S:SetSheets(id, sheets) end
	-- (2.3.0-beta1) Show When Empty: only written when it changes
	local c = S:Custom(id)
	if c and (c.showEmpty ~= false) ~= (d.showEmpty ~= false) then S:SetShowEmpty(id, d.showEmpty ~= false) end
	f:Hide()
	return id
end
-- (1.10.0-beta11) start: { name, rules, note } for a new section that opens filled in (an example, Save as Section)
function S:EditSection(id, start) return E:Open(id, start) end

ns:OnSignal("ADDON_READY", function()
	-- the list on the right follows your bags, and your other sections, while the window is up
	local function follow() if E.frame and E.frame:IsShown() then E:Refresh() end end
	ns:OnSignal("ITEMS_CHANGED", follow)
	ns:OnSignal("ITEMTREE_FACTS", follow)   -- (1.10.0-beta6) ItemTree's answers came in, or changed
	ns:OnSignal("SETTINGS_CHANGED", function(key) if key == "customSections" then follow() end end)
	ns:OnSignal("PROFILE_ACTIVATED", function() if E.frame and E.frame:IsShown() then E.frame:Hide() end end)
end)
