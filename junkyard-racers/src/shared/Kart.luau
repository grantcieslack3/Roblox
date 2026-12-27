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
    local long=chassis.id=="StreetRod"
    local cage=chassis.id=="RollCage"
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

    local wheelWidth=tires=="MudLugs" and .91 or tires=="Spare" and .54 or .72
    local wheelSize=tires=="MudLugs" and 1.57 or tires=="Spare" and 1.27 or 1.43
    for _,xSide in {-1,1} do
        for _,z in {-1.83,1.82} do
            local px=xSide*2.04
            local yy=wheelSize*.5-.02
            axle("Tire",Vector3.new(wheelWidth,wheelSize,wheelSize),px,yy,z,rubber,Enum.Material.Rubber)
            axle("Rim",Vector3.new(.12,wheelSize*.67,wheelSize*.67),px+xSide*(wheelWidth*.52),yy,z,z<0 and rust or silver,worn)
            axle("Hub",Vector3.new(.14,.39,.39),px+xSide*(wheelWidth*.57+.04),yy,z,stripe)
            for i=0,tires=="Spare" and 2 or 7 do
                local a=i*math.pi/4
                local radial=wheelSize*.5
                local rimY,rimZ=yy+math.cos(a)*radial,z+math.sin(a)*radial
                block("Tread",Vector3.new(wheelWidth*.91,tires=="MudLugs" and .095 or .048,.20),px,rimY,rimZ,dark,Enum.Material.Rubber,CFrame.Angles(a,0,0))
            end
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
    if kind=="Tires" then
        plate("Tire",0,0,0,.64,2.22,2.22,coal,0,true)
        plate("Rim",.34,0,0,.19,1.45,1.45,color,0,true)
        plate("Hub",.45,0,0,.19,.52,.52,silver,0,true)
    elseif kind=="Engine" then
        plate("Block",0,-.20,0,1.83,1.06,1.37,rust)
        plate("Head",0,.43,0,1.62,.42,1.41,color)
        for i=-1,1 do plate("Intake",i*.47,.77,-.07,.28,.36,.94,silver) end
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
        for i=-1,1 do
            plate("Exhaust flash",i*.59,i*.35,0,.26,1.63-i*.23,.42,color,-.72)
            plate("Spark",i*.69,i*.29-.73,.13,.27,.24,.27,warm)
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
