local _,addon=...
-- Ordinary talent points. Keep an existing defensive or damage opener.
local goals={
    {"Deadly Aspects",5},{"Focused Fire",2},{"Improved Revive Pet",2},
    {"Endurance Training",1},{"Bestial Swiftness",1},{"Pathfinding",2},
    {"Unleashed Fury",2},{"Summon Hawk",1},{"Unleashed Fury",5},
    {"Ferocity",1},{"Intimidation",1},{"Ferocity",5},{"Spirit Bond",2},
    {"Bestial Discipline",2},{"Frenzy",1},{"Bestial Wrath",1},{"Frenzy",5},
    {"Lethal Attacks",5},{"Careful Aim",5},{"Rapid Killing",2},
    {"Improved Stings",3},{"Trueshot Aura",1}
}
function addon.suggest(ranks,spent)
    local defensive=(ranks["Endurance Training"] or 0)>(ranks["Deadly Aspects"] or 0)
    local first=defensive and "Endurance Training" or "Deadly Aspects"
    local second=defensive and "Deadly Aspects" or "Endurance Training"
    local order={}
    for i,g in ipairs(goals) do
        local name=i==1 and first or i==4 and second or g[1]
        local current=ranks[name] or 0
        local required=g[2]
        if i==1 then required=math.max(0,5-(ranks[second] or 0)) end
        if i==4 and (ranks[first] or 0)+(ranks[second] or 0)<6 then
            required=current+1
        end
        if current<required then
            order[#order+1]={name,current+1,i<=15 and 1 or 2}
        end
    end
    for _,g in ipairs(order) do
        local t=ranks.details[g[1]]
        if t and t.tree==g[3] and g[2]<=t.cap and spent[t.tree]>=(t.row-1)*5
            and t.ok then return g[1],g[2],t.cap end
    end
end
function addon.talent()
    if select(2,UnitClass("player"))~="HUNTER" then return "" end
    if UnitLevel("player")<10 then return "Beast Mastery starts at level 10" end
    local modern=C_SpecializationInfo or {}
    local get=GetTalentInfo or modern.GetTalentInfo
    local count=GetNumTalents or modern.GetNumTalents
    if not get then return "Talent data unavailable" end
    local ranks,spent={details={}},{0,0,0}
    for tree=1,3 do
        local total=count and count(tree) or 40
        for i=1,total do
            local success,name,icon,row,col,rank,cap,exceptional,ok=pcall(get,tree,i)
            if not success or not name then break end
            if type(name)=="table" then
                local t=name
                name,row,rank,cap,ok=t.name,t.tier or t.row,t.rank or t.currentRank,t.maxRank,t.meetsPrereq
            end
            if type(name)=="string" and type(rank)=="number" and type(cap)=="number" and type(row)=="number" then
                ranks[name]=rank
                ranks.details[name]={row=row,tree=tree,cap=cap,ok=ok~=false}
                spent[tree]=spent[tree]+rank
            end
        end
    end
    local name,n,cap=addon.suggest(ranks,spent)
    local prefix=table.concat(spent,"/").."  "
    if not name then return prefix.."Check talent tree" end
    return prefix..name.." "..n.."/"..cap
end
