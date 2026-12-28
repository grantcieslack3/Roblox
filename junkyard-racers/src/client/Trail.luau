-- Client-only guidance. Both activities reuse the same pairs of neon strips.
local Trail={}
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local mint=Color3.fromRGB(70,246,182)
local white=Color3.fromRGB(222,255,239)
local gold=Color3.fromRGB(255,192,77)

local function strip(parent,width,length)
    local p=Instance.new("Part")
    p.Name="Chevron"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
    p.CastShadow,p.Transparency=false,1
    p.Size=V(width,.09,length)
    p.Material=Enum.Material.Neon
    p.Parent=parent
    return p
end

function Trail.pool(parent,count,scale)
    local list={}
    for i=1,count do
        local pair={scale=scale}
        for j=1,2 do pair[j]=strip(parent,.32*scale,1.3*scale) end
        list[i]=pair
    end
    return list
end

function Trail.arrow(pair,cf,alpha,bright,finish)
    for i=1,2 do
        local p=pair[i]
        if not cf then p.Transparency=1;continue end
        local side=i==1 and -1 or 1
        p.CFrame=cf*F(.42*side*pair.scale,0,0)*A(0,side*.82,0)
        p.Color=finish and gold or bright and white or mint
        p.Transparency=alpha
    end
end

-- A slab intersection in the hardstand's X/Z plane, including walking space.
local function clear(a,b)
    local lo,hi=0,1
    for _,axis in {"X","Z"} do
        local half=axis=="X" and 6 or 8.5
        local delta=b[axis]-a[axis]
        if math.abs(delta)<.001 then
            if math.abs(a[axis])>=half then return true end
        else
            local u,v=(-half-a[axis])/delta,(half-a[axis])/delta
            lo=math.max(lo,math.min(u,v))
            hi=math.min(hi,math.max(u,v))
            if hi<=lo then return true end
        end
    end
    return false
end
local corners={V(-6.5,0,-9),V(6.5,0,-9),V(6.5,0,9),V(-6.5,0,9)}
function Trail.route(start,piles,previous)
    -- When a player hugs the trailer, lead them out of the safety margin
    -- on the closest side before choosing a path around the trailer.
    if math.abs(start.X)<6 and math.abs(start.Z)<8.5 then
        if 6-math.abs(start.X)<8.5-math.abs(start.Z) then
            start=V(start.X<0 and -6 or 6,0,start.Z)
        else
            start=V(start.X,0,start.Z<0 and -8.5 or 8.5)
        end
    end
    local best,bestScore,target=nil,math.huge,nil
    local function consider(path,id)
        local distance=0
        for i=2,#path do distance+=(path[i]-path[i-1]).Magnitude end
        -- A small deadband keeps the arrow from flickering between tied piles.
        local score=distance-(previous==id and 2.5 or 0)
        if score<bestScore then best,bestScore,target=path,score,id end
    end
    for id,spot in ipairs(piles) do
        if spot[3] then continue end
        local goal=V(spot[1],0,spot[2])
        if clear(start,goal) then
            consider({start,goal},id)
        else
            for i,a in ipairs(corners) do
                if not clear(start,a) then continue end
                if clear(a,goal) then consider({start,a,goal},id) end
                for _,j in {(i-2)%4+1,i%4+1} do
                    local b=corners[j]
                    if clear(b,goal) then consider({start,a,b,goal},id) end
                end
            end
        end
    end
    return best,target
end

function Trail.height(z)
    return math.clamp((-14-z)/3,0,4)
end

local folder,arrows,pointer,lastTarget
local nextTick=0
function Trail.dig(data,root,now)
    if not root or not data.piles or not data.digOrigin or data.room~="Dig" or data.left==0 then
        if folder then folder:Destroy();folder,arrows,pointer,lastTarget=nil,nil,nil,nil end
        return
    end
    if now<nextTick then return end
    nextTick=now+1/40
    local origin=data.digOrigin
    local p=root.Position-origin
    if math.abs(p.X)>61 or math.abs(p.Z)>61 then return end
    if not folder then
        folder=Instance.new("Folder",workspace)
        folder.Name="My dig trail"
        arrows=Trail.pool(folder,35,1)
        pointer=Trail.pool(folder,1,1.5)[1]
    end
    local route,id=Trail.route(V(p.X,0,p.Z),data.piles,lastTarget)
    lastTarget=id
    if not route then return end
    local function ground(v)
        return origin+V(v.X,Trail.height(v.Z)+.46,v.Z)
    end
    local goal=route[#route]
    local tip=ground(goal)+V(0,7.8+.32*math.sin(now*4),0)
    local camera=workspace.CurrentCamera
    if camera then
        local eye=camera.CFrame.Position
        local face=V(eye.X,tip.Y,eye.Z)
        if (face-tip).Magnitude>.05 then
            Trail.arrow(pointer,CFrame.lookAt(tip,face)*A(-math.pi/2,0,0),.02,false,true)
        end
    end
    local distance=0
    for i=2,#route do distance+=(route[i]-route[i-1]).Magnitude end
    local step=3.1
    local travel=now*5.7
    local at=1.4+travel%step
    local cycle=math.floor(travel/step)
    local segment,passed=2,0
    for i,pair in ipairs(arrows) do
        local remaining=distance-at
        if remaining<4.35 then Trail.arrow(pair,nil);continue end
        while segment<#route do
            local len=(route[segment]-route[segment-1]).Magnitude
            if passed+len>at then break end
            passed+=len
            segment+=1
        end
        local start=route[segment-1]
        local dir=(route[segment]-start).Unit
        local point=start+dir*(at-passed)
        local cf=CFrame.lookAt(ground(point),ground(point+dir))
        local fade=math.clamp(math.min((at-1.4)/1.2,(remaining-4.35)/1.2),0,1)
        Trail.arrow(pair,cf,1-.94*fade,(i-cycle)%4==1,remaining<8)
        at+=step
    end
end
return Trail
