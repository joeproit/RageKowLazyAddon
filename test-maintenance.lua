local api,events,timers={},{},{}
local event,combat,shift,cursor,repair,price,money=false,false,false,nil,0,100,200
local sold,inventory={},{}
local function fire(e,...) event(nil,e,...) end
local function tick()
    if #timers>0 then table.remove(timers,1)() end
end
local function drain() while #timers>0 do tick() end end
C_Timer={After=function(_,fn) timers[#timers+1]=fn end}
function CreateFrame() return {SetScript=function(_,_,f) event=f end,RegisterEvent=function(_,e) events[e]=true end} end
function UnitClass() return "Hunter","HUNTER" end
function UnitExists(u) return u=="pet" end
function UnitName() return "Brisket" end
function UnitIsDeadOrGhost() return false end
function UnitHealthMax() return 100 end
function UnitHealth() return 32 end
function GetInventoryItemID() return 123 end
function GetItemCount() return 87 end
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
function GetCursorInfo() return cursor end
function CanMerchantRepair() return true end
function GetMoney() return money end
function GetRepairAllCost() return price,true end
function RepairAllItems(guild) assert(guild==false) price=0 repair=repair+1 end
MerchantFrame={IsShown=function() return true end}
NUM_BAG_SLOTS=1
C_Container={
 GetContainerNumSlots=function(b) return b==0 and #inventory or 0 end,
 GetContainerNumFreeSlots=function(b) if b==1 then return 20,1 end return 2,0 end,
 GetContainerItemInfo=function(_,i) return inventory[i] end,
 GetContainerItemQuestInfo=function(_,i) return {isQuestItem=inventory[i].quest} end,
 UseContainerItem=function(b,i) assert(not combat and b==0) sold[#sold+1]=i end
}
function GetItemInfo(link)
    return link,nil,0,nil,nil,nil,nil,nil,nil,nil,link=="junk" and 50 or 0,15
end
inventory={{hyperlink="junk",quality=0},{hyperlink="junk",quality=0,isLocked=true},
 {hyperlink="junk",quality=0,quest=true},{hyperlink="junk",quality=2},{hyperlink="no value",quality=0}}
assert(loadfile("Maintenance.lua"))("test",api)
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
drain()
assert(api.maintenanceSummary:find("32%%") and api.maintenanceSummary:find("Ammo 87") and api.maintenanceSummary:find("2 free"))
function UnitHealth() return 100 end
function GetPetHappiness() return 1 end
fire("UNIT_HEALTH","pet")
drain()
assert(api.maintenanceLine:find("unhappy"))
fire("MERCHANT_SHOW")
drain()
assert(repair==1 and #sold==1 and sold[1]==1)
price=150
for i=1,20 do inventory[i]={hyperlink="junk",quality=0} end
shift=true fire("MERCHANT_SHOW") drain() shift=false
combat=true fire("MERCHANT_SHOW") drain() combat=false
cursor="item" fire("MERCHANT_SHOW") drain() cursor=nil
AutoGearDB={AutoRepair=true,AutoSellGreys=true}
fire("MERCHANT_SHOW") drain()
AutoGearDB=nil
assert(repair==1 and #sold==1)
money=50
fire("MERCHANT_SHOW") tick() fire("MERCHANT_CLOSED") drain()
assert(repair==1 and #sold==2)
fire("MERCHANT_SHOW") tick()
inventory[2].quality=3
drain()
assert(#sold==13)
fire("MERCHANT_SHOW") drain()
assert(#sold==25)
api.option("sell",false)
fire("MERCHANT_SHOW") drain()
assert(#sold==25)
print("PASS: pet, ammo, bag types, vendor safeguards, Shift, personal gold, buyback limit and AutoGear")
unpack=unpack or table.unpack
UISpecialFrames={}
local buttons={}
local function widget()
    local w={scripts={}}
    function w:SetScript(k,v) self.scripts[k]=v end
    function w:SetText(v) self.text=v end
    function w:CreateTexture() return widget() end
    function w:CreateFontString() return widget() end
    function w:IsShown() return self.visible==true end
    function w:Hide() self.visible=false end
    function w:SetShown(v) self.visible=v if v then self.scripts.OnShow() end end
    return setmetatable(w,{__index=function() return function() end end})
end
function CreateFrame(kind,name)
    local w=widget()
    if name then _G[name]=w else buttons[#buttons+1]=w end
    return w
end
assert(loadfile("Settings.lua"))("test",api)
api.settings()
assert(RageKowSettings:IsShown() and buttons[2].text:find("On"))
buttons[2].scripts.OnClick(buttons[2])
assert(not api.preferences.repair)
buttons[10].scripts.OnClick(buttons[10])
assert(api.preferences.ammoLow==75)
api.settings()
assert(not RageKowSettings:IsShown())
money=500 price=100
fire("MERCHANT_SHOW") drain()
assert(price==100 and #sold==25)
print("PASS: settings, slider buttons, disabled vendor actions")
