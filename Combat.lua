-- Manage the existing character macro without moving any action buttons.
local events = CreateFrame("Frame")
local name = "RK Spam Shot"
local stock = [[#showtooltip [mod:shift] Arcane Shot; [mod:ctrl] Serpent Sting; Auto Shot
/cast [harm,nodead] !Auto Shot
/cast [mod:shift,harm,nodead] Arcane Shot; [mod:ctrl,harm,nodead] Serpent Sting]]
local function clean(body)
    return (body or ""):gsub("\r",""):gsub("%s+$","")
end
local function say(text)
    print("|cffffcf76LazyCombat|r "..text)
end

-- Read learned ranks from the player book, never a trainer or a level table.
local function spells()
    local known={}
    local book=C_SpellBook
    if book and book.GetNumSpellBookSkillLines and book.GetSpellBookItemInfo
        and book.GetSpellBookSkillLineInfo and Enum and Enum.SpellBookSpellBank
        and Enum.SpellBookItemType then
        local bank=Enum.SpellBookSpellBank.Player
        for tab=1,book.GetNumSpellBookSkillLines() do
            local line=book.GetSpellBookSkillLineInfo(tab)
            if line then
                for i=line.itemIndexOffset+1,line.itemIndexOffset+line.numSpellBookItems do
                    local item=book.GetSpellBookItemInfo(i,bank)
                    if item and not item.isOffSpec and not item.isFutureSpell and
                       item.itemType==Enum.SpellBookItemType.Spell then
                        local n=item.name or book.GetSpellBookItemName(i,bank)
                        if n then known[n]=true end
                    end
                end
            end
        end
    end
    if not (known["Auto Shot"] or known["Arcane Shot"] or known["Serpent Sting"]) and GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        local bank=BOOKTYPE_SPELL or "spell"
        for tab=1,GetNumSpellTabs() do
            local _,_,offset,count=GetSpellTabInfo(tab)
            for i=offset+1,offset+count do
                local kind=GetSpellBookItemInfo and GetSpellBookItemInfo(i,bank)
                if not kind or kind=="SPELL" then
                    local n=GetSpellBookItemName(i,bank)
                    if n then known[n]=true end
                end
            end
        end
    end
    return known
end
local function build(k)
    local arc,sting,hawk="Arcane Shot","Serpent Sting","Summon Hawk"
    local seq={}
    if k[sting] then seq[#seq+1]=sting end
    if k[hawk] then seq[#seq+1]=hawk end
    if k[arc] then
        local repeats=k[sting] and (k[hawk] and 2 or 3) or 1
        for i=1,repeats do seq[#seq+1]=arc end
    end
    local body="#showtooltip"..(seq[1] and "" or " Auto Shot").."\n/petattack [@target,harm,nodead,pet]\n/cast [harm,nodead] !Auto Shot"
    if #seq>1 then
        body=body.."\n/castsequence [harm,nodead] reset=target/combat "..table.concat(seq,", ")
    elseif #seq==1 and seq[1]~=sting then
        body=body.."\n/cast [harm,nodead] "..seq[1]
    elseif seq[1]==sting then
        body=body.."\n/castsequence [harm,nodead] reset=target/combat Serpent Sting, null"
    end
    return body
end
local pending,queued
local function apply(mode)
    local db=RageKowCombatDB
    if not db or select(2,UnitClass("player"))~="HUNTER" then return end
    if mode=="auto" and db.off then return end
    if mode=="undo" then db.off=true end
    if mode=="setup" then db.off=false end
    if InCombatLockdown() then
        if mode~="auto" or not pending then pending=mode end
        if mode~="auto" then say("Queued until combat ends.") end
        return
    end
    local action,id=GetActionInfo(4)
    local index=GetMacroIndexByName(name)
    local visible=GetActionText and GetActionText(4)
    local binding=GetBindingAction("4")
    local onFour=action=="macro" and (visible==name or (not visible and id==index)) and
        binding=="ACTIONBUTTON4" and GetActionBarPage()==1
    if mode=="status" then
        say("4 = "..tostring(binding).."   Slot 4 = "..tostring(visible or action)..
            "   "..(db.off and "Off" or db.last and "Managed" or "Unchanged"))
        if index>0 then local _,_,body=GetMacroInfo(index) say(body or "") end
        return
    end
    if index<=0 or (MAX_ACCOUNT_MACROS and index<=MAX_ACCOUNT_MACROS) then
        if mode~="auto" or not db.warned then say("Character macro RK Spam Shot unavailable.") db.warned=true end
        return
    end
    local label,_,current=GetMacroInfo(index)
    if label~=name or not current then return end
    if mode~="undo" and not onFour then
        if mode~="auto" or not db.warned then
            say("Put RK Spam Shot on main bar 4, switch to page 1 and type /lazy combat setup.")
            db.warned=true
        end
        return
    end
    if clean(current)~=clean(db.last or stock) then
        if not db.warned or mode~="auto" then say("Custom macro detected. Kept your edits.") end
        db.warned=true
        return
    end
    local desired
    if mode=="undo" then
        desired=db.original
        if not desired then say("No previous changes to restore.") return end
    else
        local k=spells()
        if not (k["Auto Shot"] or k["Arcane Shot"] or k["Serpent Sting"]) then
            if mode~="auto" or not db.warned then say("Waiting for Hunter spellbook. Try /lazy combat setup.") end
            db.warned=true
            return
        end
        desired=build(k)
        if clean(desired)==clean(current) then
            if mode=="setup" then say("4 is up to date.") end
            return
        end
        db.original=db.original or current
    end
    assert(#desired<=255,"Macro too long")
    EditMacro(index,nil,nil,desired)
    local _,_,actual=GetMacroInfo(GetMacroIndexByName(name))
    if clean(actual)~=clean(desired) then say("Update failed. Check /macro.") return end
    db.warned=nil
    if mode=="undo" then
        db.last,db.original=nil,nil
        say("Original RK Spam Shot restored. Auto updates off.")
    else
        db.last=actual
        say("Updated RK Spam Shot on 4 from your learned spells. /lazy combat undo to restore.")
    end
end
local function run(mode)
    local ok,err=pcall(apply,mode)
    if not ok then say(tostring(err)) end
end
local function schedule()
    if queued then return end
    queued=true
    C_Timer.After(1,function() queued=false run("auto") end)
end
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then
        RageKowCombatDB=RageKowCombatDB or {}
        RageKowCombatDB.warned=nil
    elseif event=="PLAYER_REGEN_ENABLED" then
        if pending then local mode=pending pending=nil run(mode) end
    elseif RageKowCombatDB and not RageKowCombatDB.off then schedule() end
end)
SlashCmdList.RKCOMBAT=function(cmd)
    if cmd=="setup" or cmd=="undo" then run(cmd) else run("status") end
end
