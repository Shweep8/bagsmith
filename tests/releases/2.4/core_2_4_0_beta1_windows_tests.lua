-- ======== 2.4.0-beta1: windows opened from Settings come to the front, and never sit on each other ========
-- A player's report on 2.3.2 (Discord, with a screenshot): "Was setting up sections for tabs, wasn't sure why some of
-- the windows weren't showing like how 'New Section...' & 'Edit Section' does. I moved the main settings window and
-- found them. They don't properly show ontop of the main window at all. Furthermore the windows 'Sections on a Tab' and
-- 'Moved Items' meld into each other." The cause: Settings comes forward when clicked (SetToplevel) and these didn't,
-- on the same layer; and both opened at the same spot. ns:OpenDialog (Core/Init.lua) opens them in front, coming
-- forward when clicked, and a window opened while another sits at its spot steps down and right. A window you've
-- dragged stays where you put it. The same for New Section From This Item, Edit Section, and the Loot Helper's and
-- Disenchant Helper's lists.

package.loaded.mock = nil
local M = require("mock")
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0" }
M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local S = n.Sections
local P = n.SettingsPanel
P:Show()

-- spy on how each window is put in front
local function spy(f)
	f.spied = { top = false, raised = 0 }
	local st, ra = f.SetToplevel, f.Raise
	f.SetToplevel = function(self, on) self.spied.top = on and true or false; if st then return st(self, on) end end
	f.Raise = function(self) self.spied.raised = self.spied.raised + 1; if ra then return ra(self) end end
	return f
end
local moved, sheet = spy(S:MovedWindow()), spy(S:SheetWindow())

------------------------------------------------------------------------
-- In front of Settings
------------------------------------------------------------------------
S:ManageMoves()
check(moved:IsShown() and moved.spied.top and moved.spied.raised >= 1, "Moved Items opens in front of Settings, and comes forward when clicked as Settings does")
check(moved.dialogAt and moved.dialogAt[1] == 0 and moved.dialogAt[2] == 40, "at its usual spot (" .. tostring(moved.dialogAt and moved.dialogAt[1]) .. ", " .. tostring(moved.dialogAt and moved.dialogAt[2]) .. ")")

------------------------------------------------------------------------
-- Never on top of each other
------------------------------------------------------------------------
S:OpenSheetSections()
check(sheet:IsShown() and sheet.spied.top and sheet.spied.raised >= 1, "Sections on a Tab opens in front too")
check(sheet.dialogAt[1] == 30 and sheet.dialogAt[2] == 10, "with Moved Items open at the same spot, it steps down and right, so they don't sit on each other (" .. sheet.dialogAt[1] .. ", " .. sheet.dialogAt[2] .. ")")
local p = sheet.points and sheet.points[1]
check(not p or (p[1] == "CENTER" and p[4] == 30 and p[5] == 10), "and the window is put there")
sheet:Hide(); moved:Hide()
S:OpenSheetSections()
check(sheet.dialogAt[1] == 0 and sheet.dialogAt[2] == 40, "alone, it opens at its usual spot again")

------------------------------------------------------------------------
-- A window you dragged stays where you put it
------------------------------------------------------------------------
local stop = sheet:GetScript("OnDragStop")
if stop then stop(sheet) end
check(sheet.userMoved == true, "dragging it marks it as placed by you")
sheet:Hide()
local before = sheet.dialogAt
S:ManageMoves()
S:OpenSheetSections()
check(sheet.dialogAt == before and sheet:IsShown(), "reopened, it stays where you put it, even with Moved Items open")
check(sheet.spied.raised >= 3, "and still comes to the front")
sheet:Hide(); moved:Hide()

------------------------------------------------------------------------
-- The other windows opened from Settings
------------------------------------------------------------------------
n.MakeRoom:ManageNever()
local never = n.MakeRoom:NeverWindow()
check(never:IsShown() and n.DIALOGS[never], "the Loot Exclusion List opens the same way")
n.MakeRoom:ManageProtected()
local prot = n.MakeRoom:ProtectedWindow()
check(prot:IsShown() and n.DIALOGS[prot] and prot.dialogAt[1] == 30, "and Protected Items, stepping aside from it")
never:Hide(); prot:Hide()
if n.Disenchant and n.Disenchant.ManageNever then
	n.Disenchant:ManageNever()
	local de = n.Disenchant:NeverWindow()
	check(de:IsShown() and n.DIALOGS[de], "the DE Exclusion List too")
	de:Hide()
end
local rec = n.items[1]
S:PromptFromItem(rec)
check(S.fromFrame and S.fromFrame:IsShown() and n.DIALOGS[S.fromFrame], "New Section From This Item too")
S.fromFrame:Hide()
if n.SectionEditor and n.SectionEditor.Open then
	n.SectionEditor:Open()
	check(n.SectionEditor.frame:IsShown() and n.DIALOGS[n.SectionEditor.frame], "and New Section, which already came to the front")
	n.SectionEditor.frame:Hide()
end
P:Hide()
check((n.errors or 0) == 0, "no errors")
