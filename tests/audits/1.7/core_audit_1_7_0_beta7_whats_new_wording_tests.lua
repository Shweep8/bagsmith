-- (by design since 1.10.0-beta12: the 1.10 card leads What's New, so every older entry is one place further down)
-- The known collapsed-header limitation versus the shipped draft What's New promise.
package.loaded.mock=nil
local M=require('mock')
BagSmithCharDB={version=1,firstSeen={}}
BagSmithDB={version=2,chars={},cache={},profiles={Default={}}}
local n=M.loadAddon('BagSmith')
M.fire('ADDON_LOADED','BagSmith'); M.fire('PLAYER_ENTERING_WORLD'); M.runTimers(); M.runTimers()
GetNumQuestLogEntries=function() return 1 end
GetQuestLogTitle=function() return 'Collapsed zone',10,0,true,true,false,0,nil end
local MR=n.MakeRoom; MR.questMemo={}
local needs,complete=MR:QuestObjectives()
check(complete and #needs==0,'documented behavior: unseen quests under collapsed header are absent')
check(not MR:NeededForQuest('Linen Cloth',needs),'collapsed-before-first-read objective cannot protect a material')
-- (1.8.0-beta2, by design) the 1.8 card leads now; every older card one place down (each check kept)
-- (1.9.0-beta9, by design) the 1.9 card leads now; every older card one place down (each check kept)
local first=(function() for _,x in ipairs(n.WhatsNew.ENTRIES) do if x.v=='1.7.0' then return x end end return {items={''}} end)()   -- (by design since 1.9.8: eight places down, after 1.9.8's, 1.9.7's, 1.9.6's, 1.9.5's, 1.9.4's, 1.9.3's, 1.9.2's and 1.9.1's entries)   -- (by design since 1.10.1: one more place down, after 1.10.1's entry)   -- (by design since 1.12.0-beta4 and 1.12.1-beta1: one more place down each time, after the 1.12 card and after its 1.12.1 update)   -- (by design since 2.0.0-beta11: one more place down, after the 2.0 card on top of What's New)   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 1.7 card found by its version, not its place)
check(first.v=='1.7.0','reviewing draft 1.7 card')
print('FIRST BULLET: '..first.items[1])
check(not first.items[1]:find('never offers what you still need for a quest',1,true) or first.items[1]:find('collapsed',1,true),'draft first bullet must qualify unconditional quest protection')
