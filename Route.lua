-- Coordinates and distances here are in local map yards.
local _,addon=...
local function distance(a,b)
    local x,y=a.x-b.x,a.y-b.y
    return math.sqrt(x*x+y*y)
end
addon.distance=distance

-- Keep one candidate per quest, then prefer short trips and shared stops.
-- A close hand-in is useful, but not worth crossing the zone by itself.
function addon.route(points,player,level,skip,previous)
    local best={}
    for _,p in ipairs(points) do
        local delta=p.level>0 and p.level-level or 0
        if not skip[p.id] and (p.kind=="Return" or
            (not p.group and delta<=2 and (p.kind~="Pick up" or delta>=-5))) then
            local d=distance(player,p)
            if not best[p.id] or d<best[p.id].yards then
                p.yards=d
                p.score=d+(p.kind=="Return" and -80 or p.kind=="Pick up" and -15 or 0)
                if p.kind~="Return" then p.score=p.score+math.max(0,delta)*50 end
                if previous==p.id then p.score=p.score-30 end
                best[p.id]=p
            end
        end
    end
    local list={}
    for _,p in pairs(best) do
        local nearby=0
        for _,q in pairs(best) do
            if q~=p and distance(p,q)<100 then nearby=nearby+1 end
        end
        p.score=p.score-20*math.min(nearby,3)
        list[#list+1]=p
    end
    table.sort(list,function(a,b)
        if a.score==b.score then return a.id<b.id end
        return a.score<b.score
    end)
    return list
end

-- WoW facing runs counterclockwise from north. Map Y increases south.
function addon.bearing(player,target,facing)
    local atan=math.atan2 or math.atan
    return atan(player.x-target.x,player.y-target.y)-(facing or 0)
end
function addon.direction(player,target,facing)
    local angle=addon.bearing(player,target,facing)
    local i=math.floor(angle*4/math.pi+.5)%8+1
    if facing then
        return ({"Ahead","Ahead left","Left","Back left","Behind","Back right","Right","Ahead right"})[i]
    end
    return ({"N","NW","W","SW","S","SE","E","NE"})[i]
end
