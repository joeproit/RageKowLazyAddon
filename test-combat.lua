local event,combat,writes,slot=nil,false,0,121
local name="RK Spam Shot"
local original=[[#showtooltip [mod:shift] Arcane Shot; [mod:ctrl] Serpent Sting; Auto Shot
/cast [harm,nodead] !Auto Shot
/cast [mod:shift,harm,nodead] Arcane Shot; [mod:ctrl,harm,nodead] Serpent Sting]]
local body=original
local spells={"Auto Shot"}
function CreateFrame() return {RegisterEvent=function()end,SetScript=function(_,_,f)event=f end} end
SlashCmdList={}
C_Timer={After=function(_,f) f() end}
function UnitClass() return "Hunter","HUNTER" end
function InCombatLockdown() return combat end
function GetActionInfo(n) assert(n==4) return "macro",slot end
function GetMacroIndexByName(n) assert(n==name) return 121 end
function GetBindingAction(k) assert(k=="4") return "ACTIONBUTTON4" end
function GetActionBarPage() return 1 end
function GetMacroInfo(i) assert(i==121) return name,134400,body end
function EditMacro(i,n,icon,b)
    assert(not combat and #b<=255 and i==121 and not n and not icon)
    body=b writes=writes+1
end
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return nil,nil,0,#spells end
function GetSpellBookItemName(i) return spells[i] end
function GetSpellBookItemInfo() return "SPELL" end
local function fire(e) event(nil,e or "SPELLS_CHANGED") end
dofile("Combat.lua")
fire("PLAYER_LOGIN")
slot=122
fire("PLAYER_ENTERING_WORLD")
assert(writes==0)
slot=121
fire()
assert(writes==1 and body:find("!Auto Shot") and not body:find("Arcane Shot"))
spells[2]="Arcane Shot"
fire()
assert(writes==2 and body:find("Arcane Shot") and not body:find("Serpent Sting"))
fire()
assert(writes==2)
combat=true
spells[3]="Serpent Sting"
fire()
assert(writes==2)
combat=false
fire("PLAYER_REGEN_ENABLED")
assert(body:find("Serpent Sting, Arcane Shot, Arcane Shot, Arcane Shot") and writes==3)
Enum={SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1}}
spells[4]="Summon Hawk"
local future=true
C_SpellBook={
 GetNumSpellBookSkillLines=function() return 1 end,
 GetSpellBookSkillLineInfo=function() return {itemIndexOffset=0,numSpellBookItems=4} end,
 GetSpellBookItemInfo=function(i) return {name=spells[i],itemType=1,isFutureSpell=i==4 and future} end
}
fire()
assert(writes==3 and not body:find("Summon Hawk"))
future=false
fire()
assert(body:find("Serpent Sting, Summon Hawk, Arcane Shot, Arcane Shot") and writes==4)
local managed=body
body="my edit"
fire()
assert(body=="my edit" and writes==4)
body=managed
SlashCmdList.RKCOMBAT("undo")
fire()
assert(body==original and writes==5)
SlashCmdList.RKCOMBAT("setup")
assert(body==managed and writes==6)
print("PASS: stock guard, delayed training, both spellbooks, future talent, no combat edits, custom edits, undo and re-enable")
