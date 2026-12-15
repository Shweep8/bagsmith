-- (2.6.0-beta5) The refill-in-place comparison, shared by its two sets (tests/releases/2.6/core_2_6_0_beta5_refill_a_tests.lua
-- and _b_tests.lua; split so each runs in under 30 seconds). Not a set itself.
--   local run = dofile("tests/refill.lua")
--   run(check, { { "a name for the report", { profile settings } }, ... })
-- Under each setting, a run of changes (counts up and down, an item locked, a stack arriving or leaving, a new item, time
-- passing) is made one at a time, and whenever the bags window chose to refill in place (Frames/ViewList.lua:
-- View:LayoutSig, View:RefillSame), everything it shows (every row's place, size, picture, count, texts, colors, dots and
-- marks; every section's name, count and values; the footer, the bag strip, the tabs) is compared with what the full
-- layout draws from the same state, as the window did before 2.6.0-beta5. The changes come from a fixed sequence, so a
-- run is the same every time.

-- everything a frame and its parts show, by its place in the window's tree
local function dumper()
	local labels, n = {}, 0
	local function label(v)
		if v == nil then return "parent" end
		if type(v) ~= "table" then return tostring(v) end
		if not labels[v] then n = n + 1; labels[v] = "f" .. n end
		return labels[v]
	end
	local function col(t) return t and ("%.2f,%.2f,%.2f,%.2f"):format(t[1] or 0, t[2] or 0, t[3] or 0, t[4] or 1) or "-" end
	local function points(o)
		local pts = {}
		for _, p in ipairs(o.points or {}) do
			local a = {}
			for i = 1, 5 do a[i] = type(p[i]) == "table" and label(p[i]) or tostring(p[i]) end
			pts[#pts + 1] = table.concat(a, ",")
		end
		return table.concat(pts, ";")
	end
	local function region(out, path, r)
		if r.shown == false then return end
		out[#out + 1] = ("%s text=%s tex=%s atlas=%s color=%s tcolor=%s alpha=%s desat=%s size=%sx%s at=%s"):format(path, tostring(r.text), tostring(r.texture),
			tostring(r.atlas), col(r.color), col(r.textColor), tostring(r.alpha), tostring(r.desaturated), tostring(r.w), tostring(r.h), points(r))
	end
	local function frame(out, path, f, depth, seen)
		if seen[f] or depth > 14 then return end
		seen[f] = true
		if f.shown == false then out[#out + 1] = path .. " hidden"; return end
		out[#out + 1] = ("%s size=%sx%s alpha=%s bg=%s border=%s count=%s icon=%s quality=%s desat=%s at=%s"):format(path, tostring(f.w), tostring(f.h), tostring(f.alpha),
			col(f.bgColor), col(f.borderColor), tostring(f.shownCount), tostring(f.shownIcon), tostring(f.shownQuality), tostring(f.shownDesat), points(f))
		for i, r in ipairs(f.regions or {}) do region(out, path .. ".r" .. i, r) end
		for _, k in ipairs({ "icon", "Count", "IconBorder" }) do if type(f[k]) == "table" then region(out, path .. "." .. k, f[k]) end end
		for i, ch in ipairs(f.children or {}) do frame(out, path .. "." .. i, ch, depth + 1, seen) end
	end
	return function(V)
		local out, seen = {}, {}
		-- the rows first, by their order in the window (their buttons live under the bags' own frames)
		for i, b in ipairs(V.used or {}) do frame(out, "row" .. i, b, 0, seen) end
		frame(out, "win", V.frame, 0, seen)
		return out
	end
end

local KINDS = {
	{ id = 2589, name = "Linen Cloth", q = 1, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 },
	{ id = 2592, name = "Wool Cloth", q = 1, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 33 },
	{ id = 858, name = "Lesser Healing Potion", q = 1, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 },
	{ id = 117, name = "Tough Jerky", q = 1, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 6 },
	{ id = 2770, name = "Copper Ore", q = 1, class = 7, subclass = 7, type = "Trade Goods", sub = "Metal & Stone", price = 5 },
	{ id = 765, name = "Silverleaf", q = 1, class = 7, subclass = 9, type = "Trade Goods", sub = "Herb", price = 10 },
	{ id = 4865, name = "Ruined Pelt", q = 0, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 1 },
	{ id = 25, name = "Worn Shortsword", q = 1, class = 2, subclass = 7, type = "Weapon", sub = "One-Handed Swords", price = 7, equip = "INVTYPE_WEAPON", single = true },
	{ id = 2105, name = "Thug Shirt", q = 2, class = 4, subclass = 1, type = "Armor", sub = "Cloth", price = 20, equip = "INVTYPE_BODY", single = true },
}
local START = { { 0, 1, 1, 5 }, { 0, 2, 1, 20 }, { 0, 3, 2, 8 }, { 0, 4, 3, 4 }, { 0, 6, 4, 10 }, { 0, 7, 8, 1 }, { 1, 1, 5, 6 }, { 1, 2, 3, 2 }, { 1, 4, 7, 1 }, { 1, 5, 9, 1 } }

local BAGS = { 0, 1 }   -- the bags the changes are made in (the bank's bag 6, for the bank window)
local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1] = 12, 8
	BAGS = profile.bankWindow and { 6 } or { 0, 1 }
	if profile.bankWindow then M.sizes[6] = 14 end
	for i, s in ipairs(START) do
		local k, it = KINDS[s[3]], {}
		for key, v in pairs(k) do it[key] = v end
		it.count = s[4]
		if profile.bankWindow then M.put(6, i, it) else M.put(s[1], s[2], it) end
	end
	-- the game's own button calls, written down as the button's own state
	_G.SetItemButtonTexture = function(b, t) b.shownIcon = t end
	_G.SetItemButtonCount = function(b, c) b.shownCount = c end
	_G.SetItemButtonQuality = function(b, q) b.shownQuality = q end
	_G.SetItemButtonDesaturated = function(b, on) b.shownDesat = on and true or false end
	-- the game's equipment sets, where the setting asks for one (gearSet: the Worn Shortsword's slot in a set)
	_G.C_EquipmentSet, _G.MAX_EQUIPMENT_SETS_PER_PLAYER = nil, nil
	if profile.gearSet then
		M.installEquipmentSets()
		M.addSet("Tank", { [16] = M.bagLoc(0, 7) }, 135000)
	end
	-- a price addon, where the setting asks for one (auctionPrices: the sections' AH values and the AH Price column)
	_G.BlackthornesTS_API, _G.TSM_API, _G.Auctionator = nil, nil, nil
	if profile.auctionPrices then
		local function price(id) return id and (id % 97) * 11 + 3 or nil end
		_G.Auctionator = { API = { v1 = {
			GetAuctionPriceByItemLink = function(_, link) return price(tonumber(tostring(link):match("item:(%d+)"))) end,
			GetAuctionPriceByItemID = function(_, id) return price(id) end,
			GetAuctionAgeByItemLink = function() return 1 end, GetAuctionAgeByItemID = function() return 1 end } } }
	end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(profile) do if k ~= "auctionPrices" and k ~= "bankWindow" and k ~= "after" and k ~= "gearSet" then p[k] = v end end
	if profile.bankWindow then p.replaceBank = true end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "9.9.9" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	if profile.bankWindow then
		M.fire("BANKFRAME_OPENED"); for _ = 1, 6 do M.runTimers() end
		return n, M, n.Window.bank
	end
	-- after: what the setting needs once the bags are open (a tab picked, a search typed, a vendor, a gear set)
	if profile.after then profile.after(n, M, n.Window.main); for _ = 1, 6 do M.runTimers() end end
	return n, M, n.Window.main
end

-- a fixed sequence of numbers (the same run every time)
local function sequence(seed)
	local x = seed
	return function(k) x = (x * 1103515245 + 12345) % 2147483648; return (math.floor(x / 65536) % k) + 1 end
end
local function stacks(M)
	local out = {}
	for _, bag in ipairs(BAGS) do for slot = 1, M.sizes[bag] do if M.bags[bag] and M.bags[bag][slot] then out[#out + 1] = { bag, slot } end end end
	return out
end
local function freeSlot(M, pick)
	local free = {}
	for _, bag in ipairs(BAGS) do for slot = 1, M.sizes[bag] do if not (M.bags[bag] and M.bags[bag][slot]) then free[#free + 1] = { bag, slot } end end end
	if #free == 0 then return nil end
	return free[pick(#free)]
end
-- one change to the bags; what it was, for the report
local function change(M, pick)
	local roll = pick(20)
	local all = stacks(M)
	local s = all[pick(#all)]
	local it = s and M.bags[s[1]][s[2]]
	if roll <= 11 and it and not it.single then
		local d = pick(5) - 3; if d == 0 then d = 1 end
		it.count = math.max(1, math.min(20, (it.count or 1) + d))
		return ("%s to %d"):format(it.name, it.count)
	elseif roll <= 13 and it then
		it.locked = not it.locked
		return it.name .. (it.locked and " locked" or " unlocked")
	elseif roll <= 15 then
		local f = freeSlot(M, pick)
		local src = it and not it.single and it
		if f and src then
			local c = {}; for k, v in pairs(src) do c[k] = v end
			c.guid, c.count, c.locked = nil, pick(5), nil
			M.put(f[1], f[2], c)
			return "another stack of " .. src.name
		end
		return nil
	elseif roll <= 17 and #all > 4 then
		M.bags[s[1]][s[2]] = nil
		return it.name .. " gone"
	elseif roll <= 18 then
		local f = freeSlot(M, pick)
		if f then
			local k, c = KINDS[pick(#KINDS)], {}
			for key, v in pairs(k) do c[key] = v end
			c.count = c.single and 1 or pick(6)
			M.put(f[1], f[2], c)
			return "new " .. c.name
		end
		return nil
	elseif roll <= 19 then
		M.now = M.now + 20 * pick(40)
		return "time passes"
	else
		local kind = pick(4)
		if kind == 4 and it then
			-- (what the game says of an item can arrive late or change: its rarity here, which the order goes by)
			it.q = (it.q or 1) % 4 + 1
			return it.name .. " now rarity " .. it.q
		elseif kind == 1 and #all >= 2 then
			local o = all[pick(#all)]
			M.bags[s[1]][s[2]], M.bags[o[1]][o[2]] = M.bags[o[1]][o[2]], M.bags[s[1]][s[2]]
			return "two stacks swapped"
		elseif kind == 2 then
			local f = freeSlot(M, pick)
			if f and it then M.bags[f[1]][f[2]], M.bags[s[1]][s[2]] = it, nil; return it.name .. " moved" end
			return nil
		elseif it then
			it.bound = not it.bound
			return it.name .. (it.bound and " bound" or " unbound")
		end
		return nil
	end
end

return function(check, CONFIGS)
	local STEPS = 45
	local totalFast, totalSteps = 0, 0
	for ci, cfg in ipairs(CONFIGS) do
		local n, M, V = boot(cfg[2])
		if cfg[2].auctionPrices then check(n.AH:Available(), cfg[1] .. ": (setup) auction prices in use") end
		if cfg[2].gearSet then check(n.GearSets and n.GearSets:Available() and n.GearSets:Showing(), cfg[1] .. ": (setup) gear sets shown as sections") end
		if cfg[2].bankWindow then check(V and V.isBank and V.frame:IsShown() and not V:IsCached(), cfg[1] .. ": (setup) the bank window, at the bank") end
		local dump = dumper()
		local pick = sequence(1000 + ci * 7919)
		local fast, bad = 0, nil
		for step = 1, STEPS do
			local what = change(M, pick)
			if what then
				local before = V.inPlaceRefills or 0
				n:Scan(); M.runTimers()
				totalSteps = totalSteps + 1
				if (V.inPlaceRefills or 0) > before then
					fast = fast + 1
					local quick = dump(V)
					-- what the window did before 2.6.0-beta5: a full layout for the same change
					V.layoutSig = nil
					V:Refresh(nil, "items"); M.runTimers()
					local full = dump(V)
					if #quick ~= #full then bad = ("step %d (%s): %d lines refilled, %d laid out"):format(step, what, #quick, #full) end
					for i = 1, #full do
						if not bad and quick[i] ~= full[i] then bad = ("step %d (%s): refilled [%s] laid out [%s]"):format(step, what, tostring(quick[i]), tostring(full[i])) end
					end
					if bad then break end
				end
			end
		end
		totalFast = totalFast + fast
		if os.getenv("REFILL_COUNTS") then print(("%-55s %d of %d refilled"):format(cfg[1], fast, STEPS)) end
		check(bad == nil, cfg[1] .. ": every refill in place shows what a full layout shows" .. (bad and (" (" .. bad .. ")") or (" (%d of %d changes refilled)"):format(fast, STEPS)))
		check((n.errors or 0) == 0, cfg[1] .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
	end
	check(totalFast >= 30 * #CONFIGS / 2, ("the run uses the refill often enough to mean something (%d of %d changes)"):format(totalFast, totalSteps))
end
