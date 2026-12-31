-- Run from the addon folder with Lua 5.4 or pandoc lua.
local unpack = table.unpack or unpack
local event, combat, whisper, timers = nil,false,"popout",{}
local channels={General=1,LocalDefense=3}
SlashCmdList,ChatTypeInfo,NUM_CHAT_WINDOWS={},{},10
for n=1,10 do ChatTypeInfo["CHANNEL"..n]={r=1,g=1,b=1} end
function CreateFrame()
    return {RegisterEvent=function() end, SetScript=function(_,_,f) event=f end}
end
function GetLocale() return "enUS" end
function InCombatLockdown() return combat end
function GetCVar() return whisper end
function SetCVar(_,v) whisper=v end
C_Timer={After=function(_,f) table.insert(timers,f) end}
local function fire(e)
    event(nil,e)
    while #timers>0 do table.remove(timers,1)() end
end
local function frame(n,name)
    local f={name=name,groups={},channelList={}}
    function f:GetID() return n end
    function f:AddMessageGroup(k) self.groups[k]=true end
    function f:RemoveMessageGroup(k) self.groups[k]=nil end
    function f:RemoveAllMessageGroups() self.groups={} end
    function f:RemoveAllChannels() self.channelList={} end
    function f:AddChannel(k) self.channelList[k]=k end
    function f:RemoveChannel(k) self.channelList[k]=nil end
    _G["ChatFrame"..n]=f
    return f
end
function GetChatWindowInfo(n) return (_G["ChatFrame"..n] or {}).name end
function GetChatWindowMessages()
    local t={}
    for k in pairs(ChatFrame1.groups) do table.insert(t,k) end
    return unpack(t)
end
function GetChatWindowChannels() return "General",1,"Trade",2,"LocalDefense",22 end
function FCF_OpenNewWindow(name)
    for n=1,10 do if not GetChatWindowInfo(n) then return frame(n,name) end end
end
function FCF_Close(f) _G["ChatFrame"..f:GetID()]=nil end
function GetChannelName(k) return channels[k] or 0 end
function JoinPermanentChannel(k) channels[k]=({World=5,LookingForGroup=4})[k] end
function LeaveChannelByName(k) channels[k]=nil end
function ChangeChatColor(k,r,g,b) ChatTypeInfo[k]={r=r,g=g,b=b} end
local selected
function FCF_SelectDockFrame(f) selected=f end
local main=frame(1,"General")
main.groups={SAY=true,GUILD=true,OFFICER=true,WHISPER=true,PARTY=true,CHANNEL=true}
main:AddChannel("General")
main:AddChannel("Trade")
local log,voice,existing=frame(2,"Combat Log"),frame(3,"Voice"),frame(4,"Social")
local function login()
    dofile("RageKowLazyAddon.lua")
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD")
end
combat=true
login()
assert(not ChatFrame5)
combat=false
fire("PLAYER_REGEN_ENABLED")
assert(ChatFrame5 and ChatFrame5.name=="RK Social" and ChatFrame6.name=="Public")
assert(ChatFrame7.name=="Guild" and ChatFrame7.groups.GUILD and ChatFrame7.groups.OFFICER)
assert(not ChatFrame5.groups.GUILD and not ChatFrame5.groups.OFFICER and ChatFrame5.groups.WHISPER and ChatFrame5.groups.PARTY)
assert(main.groups.SAY and not main.groups.GUILD and whisper=="inline")
assert(ChatFrame6.channelList.World and ChatFrame6.channelList.LookingForGroup)
channels.Trade=2
main:AddChannel("Trade")
fire("CHANNEL_UI_UPDATE")
assert(not main.channelList.Trade and ChatFrame6.channelList.Trade and ChatTypeInfo.CHANNEL2.r<1)
login()
SlashCmdList.RAGEKOWLAZY("setup")
assert(ChatFrame7.name=="Guild" and not ChatFrame8)
SlashCmdList.RAGEKOWLAZY("guild")
assert(selected==ChatFrame7)
combat=true
SlashCmdList.RAGEKOWLAZY("undo")
fire("CHANNEL_UI_UPDATE")
combat=false
fire("PLAYER_REGEN_ENABLED")
assert(not ChatFrame5 and not ChatFrame6 and not ChatFrame7 and main.groups.OFFICER and main.groups.GUILD and main.channelList.Trade)
assert(whisper=="popout" and ChatTypeInfo.CHANNEL2.r==1 and not channels.World)
login()
assert(not ChatFrame5 and ChatFrame2==log and ChatFrame3==voice and ChatFrame4==existing)
print("PASS: combat deferral, tab conflict, routing, city entry, reload, undo, persistence")

-- Upgrade a two-tab save with a user-owned Guild and no space left.
local existingGuild=frame(5,"Guild")
local social=frame(6,"RK Social")
social.groups={GUILD=true,OFFICER=true,PARTY=true}
frame(7,"Public")
for i=8,10 do frame(i,"Other"..i) end
RageKowLazyDB={original={"GUILD","OFFICER","PARTY","CHANNEL"},localChannels={},
    tabs={Social="RK Social",Public="Public"},colors={},joined={}}
login()
assert(social.groups.GUILD and social.groups.OFFICER and not next(existingGuild.groups))
FCF_Close(ChatFrame10)
SlashCmdList.RAGEKOWLAZY("setup")
assert(ChatFrame10.name=="RK Guild" and ChatFrame10.groups.GUILD and ChatFrame10.groups.OFFICER)
assert(not social.groups.GUILD and not social.groups.OFFICER and social.groups.PARTY)
SlashCmdList.RAGEKOWLAZY("undo")
assert(ChatFrame5==existingGuild and not ChatFrame10 and main.groups.GUILD and main.groups.OFFICER)
print("PASS: Guild migration, existing tab protection, no-space fallback, shortcut and undo")
