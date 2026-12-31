local _,addon=...
local panel=CreateFrame("Frame","RageKowLevelPanel",UIParent)
panel:SetSize(310,158)
panel:SetPoint("TOPLEFT",UIParent,"TOPLEFT",24,-115)
panel:SetMovable(true)
panel:SetClampedToScreen(true)
panel:EnableMouse(true)
panel:RegisterForDrag("LeftButton")
panel:SetScript("OnDragStart",panel.StartMoving)
panel:SetScript("OnDragStop",function(f)
    f:StopMovingOrSizing()
    RageKowGuideDB.x=f:GetLeft()
    RageKowGuideDB.y=f:GetTop()
end)
local bg=panel:CreateTexture(nil,"BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(.026,.045,.065,.9)
local function line(y,font,color)
    local t=panel:CreateFontString(nil,"OVERLAY",font)
    t:SetPoint("TOPLEFT",12,-y)
    t:SetWidth(286)
    t:SetJustifyH("LEFT")
    t:SetWordWrap(false)
    t:SetTextColor(color[1],color[2],color[3])
    return t
end
local gold,white,mint={1,.81,.42},{1,1,1},{.46,.92,.78}
local header=line(12,"GameFontNormal",mint)
local title=line(37,"GameFontNormalLarge",white)
local detail=line(61,"GameFontHighlightSmall",white)
local nav=line(80,"GameFontNormal",gold)
local nextUp=line(104,"GameFontHighlightSmall",white)
local spec=line(131,"GameFontHighlightSmall",mint)
local db,points,target,hbd,map,w,h,last,dirty
local skip={}
local function button(x,width,label,action)
    local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
    b:SetSize(width,21)
    b:SetPoint("TOPRIGHT",x,-6)
    b:SetText(label)
    b:SetScript("OnClick",action)
end
button(-8,24,"X",function() db.on=false panel:Hide() end)
button(-34,48,"Skip",function()
    if target then skip[target.id]=true target=nil last=nil dirty=true end
end)
button(-84,52,"Reset",function() skip={} last=nil dirty=true end)
panel:Hide()

local function readLog(i)
    if C_QuestLog and C_QuestLog.GetInfo then
        local q=C_QuestLog.GetInfo(i)
        if not q or q.isHeader or q.isHidden then return end
        local id=q.questID
        if not id or C_QuestLog.IsFailed and C_QuestLog.IsFailed(id) then return end
        local complete=C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)
        local tag=C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(id)
        return id,q.title,q.level,complete,tag and tag.tagName or ""
    end
    local name,lvl,tag,headerRow,_,done,_,id=GetQuestLogTitle(i)
    if not headerRow and done~=-1 then return id,name,lvl,done==1,tag or "" end
end
local function objective(id,index)
    if C_QuestLog and C_QuestLog.GetQuestObjectives then
        for _,o in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
            if not o.finished and o.text then return o.text end
        end
    elseif GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
        for j=1,GetNumQuestLeaderBoards(index) or 0 do
            local text,_,done=GetQuestLogLeaderBoard(j,index)
            if text and not done then return text end
        end
    end
end
local function logPoints()
    local count=(C_QuestLog and C_QuestLog.GetNumQuestLogEntries or GetNumQuestLogEntries)()
    local entries={}
    for i=1,count do
        local id,name,lvl,done,tag=readLog(i)
        if id and id>0 and name then
            local group=tag=="Elite" or tag=="Dungeon" or tag=="Raid" or tag=="Group"
            entries[#entries+1]={id=id,title=name,kind=done and "Return" or "Do",
                level=lvl or 0,group=group,x=0,y=0,task=not done and objective(id,i) or nil}
        end
    end
    return entries
end
local function collect(zone,width,height)
    local pins=QuestieLoader:ImportModule("QuestieMap").questIdFrames
    local quests=QuestieLoader:ImportModule("QuestieDB")
    local compat=QuestieLoader:ImportModule("QuestieCompat")
    local result={}
    for id,names in pairs(pins) do
        local seen,logged,group
        for _,key in pairs(names) do
            local f=_G[key]
            local d=f and f.data
            if not (f and f.miniMapIcon) and d and d.Id==id and f.UiMapID==zone and f.x and f.y and
                f.x>=0 and f.y>=0 and f.x<=100 and f.y<=100 and d.QuestData and
                not d.StarterInDungeon and not (d.ObjectiveData and
                (d.ObjectiveData.Completed or d.ObjectiveData.IsPartyObjective)) then
                if not seen then
                    seen={}
                    logged=compat.GetQuestLogIndexByID(id)>0
                    group=quests.IsGroupQuest(id) or quests.IsDungeonQuest(id) or quests.IsRaidQuest(id)
                end
                local kind=d.Type=="available" and "Pick up" or d.Type=="complete" and "Return"
                    or d.ObjectiveData and "Do"
                if kind and (kind=="Pick up")~=logged then
                    local hash=f.x*100000+f.y
                    if not seen[hash] then
                        seen[hash]=true
                        local q=d.QuestData
                        result[#result+1]={id=id,title=q.name or tostring(id),kind=kind,group=group,
                            name=d.Name or "",level=q.level or 0,x=f.x*width/100,y=f.y*height/100}
                    end
                end
            end
        end
    end
    return result
end

local function position()
    if QuestieLoader and Questie and Questie.API and Questie.API.isReady then
        hbd=hbd or QuestieLoader:ImportModule("HBD")
        local x,y,zone=hbd:GetPlayerZonePosition()
        if zone and x and y then
            local width,height=hbd:GetZoneSize(zone)
            if width>0 and height>0 then
                return {x=x*width,y=y*height},zone,width,height
            end
        end
    end
    return {x=0,y=0}
end
local lastScan=-100
local usePins=false
local function update()
    local pos,zone,width,height=position()
    local now=GetTime()
    if (dirty and now-lastScan>=2) or zone~=map or now-lastScan>15 then
        if zone~=map then target=nil end
        map,w,h=zone,width,height
        local okPins,result=false,nil
        if zone then okPins,result=pcall(collect,zone,w,h) end
        points=okPins and result or {}
        usePins=#points>0
        if #points==0 then points=logPoints() end
        dirty,lastScan,last=false,now,nil
        local ok,msg=pcall(addon.talent)
        spec:SetText(ok and msg or "Check talent tree")
    end
    local mapped=usePins and zone
    if not last or mapped and addon.distance(pos,last)>25 then
        local list=addon.route(points,mapped and pos or {x=0,y=0},UnitLevel("player"),skip,target and target.id)
        target=list[1]
        last=pos
        header:SetText(mapped and "LAZY  /  LOCAL" or "LAZY  /  LOG")
        title:SetText(target and target.kind.."  "..target.title or "No solo steps found")
        detail:SetText(target and (target.name or target.task or "Quest log only") or "Reset skips or check another area.")
        nextUp:SetText(list[2] and "Next   "..list[2].kind.."  "..list[2].title or "")
    end
    if target and mapped then
        local d=addon.distance(pos,target)
        local dir=d<8 and "Here" or addon.direction(pos,target,GetPlayerFacing())
        nav:SetFormattedText("%s   %d yd    %.1f, %.1f",dir,math.floor(d+.5),100*target.x/w,100*target.y/h)
    else
        nav:SetText(QuestieLoader and "Waiting for local map pins" or "/lazy guide enable  •  Questie map pins")
    end
end
local elapsed=0
panel:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.5 then return end
    elapsed=0
    local ok,err=pcall(update)
    if not ok then
        panel:Hide()
        print("Lazy guide paused. "..tostring(err))
    end
end)
panel:RegisterEvent("PLAYER_LOGIN")
panel:RegisterEvent("QUEST_LOG_UPDATE")
panel:RegisterEvent("PLAYER_LEVEL_UP")
panel:RegisterEvent("ZONE_CHANGED_NEW_AREA")
pcall(panel.RegisterEvent,panel,"CHARACTER_POINTS_CHANGED")
panel:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then
        RageKowGuideDB=RageKowGuideDB or {}
        db=RageKowGuideDB
        if db.on==nil then db.on=select(2,UnitClass("player"))=="HUNTER" end
        if db.x and db.y then
            panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",db.x,db.y)
        end
        if db.on then panel:Show() end
    end
    dirty=true
end)
StaticPopupDialogs.RK_ENABLE_QUESTIE={
    text="Enable Questie for this character and reload the UI for nearby quest suggestions?",
    button1=YES,button2=NO,timeout=0,whileDead=true,hideOnEscape=true,
    OnAccept=function()
        if InCombatLockdown() then return end
        local enable=C_AddOns and C_AddOns.EnableAddOn or EnableAddOn
        enable("Questie",UnitName("player"))
        db.on=true
        local reload=ReloadUI or C_UI.Reload
        reload()
    end
}
SlashCmdList.RKLEVEL=function(cmd)
    if cmd=="off" then db.on=false panel:Hide() return end
    if (cmd=="enable" or cmd=="") and not QuestieLoader then StaticPopup_Show("RK_ENABLE_QUESTIE") return end
    if cmd=="reset" then skip={} last=nil end
    db.on=true
    dirty=true
    panel:Show()
end
