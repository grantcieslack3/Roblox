local shared=game.ReplicatedStorage.Junkyard
local Config=require(shared.Config)
local Track=require(shared.Track)
local Kart=require(shared.Kart)
local Workshop={}
local display,signature,scene,serial,route
local markers,lines={},{}
local mint=Color3.fromRGB(97,255,204)
local amber=Color3.fromRGB(255,185,56)

local function prop(parent,name,size,frame,color)
    local p=Instance.new("Part")
    p.Name,p.Size,p.CFrame=name,size,frame
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
    p.Material,p.Color,p.CastShadow=Enum.Material.Neon,color,false
    p.Parent=parent
    return p
end

local function marker(mod)
    local def=Config.ById[mod.id]
    local info=Config.FindBonus[mod.id]
    local color=Config.PartColors[def.slot]
    local pos,dir=Track.At(route,mod.distance,mod.lane)
    local frame=CFrame.lookAt(pos,pos+dir)
    local pad=prop(scene,mod.id,Vector3.new(.12,7,7),frame*CFrame.new(0,.35,0)*CFrame.Angles(0,0,math.pi/2),color)
    pad.Shape=Enum.PartType.Cylinder
    local steel=prop(pad,"Steel plinth",Vector3.new(.15,6.45,6.45),pad.CFrame,Color3.fromRGB(52,47,44))
    steel.Material,steel.Shape=Enum.Material.DiamondPlate,Enum.PartType.Cylinder
    local model=Kart.Picture(def.slot,pad,color)
    model:ScaleTo(1.8)
    model:PivotTo(frame*CFrame.new(0,3,0)*CFrame.Angles(0,-.88,0))
    local sign=Instance.new("BillboardGui")
    sign.Size,sign.StudsOffsetWorldSpace=UDim2.fromOffset(154,44),Vector3.new(0,6,0)
    sign.MaxDistance,sign.AlwaysOnTop=90,true
    local label=Instance.new("TextLabel")
    label.Size,label.BackgroundColor3=UDim2.fromScale(1,1),Color3.fromRGB(40,34,30)
    label.TextColor3,label.Font,label.TextSize=color,Enum.Font.GothamBold,15
    label.Text=string.upper(info[1]).."\n+ "..info[4]
    label.Parent=sign
    Instance.new("UICorner",label)
    sign.Parent=pad
    return pad
end

function Workshop.Apply(data)
    if data.equipped then
        local key=""
        for _,slot in ipairs(Config.Slots) do key..="/"..data.equipped[slot] end
        for _,id in ipairs(Config.Salvage) do key..="/"..tostring(data.equipped.mounts and data.equipped.mounts[id]) end
        key..=tostring(data.equipped.vip)..tostring(data.equipped.plate)
        if key~=signature then
            if display then display:Destroy() end
            display=Kart.Make(data.equipped,workspace,"My workshop kart",false)
            display:PivotTo(CFrame.new(39,1.24,47.7)*CFrame.Angles(0,2.35,0))
            signature=key
        end
    end
    local race=data.race
    local id=race and race.hunt and race.id or nil
    if serial~=id then
        if scene then scene:Destroy() end
        serial,scene=id,nil
        table.clear(markers)
        table.clear(lines)
        if id then
            route=Track.Get("Hunt")
            scene=Instance.new("Folder",workspace)
            scene.Name="My salvage route"
            for i,mod in ipairs(race.finds) do markers[i]=marker(mod) end
            for i=1,32 do
                lines[i]=prop(scene,"Guide",Vector3.new(.48,.10,3.4),CFrame.new(0,-100,0),mint)
            end
        end
    end
    if id then
        for i,taken in ipairs(race.mods) do
            if taken and markers[i] then markers[i]:Destroy();markers[i]=nil end
        end
    end
end

-- Reuse a short dashed line along the road, including across the lap seam.
local nextDraw=0
function Workshop.Draw(race,position,now)
    if not scene or now<nextDraw then return end
    nextDraw=now+.05
    local car=Track.Project(route,position)
    local goal,gap=nil,math.huge
    for i,mod in ipairs(race.finds) do
        local d=(mod.distance-car.s)%route.length
        if markers[i] and d<gap then goal,gap=mod,d end
    end
    for i,line in ipairs(lines) do
        local ahead=i*5
        if not goal or ahead>gap then line.Transparency=1;continue end
        local lane=car.lateral+(goal.lane-car.lateral)*math.min(1,ahead/math.min(65,gap))
        local pos,dir=Track.At(route,car.s+ahead,lane)
        line.CFrame=CFrame.lookAt(pos,pos+dir)*CFrame.new(0,.33,0)
        line.Color=gap-ahead<14 and amber or mint
        line.Transparency=(i-math.floor(now*8))%5==0 and .05 or .34
    end
end
return Workshop
