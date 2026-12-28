local Config=require(script.Parent.Config)
local Kart={}

local coal=Color3.fromRGB(34,39,48)
local dark=Color3.fromRGB(48,55,69)
local silver=Color3.fromRGB(151,143,122)
local rust=Color3.fromRGB(131,74,48)
local spare=Color3.fromRGB(94,108,88)
local worn=Enum.Material.CorrodedMetal
local warm=Color3.fromRGB(243,221,171)
local glass=Color3.fromRGB(136,213,221)
local rubber=Color3.fromRGB(39,36,33)

local function piece(parent,name,size,frame,color,material,shape)
    local part=Instance.new("Part")
    part.Name,part.Size,part.CFrame=name,size,frame
    part.Color,part.Material=color,material or Enum.Material.SmoothPlastic
    part.Shape=shape or Enum.PartType.Block
    part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
    part.TopSurface,part.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
    part.Parent=parent
    return part
end

local function weld(root,part)
    local w=Instance.new("WeldConstraint")
    w.Part0,w.Part1,w.Parent=root,part,root
    part.Anchored=false
    part.Massless=true
end

function Kart.Make(loadout,parent,name,driveable)
    local chassis=Config.ById[loadout.Frame] or Config.ById.Lunchbox
    local paint=Config.ById[loadout.Paint] or Config.ById.Apricot
    local trail=Config.ById[loadout.Trail] or Config.ById.None
    local tires=loadout.Tires
    local engine=loadout.Engine
    local body, stripe=paint.tint,paint.stripe
    local model=Instance.new("Model")
    model.Name=name or "Kart"
    local root=piece(model,"Root",Vector3.new(3.7,.4,6.25),CFrame.identity,dark)
    root.Transparency=1
    model.PrimaryPart=root
    local function block(label,size,x,y,z,col,mat,rot,shape)
        return piece(model,label,size,CFrame.new(x,y,z)*(rot or CFrame.identity),col,mat,shape)
    end
    local function pipe(label,a,b,radius,col,mat)
        local middle=(a+b)/2
        local frame=CFrame.lookAt(middle,b)*CFrame.Angles(0,math.pi/2,0)
        return piece(model,label,Vector3.new((a-b).Magnitude,radius*2,radius*2),frame,col,mat,Enum.PartType.Cylinder)
    end
    local function axle(label,size,x,y,z,col,mat)
        return block(label,size,x,y,z,col,mat,nil,Enum.PartType.Cylinder)
    end

    local bare=chassis.id=="Bare"
    local long=chassis.id=="StreetRod" or chassis.id=="Furnace"
    local cage=chassis.id=="RollCage" or chassis.id=="TowDog"
    local noseEnd=long and -3.47 or -2.83
    local backEnd=2.81
    local noseHeight=long and .94 or 1.06
    block("Floor pan",Vector3.new(bare and 2.68 or 3.66,.24,5.65),0,.47,0,rust,worn)
    for _,side in {-1,1} do
        pipe("Chassis tube",Vector3.new(side*1.34,.56,-2.79),Vector3.new(side*1.34,.56,2.77),.14,silver,worn)
        for _,z in {-1.79,1.78} do
            pipe("Exposed axle",Vector3.new(side*.76,.66,z),Vector3.new(side*2.15,.66,z),.093,silver,Enum.Material.Metal)
        end
    end
    if not bare then
        block("Body shell",Vector3.new(3.55,.50,4.88),0,.74,-.21,body,Enum.Material.Metal)
        block("Diamond-plate foot rest",Vector3.new(1.58,.09,1.01),0,.99,-.37,silver,Enum.Material.DiamondPlate)
        block("Scratched donor panel",Vector3.new(.47,.032,.56),.47,1.54,noseEnd+1.1,spare,worn,CFrame.Angles(.03,.19,0))
        for _,side in {-1,1} do
            block("Panel reinforcement",Vector3.new(.12,.17,1.43),side*1.98,.82,.31,silver,Enum.Material.DiamondPlate)
            for _,z in {-.48,.05,.58} do
                block("Exposed fastener",Vector3.new(.078,.115,.116),side*2.035,1.11,z,silver,worn)
            end
        end
        block("Rounded nose",Vector3.new(long and 2.71 or 3.08,noseHeight,long and 2.20 or 1.76),0,1.0,noseEnd+.93,body,nil,CFrame.Angles(.05,0,0))
        block("Race stripe",Vector3.new(.46,.05,long and 2.00 or 1.51),0,1.55,noseEnd+.98,stripe,nil,CFrame.Angles(.05,0,0))
        block("Radiator grille",Vector3.new(1.09,.39,.12),0,1.02,noseEnd-.05,coal,Enum.Material.Metal)
        for i=-2,2 do
            block("Grille rib",Vector3.new(.04,.29,.045),i*.18,1.02,noseEnd-.12,silver,Enum.Material.Metal)
        end
        for _,side in {-1,1} do
            block("Side pod",Vector3.new(.59,.62,2.78),side*1.65,1.01,.36,body:Lerp(rust,.21),worn,CFrame.Angles(0,side*.04,0))
            block("Side pod inset",Vector3.new(.045,.19,1.31),side*1.97,1.0,.39,stripe)
            block("Headlamp",Vector3.new(.67,.33,.22),side*.95,1.24,noseEnd,warm,Enum.Material.Neon)
            block("Brake light",Vector3.new(.52,.22,.18),side*1.21,.91,backEnd,Color3.fromRGB(255,91,92),Enum.Material.Neon)
        end
        block("Riveted patch",Vector3.new(.20,.44,1.23),-1.94,1.06,.12,spare,worn,CFrame.Angles(.09,0,.18))
        block("Bent donor fender",Vector3.new(.63,.19,1.43),1.79,1.45,-1.79,rust,worn,CFrame.Angles(-.10,-.16,.20))
        block("Weld bead",Vector3.new(.19,.098,1.04),.82,1.54,-2.16,silver,worn,CFrame.Angles(0,.16,0))
        for _,z in {-2.4,-1.96,-1.49} do
            block("Body rivet",Vector3.new(.15,.12,.15),.90,1.53,z,silver,Enum.Material.Metal)
        end
    end
    pipe("Front crash bar",Vector3.new(-1.72,.59,noseEnd-.12),Vector3.new(1.72,.59,noseEnd-.12),.11,silver,Enum.Material.Metal)
    pipe("Rear crash bar",Vector3.new(-1.76,.54,backEnd+.16),Vector3.new(1.76,.54,backEnd+.16),.12,silver,Enum.Material.Metal)
    block("Seat shell",Vector3.new(1.26,.22,1.38),0,1.16,.48,coal,Enum.Material.Leather)
    block("Seat back",Vector3.new(1.28,.82,.23),0,1.57,1.06,dark,Enum.Material.Fabric,CFrame.Angles(-.14,0,0))
    block("Dash",Vector3.new(1.43,.26,.47),0,1.51,-1.01,dark)
    block("Speed readout",Vector3.new(.67,.08,.25),0,1.66,-.96,glass,Enum.Material.Neon)
    local wheelAt=Vector3.new(0,1.68,-.69)
    for i=0,7 do
        local a=i*math.pi/4
        local b=a+math.pi/4
        local function point(u) return wheelAt+Vector3.new(math.cos(u)*.42,math.sin(u)*.24,math.sin(u)*.19) end
        pipe("Steering wheel",point(a),point(b),.055,coal)
    end
    pipe("Steering spoke",wheelAt+Vector3.new(-.36,0,0),wheelAt+Vector3.new(.36,0,0),.045,silver)
    if cage then
        for _,side in {-1,1} do
            pipe("Roll cage rear",Vector3.new(side*1.40,1.05,1.62),Vector3.new(side*1.30,3.10,1.19),.104,stripe,Enum.Material.Metal)
            pipe("Roll cage front",Vector3.new(side*1.39,1.0,-.91),Vector3.new(side*1.30,3.10,1.19),.085,stripe,Enum.Material.Metal)
        end
        pipe("Roll cage crown",Vector3.new(-1.31,3.10,1.19),Vector3.new(1.31,3.10,1.19),.11,stripe,Enum.Material.Metal)
    elseif not bare then
        block("Wind deflector",Vector3.new(1.72,.42,.11),0,1.89,-1.12,glass,Enum.Material.Glass,CFrame.Angles(-.25,0,0)).Transparency=.28
    end

    block("Engine bed",Vector3.new(2.2,.32,1.16),0,1.30,2.10,silver,Enum.Material.Metal)
    local mower=engine=="Mower"
    block("Engine casing",Vector3.new(mower and .85 or 1.33,.55,.93),mower and .32 or 0,1.71,2.12,engine=="Rattle" and stripe or rust,worn)
    if not mower then
        block("Donor battery",Vector3.new(.60,.53,.61),-.97,1.61,2.12,spare,worn)
        pipe("Cooling hose",Vector3.new(-.88,1.81,2.33),Vector3.new(.27,2.03,2.59),.061,warm)
    end
    for i=-2,2 do block("Cooling fin",Vector3.new(.98,.11,.075),0,1.99,2.12+i*.13,silver,Enum.Material.Metal) end
    for _,side in {-1,1} do
        pipe("Exhaust tube",Vector3.new(side*.85,1.62,2.23),Vector3.new(side*1.14,1.81,3.13),.108,silver,Enum.Material.Metal)
        pipe("Exhaust bore",Vector3.new(side*1.14,1.81,3.12),Vector3.new(side*1.16,1.82,3.20),.08,coal)
    end

    -- Readable engine silhouettes from the chase camera.
    if engine=="Overdrive" then
        block("Blower",Vector3.new(1.27,.38,.72),0,2.22,2.15,silver,Enum.Material.DiamondPlate)
        for i=-1,1 do
            local x=i*.39
            pipe("Velocity stack",Vector3.new(x,2.35,2.19),Vector3.new(x,2.62,2.38),.17,stripe,Enum.Material.Metal)
            pipe("Intake throat",Vector3.new(x,2.61,2.37),Vector3.new(x,2.64,2.4),.123,coal)
        end
    elseif engine=="Rattle" then
        for _,k in {-1,1} do
            axle("Turbo shell",Vector3.new(.41,.64,.64),k*.68,2.08,2.18,silver,Enum.Material.Metal)
            axle("Compressor",Vector3.new(.07,.4,.4),k*.91,2.08,2.18,dark)
            pipe("Charge pipe",Vector3.new(k*.67,2.06,2.4),Vector3.new(k*.32,1.76,2.83),.1,stripe)
        end
    end
    if not bare then
        for _,k in {-1,1} do
            block("Sill tread",Vector3.new(.52,.11,1.88),k*1.73,1.36,.27,dark,Enum.Material.DiamondPlate)
            for i=-1,1 do
                block("Hood vent",Vector3.new(.39,.06,.11),k*.59,1.55,noseEnd+.88+i*.21,coal,Enum.Material.Metal,CFrame.Angles(.22,0,0))
            end
            pipe("Tailpipe collar",Vector3.new(k*1.12,1.798,3.03),Vector3.new(k*1.15,1.817,3.14),.142,stripe,Enum.Material.Metal)
        end
        block("Rear valance",Vector3.new(2.04,.42,.14),0,.97,2.87,body,Enum.Material.Metal)
        for i=-2,2 do
            block("Safety flash",Vector3.new(.21,.38,.034),i*.35,.97,2.96,stripe,Enum.Material.Metal,CFrame.Angles(0,0,-.46))
        end
    end
    local wheelWidth=tires=="MudLugs" and .91 or tires=="Spare" and .54 or .72
    local wheelSize=tires=="MudLugs" and 1.57 or tires=="Spare" and 1.27 or 1.43
    for _,xSide in {-1,1} do
        for _,z in {-1.83,1.82} do
            local px=xSide*2.04
            local yy=wheelSize*.5-.02
            axle("Tire",Vector3.new(wheelWidth,wheelSize,wheelSize),px,yy,z,rubber,Enum.Material.Rubber)
            axle("Rim",Vector3.new(.12,wheelSize*.67,wheelSize*.67),px+xSide*(wheelWidth*.52),yy,z,z<0 and rust or silver,worn)
            axle("Hub",Vector3.new(.14,.39,.39),px+xSide*(wheelWidth*.57+.04),yy,z,stripe)
            for i=0,2 do
                local a=i*math.pi/3
                block("Wheel spoke",Vector3.new(.045,.11,wheelSize*.59),px+xSide*(wheelWidth*.52+.068),yy,z,silver,Enum.Material.Metal,CFrame.Angles(a,0,0))
            end
            for i=0,tires=="Spare" and 2 or 7 do
                local a=i*math.pi/4
                local radial=wheelSize*.5
                local rimY,rimZ=yy+math.cos(a)*radial,z+math.sin(a)*radial
                block("Tread",Vector3.new(wheelWidth*.91,tires=="MudLugs" and .095 or .048,.20),px,rimY,rimZ,dark,Enum.Material.Rubber,CFrame.Angles(a,0,0))
            end
        end
    end

    if loadout.monster then
        block("Crusher cab",Vector3.new(3.4,1.7,2.6),0,2.28,.4,body,worn)
        block("Armoured glass",Vector3.new(3,.83,.18),0,2.54,-.96,glass,Enum.Material.Glass)
        for i=-3,3 do block("Grille tooth",Vector3.new(.28,1,.3),i*.42,1.21,-3.54,silver) end
        for _,k in {-1,1} do
            pipe("Smoke stack",Vector3.new(k*1.45,1,2),Vector3.new(k*1.45,4,2),.22,dark)
            for _,z in {-2,2} do
                axle("Crusher tire",Vector3.new(1.48,3.13,3.13),k*2.35,1.55,z,rubber,Enum.Material.Rubber)
                axle("Armored hub",Vector3.new(.2,1.81,1.81),k*3.1,1.55,z,body,worn)
                for i=1,15 do
                    local a=i*2*math.pi/15
                    block("Cleat",Vector3.new(1.52,.17,.33),k*2.35,1.55+1.54*math.cos(a),z+1.54*math.sin(a),dark,Enum.Material.Rubber,CFrame.Angles(a,0,0))
                end
            end
        end
    end
    if loadout.vip then
        for _,k in {-1,1} do block("VIP rail",Vector3.new(.14,.2,2.8),k*2,1.24,0,warm,Enum.Material.Neon) end
        block("Club crest",Vector3.new(.6,.08,.6),0,1.63,-2.15,warm,nil,CFrame.Angles(0,.78,0))
    end
    if loadout.plate then
        local plate=block("Registration",Vector3.new(2,.64,.16),0,1,3.25,warm)
        local gui=Instance.new("SurfaceGui",plate)
        gui.Face,gui.CanvasSize=Enum.NormalId.Back,Vector2.new(400,120)
        local text=Instance.new("TextLabel",gui)
        text.Text,text.TextScaled,text.Font=loadout.plate,true,Enum.Font.GothamBold
        text.Size,text.BackgroundTransparency=UDim2.fromScale(1,1),1
    end
    local finds=table.clone(loadout.finds or {})
    for id in pairs(loadout.mounts or {}) do finds[id]=true end
    if chassis.id=="TowDog" then
        for i=-2,2 do
            block("Roof lamp",Vector3.new(.38,.31,.30),i*.48,3.31,1.14,warm,Enum.Material.Neon)
        end
    end
    if chassis.id=="Furnace" or finds.StreetRod then
        for _,side in {-1,1} do
            block("Wing mount",Vector3.new(.12,1.37,.40),side*1.42,2.04,2.48,silver,worn)
            block("End plate",Vector3.new(.12,.54,.84),side*2,2.80,2.48,stripe)
        end
        block("Rear wing",Vector3.new(4,.16,.81),0,2.77,2.48,body)
        block("Wing lip",Vector3.new(4,.12,.15),0,2.89,2.82,stripe)
    end
    for _,side in {-1,1} do
        if finds.Steam then pipe("Chrome stack",Vector3.new(side*1.1,1.5,2.3),Vector3.new(side*1.1,2.7,2.8),.16,silver) end
        if finds.RollCage then pipe("Brace",Vector3.new(side*1.6,1.1,-1),Vector3.new(side*1.6,1.9,1.3),.08,stripe) end
        if finds.Lunchbox then block("Skid rail",Vector3.new(.13,.18,3),side*1.97,.73,0,warm,worn) end
        if finds.Rattle then block("Intake",Vector3.new(.35,.37,.68),side*.35,2.18,2.14,stripe) end
        if finds.Overdrive then block("Hood scoop",Vector3.new(.45,.32,.78),side*.4,1.72,-1.93,dark) end
        for _,endZ in {-1.83,1.82} do
            if finds.MudLugs then block("Mud flap",Vector3.new(.74,.75,.09),side*2.04,.62,endZ+.85,rubber) end
            if finds.RoadGrip then axle("Hub lock",Vector3.new(.18,.37,.37),side*(2.12+wheelWidth*.57),wheelSize*.5-.02,endZ,warm) end
        end
    end
    if driveable then
        local seat=Instance.new("Seat")
        seat.Name,seat.Size,seat.CFrame="DriverSeat",Vector3.new(1.0,.35,1.01),CFrame.new(0,1.30,.35)
        seat.Transparency,seat.Anchored,seat.CanCollide,seat.CanTouch,seat.CanQuery=1,true,false,false,false
        seat.Parent=model
    end
    local boost=Instance.new("Attachment")
    boost.Name,boost.Position,boost.Parent="Exhaust",Vector3.new(0,1.48,3.20),root
    local sparks=Instance.new("ParticleEmitter")
    sparks.Name,sparks.Texture="BoostSparks","rbxasset://textures/particles/sparkles_main.dds"
    sparks.Color=ColorSequence.new(trail.glow or Color3.fromRGB(251,186,79))
    sparks.LightEmission,sparks.Rate,sparks.Enabled=.68,52,false
    sparks.EmissionDirection,sparks.SpreadAngle=Enum.NormalId.Back,Vector2.new(19,19)
    sparks.Speed,sparks.Lifetime=NumberRange.new(9,17),NumberRange.new(.19,.39)
    sparks.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.32),NumberSequenceKeypoint.new(1,0)})
    sparks.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.13),NumberSequenceKeypoint.new(1,1)})
    sparks.Parent=boost
    local dust=Instance.new("ParticleEmitter")
    dust.Name,dust.Texture="DirtDust","rbxasset://textures/particles/smoke_main.dds"
    dust.Color=ColorSequence.new(Color3.fromRGB(155,111,72),Color3.fromRGB(207,160,111))
    dust.Enabled,dust.Rate,dust.LightInfluence=false,14,.65
    dust.EmissionDirection,dust.SpreadAngle=Enum.NormalId.Back,Vector2.new(21,33)
    dust.Speed,dust.Lifetime=NumberRange.new(4,8),NumberRange.new(.31,.54)
    dust.Rotation,dust.RotSpeed=NumberRange.new(0,360),NumberRange.new(-46,46)
    dust.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.48),NumberSequenceKeypoint.new(1,2.15)})
    dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.58),NumberSequenceKeypoint.new(1,1)})
    dust.Parent=root
    for _,part in ipairs(model:GetChildren()) do if part:IsA("BasePart") and part~=root then weld(root,part) end end
    model.Parent=parent
    return model
end


function Kart.Replace(model,loadout)
    local root=model.PrimaryPart
    local replacement=Kart.Make(loadout,nil,"New parts",false)
    local source=replacement.PrimaryPart
    replacement:PivotTo(root.CFrame)
    local seat=model:FindFirstChild("DriverSeat")
    for _,part in ipairs(model:GetChildren()) do
        if part:IsA("BasePart") and part~=root and part~=seat then part:Destroy() end
    end
    for _,joint in ipairs(root:GetChildren()) do
        if joint:IsA("WeldConstraint") and joint.Part1~=seat then joint:Destroy() end
    end
    for _,joint in ipairs(source:GetChildren()) do
        if joint:IsA("WeldConstraint") then
            joint.Part1.Parent=model
            joint.Part0=root
            joint.Parent=root
        end
    end
    root.Exhaust.BoostSparks.Color=source.Exhaust.BoostSparks.Color
    replacement:Destroy()
end

function Kart.Picture(kind,parent,tint)
    local image=Instance.new("Model")
    local color=tint or Config.PartColors[kind] or Color3.fromRGB(245,183,78)
    local function plate(label,x,y,z,w,h,d,c,angle,isRound)
        return piece(image,label,Vector3.new(w,h,d),CFrame.new(x,y,z)*CFrame.Angles(0,0,angle or 0),
            c or color,Enum.Material.Metal,isRound and Enum.PartType.Cylinder)
    end
    if kind=="Car" or kind=="Truck" then
        local lifted=kind=="Truck"
        plate("Hood",0,0,0,2.45,.58,1.18,color)
        plate("Cab",.2,.54,0,lifted and 1.05 or 1.42,.56,1,glass)
        plate("Roof",.2,.86,0,lifted and 1.19 or 1.53,.13,1.06,color)
        for _,side in {-1,1} do
            for _,endSign in {-1,1} do
                local at=CFrame.new(side*.78,-.37,endSign*.58)*CFrame.Angles(0,math.pi/2,0)
                local diameter=lifted and 1.06 or .75
                piece(image,"Wheel",Vector3.new(.38,diameter,diameter),at,rubber,Enum.Material.Rubber,Enum.PartType.Cylinder)
                piece(image,"Hub",Vector3.new(.42,.35,.35),at,warm,Enum.Material.Metal,Enum.PartType.Cylinder)
            end
        end
    elseif kind=="Gold" then
        for i=-1,1 do
            plate("Coin",i*.13,i*.26,0,.24,1.85,1.85,color,math.pi/2,true)
        end
        plate("Mint mark",.13,.42,0,.08,1.3,1.3,warm,math.pi/2,true)
    elseif kind=="Steel" or kind=="Auger" then
        plate("Shaft",0,.13,0,.14,1.86,.14,silver)
        plate("Spade",0,-.75,0,1,.78,.19,color)
        plate("Point",0,-1.1,0,.60,.24,.16,silver)
        plate("Grip",0,1,0,.84,.21,.21,coal)
        if kind=="Auger" then plate("Motor",0,.18,0,.73,.66,.6,rust) end
    elseif kind=="Detector" then
        plate("Shaft",0,0,0,.17,2,.17,color,-.22)
        plate("Readout",.2,.72,0,.92,.64,.25,dark)
        plate("Screen",.2,.73,-.14,.68,.42,.05,glass)
        for i=1,10 do
            local a=i*.2*math.pi
            piece(image,"Coil",Vector3.new(.49,.16,.16),CFrame.new(-.22,-.95,0)*CFrame.Angles(0,a,0)*CFrame.new(0,0,.68),color)
        end
    elseif kind=="Slot2" or kind=="Slot3" then
        plate("Rack",0,0,0,2.55,1.23,.25,dark)
        local count=kind=="Slot2" and 2 or 3
        for i=1,count do
            local x=(i-(count+1)/2)*.8
            plate("Socket",x,0,-.22,.66,.84,.21,color)
            plate("Recess",x,0,-.34,.4,.56,.08,coal)
        end
    elseif kind=="Lift" or kind=="Rack" or kind=="Deluxe" then
        for _,k in {-1,1} do plate("Column",k,0,0,.28,2.2,.5,color) end
        plate("Deck",0,-.68,0,2.48,.2,1.45,silver)
        if kind=="Lift" then
            for _,k in {-1,1} do plate("Scissor",0,.04,0,2,.18,.28,rust,k*.62) end
        end
        plate("Header",0,kind=="Deluxe" and 1 or .58,0,2.63,.23,1.53,color)
    elseif kind=="Plate" or kind=="Signs" or kind=="Club" then
        plate("Enamel",0,0,0,2.52,1.5,.22,color)
        plate("Insert",0,0,-.14,2.22,1.21,.08,coal)
        for i=-1,1 do plate("Inlay",i*.6,0,-.22,.29,i==0 and .95 or .61,.15,color,-.2) end
    elseif kind=="Tires" then
        plate("Tire",0,0,0,.64,2.22,2.22,coal,0,true)
        for i=0,15 do
            local a=i*math.pi/8
            piece(image,"Tread",Vector3.new(.70,.10,.24),CFrame.Angles(a,0,0)*CFrame.new(0,1.11,0),dark,Enum.Material.Rubber)
        end
        for i=0,5 do
            local a=i*math.pi/3
            plate("Lug",.46,.48*math.cos(a),.48*math.sin(a),.10,.14,.14,silver,0,true)
        end
        plate("Rim",.34,0,0,.19,1.45,1.45,color,0,true)
        plate("Hub",.45,0,0,.19,.52,.52,silver,0,true)
    elseif kind=="Engine" then
        plate("Block",0,-.20,0,1.83,1.06,1.37,rust)
        plate("Head",0,.43,0,1.62,.42,1.41,color)
        for i=-1,1 do plate("Intake",i*.47,.77,-.07,.28,.36,.94,silver) end
        for i=-2,2 do plate("Cooling fin",0,i*.17-.19,.72,1.64,.064,.13,silver) end
        plate("Pulley",1.02,-.20,0,.12,.48,.48,warm,0,true)
        plate("Belt",.91,-.20,0,.14,.81,.81,coal,0,true)
    elseif kind=="Frame" then
        plate("Pan",0,-.22,0,1.93,.23,2.55,color)
        for _,k in {-1,1} do
            plate("Rail",k*.93,.07,0,.16,.47,2.54,silver)
            plate("Axle",0,-.24,k*.81,2.67,.20,.15,rust)
        end
    elseif kind=="Paint" then
        plate("Can",0,-.14,0,.82,1.56,.82,color,math.pi/2,true)
        plate("Cap",0,.72,0,.25,.77,.77,silver,math.pi/2,true)
        plate("Stripe",0,-.19,-.41,.49,.20,.07,warm)
    elseif kind=="Trail" then
        for _,side in {-1,1} do
            plate("Tailpipe",side*.49,0,0,2.05,.73,.73,silver,math.pi/2,true)
            plate("Outlet",side*.49,1.03,0,.04,.56,.56,coal,math.pi/2,true)
            for _,y in {-.66,.65} do plate("Clamp",side*.49,y,0,.19,.82,.82,color,math.pi/2,true) end
        end
    elseif kind=="Ticket" then
        plate("Race ticket",0,0,0,2.18,1.25,.16,color,.18)
        for i=-1,1 do
            plate("Ticket checker",i*.36,i*.068,-.086,.25,.28,.07,i==0 and warm or coal,.18)
        end
    elseif kind=="Crate" then
        plate("Salvage chest",0,0,0,2.18,1.52,1.68,rust)
        plate("Lid",0,.83,0,2.27,.23,1.77,color)
        for _,k in {-1,1} do plate("Crate strap",k*.68,0,0,.23,1.72,1.72,silver) end
        plate("Latch",0,.26,-.87,.33,.42,.13,warm)
    else
        for i=0,3 do plate("Scrap tooth",0,0,0,2.36,.37,.42,color,i*math.pi/4) end
        plate("Axle nut",0,0,-.10,.94,.94,.48,rust,0,false)
    end
    image.Parent=parent
    return image
end

return Kart

