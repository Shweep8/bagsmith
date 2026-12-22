--[[
	BagSmith - Frames/Scroll.lua
	Everything about scrolling a view's list, in one place. The rules:

	  1. A list ends at the bottom of its last row. Nothing may scroll past
	     it: not the player, not BagSmith's restores, not the game.
	  2. The scrollbar uses that same limit, so its thumb reaches the bottom.
	  3. Every move is labelled by who made it: "you" (wheel or scrollbar),
	     a BagSmith tag (restore, tidy-up, guard, limit, bar sync), or
	     "unknown" (the game).
	  4. Positions chosen by the player or BagSmith are trusted. A move made
	     by the game is undone, back to the trusted position, whenever the
	     pointer is over the list or its rows are holding still.
	  5. After a rebuild the trusted position is restored now and once more
	     on the next frame, because the game updates its own limit a frame
	     late when a list grows.

	With /bs debug on, every move (and every rebuild, in ViewList.lua) is
	logged with its source.
--]]

local ADDON, ns = ...
local View = ns.View

local function nearly(a, b) return math.abs(a - b) <= 0.5 end

-- How far the list may scroll: its last row's bottom on the list's bottom
-- edge, and never further than the game itself allows.
function View:ScrollRange()
	local sf = self.scroll
	local visible = sf and sf.GetHeight and sf:GetHeight() or 0
	local content = self.contentHeight or (self.child and self.child.GetHeight and self.child:GetHeight()) or 0
	local limit = math.max(0, content - visible)
	if sf and sf.GetVerticalScrollRange then
		local ok, gameLimit = pcall(sf.GetVerticalScrollRange, sf)
		if ok and type(gameLimit) == "number" then limit = math.min(limit, math.max(0, gameLimit)) end
	end
	return limit
end

-- Moves the list, labelled as BagSmith's own move.
function View:SetScrollTagged(value, tag)
	local sf = self.scroll
	if not (sf and sf.SetVerticalScroll) then return end
	self.scrollTag = tag
	sf:SetVerticalScroll(value)
	if sf.ScrollBar and sf.ScrollBar.SetValue then sf.ScrollBar:SetValue(value) end
	self.scrollTag = nil
end

-- Rule 2: the scrollbar's track ends where the list ends.
function View:SyncScrollBar()
	local bar = self.scroll and self.scroll.ScrollBar
	if not (bar and bar.SetMinMaxValues) then return end
	local limit = self:ScrollRange()
	local now = self.scroll.GetVerticalScroll and self.scroll:GetVerticalScroll() or 0
	local outerTag = self.scrollTag
	self.syncingBar = true
	self.scrollTag = outerTag or "bar sync"   -- anything this moves is BagSmith's, not the game's
	bar:SetMinMaxValues(0, limit)
	if bar.SetValue then bar:SetValue(math.min(now, limit)) end
	self.scrollTag = outerTag
	self.syncingBar = false
end

-- Rule 4: undo a move the game made.
function View:GuardScroll(offset, previous)
	local limit = self:ScrollRange()
	local protect = self.held or (self.frame.IsMouseOver and self.frame:IsMouseOver())
	local target = protect and math.min(self.trustedScroll or previous or 0, limit) or math.min(offset, limit)
	if nearly(offset, target) then return end
	self:SetScrollTagged(target, "guard")
	-- The game can step a jump over a frame or two; check once more, unless
	-- a newer guard or a scroll by the player came in meanwhile.
	self.guardToken = (self.guardToken or 0) + 1
	local token, startedAt = self.guardToken, GetTime()
	C_Timer.After(0, function()
		if token ~= self.guardToken or (self.userScrollAt or -10) >= startedAt then return end
		local now = self.scroll.GetVerticalScroll and self.scroll:GetVerticalScroll() or target
		if not nearly(now, target) and not self.userDragging then
			self:SetScrollTagged(math.min(target, self:ScrollRange()), "guard")
		end
	end)
end

-- The list's canvas (the scroll child) after the window's scale or size
-- changes. The client can keep a stale picture of a scroll frame's child
-- after a scale change and stop drawing it (seen in icon view: a blank list
-- until the view was switched, after changing Scale, and at the bank).
-- Re-attaching the child and nudging its size makes the client lay it out
-- again. That moves a parent of secure item buttons, so never in combat
-- (deferred until combat ends). /bs debug logs what it found.
function View:RefreshCanvas(why)
	if self.sizing then return end
	local sf, child = self.scroll, self.child
	if not (sf and child and sf.SetScrollChild and self.frame:IsShown()) then return end
	ns:SafelyIf(self:CombatLocked(), "canvas" .. self.name, function()   -- (2.3.0-beta5)
		if self.sizing or not self.frame:IsShown() then return end
		-- (2.7.4-beta1) only once the list area has its place: attached again while the list waits for one (a redraw in the
		-- same frame had moved it), the canvas was laid out against nothing. It waits for the next frame, a few at most;
		-- a list that stays without a place is the rescue's (View:EnsureListPlaced), and its size event comes back here.
		if View.ListUnplaced(sf) then
			self.canvasWaits = (self.canvasWaits or 0) + 1
			if self.canvasWaits <= View.CANVAS_WAITS then ns:NextFrame("canvas:" .. self.name, function() self:RefreshCanvas(why) end) end
			return
		end
		self.canvasWaits = 0
		-- (the log line can never stop the fix: it's shielded)
		if ns.db and ns.db.debug then pcall(function()
			local function rect(f)
				local ok, v = pcall(function() return f.IsRectValid and f:IsRectValid() end)
				return (ok and v == false) and "stale" or "ok"
			end
			local function n(v) return math.floor((v or 0) + 0.5) end
			local scale = self.frame.GetScale and self.frame:GetScale() or 1
			ns:Debug("%s canvas (%s): list area %dx%d %s, canvas %dx%d %s, scroll %d of %d, scale %.2f", self.name, why or "?",
				n(sf:GetWidth()), n(sf:GetHeight()), rect(sf), n(child:GetWidth()), n(child:GetHeight()), rect(child),
				n(sf:GetVerticalScroll()), n(self:ScrollRange()), scale)
		end) end
		local keep = sf.GetVerticalScroll and sf:GetVerticalScroll() or 0   -- (1.5.1-beta2) the list stays where it was
		sf:SetScrollChild(child)
		local w, h = child:GetWidth() or 1, child:GetHeight() or 1
		child:SetSize(w, h + 1); child:SetSize(w, h)
		if sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
		local want = math.min(keep, self:ScrollRange())
		if sf.GetVerticalScroll and math.abs((sf:GetVerticalScroll() or 0) - want) > 0.5 then self:SetScrollTagged(want, "canvas") end
		self:ClampScroll(why)
	end)
end

-- (2.7.4-beta1, Shweep: "how do I test this if I have no clue why it happens?") What the bags window did lately, kept as it
-- goes: redraws, the scrollbar coming or going, the window's size, the list left without a place. A few lines in memory,
-- never saved. When the list had to be placed again, the lines that led there are kept (View:KeepTrace): the first time this
-- session, and from then on only a worse time (three tries with nothing changed between), so /bs flicker can show them long
-- after, in one screen to photograph or copy. For the main window only.
View.TRACE_LINES = 26
function View:Trace(fmt, ...)
	if not self.isMain then return end
	local t = self.trace
	if not t then t = { n = 0 }; self.trace = t end
	local ok, text = pcall(string.format, fmt, ...)
	t.n = t.n + 1
	t[(t.n - 1) % View.TRACE_LINES + 1] = { GetTime(), ok and text or fmt }
end
local function traceLines(self)
	local t, out = self.trace, {}
	if not t then return out end
	local first = math.max(1, t.n - View.TRACE_LINES + 1)
	local zero
	for i = first, t.n do
		local e = t[(i - 1) % View.TRACE_LINES + 1]
		if e then zero = zero or e[1]; out[#out + 1] = ("%.2f  %s"):format(e[1] - zero, e[2]) end
	end
	return out
end
-- How things stand: the numbers the scrollbar is decided from, and each frame the list hangs from, with its size or "stale".
function View:TraceState()
	local f, sf, db = self.frame, self.scroll, ns.db or {}
	local out = {}
	local function n(v) return v and tostring(math.floor(v * 10 + 0.5) / 10) or "?" end
	out[#out + 1] = ("Window %sx%s, scale %s, list %s, items %s, frame %s, 1 px %s"):format(n(f:GetWidth()), n(f:GetHeight()), n(db.scale), View.PlaceOf(sf),
		n(self.contentHeight), n(self.lastChrome), self.placeNudge and "off" or "in place")
	out[#out + 1] = ("Scrollbar %s, shown in redraw %s of %s, %s, Auto Width %s, Auto Height %s, max %sx%s"):format(self.barHidden and "off" or "on", tostring(self.barShownGen or "-"),
		tostring(self.layoutGen or "-"), tostring(db.sizeMode), db.autoWidth and "on" or "off", db.autoHeight and "on" or "off", n(db.maxW), n(db.maxH))
	local chain, at = {}, sf
	for _ = 1, 6 do
		if not (at and at.GetPoint) or at == UIParent then break end
		local _, rel = at:GetPoint(1)
		if type(rel) ~= "table" or rel == at or rel == UIParent then break end
		at = rel
		chain[#chain + 1] = (at == self.tools and "toolbar" or at == self.title and "title" or at == self.search and "search" or at == self.bagBar and "bag strip" or at == self.header and "header" or at == f and "window" or "?")
			.. " " .. View.PlaceOf(at) .. ((at.IsShown and not at:IsShown()) and " hidden" or "")
	end
	out[#out + 1] = "Above the list: " .. (#chain > 0 and table.concat(chain, ", ") or "?") .. ". Below: footer " .. View.PlaceOf(self.footer) .. ", tabs " .. View.PlaceOf(self.tabs)
	out[#out + 1] = ("%s, %s, gamepad %s, Travel Mode %s, %s fps"):format(tostring(db.skin), tostring(self:Pref("view")), (ns.Controller and ns.Controller.enabled) and "on" or "off",
		self.travelShown and "on" or "off", GetFramerate and n(GetFramerate()) or "?")
	return out
end
function View:KeepTrace(try)
	if not self.isMain or (self.keptTrace and try < 3) then return end
	local ok, state = pcall(self.TraceState, self)
	self.keptTrace = { try = try, state = ok and state or { tostring(state) }, lines = traceLines(self) }
end
-- /bs flicker: the lines kept when the list lost its place this session, else how things are now; and how often the list was
-- placed again and the scrollbar came or went.
function View:TraceText()
	local kept = self.keptTrace
	local ok, state = pcall(self.TraceState, self)
	local out = { ("BagSmith %s. %s. This session: the list placed again %d times, the scrollbar on or off %d times"):format(tostring(ns.version),
		kept and ("KEPT from when the list lost its place (try " .. kept.try .. ")") or "The list never lost its place; this is now", self.rescuesAll or 0, self.barTurns or 0) }
	for _, l in ipairs(kept and kept.state or (ok and state or { tostring(state) })) do out[#out + 1] = l end
	for _, l in ipairs(kept and kept.lines or traceLines(self)) do out[#out + 1] = l end
	return table.concat(out, "\n")
end

-- (1.6.2-beta4, found with Shweep in game) After a /reload, the bags window could open in Icons view with its list area
-- unplaced: no size or position ("list area 0x0 stale" with /bs debug), so nothing drew and nothing took the pointer,
-- until the window was resized or the view switched. Placing the list area again and laying it out drew it at once when
-- done after the window had drawn; done the frame after opening (beta3) it didn't take. So a little after each opening,
-- while the list area is still unplaced, it's placed again and the list laid out: at most PLACE_CHECKS times an opening,
-- through ns:Safely (after combat when opened in combat). A placed list area costs a look and nothing more.
View.PLACE_CHECKS = { 0.1, 0.3, 0.8, 2 }
View.PLACE_SLOW = 3        -- (2.7.4-beta1) seconds between the tries after the quick ones (View:EnsureListPlaced)
View.CANVAS_WAITS = 10     -- (2.7.4-beta1) frames the canvas waits for the list's place (View:RefreshCanvas)
local function unplaced(sf)
	local ok, invalid = pcall(function() return sf.IsRectValid and not sf:IsRectValid() end)
	return (ok and invalid) or (sf:GetWidth() or 0) < 1
end
View.ListUnplaced = unplaced
function View:ScheduleListPlaced(why)
	if not (self.scroll and C_Timer and C_Timer.After) then return end
	self:Trace("the list's checks start (%s)", why or "?")
	self.placeToken = (self.placeToken or 0) + 1
	self.placeTries = 0
	local token = self.placeToken
	for i, delay in ipairs(View.PLACE_CHECKS) do
		C_Timer.After(delay, function() if self.placeToken == token then self:EnsureListPlaced(i) end end)
	end
end
-- (1.9.0-beta15) a frame's rectangle for the debug line: its size, or "stale" while the client hasn't placed it
local function rectOf(f)
	if not f then return "-" end
	local ok, invalid = pcall(function() return f.IsRectValid and not f:IsRectValid() end)
	if ok and invalid then return "stale" end
	return ("%dx%d"):format(math.floor((f:GetWidth() or 0) + 0.5), math.floor((f:GetHeight() or 0) + 0.5))
end
View.PlaceOf = rectOf
function View:EnsureListPlaced(check)
	local sf = self.scroll
	if not (sf and self.frame:IsShown()) then return end
	if not unplaced(sf) then
		if (self.placeTries or 0) > 0 and not self.placeReported then
			self.placeReported = true
			ns:Debug("%s: list area placed (%dx%d) after %d tr%s", self.name, math.floor((sf:GetWidth() or 0) + 0.5),
				math.floor((sf:GetHeight() or 0) + 0.5), self.placeTries, self.placeTries == 1 and "y" or "ies")
		end
		return
	end
	ns:SafelyIf(self:CombatLocked(), "place" .. self.name, function()   -- (2.3.0-beta5)
		if not (self.frame:IsShown() and unplaced(sf)) then return end
		-- (2.7.4-beta1, Shweep, 22 Dec: "sometimes when I open the bag there's a ton of flickering", "it never stops tho";
		-- his video: the items drawn for two or three frames, gone for two or three, for as long as the bags were open, and the
		-- window a scrollbar's lane wider each time they were gone) A rescue was two moves (1 px off, and back on the next
		-- frame) and three redraws, and it could go round for ever: its redraws counted as real changes (View:Refresh), so
		-- 2.2.1's rule that a bar just shown stays until something changes never held; the bar came and went, with Auto
		-- Width each time resized the window, a resize starts these checks over (View:ApplySize), and the move back left the
		-- list without a place again for the next check. Now a rescue is one move, 1 px off or back from the last one's
		-- (a real change every time), left where it is and not counted in the window's chrome, and one redraw that is no
		-- real change; and after as many tries as there are checks with nothing changed since, one every PLACE_SLOW
		-- seconds: never a flicker, and never given up on while the bags are open.
		if self.rescueGen ~= self.layoutGen then self.rescueGen, self.rescues = self.layoutGen, 0 end
		local now = GetTime()
		if self.rescues >= #View.PLACE_CHECKS then
			local wait = View.PLACE_SLOW - (now - (self.rescueAt or 0))
			if wait > 0.01 then self:TryPlaceLater(wait); return end
		end
		self.rescues, self.rescueAt = self.rescues + 1, now
		self.placeTries = (self.placeTries or 0) + 1
		self.placeReported = false
		ns:Debug("%s: list area unplaced (check %s): placing it again (header %s, footer %s, tabs %s)", self.name, tostring(check or "?"),
			rectOf(self.header), rectOf(self.footer), rectOf(self.tabs))
		self:Trace("NO PLACE for the list (check %s, try %d): placed again; above %s, footer %s", tostring(check or "?"), self.rescues, rectOf((self:HeaderTopLeft())), rectOf(self.footer))
		self.rescuesAll = (self.rescuesAll or 0) + 1
		if self.rescues == 1 or self.rescues == 3 then self:KeepTrace(self.rescues) end
		-- (1.9.0-beta15, Shweep's /bs debug logs: in Classic the list stayed "0x0 stale" through all four checks) Placing
		-- it again in the very same spot is no change to the client, so it never placed it. What it hangs from is
		-- anchored again too, and the list goes 1 px off: a real change, every time.
		-- (Modern had been rescued by an accident since beta8: the footer's first layout re-anchors the tabs it hangs from.)
		-- (2.5.0-beta21, Shweep's log on beta20: "header stale" and the list still "0x0 stale" after it) A header left
		-- unplaced is nudged the same way, or placing it again in the same spot changes nothing. (2.7.4-beta1) Only a header
		-- that shows: in Icons view it is hidden, never placed by the client, and nothing hangs from it.
		self.placeNudge = (not self.placeNudge) and 1 or nil
		if self.header and self.PlaceHeader then
			self.headerNudge = (self.header:IsShown() and unplaced(self.header) and not self.headerNudge) and 1 or nil
			self:PlaceHeader()
		end
		if self.footer and self.LayoutFooter then self.footerKey = nil; self:LayoutFooter() end
		self:PlaceScroll()
		ns:Guard("Refresh " .. (self.name or "window"), self.Refresh, self, true, "placed")
		if self.rescues >= #View.PLACE_CHECKS then self:TryPlaceLater(View.PLACE_SLOW) end
	end)
end
-- (2.7.4-beta1) One more look at the list's place, after the quick checks: one timer at a time, and none for a window that
-- has closed since (each opening starts its own checks).
function View:TryPlaceLater(delay)
	if self.placeLater or not (C_Timer and C_Timer.After) then return end
	self.placeLater = true
	C_Timer.After(delay, function() self.placeLater = nil; self:EnsureListPlaced("later") end)
end

function View:ClampScroll(why)
	local sf = self.scroll
	if not (sf and sf.GetVerticalScroll) then return end
	local limit = self:ScrollRange()
	if self.trustedScroll and self.trustedScroll > limit then self.trustedScroll = limit end
	local now = sf:GetVerticalScroll() or 0
	if now > limit + 0.5 then
		ns:Debug("%s: scroll clamped %d -> %d (%s)", self.name, now, limit, why or "?")
		self:SetScrollTagged(limit, "limit")
	end
	if not self.syncingBar then self:SyncScrollBar() end
end

-- Called once per move, from the scroll frame's OnVerticalScroll.
function View:OnScrollMoved(offset)
	local previous = self.lastScroll
	local recentInput = self.userDragging or (GetTime() - (self.userScrollAt or -10)) < 0.3
		-- (2.5.0-beta5) the right stick scrolling it with a controller: the player's own move, as a wheel turn
		or (ns.Controller and ns.Controller.StickScrolling and ns.Controller:StickScrolling(self))
	local source = self.scrollTag or (recentInput and "you") or "unknown"
	if not nearly(offset, previous or 0) then
		ns:Debug("%s scrolled %d -> %d (by %s)", self.name, previous or 0, offset, source)
	end
	self.lastScroll = offset

	if source == "unknown" then
		self:GuardScroll(offset, previous)          -- rule 4 (also enforces rule 1)
		return
	end
	local limit = self:ScrollRange()
	if offset > limit + 0.5 and source ~= "limit" then
		self:SetScrollTagged(limit, "limit")        -- rule 1
		return
	end
	if source ~= "guard" then self.trustedScroll = offset end   -- rule 4: trusted positions
	if not self.syncingBar then self:SyncScrollBar() end
end

-- (1.7.5-beta1) Pixels per wheel notch, from the last layout (before one, two rows at the default row height).
function View:WheelStep()
	return self.wheelStep or ((ns.db and ns.db.rowHeight or 20) * ns.WHEEL_ROWS)
end

-- Wraps one of our frames' handlers so the player's stamp is set before the handler moves the list.
function View:StampInputFirst(frame, script)
	if not (frame and frame.GetScript and frame.SetScript) then return end
	local orig = frame:GetScript(script)
	frame:SetScript(script, function(f, ...) self.userScrollAt = GetTime(); if orig then return orig(f, ...) end end)
end
-- Hooks the scroll frame once, when the view is built.
function View:SetupScroll(scroll, child)
	self.scroll, self.child = scroll, child
	-- The player's wheel and the scrollbar's buttons move the list inside the game's own handler, and the
	-- resulting OnVerticalScroll reaches OnScrollMoved before any post-hook runs; a post-hook stamp therefore
	-- came too late, the move looked like the game's, and rule 4 undid it (1.0.1). The stamp is set first,
	-- by wrapping those handlers on these frames of ours, then the original handler runs.
	-- (1.7.5-beta1) The wheel's own step: two rows of the list or one row of icons a notch (the view's last layout
	-- sets it), never past the end of the list (rule 1). The template's half a page skipped whole sections.
	ns.WheelStep(scroll, function() return self:WheelStep() end, function() return self:ScrollRange() end)
	self:StampInputFirst(scroll, "OnMouseWheel")
	local sb = scroll.ScrollBar
	if sb then
		sb:HookScript("OnMouseDown", function() self.userScrollAt = GetTime(); self.userDragging = true end)
		sb:HookScript("OnMouseUp", function() self.userDragging = false; self.userScrollAt = GetTime() end)
		for _, key in ipairs({ "Back", "Forward", "ScrollUpButton", "ScrollDownButton" }) do
			local btn = sb[key] or _G[(sb:GetName() or "") .. key]
			if btn then self:StampInputFirst(btn, "OnClick") end
		end
	end
	-- Rule 1 when the list area changes size (the window grows, Travel Mode
	-- switches off at the bank): never left scrolled past the end, and the
	-- trusted position shrinks with it so no guard puts it back.
	scroll:HookScript("OnSizeChanged", function()
		self:ClampScroll("resize")
		-- and the canvas, once the client has finished this layout pass
		ns:NextFrame("canvas:" .. self.name, function() self:RefreshCanvas("resize") end)
	end)
	scroll:HookScript("OnVerticalScroll", function(sf, offset)
		self:OnScrollMoved(offset or (sf.GetVerticalScroll and sf:GetVerticalScroll()) or 0)
		if ns.Buttons and ns.Buttons.WakeModernBorders then ns.Buttons:WakeModernBorders() end
	end)
	-- The template resets the bar's range whenever the game's range changes.
	-- (2.3.0-beta7) and shows the bar whenever there's anything to scroll: put away, it goes back away (View:ShowBar)
	scroll:HookScript("OnScrollRangeChanged", function() self:SyncScrollBar(); self:KeepBarAway() end)
end
-- The bar put away (View:ShowBar) and the template just showed it: away again, before it is ever drawn. Whether it is
-- needed now is the next redraw's to decide (View:UpdateBarSpace), with the list's lane.
function View:KeepBarAway()
	local bar = self.scroll and self.scroll.ScrollBar
	if bar and self.barOn == false and bar:IsShown() then bar:Hide() end
end

-- Rule 5: after a rebuild, back to the trusted position (clamped to the
-- new limit), now and again on the next frame.
function View:RestoreScroll(savedScroll, height, visible)
	local sf = self.scroll
	if not sf.SetVerticalScroll then return end
	if sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
	local want = math.min(savedScroll, self:ScrollRange())
	local now = sf.GetVerticalScroll and sf:GetVerticalScroll() or 0
	if not nearly(now, want) then self:SetScrollTagged(want, self.refreshTag or "restore") end
	if savedScroll ~= want then
		ns:Debug("%s: scroll clamped %d -> %d (list height %d, visible %d)", self.name, savedScroll, want, height, visible)
	end
	-- Only the newest rebuild's second restore may run, never while rows are
	-- holding, and never after the player has scrolled.
	self.restoreToken = (self.restoreToken or 0) + 1
	local token, startedAt = self.restoreToken, GetTime()
	C_Timer.After(0, function()
		if token ~= self.restoreToken or self.held then return end
		if (self.userScrollAt or -10) >= startedAt or self.userDragging then return end
		local target = math.min(savedScroll, self:ScrollRange())
		if sf.GetVerticalScroll and not nearly(sf:GetVerticalScroll(), target) then
			self:SetScrollTagged(target, "restore (next frame)")
		end
	end)
end

-- Finish the release layout before repairing the scroll canvas.
function View:FinishResizeLayout()
	if self.sizing or not self.frame:IsShown() then return end
	ns:SafelyIf(self:CombatLocked(), "resizefinish:" .. self.name, function()   -- (2.3.0-beta5)
		if self.sizing or not self.frame:IsShown() then return end
		self:PlaceScroll()
		local ok = ns:Guard("Resize " .. self.name, self.Refresh, self, true)
		if not ok then return end
		self:RefreshCanvas("resize end")
		self:ScheduleListPlaced("resized by hand")
	end)
end

-- Keep scroll-content textures from snapping independently during Modern resizing.
local contentSnapping = setmetatable({}, { __mode = "k" })
local function restoreContentSnapping()
	for texture, original in pairs(contentSnapping) do
		texture:SetSnapToPixelGrid(original.snap)
		texture:SetTexelSnappingBias(original.bias)
		contentSnapping[texture] = nil
	end
end
local function smoothContentTextures(frame)
	-- (2.4.0-beta2, a tester's frame drop on each looted item in Modern, much less in Classic, where this doesn't run) A
	-- hidden frame and what it holds wait for the redraw that shows them: the content keeps a pool of hidden buttons
	-- (in their bags, 510 of the 602 frames this walked), and walking them all on every redraw was most of the cost.
	if frame.IsShown and not frame:IsShown() then return end
	if frame.GetRegions then
		for _, texture in ipairs({ frame:GetRegions() }) do
			if texture.SetSnapToPixelGrid and texture.SetTexelSnappingBias
				and texture.IsSnappingToPixelGrid and texture.GetTexelSnappingBias then
				local snap, bias = texture:IsSnappingToPixelGrid(), texture:GetTexelSnappingBias()
				if not contentSnapping[texture] then contentSnapping[texture] = { snap = snap, bias = bias } end
				if snap then texture:SetSnapToPixelGrid(false) end
				if bias ~= 0 then texture:SetTexelSnappingBias(0) end
			end
		end
	end
	if frame.GetChildren then
		for _, child in ipairs({ frame:GetChildren() }) do smoothContentTextures(child) end
	end
end
ns:OnSignal("VIEW_LAYOUT", function(view)
	if not ns.db or ns.db.skin == "classic" then restoreContentSnapping(); return end
	if ns.Buttons and ns.Buttons.WakeModernBorders then ns.Buttons:WakeModernBorders(ns.Buttons.LAYOUT_SETTLE) end   -- (1.7.3) icons moved; (2.4.0-beta2) a few frames
	if view.child then smoothContentTextures(view.child) end
end)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if (key == nil or key == "skin") and ns.db and ns.db.skin == "classic" then restoreContentSnapping() end
end)
