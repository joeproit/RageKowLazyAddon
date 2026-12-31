local _,addon=...
local panel=CreateFrame("Frame","RageKowLevelPanel",UIParent)
local dial=CreateFrame("Frame","RageKowCompass",UIParent)
local db,points,target,hbd,map,w,h,last,dirty,deathMode
local skip,history={},{}
local gold,white,mint,muted={1,.82,.46},{1,.97,.89},{.47,.94,.8},{.77,.82,.86}
local edge,ink={.68,.47,.23},{.04,.064,.082}
local function box(parent,x,y,width,height,c,alpha,layer)
    local t=parent:CreateTexture(nil,layer or "ARTWORK")
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(width,height)
    t:SetColorTexture(c[1],c[2],c[3],alpha or 1)
    return t
end
local function label(parent,x,y,width,font,color,align)
    local t=parent:CreateFontString(nil,"OVERLAY",font)
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetWidth(width)
    t:SetJustifyH(align or "LEFT")
    t:SetWordWrap(false)
    t:SetTextColor(color[1],color[2],color[3])
    return t
end
local function movable(f,key)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self)
        if not (addon.preferences and addon.preferences.locked) then self:StartMoving() end
    end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        db[key.."x"],db[key.."y"]=self:GetLeft(),self:GetTop()
    end)
end
local function place(f,key,anchor,x,y)
    f:ClearAllPoints()
    if db[key.."x"] and db[key.."y"] then
        f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",db[key.."x"],db[key.."y"])
    else f:SetPoint(anchor,UIParent,anchor,x,y) end
end
panel:SetSize(310,174)
movable(panel,"")
movable(dial,"arrow")
panel:Hide()
dial:Hide()
panel:SetScript("OnHide",function() dial:Hide() end)

-- Stacked fills keep the rim intact in compact mode and at different UI scales.
local function inset(n,c,a,layer)
    local t=panel:CreateTexture(nil,layer)
    t:SetPoint("TOPLEFT",panel,"TOPLEFT",n,-n)
    t:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-n,n)
    t:SetColorTexture(c[1],c[2],c[3],a)
end
inset(0,{0,0,0},.94,"BACKGROUND")
inset(1,edge,1,"BORDER")
inset(3,ink,1,"ARTWORK")
box(panel,4,4,302,27,{.12,.15,.17},1,"OVERLAY")
box(panel,4,31,302,1,edge,.9,"OVERLAY")
for _,x in ipairs({2,290}) do box(panel,x,1,18,2,gold,1,"OVERLAY") end
local function line(y,font,color,width)
    return label(panel,13,y,width or 284,font,color)
end
local header=line(11,"GameFontNormalSmall",gold,135)
local title=line(41,"GameFontNormalLarge",white)
local detail=line(65,"GameFontHighlight",mint,232)
local nav=line(96,"GameFontNormal",gold)
local nextUp=line(126,"GameFontHighlightSmall",white)
local spec=line(148,"GameFontHighlightSmall",mint)
local counter=label(panel,245,65,52,"GameFontNormal",white,"RIGHT")
local rail=box(panel,13,84,284,4,{.2,.25,.27},1,"OVERLAY")
local fill=box(panel,13,84,1,4,mint,1,"OVERLAY")
local divider=box(panel,13,117,284,1,edge,.7,"OVERLAY")
local function button(x,width,text,hint,action)
    local b=CreateFrame("Button",nil,panel)
    b:SetSize(width,23)
    b:SetPoint("TOPRIGHT",panel,"TOPRIGHT",x,-6)
    b:SetNormalFontObject("GameFontNormalSmall")
    b:SetHighlightFontObject("GameFontHighlightSmall")
    b:SetDisabledFontObject("GameFontDisableSmall")
    b:SetText(text)
    b:SetScript("OnClick",action)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText(hint)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
local undo,fold,arrowToggle
local function layout()
    panel:SetHeight(db.compact and 120 or 174)
    for _,t in ipairs({divider,nextUp,spec}) do t:SetShown(not db.compact) end
    fold:SetText(db.compact and "+" or "-")
    arrowToggle:SetText(db.noArrow and "Off" or "Nav")
    undo:SetEnabled(#history>0)
end
button(-6,20,"X","Hide guide   /lazy guide to reopen",function() db.on=false panel:Hide() end)
local skipButton=button(-111,38,"Skip","Skip this quest until undo or reload",function()
    if target then
        history[#history+1]=target.id
        if target.id==db.focus then db.focus=nil end
        skip[target.id]=true
        target,last=nil,nil
        dial:Hide()
        layout()
    end
end)
undo=button(-71,40,"Undo","Bring back the last skipped quest",function()
    if #history>0 then skip[table.remove(history)]=nil target,last=nil,nil layout() end
end)
fold=button(-26,18,"-","Toggle compact view",function() db.compact=not db.compact layout() end)
arrowToggle=button(-44,27,"Nav","Toggle floating compass",function()
    db.noArrow=not db.noArrow
    if db.noArrow then dial:Hide() end
    layout()
end)
panel:SetScript("OnMouseUp",function(_,buttonName)
    if buttonName=="RightButton" and not deathMode then
        SlashCmdList.RKLEVEL(db.focus and "unlock" or "lock")
    end
end)
panel:SetScript("OnEnter",function()
    if not target then return end
    GameTooltip:SetOwner(panel,"ANCHOR_LEFT")
    GameTooltip:SetText(target.title)
    GameTooltip:AddLine(target.task or target.name or target.kind,1,1,1,true)
    GameTooltip:AddLine("Drag to move. Right-click to lock or unlock.",.6,.83,.8,true)
    GameTooltip:Show()
end)
panel:SetScript("OnLeave",function() GameTooltip:Hide() end)

-- Native lines form a compass rose and a chevron. Only the needle rotates.
dial:SetSize(84,88)
local meters=label(dial,0,65,84,"GameFontNormalLarge",gold,"CENTER")
local function stroke(width,c,layer)
    local l=dial:CreateLine(nil,layer or "ARTWORK")
    l:SetThickness(width)
    l:SetColorTexture(c[1],c[2],c[3],1)
    return l
end
local function segment(l,x,y,u,v)
    l:SetStartPoint("CENTER",dial,x,y+12)
    l:SetEndPoint("CENTER",dial,u,v+12)
end
local tau=2*math.pi
for i=1,32 do
    local a,b=tau*(i-1)/32,tau*i/32
    local x,y=math.cos(a),math.sin(a)
    segment(stroke(6,ink,"BACKGROUND"),27*x,27*y,27*math.cos(b),27*math.sin(b))
    segment(stroke(2,edge,"BORDER"),29*x,29*y,29*math.cos(b),29*math.sin(b))
    if i%8==1 then segment(stroke(3,gold),24*x,24*y,30*x,30*y) end
end
local needle={}
for i=1,3 do
    needle[i]={stroke(9,ink),stroke(5,gold,"OVERLAY")}
end
local previousAngle,previousNear
local function rotate(angle,near)
    if previousAngle and math.abs(previousAngle-angle)<.006 and previousNear==near then return end
    previousAngle,previousNear=angle,near
    local s,c=math.sin(angle),math.cos(angle)
    local function part(i,x,y,u,v)
        for _,l in ipairs(needle[i]) do
            segment(l,x*c-y*s,x*s+y*c,u*c-v*s,u*s+v*c)
        end
        local color=near and mint or gold
        needle[i][2]:SetColorTexture(color[1],color[2],color[3],1)
    end
    if near then
        part(1,-13,0,-4,-9)
        part(2,-4,-9,13,10)
        part(3,-12,-1,-4,-9)
    else
        part(1,0,-16,0,16)
        part(2,-13,2,0,16)
        part(3,13,2,0,16)
    end
end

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
                            obj=d.ObjectiveData,name=d.Name or "",level=q.level or 0,x=f.x*width/100,y=f.y*height/100}
                    end
                end
            end
        end
    end
    return result
end

-- For quest 287, scattered outdoor spawns do not satisfy the cave objective.
-- Use log credit for completion, never proximity to a spot above the cave.
local function frostHold(list,pos,zone,width,height)
    -- Dun Morogh is 1426 on Forever. A map label or a visible quest
    -- log row can be absent even while Questie is drawing active pins.
    if zone~=1426 then
        local info=C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(zone)
        if not info or info.name~="Dun Morogh" then return end
    end
    local id=287
    local active
    for _,p in ipairs(list) do
        if p.id==id and p.kind~="Pick up" then active=p break end
    end
    local compat=QuestieLoader:ImportModule("QuestieCompat")
    local index=compat and compat.GetQuestLogIndexByID and compat.GetQuestLogIndexByID(id)
    local name,lvl,done="Frostmane Hold",9,false
    local logged=false
    if index and index>0 then
        local ok,qid,title,level,ready=pcall(readLog,index)
        if ok and qid==id then
            logged=true
            name,lvl,done=title or name,level or lvl,ready
        end
    end
    if not active and not logged then return end
    local kills,explored,finish
    for i=#list,1,-1 do
        local p=list[i]
        if p.id==id then
            if p.kind=="Return" then finish=p
            elseif p.obj and tonumber(p.obj.Needed)==5 then kills=tonumber(p.obj.Collected) end
            table.remove(list,i)
        end
    end
    local function credit(text,finished,n,required)
        text=(text or ""):lower()
        if text:find("headhunter",1,true) or tonumber(required)==5 then
            kills=finished and 5 or tonumber(n) or tonumber(text:match("(%d+)%s*/%s*5")) or kills
        elseif text:find("explore",1,true) or tonumber(required)==1 then
            explored=finished or (tonumber(n) or 0)>=1
        end
    end
    local function readCredit()
        if C_QuestLog and C_QuestLog.GetQuestObjectives then
            for _,o in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
                credit(o.text,o.finished,o.numFulfilled,o.numRequired)
            end
        elseif logged and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
            for j=1,GetNumQuestLeaderBoards(index) or 0 do
                local text,_,finished=GetQuestLogLeaderBoard(j,index)
                credit(text,finished)
            end
        end
    end
    -- Keep the active pin's kill count if the log is being rebuilt.
    pcall(readCredit)
    local step={id=id,title=name,level=lvl or 9,kind="Do"}
    if done or (explored and kills==5) or (finish and explored~=false and (not kills or kills==5)) then
        step=finish or {id=id,title=name,level=lvl or 9,kind="Return",
            name="Senir Whitebeard",x=.467*width,y=.538*height}
    else
        local x,y=pos.x/width,pos.y/height
        local inside=(x<=.245 and x>=.19 and y>=.493 and y<=.565)
        step.x,step.y=.24*width,.50*height
        step.name="Cave entrance SW of Brewnall"
        if inside then
            if explored then
                step.x,step.y=.236*width,.517*height
                step.name="Frostmane Headhunters"
            else
                step.x,step.y=.212*width,.54*height
                step.name="Left passage to inner ledge"
            end
        end
        step.obj={Collected=kills,Needed=5}
        step.hint=kills==5 and "Kills done   •   Explore the inner cave" or
            explored and "Cave explored   •   Finish Headhunters" or
            "Kill Headhunters and explore inside"
        step.task=step.hint
    end
    list[#list+1]=step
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
local corpseRange=false
local lastScan=-100
local usePins=false
-- Always measure both positions on the same map, including a shared parent
-- when the spirit healer is across a zone boundary.
local deathSpot
local function xy(v,y)
    local x=v
    if v and type(v)~="number" then
        if v.GetXY then x,y=v:GetXY() else x,y=v.x,v.y end
    end
    if type(x)=="number" and type(y)=="number" and x>=0 and y>=0
        and x<=1 and y<=1 and (x>0 or y>0) then return x,y end
end
local function safe(fn,...)
    if type(fn)=="function" then
        local ok,a,b=pcall(fn,...)
        if ok then return a,b end
    end
end
local function rememberDeath()
    if not C_Map then return end
    local zone=safe(C_Map.GetBestMapForUnit,"player")
    if zone then
        local x,y=xy(safe(C_Map.GetPlayerMapPosition,zone,"player"))
        if x then return {zone=zone,x=x,y=y} end
    end
    local p,id,width,height=position()
    if id then return {zone=id,x=p.x/width,y=p.y/height} end
end
local function size(zone)
    local w,h=safe(C_Map.GetMapWorldSize,zone)
    if w and h and w>0 and h>0 then return w,h end
    if hbd then
        w,h=safe(hbd.GetZoneSize,hbd,zone)
        if w and h and w>0 and h>0 then return w,h end
    end
    if CreateVector2D and C_Map.GetWorldPosFromMapPos then
        local _,a=safe(C_Map.GetWorldPosFromMapPos,zone,CreateVector2D(0,0))
        local _,b=safe(C_Map.GetWorldPosFromMapPos,zone,CreateVector2D(.5,.5))
        if a and b then
            local n,l=a:GetXY()
            local s,r=b:GetXY()
            if l>r and n>s then return 2*(l-r),2*(n-s) end
        end
    end
end
local function corpseRoute()
    if not C_Map then return end
    local zone=safe(C_Map.GetBestMapForUnit,"player")
    local spot=deathSpot
    if not hbd and Questie and Questie.API and Questie.API.isReady and QuestieLoader then
        hbd=QuestieLoader:ImportModule("HBD")
    end
    local fallback
    for depth=1,4 do
        if not zone or zone<=0 then break end
        local info=safe(C_Map.GetMapInfo,zone)
        if info and info.mapType and info.mapType<2 then break end
        local px,py=xy(safe(C_Map.GetPlayerMapPosition,zone,"player"))
        if not px and hbd then
            local x,y,id=hbd:GetPlayerZonePosition()
            if id==zone then px,py=xy(x,y) end
        end
        if px then
            local x,y=xy(safe(C_DeathInfo and C_DeathInfo.GetCorpseMapPosition,zone))
            if not x and depth==1 and not C_DeathInfo then
                x,y=xy(safe(GetCorpseMapPosition))
            end
            local estimate=not x and spot and spot.zone==zone
            if estimate then x,y=spot.x,spot.y end
            if x then
                local width,height=size(zone)
                if width then
                    local route={p={x=px*width,y=py*height},body={x=x*width,y=y*height},
                        w=width,h=height,area=info and info.name,estimate=estimate}
                    if not estimate then return route end
                    fallback=route
                end
            end
        end
        zone=info and info.parentMapID
    end
    return fallback
end
local function navigate(p,goal,width,height)
    local d=addon.distance(p,goal)
    local facing=GetPlayerFacing()
    local near=d<8
    local dir=near and "Here" or addon.direction(p,goal,facing)
    local yards=math.floor(d+.5)
    nav:SetFormattedText("%s   %d yd    %.1f, %.1f",dir,yards,100*goal.x/width,100*goal.y/height)
    if not db.noArrow and facing then
        rotate(near and 0 or addon.bearing(p,goal,facing),near)
        meters:SetText(near and "Here" or yards.." yd")
        dial:Show()
    else dial:Hide() end
end
local function recovery()
    local ghost=UnitIsGhost and UnitIsGhost("player")
    local dead=ghost or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")
        and not (UnitIsFeignDeath and UnitIsFeignDeath("player")))
    if not dead then
        if deathMode then
            deathMode=nil
            lastScan,last,dirty=-100,nil,true
            rail:Show()
            layout()
        end
        deathSpot=nil
        return false
    end
    if not deathMode then
        deathMode=true
        target=nil
        counter:SetText("")
        fill:Hide()
        rail:Hide()
        detail:SetWidth(284)
        skipButton:SetEnabled(false)
        header:SetText("RECOVERY")
        nextUp:SetText("Quest guidance resumes when you revive.")
        spec:SetText("")
    end
    undo:SetEnabled(false)
    title:SetText(ghost and (corpseRange and "Body in range" or "Return to your body") or "You have died")
    if ghost then
        local route=safe(corpseRoute)
        if route then
            detail:SetText((route.estimate and "Last death position" or "Corpse")..
                (route.area and "  /  "..route.area or ""))
            spec:SetText(route.estimate and "Approximate location" or "Straight-line distance")
            navigate(route.p,route.body,route.w,route.h)
            return true
        end
    end
    dial:Hide()
    spec:SetText("")
    detail:SetText(ghost and "Waiting for corpse location" or "Release spirit to start navigation")
    nav:SetText(ghost and "Check the world map for the marker" or "Or wait for a resurrection")
    return true
end
local supplies=label(panel,13,169,284,"GameFontHighlightSmall",gold)
local function displaySupplies(text)
    if text=="" then text=nil end
    local visible=text and not db.compact
    supplies:SetShown(not not visible)
    if visible then supplies:SetText(text) end
    panel:SetHeight(db.compact and 120 or visible and 193 or 174)
end
function addon.applyStyle()
    local pref=addon.preferences
    if not pref then return end
    panel:SetScale(pref.scale/100)
    dial:SetScale(pref.scale/100)
    panel:SetAlpha(pref.opacity/100)
end
local lastDisplay
local function pointKey(zone,p)
    return string.format("%s:%s:%s:%.1f:%.1f",zone,p.id,p.kind,100*p.x/w,100*p.y/h)
end
-- Estimate the next stop from the selected destination, including when locked.
local function travelHint(list,zone,goal,pos)
    if not goal then return end
    if goal.hint then return goal.hint end
    if zone==1426 and goal.kind=="Return" and addon.distance(pos,goal)>900
        and math.abs(goal.x/w-.467)<.025 and math.abs(goal.y/h-.538)<.03
        and safe(GetBindLocation)=="Kharanos" then
        local count=safe(C_Item and C_Item.GetItemCount or GetItemCount,6948,false)
        local start,duration,enabled=safe(C_Container and C_Container.GetItemCooldown or GetItemCooldown,6948)
        if count and count>0 and start and duration and enabled~=0 and enabled~=false
            and (duration==0 or start+duration<=GetTime()) then return "Hearth to Kharanos for this turn-in" end
    end
    local closest,dist
    if zone then
        for i=2,#list do
            local d=addon.distance(goal,list[i])
            if d<120 and (not dist or d<dist) then closest,dist=list[i],d end
        end
    end
    if closest then return "|cffd6ac65NEARBY|r   "..closest.title end
    if zone==1426 and UnitLevel("player")>=12 and UnitLevel("player")<=17
        and safe(UnitFactionGroup,"player")=="Alliance" then
        for _,q in ipairs(list) do
            if q.kind=="Return" or q.level>=UnitLevel("player")-2 then return end
        end
        return "Next zone: Loch Modan to the east"
    end
end
local function update()
    if recovery() then
        if lastDisplay then displaySupplies(nil) lastDisplay=nil end
        return
    end
    local supply=(addon.preferences and addon.preferences.range and addon.closeUntil and GetTime()<addon.closeUntil)
        and "Too close - back up or use melee" or addon.maintenanceLine
    if db.compact then supply=nil end
    if lastDisplay~=supply then displaySupplies(supply) lastDisplay=supply end
    local pos,zone,width,height=position()
    local now=GetTime()
    if target and target.id==287 and zone==map and zone and last and addon.distance(pos,last)>12 then dirty=true end
    if (dirty and now-lastScan>=2) or zone~=map or now-lastScan>15 then
        if zone~=map then target=nil addon.passedEntrance=nil end
        map,w,h=zone,width,height
        local result={}
        if zone then
            local okPins,pins=pcall(collect,zone,w,h)
            if okPins then result=pins end
            do
                local ok,err=pcall(frostHold,result,pos,zone,w,h)
                if not ok then
                    if not addon.frostError then print("Lazy Frostmane: "..tostring(err)) end
                    addon.frostError=true
                end
            end
        end
        points=result
        usePins=#points>0
        if #points==0 then points=logPoints() end
        dirty,lastScan,last=false,now,nil
        local ok,msg=pcall(addon.talent)
        if not ok or msg:find("Check talent tree",1,true) then
            local pet=UnitName("pet")
            msg=pet and ("|cffd6ac65PET|r   "..pet.."    Level "..UnitLevel("pet")) or "No active pet"
        end
        spec:SetText(msg)
    end
    local mapped=usePins and zone
    local entrance=mapped and db.focus and db.entrances and db.entrances[db.focus]
    if entrance and entrance.zone==zone and addon.passedEntrance~=db.focus and addon.distance(pos,entrance)<15 then
        addon.passedEntrance=db.focus
        last=nil
        entrance=nil
    end
    if not last or mapped and addon.distance(pos,last)>25 then
        local candidates=points
        if mapped and db.rejected and next(db.rejected) then
            candidates={}
            for _,p in ipairs(points) do
                if not db.rejected[pointKey(zone,p)] then candidates[#candidates+1]=p end
            end
        end
        local list=addon.route(candidates,mapped and pos or {x=0,y=0},UnitLevel("player"),skip,target and target.id)
        if db.focus then
            for i,p in ipairs(list) do
                if p.id==db.focus then
                    table.remove(list,i)
                    table.insert(list,1,p)
                    break
                end
            end
        end
        target=list[1]
        if db.focus and (not target or target.id~=db.focus) then
            target=nil
        end
        if target and target.kind=="Do" and entrance and entrance.zone==zone and addon.passedEntrance~=db.focus then
            target={id=target.id,kind="Do",title=target.title,level=target.level,
                x=entrance.x,y=entrance.y,name="Saved cave entrance",obj=target.obj,
                hint="Approach within 15 yd for the objective"}
        end
        last=pos
        local rank=target and target.level>0 and ("  /  LV "..target.level) or ""
        local verb=target and ({Do="OBJECTIVE",Return="TURN IN",["Pick up"]="PICK UP"})[target.kind]
        header:SetText((target and db.focus==target.id and "LOCKED" or verb or "LAZY GUIDE")..rank)
        title:SetText(target and target.title or db.focus and "Locked quest has no local pin" or "No solo steps found")
        local o=target and target.obj
        local total=o and tonumber(o.Needed)
        local count=o and tonumber(o.Collected)
        local ratio=0
        local status=""
        if target and target.kind=="Return" then ratio=1 status="Ready"
        elseif total and total>0 and count then
            ratio=math.min(1,math.max(0,count/total))
            status=count.."/"..total
        end
        counter:SetText(status)
        fill:SetShown(ratio>0)
        fill:SetWidth(math.max(1,284*ratio))
        detail:SetWidth(status=="" and 284 or 230)
        detail:SetText(target and (target.name or target.task or "Quest log only") or db.focus and "/lazy guide unlock to resume" or "Undo a skip or check another area.")
        skipButton:SetEnabled(target~=nil)
        nextUp:SetText(travelHint(list,mapped,target,pos) or list[2] and "|cffd6ac65NEXT|r   "..list[2].kind.."  "..list[2].title or "No more local suggestions")
    end
    if target and mapped then
        navigate(pos,target,w,h)
    else
        dial:Hide()
        nav:SetText(QuestieLoader and "No local waypoint" or "/lazy guide enable  •  Questie map pins")
    end
end
local elapsed=0
panel:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.08 then return end
    elapsed=0
    local ok,err=pcall(update)
    if not ok then
        panel:Hide()
        print("Lazy guide paused. "..tostring(err))
    end
end)
panel:RegisterEvent("PLAYER_LOGIN")
panel:RegisterEvent("QUEST_LOG_UPDATE")
pcall(panel.RegisterEvent,panel,"QUEST_TURNED_IN")
panel:RegisterEvent("PLAYER_LEVEL_UP")
pcall(panel.RegisterEvent,panel,"CORPSE_IN_RANGE")
pcall(panel.RegisterEvent,panel,"CORPSE_OUT_OF_RANGE")
panel:RegisterEvent("PLAYER_DEAD")
panel:RegisterEvent("PLAYER_ALIVE")
panel:RegisterEvent("PLAYER_UNGHOST")
panel:RegisterEvent("PLAYER_ENTERING_WORLD")
panel:RegisterEvent("UNIT_PET")
panel:RegisterEvent("ZONE_CHANGED_NEW_AREA")
pcall(panel.RegisterEvent,panel,"CHARACTER_POINTS_CHANGED")
panel:SetScript("OnEvent",function(_,event,id)
    if event=="CORPSE_IN_RANGE" then corpseRange=true end
    if event=="CORPSE_OUT_OF_RANGE" or event=="PLAYER_UNGHOST" or event=="PLAYER_DEAD" then corpseRange=false end
    if event=="PLAYER_DEAD" then
        deathSpot=safe(rememberDeath)
    elseif event=="PLAYER_UNGHOST" then
        deathSpot=nil
    end
    if event=="QUEST_TURNED_IN" and db and db.focus==id then db.focus=nil last=nil end
    if event=="PLAYER_LOGIN" then
        RageKowGuideDB=RageKowGuideDB or {}
        db=RageKowGuideDB
        if db.on==nil then db.on=select(2,UnitClass("player"))=="HUNTER" end
        place(panel,"","TOPLEFT",24,-115)
        place(dial,"arrow","TOP",0,-24)
        layout()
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
    if cmd=="entrance" then
        if not target or target.kind~="Do" or not usePins or deathMode then
            print("Lazy: Select a local quest objective first.") return
        end
        local p,z=position()
        if not z or z~=map then return end
        db.focus=target.id
        db.entrances=db.entrances or {}
        db.entrances[db.focus]={zone=z,x=p.x,y=p.y}
        addon.passedEntrance=db.focus
        print("Lazy: Saved your location as the entrance for "..target.title)
    elseif cmd=="forget" then
        local id=db.focus or (target and target.id)
        if id and db.entrances then db.entrances[id]=nil end
        last=nil
    elseif cmd=="lock" then
        if not target or deathMode then print("Lazy: No quest to lock.") return end
        db.focus=target.id
        addon.passedEntrance=nil
        last=nil
    elseif cmd=="unlock" then db.focus=nil last=nil
    elseif cmd=="reject" then
        if target and target.name=="Saved cave entrance" then print("Lazy: Use /lazy guide forget for saved entrances.") return end
        if not target or not usePins or not map or deathMode then print("Lazy: No active map pin.") return end
        db.rejected=db.rejected or {}
        db.rejected[pointKey(map,target)]=true
        print("Lazy: Ignored this location. /lazy guide restore clears ignored pins.")
        last=nil
    elseif cmd=="restore" then db.rejected={} last=nil end
    if cmd=="frost" then
        print("Lazy - Frostmane Hold route selected. Look for Cave entrance SW of Brewnall.")
        db.focus=287
        skip[287]=nil
        lastScan=-100
        last=nil
    end
    if cmd=="reset" then db.focus=nil skip,history={},{} last=nil target=nil end
    if cmd=="compact" then db.compact=not db.compact end
    if cmd=="arrow" then db.noArrow=not db.noArrow end
    if cmd=="home" then
        db.x,db.y,db.arrowx,db.arrowy=nil,nil,nil,nil
        place(panel,"","TOPLEFT",24,-115)
        place(dial,"arrow","TOP",0,-24)
    end
    layout()
    db.on=true
    dirty=true
    panel:Show()
end
