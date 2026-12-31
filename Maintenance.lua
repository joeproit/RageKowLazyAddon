local _,addon=...
local frame=CreateFrame("Frame")
local cfg,merchant,queued={},0,false
local defaults={repair=true,sell=true,bags=true,ammo=true,pet=true,range=true,
    trainer=true,ammoLow=100,bagLow=3,petLow=35,scale=100,opacity=100,locked=false}
local function say(s) print("|cffffce79Lazy|r "..s) end
local function read(fn,...)
    if type(fn)=="function" then
        local ok,a,b,c=pcall(fn,...)
        if ok then return a,b,c end
    end
end
local bags=C_Container or {}
local function freeSpace()
    local n=0
    for b=0,NUM_BAG_SLOTS or 4 do
        local free,family=read(bags.GetContainerNumFreeSlots or GetContainerNumFreeSlots,b)
        if not free and b==0 then return end
        if free and (not family or family==0) then n=n+free end
    end
    return n
end
local function ammo()
    local slot=read(GetInventorySlotInfo,"AmmoSlot") or 0
    local id=read(GetInventoryItemID,"player",slot)
    if not id or id==0 then
        if read(GetInventoryItemID,"player",18) then return 0 end
        return
    end
    return read(C_Item and C_Item.GetItemCount or GetItemCount,id,false) or
        read(GetInventoryItemCount,"player",slot)
end
local function petStatus()
    if not UnitExists("pet") then return "No pet" end
    local pet=UnitName("pet") or "Pet"
    if UnitIsDeadOrGhost("pet") then return pet.." needs Revive Pet" end
    local max=UnitHealthMax("pet")
    local hp=max>0 and math.floor(UnitHealth("pet")*100/max+.5)
    if hp and hp<=cfg.petLow then return pet.." "..hp.."% - Mend Pet" end
    local mood=read(C_PetInfo and C_PetInfo.GetPetHappiness or GetPetHappiness)
    if mood==1 then return "Feed "..pet.." - unhappy" end
    if mood==2 then return "Feed "..pet.." - content" end
    return nil,pet..(hp and " "..hp.."%" or "")..(mood==3 and " happy" or "")
end
local function combatHint()
    if not UnitExists("target") or not UnitCanAttack("player","target") or UnitIsDeadOrGhost("target") then return end
    local u=read(UnitIsUnit,"targettarget","player")
    if u and read(UnitAffectingCombat,"player") then return "Aggro on you" end
end
local alerts={}
local function warn(k,text)
    if text and not alerts[k] then say(text) end
    alerts[k]=text
end
local function refresh()
    queued=false
    if UnitIsDeadOrGhost("player") then addon.maintenanceLine=nil addon.maintenanceSummary=nil return end
    local hunter=select(2,UnitClass("player"))=="HUNTER"
    local status={}
    if hunter and cfg.pet then
        local warning,normal=petStatus()
        status[#status+1]=warning or normal
        warn("pet",warning)
    end
    if hunter and cfg.ammo then
        local n=ammo()
        if n then status[#status+1]="Ammo "..n end
        warn("ammo",n and n<=cfg.ammoLow and "Ammo low ("..n..")" or nil)
    end
    if cfg.bags then
        local n=freeSpace()
        if n then status[#status+1]=n.." free" end
        warn("bags",n and n<=cfg.bagLow and "Bag space low ("..n.." free)" or nil)
    end
    local hint=hunter and cfg.range and combatHint()
    addon.maintenanceLine=hint or (cfg.pet and alerts.pet) or (cfg.ammo and alerts.ammo)
        or (cfg.bags and alerts.bags) or table.concat(status,"   ")
    addon.maintenanceSummary=table.concat(status,"   ")
end
local function schedule()
    if queued then return end
    queued=true
    C_Timer.After(.4,function()
        local ok,err=pcall(refresh)
        if not ok and not addon.maintenanceError then
            addon.maintenanceError=true
            say("Status unavailable. "..tostring(err))
        end
    end)
end

-- Reject anything that cannot be positively identified as vendor trash.
local function gray(b,s)
    local link,quality,locked,priceBlocked
    if bags.GetContainerItemInfo then
        local item=bags.GetContainerItemInfo(b,s)
        if not item then return end
        link,quality,locked,priceBlocked=item.hyperlink,item.quality,item.isLocked,item.hasNoValue
    elseif GetContainerItemInfo then
        local _,_,l,q,_,_,url=GetContainerItemInfo(b,s)
        link,quality,locked=url,q,l
    end
    if not link or quality~=0 or locked or priceBlocked then return end
    local quest=bags.GetContainerItemQuestInfo or GetContainerItemQuestInfo
    if quest then
        local flag,id,active=quest(b,s)
        if type(flag)=="table" then
            if flag.isQuestItem or flag.questID or flag.isActive then return end
        elseif flag or id or active then return end
    elseif not AutoGearIsQuestItem or AutoGearIsQuestItem(b,s) then return end
    local info=C_Item and C_Item.GetItemInfo or GetItemInfo
    if not info then return end
    local _,_,q,_,_,_,_,_,_,_,price,class=info(link)
    if q==0 and price and price>0 and class~=12 then return link end
end
local function atVendor(token)
    return token==merchant and MerchantFrame and MerchantFrame:IsShown()
        and not InCombatLockdown() and not GetCursorInfo() and not IsShiftKeyDown()
        and (not MerchantFrame.selectedTab or MerchantFrame.selectedTab==1)
end
local function sell(token)
    local use=bags.UseContainerItem or UseContainerItem
    if not use then return end
    local items={}
    for b=0,NUM_BAG_SLOTS or 4 do
        for s=1,(bags.GetContainerNumSlots or GetContainerNumSlots)(b) do
            local link=gray(b,s)
            if link then items[#items+1]={b,s,link} end
        end
    end
    local limit=math.min(#items,BUYBACK_ITEMS_PER_PAGE or 12,12)
    local function nextItem(i)
        if not cfg.sell or (AutoGearDB and AutoGearDB.AutoSellGreys) or not atVendor(token) then return end
        if i>limit then
            if #items>limit then say("Buyback limit reached. Reopen the vendor for the rest.") end
            return
        end
        local item=items[i]
        if gray(item[1],item[2])==item[3] then use(item[1],item[2]) end
        C_Timer.After(.18,function() nextItem(i+1) end)
    end
    nextItem(1)
end
local function vendor()
    merchant=merchant+1
    local token=merchant
    if IsShiftKeyDown() or InCombatLockdown() then return end
    C_Timer.After(.25,function()
        if not atVendor(token) then return end
        if cfg.repair and not (AutoGearDB and AutoGearDB.AutoRepair) and CanMerchantRepair() then
            local price,allowed=GetRepairAllCost()
            if price and price>0 then
                if price<=GetMoney() and allowed~=false then
                    RepairAllItems(false)
                    C_Timer.After(.2,function()
                        if atVendor(token) and GetRepairAllCost()==0 then
                            say("Repaired for "..(read(GetCoinTextureString,price) or price.." copper"))
                        end
                    end)
                else say("Repairs unavailable or too expensive.") end
            end
        end
        if cfg.sell and not (AutoGearDB and AutoGearDB.AutoSellGreys) then sell(token) end
    end)
end

-- Only report trainer services the character can learn now. Never buy them.
local function training()
    if not cfg.trainer or not GetNumTrainerServices or not GetTrainerServiceInfo then return end
    local available={}
    for i=1,GetNumTrainerServices() do
        local name,rank,state=GetTrainerServiceInfo(i)
        if name and state=="available" then
            available[#available+1]=name..(rank and rank~="" and " "..rank or "")
        end
    end
    if #available>0 then say("Available training: "..table.concat(available,", ")) end
end
local function init()
    RageKowMaintenanceDB=RageKowMaintenanceDB or {}
    cfg=RageKowMaintenanceDB
    for k,v in pairs(defaults) do if cfg[k]==nil then cfg[k]=v end end
    addon.preferences=cfg
    if addon.applyStyle then addon.applyStyle() end
end
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","MERCHANT_SHOW","MERCHANT_CLOSED",
    "BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","UNIT_PET","UNIT_HEALTH","UNIT_HAPPINESS",
    "PET_UI_UPDATE","PLAYER_TARGET_CHANGED","UNIT_TARGET","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
    "PLAYER_ALIVE","PLAYER_UNGHOST","TRAINER_SHOW","UI_ERROR_MESSAGE"}) do
    pcall(frame.RegisterEvent,frame,event)
end
frame:SetScript("OnEvent",function(_,event,unit,msg)
    if event=="PLAYER_LOGIN" then init() return end
    if not addon.preferences then return end
    if event=="MERCHANT_CLOSED" then merchant=merchant+1 return end
    if event=="MERCHANT_SHOW" then vendor() return end
    if event=="TRAINER_SHOW" then training() return end
    if event=="UI_ERROR_MESSAGE" then
        if cfg.range and (msg or unit)==SPELL_FAILED_TOO_CLOSE and SPELL_FAILED_TOO_CLOSE then
            addon.closeUntil=GetTime()+2
        end
        return
    end
    if event=="UNIT_HEALTH" and unit~="pet" or event=="UNIT_TARGET" and unit~="target" then return end
    if event=="PLAYER_TARGET_CHANGED" then addon.closeUntil=nil end
    schedule()
end)
function addon.maintenance()
    refresh()
    say(addon.maintenanceSummary or "Waiting for character data")
end
function addon.option(key,value)
    cfg[key]=value
    if not value then alerts[key]=nil end
    if addon.applyStyle then addon.applyStyle() end
    schedule()
end
