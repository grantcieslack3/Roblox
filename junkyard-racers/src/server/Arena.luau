local Track=require(game.ReplicatedStorage.Junkyard.Track)
local Arena={}
local V=Vector3.new
local center=V(0,5,1740)
local strip=V(-230,5,1940)
function Arena.place(record,i)
    local car=record.car
    if record.session.mode=="Derby" then
        car.yaw=(i-1)*math.pi/2
        car.pos=center-Track.Forward(car.yaw)*46
        record.hp=100
    else
        car.pos=strip+V(i==1 and -6 or 6,0,0)
        car.yaw=0
    end
    car.speed,car.s,car.vel=0,0,V(0,0,0)
end
function Arena.step(record,input,dt,now)
    local session,car=record.session,record.car
    local derby=session.mode=="Derby"
    local throttle,turn,boost=input.throttle,input.steer,input.boost
    if not record.player then
        if derby then
            -- Chase the nearest live kart. A slight preference prevents target flicker.
            local target,best=nil,math.huge
            for _,other in ipairs(session.racers) do
                if other==record or other.dropped or other.hp<=0 then continue end
                local distance=(other.car.pos-car.pos).Magnitude
                if record.target==other then distance*=.85 end
                if distance<best then target,best=other,distance end
            end
            if not target then return end
            record.target=target
            target=target.car
            local delta=target.pos+target.vel*.18-car.pos
            local angle=Track.AngleDiff(car.yaw,Track.Angle(delta))
            turn=math.clamp(angle*2,-1,1)
            throttle=math.abs(angle)>1.4 and .12 or .78
            boost=math.abs(angle)<.2
        else
            -- Street Rod has a 74 stud/s top speed. A clean starter launch
            -- with a boost can beat this fixed opponent without upgrades.
            local reaction=now-(session.started or 0)
            throttle,boost=reaction>=.14 and .908 or 0,car.s>130
        end
    end
    if boost and car.energy>=.32 and car.boost<=0 then car.energy-=.32;car.boost=1.5 end
    car.boost=math.max(0,car.boost-dt)
    local cap=car.tune.speed+(car.boost>0 and 24 or 0)
    local speed=throttle*(throttle<0 and 25 or cap)
    car.speed+=math.clamp(speed-car.speed,-60*dt,(car.tune.accel+(car.boost>0 and 30 or 0))*dt)
    if not derby then
        car.s=math.max(0,car.s+car.speed*dt)
        car.pos=V(car.pos.X,strip.Y,strip.Z-car.s)
        return car.s>=600
    end
    if not record.player and car.speed<0 then turn=-turn end
    car.yaw-=turn*car.tune.steer*dt*(car.speed<0 and -1 or 1)
    car.vel=Track.Forward(car.yaw)*car.speed
    car.pos+=car.vel*dt
    local delta=car.pos-center
    if math.abs(delta.X)>62 or math.abs(delta.Z)>62 then
        car.pos=center+V(math.clamp(delta.X,-61,61),0,math.clamp(delta.Z,-61,61))
        car.speed*=-.45
    end
    for _,other in ipairs(session.racers) do
        if record.hp<=0 then break end
        if other==record or other.dropped or other.hp<=0 then continue end
        local diff=other.car.pos-car.pos
        if diff.Magnitude>=6 or diff.Magnitude<.001 then continue end
        local normal=diff.Unit
        local closing=(car.vel-other.car.vel):Dot(normal)
        car.pos-=normal*(6-diff.Magnitude)
        if closing>9 and now>=(record.hitAt or 0) and now>=(other.hitAt or 0) then
            record.hitAt,other.hitAt=now+.55,now+.55
            for _,v in {record,other} do
                local frontal=math.abs(Track.Forward(v.car.yaw):Dot(normal))
                v.hp=math.max(0,v.hp-math.ceil(math.min(42,closing*.55)*(1-.56*frontal)*(v.player and .7 or 1)))
                v.car.speed*=-.34
                v.car.energy=math.min(1,v.car.energy+.13)
                if v.player then session.bump(v.player,"Bump") end
            end
        end
    end
    -- A second impact can push the kart through the rail after the wall check.
    local offset=car.pos-center
    car.pos=center+V(math.clamp(offset.X,-62,62),0,math.clamp(offset.Z,-62,62))
    car.s=record.hp
end
return Arena
