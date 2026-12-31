local a={}
for _,file in ipairs({"Hunter","Route"}) do assert(loadfile(file..".lua"))("test",a) end
local me={x=0,y=0}
local function pin(id,x,lvl,kind,group) return {id=id,x=x,y=0,level=lvl,kind=kind,group=group} end
local list=a.route({pin(1,5,19,"Do"),pin(2,25,12,"Do"),pin(3,80,13,"Return"),
    pin(4,1,12,"Do",true),pin(2,100,12,"Do"),pin(5,1,4,"Pick up")},me,13,{})
assert(#list==2 and list[1].id==3 and list[2].yards==25)
assert(a.direction(me,{x=10,y=0},0)=="Right")
assert(a.direction(me,{x=-10,y=0},math.pi/2)=="Ahead")
assert(a.direction(me,{x=0,y=10},nil)=="S")
local talents={{"Endurance Training",5},{"Deadly Aspects",5},{"Focused Fire",2}}
local opener=1
function UnitClass() return "Hunter","HUNTER" end
function UnitLevel() return 13 end
function GetNumTalents(tree) return tree==1 and #talents or 0 end
function GetTalentInfo(_,i)
    return talents[i][1],nil,i==3 and 2 or 1,1,i==opener and 4 or 0,talents[i][2],false,true
end
assert(a.talent()=="4/0/0  Endurance Training 5/5")
opener=2
assert(a.talent()=="4/0/0  Deadly Aspects 5/5")
local lines,buttons={},{}
local function widget()
    local f={scripts={}}
    function f:SetScript(k,v) self.scripts[k]=v end
    function f:SetText(t) self.text=t end
    function f:SetFormattedText(...) self.text=string.format(...) end
    function f:CreateLine() return widget() end
    function f:SetStartPoint(_,_,x,y) self.sx=x self.sy=y end
    function f:SetEndPoint(_,_,x,y) self.ex=x self.ey=y end
    function f:SetShown(v) self.visible=v end
    function f:CreateTexture() return widget() end
    function f:CreateFontString() local l=widget() lines[#lines+1]=l return l end
    function f:Show() self.visible=true end
    function f:Hide() self.visible=false end
    return setmetatable(f,{__index=function() return function() end end})
end
local panel,dial
function CreateFrame(kind,name)
    local w=widget()
    if name=="RageKowCompass" then dial=w elseif kind=="Frame" then panel=w else buttons[#buttons+1]=w end
    return w
end
StaticPopupDialogs,SlashCmdList={},{}
local now=0
function GetTime() return now end
function GetPlayerFacing() return 0 end
C_QuestLog={GetNumQuestLogEntries=function() return 1 end,
    GetInfo=function() return {title="Local test",questID=7,level=12} end,
    GetQuestObjectives=function() return {{text="Find targets 1/3"}} end}
assert(loadfile("Guide.lua"))("test",a)
local function tick(dt)
    now=now+dt
    panel.scripts.OnUpdate(panel,dt)
    assert(panel.visible)
end
panel.scripts.OnEvent(panel,"PLAYER_LOGIN")
tick(1)
assert(lines[3].text=="Find targets 1/3")
local hbd={GetPlayerZonePosition=function() return .5,.5,77 end,GetZoneSize=function() return 1000,800 end}
local modules={HBD=hbd,QuestieMap={questIdFrames={[12]={"TestPin"},[7]={"TestObjective"}}},
    QuestieCompat={GetQuestLogIndexByID=function(id) return id==7 and 1 or 0 end},
    QuestieDB={IsGroupQuest=function() end,IsDungeonQuest=function() end,IsRaidQuest=function() end}}
QuestieLoader={ImportModule=function(_,n) return modules[n] end}
Questie={API={isReady=true}}
TestPin={x=55,y=50,UiMapID=77,data={Id=12,Name="Test NPC",Type="available",QuestData={level=12,name="Nearby"}}}
TestObjective={x=70,y=50,UiMapID=77,data={Id=7,Name="Target",ObjectiveData={Collected=3,Needed=10},QuestData={level=13,name="Far"}}}
tick(3)
assert(lines[2].text=="Nearby" and lines[4].text:find("Right   50 yd"))
assert(dial.visible and lines[8].text=="50 yd")
assert(math.abs(a.bearing(me,{x=10,y=0},0)+math.pi/2)<.001)
buttons[5].scripts.OnClick()
tick(.1)
assert(not dial.visible)
buttons[5].scripts.OnClick()
buttons[4].scripts.OnClick()
assert(not lines[5].visible)
buttons[2].scripts.OnClick()
tick(.1)
assert(lines[7].text=="3/10")
buttons[3].scripts.OnClick()
tick(.1)
assert(lines[2].text=="Nearby")
buttons[2].scripts.OnClick()
tick(3)
assert(lines[2].text=="Far")
TestObjective.data.Type="complete"
panel.scripts.OnEvent(panel,"QUEST_LOG_UPDATE")
tick(3)
assert(lines[2].text=="Far" and lines[7].text=="Ready")
SlashCmdList.RKLEVEL("off")
assert(not panel.visible)
print("PASS: talent choices, distance, direction, filtering, log fallback, map pins, skip, turn-in, hide")
assert(a.direction(me,{x=0,y=-1},0)=="Ahead")
assert(a.direction(me,{x=0,y=1},0)=="Behind")
assert(a.direction(me,{x=-1,y=0},0)=="Left")
assert(a.direction(me,{x=1,y=0},math.pi*1.5)=="Ahead")
SlashCmdList.RKLEVEL("reset")
hbd.GetPlayerZonePosition=function() return .551,.5,77 end
tick(3)
assert(lines[8].text=="Here")
SlashCmdList.RKLEVEL("home")
Questie.API.isReady=false
tick(1)
assert(not dial.visible)
print("PASS: compass orientation, arrival, map loss, progress, compact mode, undo")
-- Rage Kow near Shimmer Ridge. A possible spawn is 25 yards away.
C_Map={GetMapInfo=function() return {name="Dun Morogh"} end}
Questie.API.isReady=true
hbd.GetPlayerZonePosition=function() return .406,.433,77 end
modules.QuestieCompat.GetQuestLogIndexByID=function(id) return id==287 and 1 or 0 end
local kills,explored=1,false
C_QuestLog.GetInfo=function() return {title="Frostmane Hold",questID=287,level=9} end
C_QuestLog.GetQuestObjectives=function() return {
 {text="Frostmane Headhunter slain",numFulfilled=kills,numRequired=5,finished=kills==5},
 {text="Fully explore Frostmane Hold",finished=explored,numRequired=1}} end
FrostPin={UiMapID=77,x=40.9,y=43.8,data={Id=287,Name="Frostmane Headhunter",
 ObjectiveData={Collected=1,Needed=5},QuestData={level=9,name="Frostmane Hold"}}}
modules.QuestieMap.questIdFrames[287]={"FrostPin"}
SlashCmdList.RKLEVEL("frost")
tick(3)
assert(lines[4].text:find("24.0, 50.0",1,true) and lines[7].text=="1/5")
hbd.GetPlayerZonePosition=function() return .24,.50,77 end
tick(3)
assert(lines[4].text:find("21.2, 54.0",1,true))
kills=5
panel.scripts.OnEvent(panel,"QUEST_LOG_UPDATE")
tick(3)
assert(lines[7].text=="5/5" and lines[4].text:find("21.2, 54.0",1,true))
kills,explored=3,true
panel.scripts.OnEvent(panel,"QUEST_LOG_UPDATE")
tick(3)
assert(lines[4].text:find("23.6, 51.7",1,true))
kills=5
panel.scripts.OnEvent(panel,"QUEST_LOG_UPDATE")
tick(3)
assert(lines[7].text=="Ready" and lines[4].text:find("46.7, 53.8",1,true))
panel.scripts.OnEvent(panel,"QUEST_TURNED_IN",287)
assert(not RageKowGuideDB.focus)
print("PASS: Frostmane Hold entrance, exploration, both completion orders, turn-in and focus release")
-- Screenshot: current position 37.9,45.4 with a distracting 40.9,43.8 spawn.
hbd.GetPlayerZonePosition=function() return .379,.454,1426 end
hbd.GetZoneSize=function() return 4925,3283 end
FrostPin.UiMapID=1426
kills,explored=1,false
C_Map.GetMapInfo=function() return nil end
C_QuestLog.GetInfo=function() return nil end
SlashCmdList.RKLEVEL("frost")
tick(3)
assert(lines[4].text:find("24.0, 50.0",1,true),lines[4].text)
assert(lines[7].text=="1/5" and lines[4].text:find("Left",1,true))
C_QuestLog.GetQuestObjectives=function() error("log unavailable") end
tick(16)
assert(lines[4].text:find("24.0, 50.0",1,true) and lines[7].text=="1/5")
C_QuestLog.GetInfo=function() return {title="Frostmane Hold",questID=287,level=9} end
modules.QuestieMap.questIdFrames=nil
tick(16)
assert(lines[4].text:find("24.0, 50.0",1,true))
print("PASS: Shimmer Ridge outlier rejected with missing map label, log metadata or pin collection")

-- The ghost starts at a graveyard. Keep quest focus, but hide its marker.
local dead,ghost,feign=false,false,false
function UnitIsDeadOrGhost() return dead or ghost end
function UnitIsGhost() return ghost end
function UnitIsFeignDeath() return feign end
local zone,here=1426,{x=.60,y=.40}
C_Map.GetBestMapForUnit=function() return zone end
C_Map.GetPlayerMapPosition=function(id) if id==zone then return here end end
C_Map.GetMapWorldSize=function() return 1000,800 end
local function signal(e)
    panel.scripts.OnEvent(panel,e)
    tick(.1)
end
dead,feign=true,true
signal("PLAYER_DEAD")
assert(lines[2].text=="Frostmane Hold")
feign=false
signal("PLAYER_DEAD")
assert(lines[2].text=="You have died" and not dial.visible)
ghost=true
here={x=.5,y=.4}
C_DeathInfo={GetCorpseMapPosition=function() return {x=0,y=0} end}
signal("PLAYER_ALIVE")
assert(dial.visible and lines[4].text:find("Right   100 yd") and lines[6].text=="Approximate location")
C_DeathInfo.GetCorpseMapPosition=function() return {GetXY=function() return .5,.15 end} end
tick(.1)
assert(lines[4].text:find("Ahead   200 yd") and lines[8].text=="200 yd")
here={x=.5,y=.15}
tick(.1)
assert(lines[8].text=="Here")
zone=1427
C_DeathInfo.GetCorpseMapPosition=function() return nil end
tick(.1)
assert(not dial.visible and lines[3].text=="Waiting for corpse location")
C_Map.GetMapInfo=function(id) return {name="Test",mapType=id==13 and 2 or 3,parentMapID=13} end
C_Map.GetPlayerMapPosition=function() return {x=.5,y=.5} end
C_DeathInfo.GetCorpseMapPosition=function(id) if id==13 then return {x=.3,y=.5} end end
tick(.1)
assert(dial.visible and lines[4].text:find("Left   200 yd"))
ghost,dead=false,false
signal("PLAYER_UNGHOST")
assert(lines[2].text=="Frostmane Hold" and RageKowGuideDB.focus==287)
ghost=true
zone=1426
C_DeathInfo=nil
GetCorpseMapPosition=function() return .5,.625 end
tick(.1)
assert(lines[4].text:find("Behind   100 yd"))
GetCorpseMapPosition=nil
tick(.1)
assert(not dial.visible)
ghost=false
signal("PLAYER_UNGHOST")
assert(lines[2].text=="Frostmane Hold")
print("PASS: Feign Death, release, estimated and live markers, arrival, parent map, legacy API, resurrection")
signal("CORPSE_IN_RANGE")
ghost=true
tick(.1)
assert(lines[2].text=="Body in range")
signal("CORPSE_OUT_OF_RANGE")
assert(lines[2].text=="Return to your body")
ghost=false
signal("PLAYER_UNGHOST")
SlashCmdList.RKLEVEL("reject")
tick(3)
assert(not dial.visible and lines[2].text:find("Locked quest"))
SlashCmdList.RKLEVEL("restore")
tick(3)
assert(lines[2].text=="Frostmane Hold")
panel.scripts.OnMouseUp(panel,"RightButton")
assert(not RageKowGuideDB.focus)
tick(3)
SlashCmdList.RKLEVEL("lock")
assert(RageKowGuideDB.focus==287)
SlashCmdList.RKLEVEL("entrance")
hbd.GetPlayerZonePosition=function() return .41,.48,1426 end
SlashCmdList.RKLEVEL("lock")
tick(3)
assert(lines[3].text=="Saved cave entrance")
hbd.GetPlayerZonePosition=function() return .379,.454,1426 end
tick(3)
assert(lines[3].text~="Saved cave entrance")
SlashCmdList.RKLEVEL("forget")
assert(not RageKowGuideDB.entrances[287])
a.maintenanceLine="Brisket 98%   Ammo 123   6 free"
SlashCmdList.RKLEVEL("compact")
tick(1)
assert(lines[9].text==a.maintenanceLine)
GetTalentInfo=function(tree,i) return {name=talents[i][1],rank=i==2 and 4 or 0,maxRank=5,tier=1} end
assert(a.talent()=="4/0/0  Deadly Aspects 5/5")
print("PASS: recovery range, rejected pins, quest lock, saved entrances, supplies, table talent API")
local function mapPin(id,x,y,kind)
    return {UiMapID=1426,x=x,y=y,data={Id=id,Type=kind,Name="Example",
        QuestData={level=9,name="Quest "..id}}}
end
TestReturn=mapPin(81,46.7,53.8,"complete")
TestPickup=mapPin(82,47,54,"available")
modules.QuestieMap.questIdFrames={[81]={"TestReturn"},[82]={"TestPickup"}}
modules.QuestieCompat.GetQuestLogIndexByID=function(id) return id==81 and 1 or 0 end
SlashCmdList.RKLEVEL("reset")
tick(16)
assert(lines[5].text:find("NEARBY"))
function GetBindLocation() return "Kharanos" end
function GetItemCount() return 1 end
function GetItemCooldown() return 0,0,1 end
hbd.GetPlayerZonePosition=function() return .2,.5,1426 end
tick(16)
assert(lines[5].text:find("Hearth to Kharanos"))
function GetItemCooldown() return GetTime(),3600,1 end
tick(16)
assert(not lines[5].text:find("Hearth"))
modules.QuestieMap.questIdFrames[81]=nil
function UnitFactionGroup() return "Alliance" end
tick(16)
assert(lines[5].text:find("Loch Modan"))
print("PASS: destination clusters, Hearthstone cooldown, Loch Modan hint")
