-- A layout model for the mock (2.0.0-beta30): GetTop, GetBottom, GetLeft, GetRight, GetWidth, GetHeight and
-- IsRectValid answer from the anchors and sizes the addon set, as the game does once it has laid a frame out. The mock
-- alone has no layout (its GetTop is a constant), so a measure taken from where frames stand could not be tested.
--
-- G.mode:
--   "fresh"    every read resolves the current anchors at once
--   "deferred" the game's way: a region whose own anchors or size changed since the last layout pass, or anything
--              anchored through one, reads nothing (IsRectValid false) until the next pass. A pass runs at each frame's
--              end, before M.runTimers runs the queued timers (C_Timer.After(0), ns:NextFrame); a frame whose size the
--              pass changed gets its OnSizeChanged then. (The code itself relies on this: ViewList.lua's View:RowWidth.)
--   "staleok"  (2.3.1-beta2) as stale, but IsRectValid says yes for anything laid out once: a client that answers the
--              last layout's sizes and calls them ready. Forever's, by Shweep's numbers on 2.3.1-beta1: Travel Mode
--              turned off, the redraw read the list area as it was (the window's chrome 104 where it was 158).
--   "stale"    as deferred, but such a region reads where it stood at the last pass (IsRectValid false all the same):
--              the other answer a client may give, so a measure must ask IsRectValid, not only look for nothing
-- Install with G.install(M) right after require("mock"), before the addon loads. Written first as a probe (Shweep's
-- report on beta29: the window too short with the tabs Inside, after shrinking it).
-- (2.0.0-beta38) G.W, G.H: the screen's size in UIParent's units (1920 by 1080 unless a test sets another with G.screen)
local G = { mode = "fresh", gen = 0, W = 1920, H = 1080 }
local regions = setmetatable({}, { __mode = "k" })
local cache = setmetatable({}, { __mode = "k" })
local laid = setmetatable({}, { __mode = "k" })
local touched = setmetatable({}, { __mode = "k" })   -- re-anchored or resized since the last pass

local function bump(r) G.gen = G.gen + 1; touched[r] = true end
-- (2.5.0-beta14) a frame's true parent (mock.lua's M.parentOf), not BagSmith's own data kept in .parent
local function parentOf(r)
	if r.mockParent ~= nil then return r.mockParent end
	local p = r.parent
	if type(p) == "table" then return p end
	return r.parentFrame
end

local function norm(r, p)
	local point, a2, a3, a4, a5 = p[1], p[2], p[3], p[4], p[5]
	local rel, relP, x, y
	if type(a2) == "number" then rel, relP, x, y = nil, point, a2, a3 or 0
	elseif a2 == nil then
		if type(a3) == "string" then relP, x, y = a3, a4 or 0, a5 or 0
		elseif type(a3) == "number" then relP, x, y = point, a3, a4 or 0
		else relP, x, y = point, 0, 0 end
	else
		rel = (type(a2) == "string") and _G[a2] or a2
		if type(a3) == "string" then relP, x, y = a3, a4 or 0, a5 or 0
		elseif type(a3) == "number" then relP, x, y = point, a3, a4 or 0
		else relP, x, y = point, 0, 0 end
	end
	rel = rel or parentOf(r) or _G.UIParent
	return point, rel, relP, x, y
end

local function ownW(r)
	if r.isFS then return r.width or (#tostring(r.text or "") * 6) end
	return r.w or 0
end
local function ownH(r)
	if r.isFS then return r.h or 14 end
	return r.h or 0
end

local resolve
local visiting = {}
resolve = function(r)
	if r == _G.UIParent then return 0, 0, G.W, G.H end
	local c = cache[r]
	if c and c.gen == G.gen then return c[1], c[2], c[3], c[4] end
	if visiting[r] then return nil end
	local pts = r.points
	-- (2.5.0-beta14) a scroll frame's child with no anchors of its own: at the scroll frame's top left, moved up by the
	-- scroll (the client places it so)
	if (not pts or #pts == 0) and r.scrollOf and r.scrollOf.child == r then
		pts = { { "TOPLEFT", r.scrollOf, "TOPLEFT", 0, r.scrollOf.verticalScroll or 0 } }
	end
	if not pts or #pts == 0 then cache[r] = { gen = G.gen }; return nil end
	visiting[r] = true
	local left, right, cx, top, bottom, cy
	local ok = true
	for _, p in ipairs(pts) do
		local point, rel, relP, x, y = norm(r, p)
		local L, B, R, T = resolve(rel)
		if not L then ok = false; break end
		local ax = relP:find("LEFT") and L or relP:find("RIGHT") and R or (L + R) / 2
		local ay = relP:find("TOP") and T or relP:find("BOTTOM") and B or (B + T) / 2
		ax, ay = ax + (x or 0), ay + (y or 0)
		if point:find("LEFT") then left = ax elseif point:find("RIGHT") then right = ax else cx = ax end
		if point:find("TOP") then top = ay elseif point:find("BOTTOM") then bottom = ay else cy = ay end
	end
	visiting[r] = nil
	if not ok then cache[r] = { gen = G.gen }; return nil end
	local w, h = ownW(r), ownH(r)
	local L, R, B, T
	if left and right then L, R = left, right elseif left then L, R = left, left + w elseif right then L, R = right - w, right
	elseif cx then L, R = cx - w / 2, cx + w / 2 end
	if top and bottom then T, B = top, bottom elseif top then T, B = top, top - h elseif bottom then B, T = bottom, bottom + h
	elseif cy then B, T = cy - h / 2, cy + h / 2 end
	if not (L and B) then cache[r] = { gen = G.gen }; return nil end
	cache[r] = { gen = G.gen, L, B, R, T }
	return L, B, R, T
end
G.resolve = resolve

-- a region's own placement: its anchors and its size (the client only re-lays out a region whose placement changed;
-- placing it again in the very same spot is no change)
local function spec(r)
	local t = {}
	for _, p in ipairs(r.points or {}) do
		local point, rel, relP, x, y = norm(r, p)
		t[#t + 1] = point .. ":" .. tostring(rel) .. ":" .. relP .. ":" .. tostring(x) .. ":" .. tostring(y)
	end
	t[#t + 1] = tostring(ownW(r)) .. "x" .. tostring(ownH(r))
	return table.concat(t, ";")
end
local specs = setmetatable({}, { __mode = "k" })
-- (2.3.0-beta3, for speed) a region's placement can only have changed if it was re-anchored or resized since the last
-- pass (bump marks it touched), or it is text, whose width follows what it says: only those are compared again. The
-- answer is the same as comparing every region every time, without building thousands of strings a frame.
local fsW = setmetatable({}, { __mode = "k" })   -- text: its own size when its placement was last taken
local fsH = setmetatable({}, { __mode = "k" })
local function ownChanged(r)
	if specs[r] == nil then return true end
	if not touched[r] then
		if not r.isFS then return false end
		if ownW(r) == fsW[r] and ownH(r) == fsH[r] then return false end
	end
	return specs[r] ~= spec(r)
end
local function takeSpec(r)
	specs[r] = spec(r)
	if r.isFS then fsW[r], fsH[r] = ownW(r), ownH(r) end
end
-- does r's rectangle wait for the next pass: its own placement changed since the last one, or that of a region it is
-- anchored to (through any chain)
local function dirty(r, seen)
	if r == _G.UIParent then return false end
	if ownChanged(r) then return true end
	seen = seen or {}
	if seen[r] then return false end
	seen[r] = true
	for _, p in ipairs(r.points or {}) do
		local _, rel = norm(r, p)
		if dirty(rel, seen) then return true end
	end
	return false
end
G.dirty = dirty

local function rect(r)
	if G.mode == "fresh" then return resolve(r) end
	if r == _G.UIParent then return 0, 0, G.W, G.H end
	if dirty(r) then
		local l = (G.mode == "stale" or G.mode == "staleok") and laid[r]
		if l then return l[1], l[2], l[3], l[4] end
		return nil
	end
	local l = laid[r]
	if l then return l[1], l[2], l[3], l[4] end
	return nil
end
G.rect = rect

-- The client's layout pass at a frame's end: every region placed from its anchors; a frame whose size changed since the
-- last pass gets its OnSizeChanged (G.sizeEvents, on by default), after all are placed.
G.sizeEvents = true
-- (2.3.0-beta3, for speed) nothing re-anchored or resized since the last pass (G.gen still where that pass left it):
-- every rectangle resolves as it did (resolve's answers are kept by G.gen), so no region moves and none changes size;
-- only text can have changed its own size (its width follows what it says), and a region new since then needs its
-- placement taken. The same result as the whole pass, without visiting the thousands of regions that didn't change.
local passGen
-- (2.3.0-beta7, Shweep: "swapping into and out of travel mode sometimes the [scroll] bar briefly shows behind the
-- window") The game's scroll template, UIPanelScrollFrameTemplate: when a scroll frame's range changes at layout (its
-- child taller or shorter than it, or it resized), it gets OnScrollRangeChanged, and the template's own handler
-- (ScrollFrame_OnScrollRangeChanged) shows its bar whenever there is anything to scroll, hiding it at nothing only with
-- scrollBarHideable. A list that had put its bar away sees it back until something hides it again. The addon's hooks
-- run after the template's handler, in the same call. On unless a test turns it off (G.scrollRanges).
G.scrollRanges = true
local scrolls = setmetatable({}, { __mode = "k" })
local ranges = setmetatable({}, { __mode = "k" })
local function templateRange(self, _, yrange)
	local bar = self.ScrollBar
	if not bar then return end
	yrange = math.floor(yrange or 0)
	if bar.SetMinMaxValues then bar:SetMinMaxValues(0, yrange) end
	if yrange == 0 then
		if self.scrollBarHideable then bar:Hide() end
	else
		bar:Show()
	end
end
G.templateRange = templateRange
local fresh = setmetatable({}, { __mode = "k" })   -- regions made since the last pass
local texts = setmetatable({}, { __mode = "k" })
function G.pass()
	if passGen == G.gen then
		for r in pairs(fresh) do
			local L, B, R, T = resolve(r)
			laid[r] = L and { L, B, R, T } or nil
			takeSpec(r)
			fresh[r] = nil
		end
		for r in pairs(texts) do if ownW(r) ~= fsW[r] or ownH(r) ~= fsH[r] then takeSpec(r) end end
		return
	end
	passGen = G.gen
	for r in pairs(fresh) do fresh[r] = nil end
	local changed = {}
	for r in pairs(regions) do
		local L, B, R, T = resolve(r)
		local old = laid[r]
		if not L then laid[r] = nil
		elseif not (old and old[1] == L and old[2] == B and old[3] == R and old[4] == T) then laid[r] = { L, B, R, T } end
		if specs[r] == nil or touched[r] or (r.isFS and (ownW(r) ~= fsW[r] or ownH(r) ~= fsH[r])) then takeSpec(r) end
		if G.sizeEvents and L and not r.isTex and r.scripts and r.scripts.OnSizeChanged then
			local w, h = R - L, T - B
			if old and (math.abs((old[3] - old[1]) - w) > 0.01 or math.abs((old[4] - old[2]) - h) > 0.01) then changed[#changed + 1] = { r, w, h } end
		end
	end
	for r in pairs(touched) do touched[r] = nil end
	G.sizeLog = G.sizeLog or {}
	for _, c in ipairs(changed) do
		G.sizeLog[#G.sizeLog + 1] = c[1]
		local fn = c[1].scripts.OnSizeChanged
		if fn then fn(c[1], c[2], c[3]) end
	end
	-- (2.3.0-beta7) the scroll template's range check, after every frame is placed (G.scrollRanges)
	if G.scrollRanges then
		for sf in pairs(scrolls) do
			local L, B, R, T = resolve(sf)
			local c = sf.child
			if L and c then
				local y = math.max(0, math.floor((c:GetHeight() or 0) - (T - B)))
				if ranges[sf] ~= y then
					ranges[sf] = y
					local fn = sf.scripts and sf.scripts.OnScrollRangeChanged
					if fn then fn(sf, 0, y) end
				end
			end
		end
	end
end

local function addMethods(r)
	if G.inFS then return end
	regions[r] = true
	fresh[r] = true
	if r.isFS then texts[r] = true end
	local sp, cap, ss, sw, sh, spar = r.SetPoint, r.ClearAllPoints, r.SetSize, r.SetWidth, r.SetHeight, r.SetParent
	r.SetPoint = function(self, ...) bump(self); self.points = self.points or {}; return sp(self, ...) end
	r.ClearAllPoints = function(self, ...) bump(self); return cap(self, ...) end
	r.SetAllPoints = function(self, rel)
		bump(self); cap(self)
		rel = rel or parentOf(self)
		sp(self, "TOPLEFT", rel, "TOPLEFT", 0, 0); sp(self, "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0)
	end
	r.SetSize = function(self, w, h, ...) bump(self); if self.isTex then self.w, self.h = w, h end return ss(self, w, h, ...) end
	r.SetWidth = function(self, w, ...) bump(self); if self.isTex and not self.isFS then self.w = w end return sw(self, w, ...) end
	r.SetHeight = function(self, h, ...) bump(self); if self.isTex then self.h = h end return sh(self, h, ...) end
	if spar then r.SetParent = function(self, ...) bump(self); return spar(self, ...) end end
	local mockW, mockH = r.GetWidth, r.GetHeight
	r.GetLeft = function(self) local L = rect(self); return L end
	r.GetBottom = function(self) local _, B = rect(self); return B end
	r.GetRight = function(self) local _, _, R = rect(self); return R end
	r.GetTop = function(self) local _, _, _, T = rect(self); return T end
	r.GetCenter = function(self) local L, B, R, T = rect(self); if not L then return nil end return (L + R) / 2, (B + T) / 2 end
	r.GetRect = function(self) local L, B, R, T = rect(self); if not L then return nil end return L, B, R - L, T - B end
	r.IsRectValid = function(self)
		if G.mode == "fresh" then return resolve(self) ~= nil end
		if G.mode == "staleok" then return self == _G.UIParent or laid[self] ~= nil end
		return self == _G.UIParent or (not dirty(self) and laid[self] ~= nil)
	end
	-- a size the region was given reads at once; a size its anchors give it reads from its rectangle
	r.GetWidth = function(self)
		local L, _, R = rect(self)
		if L then return R - L end
		if self.isFS then return mockW(self) end
		return self.w or 0
	end
	r.GetHeight = function(self)
		local _, B, _, T = rect(self)
		if B then return T - B end
		if self.isFS then return mockH(self) end
		return self.h or 0
	end
	r.GetSize = function(self) return self:GetWidth(), self:GetHeight() end
end
G.addMethods = addMethods

function G.install(M)
	local create = _G.CreateFrame
	_G.CreateFrame = function(...)
		local f = create(...)
		addMethods(f)
		local kind, _, _, template = ...
		if kind == "ScrollFrame" then
			-- (2.5.0-beta14) its child is placed by it (resolve), and moves with its scroll
			local ssc, svs = f.SetScrollChild, f.SetVerticalScroll
			f.SetScrollChild = function(self, c, ...) if c then c.scrollOf = self; bump(c) end return ssc(self, c, ...) end
			f.SetVerticalScroll = function(self, v, ...) local r = svs(self, v, ...); if self.child then bump(self.child) end return r end
			f.GetScrollChild = f.GetScrollChild or function(self) return self.child end
		end
		if kind == "ScrollFrame" and template and tostring(template):find("UIPanelScrollFrameTemplate", 1, true) then
			scrolls[f] = true
			f:SetScript("OnScrollRangeChanged", templateRange)
		end
		return f
	end
	local tex, fs = M.tex, M.fs
	M.tex = function(...) local t = tex(...); t.isTex = true; addMethods(t); return t end
	M.fs = function(...) G.inFS = true; local ok, s = pcall(fs, ...); G.inFS = false; if not ok then error(s, 0) end s.isTex = true; s.isFS = true; addMethods(s); return s end
	local run = M.runTimers
	M.runTimers = function(...) G.pass(); return run(...) end
	-- UIParent and the frames the mock made before the addon
	for _, f in ipairs(M.frames) do addMethods(f) end
	_G.UIParent.GetWidth = function() return G.W end
	_G.UIParent.GetHeight = function() return G.H end
end
-- (2.0.0-beta38) another screen size, from the next read on
function G.screen(w, h) G.W, G.H = w, h; G.gen = G.gen + 1 end

-- a region's rectangle relative to the window's bottom-left, as a string (fresh, whatever the mode)
function G.rel(r, frame)
	local L, B, R, T = resolve(r)
	local fL, fB = resolve(frame)
	if not (L and fL) then return "nil" end
	return ("%d,%d %dx%d"):format(math.floor(L - fL + 0.5), math.floor(B - fB + 0.5), math.floor(R - L + 0.5), math.floor(T - B + 0.5))
end

return G
