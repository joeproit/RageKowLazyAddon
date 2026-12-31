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
    function f:CreateTexture() return widget() end
    function f:CreateFontString() local l=widget() lines[#lines+1]=l return l end
    function f:Show() self.visible=true end
    function f:Hide() self.visible=false end
    return setmetatable(f,{__index=function() return function() end end})
end
local panel
function CreateFrame(kind)
    local w=widget()
    if kind=="Frame" then panel=w else buttons[#buttons+1]=w end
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
TestObjective={x=70,y=50,UiMapID=77,data={Id=7,Name="Target",ObjectiveData={},QuestData={level=13,name="Far"}}}
tick(3)
assert(lines[2].text=="Pick up  Nearby" and lines[4].text:find("Right   50 yd"))
buttons[2].scripts.OnClick()
tick(3)
assert(lines[2].text=="Do  Far")
TestObjective.data.Type="complete"
panel.scripts.OnEvent(panel,"QUEST_LOG_UPDATE")
tick(3)
assert(lines[2].text=="Return  Far")
SlashCmdList.RKLEVEL("off")
assert(not panel.visible)
print("PASS: talent choices, distance, direction, filtering, log fallback, map pins, skip, turn-in, hide")
