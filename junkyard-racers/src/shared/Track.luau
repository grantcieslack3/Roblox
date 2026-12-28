local Config = require(script.Parent.Config)
local Track = {}
local ready = {}
local twoPi = 2*math.pi

local function flat(v)
    return Vector3.new(v.X,0,v.Z)
end
Track.Flat = flat

local function segment(at, after, total)
    local dx, dz = after.X-at.X,after.Z-at.Z
    local length=math.sqrt(dx*dx+dz*dz)
    local dir=Vector3.new(dx/length,0,dz/length)
    return {a=at,b=after,dir=dir,right=Vector3.new(-dir.Z,0,dir.X),length=length,s=total,inv=1/(length*length)}
end

function Track.Get(id)
    if ready[id] then return ready[id] end
    local definition=Config.Tracks[id]
    if not definition then return nil end
    local route={data=definition,segments={},length=0}
    for i,a in ipairs(definition.samples) do
        local b=definition.samples[i%#definition.samples+1]
        local nextSegment=segment(a,b,route.length)
        route.segments[i]=nextSegment
        route.length+=nextSegment.length
    end
    route.checkDistance=route.length/definition.splits
    if definition.shortcut then
        local cut=definition.shortcut
        local branch={segments={},length=0,enter=cut.enter*route.length,exit=cut.exit*route.length}
        for i=1,#cut.samples-1 do
            local part=segment(cut.samples[i],cut.samples[i+1],branch.length)
            branch.segments[i]=part
            branch.length+=part.length
        end
        route.shortcut=branch
    end
    -- Index the visible rails once. Only nearby segments are needed each tick.
    route.cells={}
    for _,rail in ipairs(definition.rails) do
        local x,z,u,v=table.unpack(rail)
        local dx,dz=u-x,v-z
        local span={x,z,dx,dz,1/(dx*dx+dz*dz)}
        for i=math.floor((math.min(x,u)-4)/16),math.floor((math.max(x,u)+4)/16) do
            for j=math.floor((math.min(z,v)-4)/16),math.floor((math.max(z,v)+4)/16) do
                local key=i*4096+j
                route.cells[key]=route.cells[key] or {}
                table.insert(route.cells[key],span)
            end
        end
    end
    ready[id]=route
    return route
end

function Track.Wrap(route,value)
    return value%route.length
end

function Track.Delta(route,a,b)
    return (a-b+route.length/2)%route.length-route.length/2
end

function Track.At(route,distance,lateral)
    local wrapped=Track.Wrap(route,distance)
    local low,high=1,#route.segments
    while low<high do
        local mid=math.floor((low+high+1)/2)
        if route.segments[mid].s<=wrapped then low=mid else high=mid-1 end
    end
    local seg=route.segments[low]
    local a=math.clamp((wrapped-seg.s)/seg.length,0,1)
    return seg.a:Lerp(seg.b,a)+seg.right*(lateral or 0),seg.dir,low,seg.right
end

local function projection(seg,point)
    local dx,dz=point.X-seg.a.X,point.Z-seg.a.Z
    local along=math.clamp((dx*seg.dir.X+dz*seg.dir.Z)/seg.length,0,1)
    local center=seg.a:Lerp(seg.b,along)
    local x,z=point.X-center.X,point.Z-center.Z
    return x*x+z*z,center,along,x*seg.right.X+z*seg.right.Z
end

function Track.Project(route,point,hint)
    local segments=route.segments
    local nearest,bestCenter,bestAlong,bestLateral,bestGap=nil,nil,0,0,math.huge
    local low,high=hint and -8 or 1,hint and 8 or #segments
    for offset=low,high do
        local i=hint and ((hint-1+offset)%#segments+1) or offset
        local gap,center,along,lateral=projection(segments[i],point)
        if gap<bestGap then
            nearest,bestGap,bestCenter,bestAlong,bestLateral=i,gap,center,along,lateral
        end
    end
    local seg=segments[nearest]
    return {index=nearest,center=bestCenter,s=seg.s+seg.length*bestAlong,lateral=bestLateral,dir=seg.dir,right=seg.right,gap=math.sqrt(bestGap)}
end

function Track.DriveSurface(route,point,car)
    local main=Track.Project(route,point,car.hint)
    local cut=route.shortcut
    if not cut or main.s<cut.enter-21 or main.s>cut.exit+29 then return main,main.index,false end
    local alternate=Track.Project(cut,point)
    local portion=alternate.s/cut.length
    local travel=cut.enter+(cut.exit-cut.enter)*portion
    local within=portion>.018 and portion<.982
    if within and alternate.gap<10 and (car.shortcut or alternate.gap+1.6<main.gap) and
        (car.shortcut or math.abs(Track.Delta(route,travel,car.wrapped))<12) then
        alternate.s=travel
        local _,_,hint=Track.At(route,travel,0)
        return alternate,hint,true
    end
    return main,main.index,false
end

function Track.Angle(dir) return math.atan2(-dir.X,-dir.Z) end
function Track.AngleDiff(a,b) return (a-b+math.pi)%twoPi-math.pi end
function Track.Forward(yaw) return Vector3.new(-math.sin(yaw),0,-math.cos(yaw)) end
return Track

