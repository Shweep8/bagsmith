-- (2.8.0-beta1) Every text BagSmith puts on screen, with the line that wrote it. A set boots BagSmith in the Test
-- Language (every phrase in accents, between brackets), opens its windows, and asks for the texts that are still plain
-- English: those can't be translated.
--   local S = dofile("tests/langsweep.lua")
--   local n, M = S.boot({ language = "test" })     (a profile's settings second, items third)
--   ... open things ...
--   S.english(allow)   { { text, where }, ... }
local S = { seen = {}, order = {} }
local function where()
	local t = debug.traceback("", 3)
	local out = {}
	for file, line in t:gmatch("BagSmith/([%w/_]+%.lua):(%d+)") do out[#out + 1] = file .. ":" .. line; if #out == 3 then break end end
	return table.concat(out, " < ")
end
function S.note(text)
	if type(text) ~= "string" or text == "" or S.seen[text] or S.off then return end
	S.seen[text] = where(); S.order[#S.order + 1] = text
end
function S.boot(db, profile, items, before)
	package.loaded.mock = nil; package.loaded.layout = nil
	local M = require("mock")
	S.seen, S.order = {}, {}
	local G = dofile("tests/layout.lua"); G.install(M)
	M.faithfulEditBox = true
	local fs = M.fs
	M.fs = function(...)
		local s = fs(...)
		local set = s.SetText
		s.SetText = function(self, t) S.note(t); return set(self, t) end
		s.SetFormattedText = function(self, f, ...) return self:SetText(f:format(...)) end
		return s
	end
	local create = _G.CreateFrame
	_G.CreateFrame = function(kind, ...)
		local f = create(kind, ...)
		if kind == "Button" or kind == "CheckButton" then
			local set = f.SetText
			if set then f.SetText = function(self, t) S.note(t); return set(self, t) end end
		end
		return f
	end
	GameTooltip.ClearLines = GameTooltip.ClearLines or function() end
	for _, name in ipairs({ "SetText", "AddLine", "AddDoubleLine" }) do
		local was = GameTooltip[name]
		GameTooltip[name] = function(self, a, b, ...) S.note(a); if name == "AddDoubleLine" then S.note(b) end; return was(self, a, b, ...) end
	end
	local chat = DEFAULT_CHAT_FRAME or ChatFrame1
	if chat then local add = chat.AddMessage; chat.AddMessage = function(self, t, ...) S.note(t); if add then return add(self, t, ...) end end end
	local meta = _G.C_AddOns.GetAddOnMetadata
	_G.C_AddOns.GetAddOnMetadata = function(a, k) if k == "Version" then return "2.8.0-beta1" elseif k == "X-Date" then return "2026-12-31" end return meta(a, k) end
	M.sizes[0] = 16; M.sizes[1] = 16
	for i, it in ipairs(items or {}) do M.put(0, i, it) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.7.4", quickOffered = true }
	for k, v in pairs(db or {}) do _G.BagSmithDB[k] = v end
	if before then before(M, G) end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, G
end
-- What is left of a text once its translated parts, codes and allowed words are gone.
function S.rest(text, allow)
	local s = text
	for _, w in ipairs(allow or {}) do local a, b = s:find(w, 1, true); while a do s = s:sub(1, a - 1) .. " " .. s:sub(b + 1); a, b = s:find(w, 1, true) end end
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""):gsub("|n", " ")
	-- a help text drawn sentence by sentence has its opening bracket on one line and its closing one on another: its
	-- words are still told by their accents (every word of three letters or more has one, but for a few like "Ctrl")
	local _, opens = s:gsub("%[", ""); local _, closes = s:gsub("%]", "")
	if (opens ~= closes or s:find("~~", 1, true) or s:find("[\195][\128-\191]")) and not s:find("^%[.*%]$") then
		s = s:gsub("[%a\128-\255']+", function(w) return w:find("[\195]") and "" or nil end)
	end
	local depth, out = 0, {}
	for i = 1, #s do
		local c = s:sub(i, i)
		if c == "[" then depth = depth + 1 elseif c == "]" then depth = math.max(0, depth - 1) elseif depth == 0 then out[#out + 1] = c end
	end
	return table.concat(out)
end
function S.english(allow)
	local bad = {}
	for _, t in ipairs(S.order) do
		local rest = S.rest(t, allow)
		if rest:find("%a%a%a") then bad[#bad + 1] = { t, S.seen[t], rest } end
	end
	return bad
end
-- Points at everything shown under a frame, for its tooltips.
function S.hover(M, root, skip)
	for _, f in ipairs(M.frames) do
		local p, inside = f, false
		for _ = 1, 25 do if p == root then inside = true break end; p = p and p.GetParent and p:GetParent(); if not p then break end end
		if inside and f:IsShown() and not (skip and skip(f)) then
			local e, l = f.scripts and f.scripts.OnEnter, f.scripts and f.scripts.OnLeave
			if e then local ok, err = pcall(e, f); if not ok then S.errors = S.errors or {}; S.errors[#S.errors + 1] = tostring(err) end; if l then pcall(l, f) end end
		end
	end
end
return S
