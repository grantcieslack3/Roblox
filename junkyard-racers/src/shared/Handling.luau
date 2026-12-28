local Config=require(script.Parent.Config)
local Track=require(script.Parent.Track)
local Handling={}

local function moveToward(current,target,amount)
    return current+math.clamp(target-current,-amount,amount)
end

function Handling.Spawn(route,loadout,index)
    local lane=(index%2==1 and -1 or 1)*4.0
    local distance=-5-math.floor((index-1)/2)*6.5
    local at,dir,hint=Track.At(route,distance,lane)
    local projected=Track.Project(route,at,hint)
    return {
        pos=at, yaw=Track.Angle(dir), vel=Vector3.zero, speed=0, tune=Config.Tune(loadout),
        s=distance, wrapped=projected.s, hint=projected.index, lateral=lane, checkpoint=0,
        energy=.34, boost=0, boostLock=0, pad=nil, previousBoost=false, drift=false,
        offroad=false, wrong=0, travel=0, hit=false,
        turn=0,pitch=0,roll=0,air=nil,vertical=0,shortcut=false,
    }
end

function Handling.Reset(car,route)
    local distance=math.max(-3,car.checkpoint*route.checkDistance-.65)
    local at,dir,hint=Track.At(route,distance,0)
    local projected=Track.Project(route,at,hint)
    car.pos,car.yaw,car.vel,car.speed=at,Track.Angle(dir),Vector3.zero,0
    car.s,car.wrapped,car.hint=distance,projected.s,projected.index
    car.lateral,car.wrong,car.boost=0,0,0
    car.pad=nil
    car.turn,car.pitch,car.roll,car.air,car.vertical,car.shortcut=0,0,0,nil,0,false
end

-- Sweep in short steps so even a boosted kart stops on its side of a fence.
-- Remove the motion into the steel and keep the motion along it.
local function slide(car,route,dt)
    local pos=car.pos
    local steps=math.max(1,math.ceil(car.vel.Magnitude*dt/1.45))
    local strongest,wall=0,nil
    local radius=2.65
    for _=1,steps do
        pos+=car.vel*(dt/steps)
        local nearby=route.cells[math.floor(pos.X/16)*4096+math.floor(pos.Z/16)]
        if not nearby then continue end
        for _,rail in ipairs(nearby) do
            local x,z,dx,dz,inv=table.unpack(rail)
            local u,v=pos.X-x,pos.Z-z
            local t=math.clamp((u*dx+v*dz)*inv,0,1)
            u,v=u-t*dx,v-t*dz
            local sq=u*u+v*v
            if sq>=radius*radius or sq<1e-9 then continue end
            local dist=math.sqrt(sq)
            local normal=Vector3.new(u/dist,0,v/dist)
            pos+=normal*(radius-dist)
            local inward=-car.vel:Dot(normal)
            if inward>0 then
                car.vel+=normal*inward
                if inward>strongest then strongest,wall=inward,normal end
            end
        end
    end
    if wall then
        car.hit=strongest>3
        car.speed=moveToward(car.speed,0,math.min(strongest*.45,dt*115))
        local tangent=Vector3.new(-wall.Z,0,wall.X)
        if tangent:Dot(Track.Forward(car.yaw))<0 then tangent=tangent*(-1) end
        local delta=Track.AngleDiff(Track.Angle(tangent),car.yaw)
        car.yaw+=math.clamp(delta,-2.6*dt,2.6*dt)
    end
    return pos
end

function Handling.Step(car,route,control,dt)
    local tune=car.tune
    local t=math.clamp(control.throttle or 0,-1,1)
    local steer=math.clamp(control.steer or 0,-1,1)
    car.turn+=(steer-car.turn)*(1-math.exp(-dt*14))
    steer=car.turn
    local maxWidth=car.shortcut and 6 or route.data.width*.5
    car.boost=math.max(0,car.boost-dt)
    car.boostLock=math.max(0,car.boostLock-dt)
    car.hit=false
    if control.boost and not car.previousBoost and car.energy>=.32 and car.boostLock<=0 then
        car.energy-=.32
        car.boost=1.35
        car.boostLock=.68
    end
    car.previousBoost=control.boost==true
    car.offroad=math.abs(car.lateral)>maxWidth
    local drift=not car.air and control.drift and t>=0 and car.speed>19 and math.abs(steer)>.17 and not car.offroad
    car.drift=drift==true
    local cap=tune.speed*(car.offroad and tune.offroad or 1)+(car.boost>0 and 25 or 0)
    if t>.01 then
        car.speed=moveToward(car.speed,cap*t,dt*(car.speed<0 and 65 or tune.accel+(car.boost>0 and 42 or 0)))
    elseif t<-.01 then
        car.speed=moveToward(car.speed,-20*-t,dt*(car.speed>0 and 76 or 23))
    else
        car.speed=moveToward(car.speed,0,dt*(car.offroad and 29 or 17))
    end
    if math.abs(car.speed)>.5 then
        local steering=tune.steer*(.36+.64*math.min(1,math.abs(car.speed)/22))
        if drift then steering*=1.36 end
        if car.air then steering*=.48 end
        car.yaw-=steer*steering*dt*(car.speed<0 and -1 or 1)
    end
    if drift then car.energy=math.min(1,car.energy+dt*.25*tune.drift) end
    if math.abs(car.speed)<.23 then car.speed=0 end
    local travel=Track.Forward(car.yaw)*car.speed
    local adhesion=car.air and 3.4 or (drift and 4.4 or (car.offroad and 8.4 or 14.5))
    car.vel=car.vel:Lerp(travel,1-math.exp(-adhesion*dt))
    local nextPos=slide(car,route,dt)
    local closest,hint,shortcut=Track.DriveSurface(route,nextPos,car)
    local shoulder=(shortcut and 6 or route.data.width*.5)+5.2
    local old=car.wrapped
    local increment=Track.Delta(route,closest.s,old)
    if math.abs(increment)<math.abs(car.speed)*dt*2+4 and closest.gap<shoulder+1 then
        car.s+=increment
        car.travel+=math.abs(increment)
        local gate=math.floor((car.s+.001)/route.checkDistance)
        if gate==car.checkpoint+1 and closest.gap<=shoulder+1 then car.checkpoint=gate end
        if increment<-.04 then car.wrong=math.min(4,car.wrong+dt)
        else car.wrong=math.max(0,car.wrong-2*dt) end
        if not shortcut and not car.air and car.speed>34 and math.abs(closest.lateral)<maxWidth-1 then
            for _,fraction in ipairs(route.data.jumps) do
                local toLaunch=Track.Delta(route,fraction*route.length,old)
                if toLaunch>=0 and toLaunch<increment then
                    car.air=car.pos.Y+.08
                    car.vertical=10+car.speed*.13
                    break
                end
            end
        end
    end
    car.wrapped,car.hint,car.lateral,car.shortcut=closest.s,hint,closest.lateral,shortcut
    -- Match the rendered ribbon and its sloping dirt shoulders. Where the
    -- shortcut overlaps the road, ride the higher of the two surfaces.
    local lateral=math.abs(closest.lateral)
    local roadWidth=route.data.width*.5
    local lip=shortcut and 6 or roadWidth
    local elevation=closest.center.Y-1.35*math.clamp((lateral-lip)/5.5,0,1)
    if shortcut then
        local main=Track.Project(route,nextPos,hint)
        if main.gap<roadWidth+5.5 then
            elevation=math.max(elevation,main.center.Y-1.35*math.max(0,(main.gap-roadWidth)/5.5))
        end
    end
    if not car.air then
        local rise=(10+math.abs(car.speed)*.33)*dt
        elevation=math.clamp(elevation,car.pos.Y-rise,car.pos.Y+rise)
    end
    local pitch
    if car.air then
        car.vertical-=55*dt
        car.air+=car.vertical*dt
        if car.air<=elevation and car.vertical<0 then
            car.air=nil
            car.vertical=0
        else
            elevation=math.max(elevation,car.air)
            pitch=math.atan2(car.vertical,math.max(28,car.speed))*.68
        end
    end
    if not pitch then
        if shortcut then
            local branch=route.shortcut
            local before=Track.At(branch,math.max(0,(closest.s-branch.enter)/(branch.exit-branch.enter)*branch.length-3),0)
            local after=Track.At(branch,math.min(branch.length-.001,(closest.s-branch.enter)/(branch.exit-branch.enter)*branch.length+3),0)
            pitch=math.atan2(after.Y-before.Y,math.max(1,Track.Flat(after-before).Magnitude))
        else
            local before=Track.At(route,closest.s-4,0)
            local after=Track.At(route,closest.s+4,0)
            pitch=math.atan2(after.Y-before.Y,8)
        end
        pitch*=Track.Forward(car.yaw):Dot(closest.dir)
    end
    car.pitch+=(pitch-car.pitch)*(1-math.exp(-11*dt))
    car.roll+=(-steer*math.min(.105,math.abs(car.speed)*.0015)-car.roll)*(1-math.exp(-9*dt))
    car.pos=Vector3.new(nextPos.X,elevation,nextPos.Z)
    local pad=nil
    for index,portion in ipairs(route.data.boosts) do
        if car.shortcut or car.air then break end
        if math.abs(Track.Delta(route,car.wrapped,portion*route.length))<6.4 and math.abs(car.lateral)<6.3 and car.speed>8 then
            pad=index
            break
        end
    end
    if pad and pad~=car.pad then
        car.boost=math.max(car.boost,1.12)
        car.energy=math.min(1,car.energy+.10)
    end
    car.pad=pad
end

function Handling.Frame(car)
    return CFrame.new(car.pos+Vector3.new(0,.13,0))*CFrame.Angles(0,car.yaw,0)*CFrame.Angles(car.pitch,0,car.roll)
end

function Handling.Finished(car,route)
    return car.s>=route.length*route.data.laps and car.checkpoint>=route.data.splits*route.data.laps
end

function Handling.AI(car,route,pace,lane)
    local speed=math.abs(car.speed)
    local look=math.clamp(10+speed*.255,13,34)
    local target,near=Track.At(route,car.wrapped+look,lane)
    local _,far=Track.At(route,car.wrapped+look+26,0)
    local bend=math.abs(Track.AngleDiff(Track.Angle(far),Track.Angle(near)))
    local heading=Track.Angle(Track.Flat(target-car.pos))
    local difference=Track.AngleDiff(car.yaw,heading)
    local steer=math.clamp(difference*2.55,-1,1)
    -- Brake for tight turns before reaching them, carry speed through sweepers.
    local slow=math.clamp(1-math.max(0,bend-.29)*.42-math.max(0,math.abs(difference)-.28)*.40,.48,1)
    local throttle=pace*slow
    if car.hit or car.offroad then throttle=math.min(throttle,.72) end
    local straight=bend<.24 and math.abs(steer)<.24
    local boost=straight and speed>39 and car.energy>=.32 and car.boost<=0 and car.boostLock<=0
    return {throttle=throttle,steer=steer,drift=math.abs(steer)>.55 and speed>35,boost=boost}
end

return Handling
