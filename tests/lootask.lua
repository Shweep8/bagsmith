-- (2.3.2) The Loot Helper asks on its own Destroy button now: the first click arms it ("Click Again to Destroy ..."),
-- and a second click destroys, from that same button (Shweep's test, 6 Dec: the game refused a delete run from the
-- Confirm pop-up's Yes, while the same delete from the Loot Helper's button went through). The older sets were written
-- against the pop-up; this stands in for "the Loot Helper's question" so each of their checks proves what it did:
--   :IsShown()     the button is waiting for its second click
--   .yes           its OnClick is that second click (nothing while nothing waits, as the closed pop-up's Yes)
--   .no, :Hide()   the button goes back (Cancel)
--   .onYes         the second click while one waits, else nil (as the pop-up cleared its callback)
--   .lootHelperKey the waiting offer's key, else nil
-- The Soul Shards question is still the real pop-up (its Yes starts the batch and destroys nothing since 2.3.2).
return function(n)
	local MR = n.MakeRoom
	local function armedKey() local a = MR.armed; if a and MR:Armed(a.key) then return a.key end end
	local function second() local f = MR.frame; if armedKey() and f and f.act and MR.actRun then MR.actRun(f.act) end end
	local q = { lootHelper = true }
	q.yes = { GetScript = function() return function() second() end end }
	local function back() if MR:Disarm() and MR.frame and MR.frame:IsShown() then MR:Paint() end end
	q.no = { GetScript = function() return function() back() end end }
	function q:IsShown() return armedKey() ~= nil end
	function q:Hide() back() end
	return setmetatable(q, { __index = function(_, k)
		if k == "lootHelperKey" then return armedKey() end
		if k == "onYes" then return armedKey() and second or nil end
	end })
end
