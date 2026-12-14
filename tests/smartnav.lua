-- A model of the game's SmartNavigation, as its own code has it (Blizzard_GamepadSmartNavigation 1.60.1):
--   which frames are stops (Utility.FindButtons, SmartNavigation_CanFocusFrame): Buttons and EditBoxes, and any frame
--   with an OnMouseUp or OnMouseDown script, that has a size and isn't an ignored container; inside scroll frames,
--   only while their middle is in view (IsButtonValid);
--   ignored frames and their children (SmartNavigation_IsFrameIgnored, propagating unless DontPropagate);
--   a move: a jump override first (true: stay; a valid frame: go there), else the nearest valid stop whose middle is
--   within 45 degrees of the way pressed, middle to middle (GetButtonInfoInDirection, DEFAULT_DIRECTION_BUFFER).
-- Needs tests/layout.lua installed (rectangles) and tests/controller.lua (pad.links: the overrides BagSmith set).
-- (2.5.0-beta14) Written first as the navigation audit's tool on beta13 (Shweep after a tester's report: "Can we look
-- across the entire addon so we stop fixing this one at a time"), then kept here for the sets:
--   local N = dofile("tests/smartnav.lua")(M, G, pad)
--   N.move(stops, b, dir)   where one press goes: a frame, "stay", or nil
--   N.audit(panel, start)   every stop reachable from start; N.problems(r) the presses that go wrong; N.report(...)
return function(M, G, pad)
	local N = {}
	local DIRS = { up = { 0, 1 }, down = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }
	N.DIRS = DIRS
	local OPP = { up = "down", down = "up", left = "right", right = "left" }
	N.OPP = OPP
	local function parentOf(f) return f.GetParent and f:GetParent() or M.parentOf(f) end
	function N.ignored(f)
		while f do
			if f.smartNavigationIgnored == true or f.smartNavigationIgnoredDontPropagate == true then return true end
			local p = parentOf(f)
			if p and p.smartNavigationIgnoredDontPropagate == true then return false end
			f = p
		end
		return false
	end
	local BUTTONS = { Button = true, CheckButton = true, EditBox = true, ItemButton = true }
	function N.canFocus(f)
		local t = f.GetObjectType and f:GetObjectType() or "Frame"
		local isButton = BUTTONS[t] or false
		if not isButton then isButton = f.scripts and (f.scripts.OnMouseUp ~= nil or f.scripts.OnMouseDown ~= nil) or false end
		return isButton and not f.smartNavigationIgnoredContainerFrame
	end
	-- every stop of a panel: { b = frame, scroll = scroll frame or nil }
	function N.stops(panel, extra)
		local out = {}
		local function walk(f, sf)
			if f ~= panel and N.canFocus(f) then out[#out + 1] = { b = f, scroll = sf } end
			local isScroll = f.kind == "ScrollFrame"
			for _, c in ipairs(f.children or {}) do walk(c, isScroll and f or sf) end
		end
		walk(panel, nil)
		for _, p in ipairs(extra or {}) do walk(p, nil) end
		return out
	end
	local function mid(b)
		local L, B, W, H = b:GetRect()
		if not (L and W and H) or W <= 0 or H <= 0 then return nil end
		return L + W / 2, B + H / 2
	end
	N.mid = mid
	function N.valid(s)
		local b = s.b
		if N.ignored(b) or not b:IsVisible() then return false end
		local x, y = mid(b)
		if not x then return false end
		if s.scroll then
			local L, B, W, H = s.scroll:GetRect()
			if not L then return false end
			if not (x > L and x < L + W and y > B and y < B + H) then return false end
		end
		return true, x, y
	end
	-- where a press goes from b: the frame, "stay" (an override that holds it), or nil (nothing: it stays too)
	function N.move(panelStops, b, dir)
		local o = pad.links[b] and pad.links[b][dir]
		-- (2.5.0-beta25) a way round (C:WrapLink) has no effect of its own: its answer, as the game would have it
		if pad.isWrap and pad.isWrap(o) then o = o() end
		-- (a link may be a function the game calls when the press is made: SmartNavigation_GetNavigationOverrideFrame;
		-- N.move only peeks unless opts.call: the press's own effect, a scroll, is a press's, not an audit's)
		if type(o) == "function" then
			if not N.callFunctions then return "function", "override" end
			o = o()
		end
		if o == true then return "stay", "override" end
		-- (2.5.0-beta34) as the game's Navigate has it: IsButtonValid(navOverride), with no scroll frame, so a button that
		-- is shown and laid out counts wherever it is, scrolled out of sight inside a scroll area too (this model asked
		-- that it be in view, and a link to a button scrolled away fell to the guess here while the game followed it)
		if o and not N.ignored(o) and o.IsVisible and o:IsVisible() and mid(o) then return o, "override" end
		local bx, by = mid(b)
		if not bx then return nil end
		local d = DIRS[dir]
		local best, bd
		for _, s in ipairs(panelStops) do
			if s.b ~= b then
				local ok, x, y = N.valid(s)
				if ok then
					local dx, dy = x - bx, y - by
					local len = math.sqrt(dx * dx + dy * dy)
					if len > 0 then
						local cos = (dx * d[1] + dy * d[2]) / len
						if cos > 1 then cos = 1 elseif cos < -1 then cos = -1 end
						local ang = math.acos(cos)
						if ang <= math.rad(45) + 1e-9 and (not bd or len < bd) then best, bd = s.b, len end
					end
				end
			end
		end
		return best, "guess"
	end
	-- a frame's short name for a report
	function N.name(b)
		if not b then return "nothing" end
		if b == "stay" then return "stays" end
		if b == "function" then return "decided when pressed" end
		local n = b.GetName and b:GetName()
		if type(n) == "string" then return n end
		local function txt(x) local t = type(x) == "table" and x.GetText and x:GetText(); return (type(t) == "string" and t ~= "") and t or nil end
		local t = txt(b.label) or txt(b.text) or txt(b.name) or txt(b) or b.kbId or b.navName
		if b.rec then t = "item " .. tostring(b.rec.name or (b.rec.empty and "empty slot") or "?") end
		if not t and b.laneId then t = "section " .. tostring(b.laneId) end
		if not t and b.sheet then t = "tab " .. tostring(b.sheet) end
		local kind = b.GetObjectType and b:GetObjectType() or "?"
		local x, y = mid(b)
		return ("%s%s @%s"):format(kind, t and (" '" .. tostring(t) .. "'") or "", x and ("%d,%d"):format(x, y) or "?")
	end
	-- reachability from a start: every valid stop, the ones reached, the moves that go nowhere useful
	function N.audit(panel, start, opts)
		opts = opts or {}
		local all = N.stops(panel, opts.extra)
		local valid = {}
		for _, s in ipairs(all) do if N.valid(s) then valid[#valid + 1] = s end end
		if not start then
			-- the game's FindTopLeftButton: the leftmost of the top row, near enough
			local best, bx, by
			for _, s in ipairs(valid) do
				local x, y = mid(s.b)
				if not best or y > by + 1 or (math.abs(y - by) <= 1 and x < bx) then best, bx, by = s.b, x, y end
			end
			start = best
		end
		local seen, queue, edges = {}, {}, {}
		if start then seen[start] = true; queue[1] = start end
		local i = 1
		while queue[i] do
			local b = queue[i]; i = i + 1
			for dir in pairs(DIRS) do
				local to, how = N.move(all, b, dir)
				edges[#edges + 1] = { from = b, dir = dir, to = to, how = how }
				if to and to ~= "stay" and to ~= "function" and not seen[to] then seen[to] = true; queue[#queue + 1] = to end
			end
		end
		local missed = {}
		for _, s in ipairs(valid) do if not seen[s.b] then missed[#missed + 1] = s.b end end
		return { start = start, valid = valid, seen = seen, missed = missed, edges = edges, all = all }
	end
	-- the trouble a panel's moves have, from its audit: { kind, from, dir, to, beyond }, where kind is
	--   "dead": the press goes nowhere (or is held) though a stop lies that way (within 80 degrees);
	--   "back": the press lands on a stop that is not that way at all (more than 90 degrees off), though one is;
	--   "offline": a sideways press leaves the row (or an up/down press the column) though a stop on the same line
	--   lies that way. Stops filtered by keep(b) when given (e.g. only those of one window).
	function N.problems(r, keep)
		local out = {}
		local valid = {}
		for _, s in ipairs(r.valid) do if not keep or keep(s.b) then valid[#valid + 1] = s end end
		for _, s in ipairs(valid) do
			local b = s.b
			local bx, by = mid(b)
			local _, _, bw, bh = b:GetRect()
			for dir, d in pairs(DIRS) do
				local to, how = N.move(r.all, b, dir)
				local beyond, sameLine, cone45
				for _, t in ipairs(valid) do
					if t.b ~= b then
						local x, y = mid(t.b)
						local dx, dy = x - bx, y - by
						local len = math.sqrt(dx * dx + dy * dy)
						if len > 0 and (dx * d[1] + dy * d[2]) / len >= math.cos(math.rad(45)) - 1e-9 then cone45 = true end
						if len > 0 and (dx * d[1] + dy * d[2]) / len > math.cos(math.rad(80)) then
							if not beyond or len < beyond.len then beyond = { b = t.b, len = len } end
							local _, _, tw, th = t.b:GetRect()
							local off = d[1] ~= 0 and math.abs(dy) or math.abs(dx)
							local tol = (d[1] ~= 0) and (math.max(bh, th) / 2) or (math.max(bw, tw) / 2)
							if off <= tol and (not sameLine or len < sameLine.len) then sameLine = { b = t.b, len = len } end
						end
					end
				end
				if to == "function" then
					-- (decided when pressed: a set checks what it does)
				elseif not to or to == "stay" then
					-- (only when a stop sits on the same row, or column, that way: what a player expects to reach)
					if sameLine then out[#out + 1] = { kind = "dead", from = b, dir = dir, to = to, beyond = sameLine.b, how = how } end
				else
					local x, y = mid(to)
					local dx, dy = x - bx, y - by
					local len = math.sqrt(dx * dx + dy * dy)
					-- (2.5.0-beta14) a press that goes the other way is wrong whether or not anything lies the way pressed
					local _, _, tw0, th0 = to:GetRect()
					local off0 = d[1] ~= 0 and math.abs(dy) or math.abs(dx)
					local tol0 = (d[1] ~= 0) and (math.max(bh, th0 or 0) / 2) or (math.max(bw, tw0 or 0) / 2)
					-- (by design since 2.5.0-beta24, Shweep: wraparound "would apply everywere") round to the far end of
					-- the same row or column, where nothing lies within the game's own 45 degrees that way
					if len > 0 and (dx * d[1] + dy * d[2]) / len <= 0 and not cone45 and off0 <= tol0 then
						-- (a wrap)
					elseif len > 0 and (dx * d[1] + dy * d[2]) / len <= 0 then
						out[#out + 1] = { kind = "back", from = b, dir = dir, to = to, beyond = beyond and beyond.b, how = how }
					elseif sameLine and sameLine.b ~= to then
						local _, _, tw, th = to:GetRect()
						local off = d[1] ~= 0 and math.abs(dy) or math.abs(dx)
						local tol = (d[1] ~= 0) and (math.max(bh, th) / 2) or (math.max(bw, tw) / 2)
						if off > tol then out[#out + 1] = { kind = "offline", from = b, dir = dir, to = to, beyond = sameLine.b, how = how } end
					end
				end
			end
		end
		return out
	end
	-- a report's lines for a panel: grouped by kind, region and direction (region(b) names where a stop is)
	function N.report(label, r, region, keep)
		local lines = {}
		local missed = {}
		for _, b in ipairs(r.missed) do if not keep or keep(b) then missed[#missed + 1] = N.name(b) end end
		local n = 0
		for _, s in ipairs(r.valid) do if not keep or keep(s.b) then n = n + 1 end end
		lines[#lines + 1] = ("%s: %d stops, %d unreachable"):format(label, n, #missed)
		if #missed > 0 then lines[#lines + 1] = "    UNREACHABLE: " .. table.concat(missed, "; ") end
		local groups, order = {}, {}
		for _, p in ipairs(N.problems(r, keep)) do
			local key = ("%s %s %s"):format(p.kind, region and region(p.from) or "", p.dir)
			if not groups[key] then groups[key] = {}; order[#order + 1] = key end
			table.insert(groups[key], p)
		end
		table.sort(order)
		for _, key in ipairs(order) do
			local g = groups[key]
			local p = g[1]
			local ex = ("%s -> %s (%s; that way: %s%s)"):format(N.name(p.from), p.to == "stay" and "held" or N.name(p.to), p.how or "-",
				N.name(p.beyond), region and (" in " .. region(p.beyond)) or "")
			lines[#lines + 1] = ("    %-24s x%-3d e.g. %s"):format(key, #g, ex)
		end
		return lines
	end
	return N
end
