local _,addon=...
local window
local function build()
    local f=CreateFrame("Frame","RageKowSettings",UIParent)
    f:SetSize(376,492)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.65,.47,.23,1)
    local inset=f:CreateTexture(nil,"BORDER")
    inset:SetPoint("TOPLEFT",2,-2)
    inset:SetPoint("BOTTOMRIGHT",-2,2)
    inset:SetColorTexture(.035,.055,.073,.99)
    local function text(x,y,title,font)
        local t=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
        t:SetPoint("TOPLEFT",x,-y)
        t:SetText(title)
        return t
    end
    local function button(x,y,w,label,fn)
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT",x,-y)
        b:SetSize(w,22)
        b:SetText(label)
        b:SetScript("OnClick",fn)
        return b
    end
    text(17,15,"RageKow's Lazy Addon","GameFontNormalLarge")
    button(332,11,28,"X",function() f:Hide() end)
    text(17,45,"Hold Shift when opening a vendor to skip both actions.","GameFontHighlightSmall")
    local rows={
        {"repair","Repair using personal funds"},{"sell","Sell gray items"},
        {"pet","Pet health and happiness"},{"ammo","Ammo alerts"},{"bags","Bag space alerts"},
        {"range","Aggro and range hints"},{"trainer","Available trainer skills"},{"locked","Lock guide and arrow positions"},
        {"ammoLow","Low ammo",25,25,500},{"bagLow","Low free slots",1,0,12},
        {"petLow","Low pet health (%)",5,10,85},{"scale","Guide and arrow size (%)",5,75,140},
        {"opacity","Panel opacity (%)",5,45,100}}
    local draws={}
    for i,row in ipairs(rows) do
        local k,title,step,lo,hi=unpack(row)
        local y=64+(i-1)*28
        text(18,y+4,title)
        if step then
            local value=text(282,y+4,"","GameFontNormal")
            local function bump(d)
                addon.option(k,math.min(hi,math.max(lo,addon.preferences[k]+d)))
                value:SetText(addon.preferences[k])
            end
            button(240,y,30,"-",function() bump(-step) end)
            button(328,y,30,"+",function() bump(step) end)
            draws[i]=function() value:SetText(addon.preferences[k]) end
        else
            local function draw(b) b:SetText(addon.preferences[k] and "|cff7af2c1On|r" or "Off") end
            local b=button(277,y,81,"",function(self) addon.option(k,not addon.preferences[k]) draw(self) end)
            draws[i]=function() draw(b) end
        end
    end
    button(15,436,103,"Compact",function() SlashCmdList.RKLEVEL("compact") end)
    button(128,436,106,"Compass",function() SlashCmdList.RKLEVEL("arrow") end)
    button(244,436,115,"Reset position",function() SlashCmdList.RKLEVEL("home") end)
    text(17,467,"Saved per character. Use /lazy status for current supplies.","GameFontHighlightSmall")
    f:SetScript("OnShow",function() for _,draw in ipairs(draws) do draw() end end)
    f:Hide()
    table.insert(UISpecialFrames,"RageKowSettings")
    return f
end
function addon.settings()
    window=window or build()
    window:SetShown(not window:IsShown())
end
