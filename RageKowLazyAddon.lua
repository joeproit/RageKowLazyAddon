local _,addon=...
-- RageKow's Lazy Addon, English WoW Forever
local events = CreateFrame("Frame")
local db, pending, initialized
local guildGroups = {GUILD=true, OFFICER=true}
local groups = {"GUILD","OFFICER","PARTY","PARTY_LEADER","WHISPER",
                "BN_WHISPER","BN_WHISPER_INFORM","INSTANCE_CHAT","INSTANCE_CHAT_LEADER"}
local channels = {
    {"General", .95,.83,.48}, {"LocalDefense", 1,.43,.32},
    {"Trade", .36,.91,.93}, {"LookingForGroup", .55,1,.56}, {"World", .78,.62,1}
}
local function say(msg)
    print("|cff75dfbfRageKow|r " .. msg)
end
local function call(frame, method, ...)
    if frame[method] then return frame[method](frame, ...) end
    return _G["ChatFrame_" .. method](frame, ...)
end
local function contains(list, name)
    for _,v in pairs(list) do
        if type(v) == "string" and (v == name or v:find(name.." - ",1,true)==1) then return true end
    end
    return false
end
local function lookup(name)
    for id=1,NUM_CHAT_WINDOWS do
        if GetChatWindowInfo(id)==name then return _G["ChatFrame"..id] end
    end
end
local function tab(label)
    local name = db.tabs[label] or label
    local f = lookup(name)
    if f and db.tabs[label] then return f end
    if f then
        name = "RK "..label
        if lookup(name) then error("Rename the existing "..name.." tab first.") end
    end
    f = FCF_OpenNewWindow(name)
    if not f then error("No free chat tab for "..name) end
    db.tabs[label] = name
    call(f,"RemoveAllMessageGroups")
    call(f,"RemoveAllChannels")
    return f
end
local function number(name)
    return (GetChannelName(name) or 0)
end
local function paint(row)
    local n = number(row[1])
    if n<=0 or not ChangeChatColor then return end
    local key = "CHANNEL"..n
    local old = ChatTypeInfo[key]
    if not old then return end
    if not db.colors[key] then db.colors[key]={old.r,old.g,old.b} end
    if math.abs(old.r-row[2])>.005 or math.abs(old.g-row[3])>.005 or math.abs(old.b-row[4])>.005 then
        ChangeChatColor(key,row[2],row[3],row[4])
    end
end
local function setup()
    if not db.original then
        db.original = {GetChatWindowMessages(1)}
        db.localChannels = {GetChatWindowChannels(1)}
        db.tabs,db.colors,db.joined = {},{},{}
    end
    local social, public = tab("Social"),tab("Public")
    -- Older layouts already have these two groups in Social. Move them
    -- only after a destination is available. Keep Social as the fallback.
    local ok,guild = pcall(tab,"Guild")
    if not ok then
        say(tostring(guild)..". Guild chat stays in Social. Retry with /lazy setup.")
        guild=nil
    end
    for _,name in ipairs(groups) do
        if guildGroups[name] or contains(db.original,name) or (ChatTypeGroup and ChatTypeGroup[name]) then
            local dest = guildGroups[name] and guild or social
            call(dest,"AddMessageGroup",name)
            if dest~=social then call(social,"RemoveMessageGroup",name) end
            call(ChatFrame1,"RemoveMessageGroup",name)
        end
    end
    if social.ReceiveAllPrivateMessages then social:ReceiveAllPrivateMessages() end
    if GetCVar and SetCVar and GetCVar("whisperMode") then
        RageKowLazyAccount.whispers = RageKowLazyAccount.whispers or GetCVar("whisperMode")
        SetCVar("whisperMode","inline")
    end
    call(public,"AddMessageGroup","CHANNEL")
    call(ChatFrame1,"AddMessageGroup","CHANNEL")
    for i,row in ipairs(channels) do
        local name = row[1]
        local dest = i<=2 and ChatFrame1 or public
        if number(name)==0 then
            local join = JoinPermanentChannel or JoinChannelByName
            if join then
                if not contains(db.localChannels,name) then db.joined[name]=true end
                join(name,"",dest:GetID(),1)
            end
        end
        call(dest,"AddChannel",name)
        if i>2 then call(ChatFrame1,"RemoveChannel",name) end
        paint(row)
    end
    if FCF_SelectDockFrame then FCF_SelectDockFrame(ChatFrame1) end
    initialized=true
end
local function undo()
    db.disabled=true
    if not db.original then return end
    for _,name in ipairs(groups) do
        if contains(db.original,name) then call(ChatFrame1,"AddMessageGroup",name) end
    end
    for key,rgb in pairs(db.colors) do ChangeChatColor(key,rgb[1],rgb[2],rgb[3]) end
    if RageKowLazyAccount.whispers then
        SetCVar("whisperMode",RageKowLazyAccount.whispers)
        RageKowLazyAccount.whispers=nil
    end
    for _,name in pairs(db.tabs) do
        local f=lookup(name)
        if f and f:GetID()>2 then FCF_Close(f) end
    end
    for _,row in ipairs(channels) do
        local name=row[1]
        if contains(db.localChannels,name) then call(ChatFrame1,"AddChannel",name)
        else call(ChatFrame1,"RemoveChannel",name) end
        if db.joined[name] and number(name)>0 then LeaveChannelByName(name) end
    end
    if not contains(db.original,"CHANNEL") then call(ChatFrame1,"RemoveMessageGroup","CHANNEL") end
    RageKowLazyDB={disabled=true}
    db=RageKowLazyDB
    initialized=false
    say("Chat layout restored. Use /lazy setup to enable again.")
end
local refresh
local function run(fn)
    if InCombatLockdown() then
        if fn~=refresh and pending~=undo then pending=fn end
        return
    end
    local ok,err=pcall(fn)
    if not ok then say(tostring(err).."  Try /lazy undo.") end
end
refresh=function()
    if not initialized or db.disabled then return end
    local public=lookup(db.tabs.Public)
    if not public then return end
    for i,row in ipairs(channels) do
        local name=row[1]
        if number(name)>0 then
            if i>2 then
                if not contains(public.channelList or {GetChatWindowChannels(public:GetID())},name) then call(public,"AddChannel",name) end
                if contains(ChatFrame1.channelList or {},name) then call(ChatFrame1,"RemoveChannel",name) end
            end
            paint(row)
        end
    end
end
local queued=false
local function schedule()
    if queued then return end
    queued=true
    C_Timer.After(1,function()
        queued=false
        if not db.disabled then run(initialized and refresh or setup) end
    end)
end
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("CHANNEL_UI_UPDATE")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then
        RageKowLazyAccount=RageKowLazyAccount or {}
        RageKowLazyDB=RageKowLazyDB or {}
        db=RageKowLazyDB
        if GetLocale()~="enUS" and GetLocale()~="enGB" then
            db.disabled=true
            say("Automatic setup requires an English client.")
        end
    elseif event=="PLAYER_REGEN_ENABLED" and pending then
        local fn=pending
        pending=nil
        run(fn)
    elseif db and not db.disabled and (event=="PLAYER_ENTERING_WORLD" or initialized and event=="CHANNEL_UI_UPDATE") then
        schedule()
    end
end)
SLASH_RAGEKOWLAZY1="/lazy"
SLASH_RAGEKOWLAZY2="/rklazy"
SlashCmdList.RAGEKOWLAZY=function(msg)
    msg=msg:lower():match("^%s*(.-)%s*$")
    if msg=="settings" then return addon.settings() end
    if msg=="status" then return addon.maintenance() end
    if msg=="guild" then
        if db.disabled then say("Chat setup is off. Use /lazy setup to enable it.") return end
        local f=db.tabs and db.tabs.Guild and lookup(db.tabs.Guild)
        if not f then say("Guild tab unavailable. Use /lazy setup outside combat.") return end
        if FCF_SelectDockFrame then FCF_SelectDockFrame(f) end
        return
    end
    if msg=="combat" or msg:match("^combat%s") then
        return SlashCmdList.RKCOMBAT(msg:sub(7):match("^%s*(.*)$"))
    end
    if msg=="guide" or msg:match("^guide%s") then
        return SlashCmdList.RKLEVEL(msg:sub(6):match("^%s*(.*)$"))
    end
    if msg=="undo" then run(undo)
    elseif msg=="setup" then db.disabled=false run(setup)
    else
        say((db.disabled and "Disabled" or initialized and "Active" or "Waiting").."  /lazy settings  /lazy status  /lazy guild  /lazy combat  /lazy guide  /lazy setup  /lazy undo")
        for _,row in ipairs(channels) do
            local n=number(row[1])
            say(row[1].."  "..(n>0 and "/"..n or "offline"))
        end
    end
end
