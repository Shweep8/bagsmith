--[[
	BagSmith - Core/Fonts.lua (1.8.0)
	Text Size and Font for BagSmith's item windows: the bags, bank and bag windows and the Loot and Disenchant Helpers.
	Settings and What's New stay at the game's size (Shweep, 10 Nov).

	Each of the game's font templates those windows use gets a BagSmith copy (BagSmithFont_<template>, made from the
	game's on first use), and their text is created from the copy (ns.Fonts:Name). Text Size (ns.db.textScale, 80% to
	150%) scales the copies; Font (ns.db.fontName) swaps the typeface for one shared through LibSharedMedia. (1.8.0-beta2,
	Shweep) BagSmith bundles LibSharedMedia and shares fonts of its own through it (Media/Fonts: Noto Sans, Roboto
	Condensed, Inter; and from beta22 the six FlareUI ships), so they're in other addons' font lists too, and every font another addon shares is in
	BagSmith's. A font the client can't load (LibSharedMedia also lists the game's own, not all on every client) isn't
	offered, and a font that's no longer there falls back to the game's. Changing a font object updates every text made from it, so a change is live; windows lay out again to
	measure the new widths. The number fonts on item icons stay as they are: they're sized to the icon.

	(2.8.0-beta1) With BagSmith in a language written in letters the game's own language doesn't use (Russian on an
	English client), the copies are font families: a file for each alphabet, as the game's own fonts are. The chosen face
	is for the game's letters, and the others come from the game's own files. See "The letters" in Core/Locale.lua.
--]]

local ADDON, ns = ...
local L = ns.L
local Locale = ns.Locale
local Fonts = {}
ns.Fonts = Fonts

Fonts.MIN, Fonts.MAX = 0.8, 1.5
Fonts.TEMPLATES = {
	GameFontHighlightSmall = true, GameFontHighlight = true, GameFontHighlightLarge = true,
	GameFontNormal = true, GameFontNormalSmall = true, GameFontNormalLarge = true, GameFontNormalHuge = true,
}
local base = {}   -- template -> { path, size, flags } as the game made it

-- (1.8.0-beta2) BagSmith's own fonts, shared through LibSharedMedia (western clients: they're cut to Latin characters)
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\Fonts\\"
Fonts.OWN = {
	{ "Noto Sans", MEDIA .. "NotoSans-Regular.ttf" },
	{ "Roboto Condensed", MEDIA .. "RobotoCondensed-Regular.ttf" },
	{ "Inter", MEDIA .. "Inter-Regular.ttf" },
}

local function lsm()
	if type(LibStub) ~= "table" and type(LibStub) ~= "function" then return nil end
	local ok, lib = pcall(LibStub, "LibSharedMedia-3.0", true)
	return ok and lib or nil
end
do
	local lib = lsm()
	if lib and lib.Register then
		local western = lib.LOCALE_BIT_western or 128
		for _, f in ipairs(Fonts.OWN) do pcall(lib.Register, lib, "font", f[1], f[2], western) end
	end
end

-- (1.8.0-beta22, Shweep) Six more, the ones FlareUI ships, under FlareUI's own names so a choice made with either addon
-- keeps working with the other (SIL OFL 1.1; Roboto Condensed Bold Apache 2.0; all but Marcellus cut to Latin, which
-- keeps its name only unmodified). Shared once every addon has loaded, and only a name nobody shares yet: with FlareUI
-- on, its own copies (Cyrillic too) stay the ones used, and nothing is listed twice.
Fonts.MORE = {
	{ "Asap Condensed", MEDIA .. "AsapCondensed-Regular.ttf" },
	{ "Barlow Condensed", MEDIA .. "BarlowCondensed-Regular.ttf" },
	{ "Cabin Condensed", MEDIA .. "CabinCondensed-Regular.ttf" },
	{ "Fira Condensed", MEDIA .. "FiraSansExtraCondensed-Regular.ttf" },
	{ "Marcellus", MEDIA .. "Marcellus-Regular.ttf" },
	{ "Roboto Condensed Bold", MEDIA .. "RobotoCondensed-Bold.ttf" },
}
function Fonts:ShareMore()
	local lib = lsm()
	if not (lib and lib.Register) then return end
	local western = lib.LOCALE_BIT_western or 128
	local added = false
	for _, f in ipairs(self.MORE) do
		local have = lib.IsValid and lib:IsValid("font", f[1])
		if not have then
			local ok, res = pcall(lib.Register, lib, "font", f[1], f[2], western)
			if ok and res then added = true end
		end
	end
	-- a saved choice of one of them takes effect now (the windows' text was made before it was shared)
	if added and ns.db and type(ns.db.fontName) == "string" then
		for _, f in ipairs(self.MORE) do if f[1] == ns.db.fontName and self.Apply then self:Apply() break end end
	end
end
if ns.On then
	ns:On("PLAYER_LOGIN", function()
		Fonts:ShareMore()
		-- (1.9.0-beta21) every addon has loaded: a chosen font one of them shares is there now
		if ns.db and type(ns.db.fontName) == "string" and ns.db.fontName ~= "" then Fonts:Apply() end
	end)
	ns:On("PLAYER_ENTERING_WORLD", function() Fonts:ShareMore() end)   -- (a no-op once shared)
end
-- (1.9.0-beta21, Shweep: "will expressway show up if another addon loads it in?") Most addons load after BagSmith, which
-- makes its fonts as it loads: a saved choice of a font another addon shares found nothing then, and stayed the game's
-- face until a font setting changed. LibSharedMedia says when a font is shared: the chosen one goes on as it arrives
-- (a load-on-demand addon's too), and once more at login (above).
do
	local lib = lsm()
	if lib and lib.RegisterCallback then
		pcall(lib.RegisterCallback, Fonts, "LibSharedMedia_Registered", function(_, mediatype, key)
			if mediatype == "font" and ns.db and key == ns.db.fontName then Fonts:Apply() end
		end)
	end
end

-- (1.8.0-beta2) Whether the client can load a font file. (1.8.0-beta22, Shweep's /run on Forever) Each file is asked on
-- a text of its own that has never had a font: one scratch text switched from another font could still report the old
-- one, so every file the game hadn't drawn yet looked missing (BagSmith's own fonts, FlareUI's, Morpheus...) and stayed
-- so all session, and choosing one did nothing. The game's own answer decides: a file it can't load leaves the text
-- with no font. Only a yes is remembered, so a no is asked again. A client that can't be asked takes the file as usable.
-- (1.9.0-beta19, Shweep: "we lost fonts", after FlareUI 6.10.1) That probe never worked for a font the game hadn't drawn:
-- a font file loads only when a drawn text asks for it (until then SetFont answers false), and a hidden or blank text's
-- request never loads it. So the list held only the fonts already on screen somewhere (1.8's showed the rest once
-- another addon had drawn them). Now the client says whether it has the file (C_UIFileAsset.IsKnownFile, as FlareUI asks
-- on Forever); the probe stays only for a client without it.
local usable, probes = {}, {}
function Fonts:Usable(path)
	if type(path) ~= "string" or path == "" then return false end
	if usable[path] then return true end
	local A = _G.C_UIFileAsset
	if type(A) == "table" and type(A.IsKnownFile) == "function" then
		local ok, known = pcall(A.IsKnownFile, path)
		if ok then
			if known then usable[path] = true; return true end
			return false
		end
	end
	if not (UIParent and UIParent.CreateFontString) then return true end
	local probe = probes[path]
	if not probe then
		probe = UIParent:CreateFontString(nil, "OVERLAY")
		if probe.Hide then probe:Hide() end
		probes[path] = probe
	end
	if not (probe.SetFont and probe.GetFont) then return true end
	local ok, res = pcall(probe.SetFont, probe, path, 12, "")
	local got = probe:GetFont()
	if ok and res ~= false and got ~= nil then usable[path] = true; return true end
	return false
end

function Fonts:Scale()
	local v = tonumber(ns.db and ns.db.textScale) or 1
	if v < self.MIN then v = self.MIN elseif v > self.MAX then v = self.MAX end
	return v
end

-- The chosen typeface's file, or nil for the game's own (none chosen, or it isn't there any more).
function Fonts:Path()
	local name = ns.db and ns.db.fontName
	if type(name) ~= "string" or name == "" then return nil end
	local lib = lsm()
	if not (lib and lib.Fetch) then return nil end
	local ok, path = pcall(lib.Fetch, lib, "font", name, true)
	path = ok and type(path) == "string" and path ~= "" and path or nil
	return path and self:Usable(path) and path or nil
end

-- The choices for the Font setting: the game's font first, then every font another addon shares, by name.
function Fonts:Choices()
	local out = { { key = "", label = L["Default Font"] } }   -- (1.8.0-beta21, Shweep: was "Game Font")
	local lib = lsm()
	if lib and lib.List then
		local ok, list = pcall(lib.List, lib, "font")
		if ok and type(list) == "table" then
			for _, name in ipairs(list) do
				if type(name) == "string" and name ~= "" and self:PathOf(name) then out[#out + 1] = { key = name, label = name } end
			end
		end
	end
	return out
end
-- A font's file by its choice key (for showing each name in its own face); nil for the game's.
function Fonts:PathOf(key)
	if type(key) ~= "string" or key == "" then return nil end
	local lib = lsm()
	if not (lib and lib.Fetch) then return nil end
	local ok, path = pcall(lib.Fetch, lib, "font", key, true)
	path = ok and type(path) == "string" and path ~= "" and path or nil
	return path and self:Usable(path) and path or nil
end

-- (2.8.0-beta1) Whether the copies are families (above): asked once, since the language only changes with a reload.
local families
function Fonts:Families()
	if families == nil then families = (Locale and type(CreateFontFamily) == "function" and Locale:OtherAlphabet() ~= nil) or false end
	return families
end
-- The file and size one of the game's templates has for an alphabet: Chinese letters are drawn larger than the rest.
local function memberOf(template, alphabet)
	local game = _G[template]
	if game and game.GetFontObjectForAlphabet then
		local ok, own = pcall(game.GetFontObjectForAlphabet, game, alphabet)
		if ok and own and own.GetFont then
			local path, size = own:GetFont()
			if path and size then return path, size end
		end
	end
	return Locale.FILES[alphabet], base[template] and base[template][2] or 12
end
-- A new font object under a name: a family with every alphabet in it, or a plain one.
local function newFont(name, template)
	if _G[name] then return _G[name] end
	if Fonts:Families() then
		local members, b = {}, base[template]
		for i, alphabet in ipairs(Locale.ALPHABETS) do
			local path, size = memberOf(template, alphabet)
			members[i] = { alphabet = alphabet, file = path, height = size, flags = b and b[3] or "" }
		end
		local ok, f = pcall(CreateFontFamily, name, members)
		if ok and f then f.bsFamily = true; return f end
	end
	return CreateFont(name)
end
-- One of BagSmith's font objects in the chosen face (or the game's) at a size. (1.9.0-beta19, Shweep's /run on Forever) A
-- font object takes a file the game hasn't drawn yet (SetFont answers nil and reads it back): the texts made from it ask
-- for the file as they draw. Only a refusal (an error, or false) puts the game's face back.
local function setOne(f, path, gamePath, size, flags)
	local ok, res = pcall(f.SetFont, f, path or gamePath, size, flags or "")
	if path and (not ok or res == false) then pcall(f.SetFont, f, gamePath, size, flags or "") end   -- (the game's face)
end
local function setFace(f, template, scale)
	local b = base[template]
	local function px(size) return math.max(6, math.floor(size * scale + 0.5)) end
	if not (f.bsFamily and f.GetFontObjectForAlphabet) then return setOne(f, Fonts:Path(), b[1], px(b[2]), b[3]) end
	-- (2.8.0-beta1) a family: each alphabet's own font. The chosen face is for the letters the game itself is in.
	local own = Locale:Alphabet(Locale.game)
	for _, alphabet in ipairs(Locale.ALPHABETS) do
		local ok, member = pcall(f.GetFontObjectForAlphabet, f, alphabet)
		if ok and member and member.SetFont then
			local path, size = memberOf(template, alphabet)
			setOne(member, alphabet == own and Fonts:Path() or nil, path, px(size), b[3])
		end
	end
end
local function apply(template)
	local f = _G["BagSmithFont_" .. template]
	if not (base[template] and f and f.SetFont) then return end
	setFace(f, template, Fonts:Scale())
end

-- The BagSmith copy of one of the game's templates, made on first use; the template itself when a copy can't be made.
function Fonts:Name(template)
	if not self.TEMPLATES[template] then return template end
	local name = "BagSmithFont_" .. template
	if base[template] then return name end
	local game = _G[template]
	if not (game and game.GetFont and type(CreateFont) == "function") then return template end
	local path, size, flags = game:GetFont()
	if not (path and size) then return template end
	base[template] = { path, size, flags }
	local f = newFont(name, template)
	-- (1.8.0-beta19) Built from scratch, never with CopyFontObject: a copy can share the game's own font underneath, so
	-- sizing the copy resized the game's text everywhere (FlareUI 6.3 hit it on Forever: buff timers, window titles and
	-- quest text). Only the face, size, color and shadow are taken.
	if game.GetTextColor and f.SetTextColor then f:SetTextColor(game:GetTextColor()) end
	if game.GetShadowColor and f.SetShadowColor then f:SetShadowColor(game:GetShadowColor()) end
	if game.GetShadowOffset and f.SetShadowOffset then f:SetShadowOffset(game:GetShadowOffset()) end
	apply(template)
	return name
end

-- A size in pixels at the current Text Size (for text set to a fixed size, like the Disenchant Helper's small lines).
function Fonts:Px(px) return math.max(6, math.floor((px or 10) * self:Scale() + 0.5)) end
-- A height that holds text: grows with Text Size above 100%, never shrinks below its own size.
function Fonts:Grow(px) return math.floor((px or 0) * math.max(1, self:Scale()) + 0.5) end
-- The file and flags of a BagSmith copy (for text set to its own size in the same face). nil while the copies are
-- families: a text given one file has only that file's letters, so it keeps its font object instead.
function Fonts:Face(template)
	local name = self:Name(template)
	if self:Families() then return nil end
	local f = _G[name]
	if f and f.GetFont then local path, _, flags = f:GetFont(); return path, flags end
	return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", ""
end
-- A template's size for the rows that hold it: the larger of the game's letters and the language's.
local function sizeOf(template, usual)
	local size = base[template] and base[template][2] or usual
	if Fonts:Families() then size = math.max(size, (select(2, memberOf(template, Locale:OtherAlphabet())))) end
	return size
end
-- The height a List row needs for its text: the row font's size and 10 px of air (20 at 100%, under every Row Height).
function Fonts:RowNeed()
	return math.floor(sizeOf("GameFontHighlightSmall", 10) * self:Scale() + 0.5) + 10
end
-- (2.7.2-beta1) The height a section's header needs for one line: its title's size and 8 of air (20 at 100%).
function Fonts:LaneNeed()
	return math.floor(sizeOf("GameFontNormal", 12) * self:Scale() + 0.5) + 8
end
-- (2.7.2-beta2) The height a line of values takes under a section's name: the small text's size and 4 of air (14 at 100%).
function Fonts:LaneLineNeed()
	return math.floor(sizeOf("GameFontHighlightSmall", 10) * self:Scale() + 0.5) + 4
end

-- (1.9.0-beta8, Shweep: Footer Text Size) the footer's own copies (BagSmithFooterFont_<template>): the same face as
-- the item text, sized by Footer Text Size (ns.db.footerTextScale, 80% to 150%) instead of Text Size
local footerMade = {}
function Fonts:FooterScale()
	local v = tonumber(ns.db and ns.db.footerTextScale) or 1
	if v < self.MIN then v = self.MIN elseif v > self.MAX then v = self.MAX end
	return v
end
local function applyFooter(template)
	local b = base[template]
	local f = _G["BagSmithFooterFont_" .. template]
	if not (b and f and f.SetFont) then return end
	setFace(f, template, Fonts:FooterScale())
end
-- A copy of a game template under another name, its color and shadow taken from the game's.
local function makeCopy(name, template)
	local game = _G[template]
	local f = newFont(name, template)
	if game and game.GetTextColor and f.SetTextColor then f:SetTextColor(game:GetTextColor()) end
	if game and game.GetShadowColor and f.SetShadowColor then f:SetShadowColor(game:GetShadowColor()) end
	if game and game.GetShadowOffset and f.SetShadowOffset then f:SetShadowOffset(game:GetShadowOffset()) end
	return f
end
function Fonts:FooterName(template)
	if self:Name(template) == template then return template end   -- (no copy can be made: the game's)
	local name = "BagSmithFooterFont_" .. template
	if not footerMade[template] then
		makeCopy(name, template)
		footerMade[template] = true
		applyFooter(template)
	end
	return name
end

-- (1.9.0-beta19, Shweep: "can we get font working in header buttons (both styles) and the alt dropdown") The chosen face
-- at the game's own size (BagSmithFaceFont_<template>), for the toolbar's buttons and labels, the sheet tabs and the
-- character picker: they're fixed sizes, so Item Text Size stays off them.
local faceMade = {}
local function applyOwnSize(template)
	local b = base[template]
	local f = _G["BagSmithFaceFont_" .. template]
	if not (b and f and f.SetFont) then return end
	setFace(f, template, 1)
end
function Fonts:FaceName(template)
	if self:Name(template) == template then return template end   -- (no copy can be made: the game's)
	local name = "BagSmithFaceFont_" .. template
	if not faceMade[template] then
		makeCopy(name, template)
		faceMade[template] = true
		applyOwnSize(template)
	end
	return name
end
-- A footer height that holds its text: grows with Footer Text Size above 100%.
function Fonts:FooterGrow(px) return math.floor((px or 0) * math.max(1, self:FooterScale()) + 0.5) end

function Fonts:Apply()
	for template in pairs(base) do apply(template) end
	for template in pairs(footerMade) do applyFooter(template) end
	for template in pairs(faceMade) do applyOwnSize(template) end
	ns:Fire("FONTS_CHANGED")
end

ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key == nil or key == "textScale" or key == "fontName" or key == "footerTextScale" then Fonts:Apply() end
end)
-- the saved settings are read (or another profile is in force): copies made before then take the settings now
ns:OnSignal("PROFILE_ACTIVATED", function() Fonts:Apply() end)
-- a change: the bags, bank and bag windows lay out again (widths measured anew), the helpers repaint
ns:OnSignal("FONTS_CHANGED", function()
	if not ns.ready then return end
	if ns.RefreshViews then ns:RefreshViews(true) end
	local DE = ns.Disenchant
	if DE and DE.frame and DE.frame:IsShown() then DE:Layout(); if DE.Paint then DE:Paint() end end
	local MR = ns.MakeRoom
	if MR and MR.frame and MR.frame:IsShown() and MR.Refresh then MR:Refresh() end
end)
