local Tween=game:GetService("TweenService")
local H={}
local C,A=Color3.fromRGB,CFrame.Angles
local iron,oxide,ochre,sea,lamp=C(46,49,51),C(154,65,36),C(232,150,42),C(55,128,129),C(255,219,144)
local function travel(p,dx,time)
    local t=Tween:Create(p,TweenInfo.new(time,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=p.CFrame+Vector3.new(dx,0,0)})
    t:Play()
    p.Destroying:Once(function()t:Cancel()end)
    return p
end
function H.build(block,board,rng)
    -- The northern service deck rises four studs over a twelve-stud ramp.
    block("Sorting deck",0,2,-41,88,4,30,iron,"DiamondPlate",true)
    block("Run up",0,1.52,-20,88,1,math.sqrt(160),oxide,"CorrodedMetal",true,A(math.atan(1/3),0,0))
    for _,x in {-40,-13,13,40} do
        block("Ramp stripe",x,2.09,-20,.52,.06,12.64,ochre,"Metal",false,A(math.atan(1/3),0,0))
    end
    for j=-4,4 do
        for _,k in {-1,1} do
            block("Lattice",j*9,23,-38+k,9.96,.45,.46,ochre,"Metal",false,A(0,0,j%2==0 and .47 or -.47))
        end
    end
    block("Crane track",0,20.6,-38,84,.7,3,iron)
    travel(block("Hoist trolley",-28,20,-38,6,2,4,oxide),56,10)
    travel(block("Braided cable",-28,16,-38,.32,8,.32,iron),56,10)
    travel(block("Scrap magnet",-28,12,-38,1.7,8,8,ochre,"DiamondPlate",false,A(0,0,math.pi/2)),56,10).Shape=Enum.PartType.Cylinder
    travel(block("Coil",-28,11.1,-38,.2,7,7,sea,"Neon",false,A(0,0,math.pi/2)),56,10).Shape=Enum.PartType.Cylinder
    for _,k in {-1,1} do
        for j=-3,3 do
            block("Concrete sleeper",k*14,.06,j*3+1,7,.12,1,iron,"WoodPlanks")
        end
        for _,s in {-1,1} do block("Freight rail",k*14+s*2,.15,1,.35,.24,22,oxide,"CorrodedMetal") end
        for j=1,3 do
            local x=k*(12+j*8)
            local h=rng:NextInteger(19,31)
            block("Smelter stack",x,h/2,-55,4,h,4,oxide,"Brick")
            block("Chimney cap",x,h,-55,5,2,5,iron)
            block("Embers",x,h+1,-55,3,.2,3,ochre,"Neon")
            local smoke=Instance.new("Smoke",block("Flue",x,h+.6,-55,1,1,1,iron))
            smoke.Color,smoke.Opacity,smoke.Size,smoke.RiseVelocity=iron,.19,5,5
        end
        for j=1,3 do
            local z=32-j*6
            local x=k*41
            block("Banded drum",x,2,z,4,3.4,3.4,j==2 and sea or oxide,"CorrodedMetal",false,A(0,0,math.pi/2)).Shape=Enum.PartType.Cylinder
            for _,y in {1,3} do block("Hoop",x,y,z,.25,3.6,3.6,iron,"Metal",false,A(0,0,math.pi/2)).Shape=Enum.PartType.Cylinder end
        end
    end
    local mirror=rng:NextInteger(0,1)==0 and -1 or 1
    local function station(x,z,title,desc,col)
        block("Sign post",x,5,z,.65,10,.65,iron)
        local bar=block("Work light",x,10,z,6,.38,.6,col,"Neon")
        local light=Instance.new("PointLight",bar)
        light.Color,light.Range,light.Brightness=col,18,1.7
        board(bar,title,desc,2,174).Parent.MaxDistance=65
    end
    station(-mirror*38,36,"01   /   MOTOR ROW","Dismantling",lamp)
    station(mirror*40,0,"02   /   THE SIDING","Freight salvage",sea)
    station(0,-50,"03   /   HIGH PRESS","Sorting deck",ochre)
    -- Bent lanes around a decommissioned flatbed, with a clear walkway on each side.
    block("Flatbed",0,1.4,0,8,2.8,13,oxide,"DiamondPlate",true)
    block("Bed plate",0,2.72,0,8.36,.23,13.35,iron,"DiamondPlate")
    for _,k in {-1,1} do
        block("Tail lamp",k*3,1.54,6.56,1.32,.46,.14,C(231,60,32),"Glass")
        block("Reflector",k*3,2.23,6.56,1.5,.17,.14,lamp,"Metal")
        for _,j in {-1,1} do
            block("Mudguard",k*4,2.49,j*4,1.32,.21,3.26,sea,"CorrodedMetal")
            block("Trailer tire",k*4,1.15,j*4,1,2.3,2.3,iron,"Rubber").Shape=Enum.PartType.Cylinder
            block("Axle",k*4.51,1.15,j*4,.16,1.26,1.26,ochre).Shape=Enum.PartType.Cylinder
            block("Dust cover",k*4.61,1.15,j*4,.19,.61,.61,oxide).Shape=Enum.PartType.Cylinder
        end
        for j=-2,2 do
            block("Side stake",k*3.96,3.06,j*3,.32,2.7,.29,oxide,"CorrodedMetal")
        end
        block("Stake rail",k*3.96,4,0,.28,.36,12.45,ochre)
    end
    for j=-1,1 do
        block("Baled scrap",0,4,j*4,7,2.5,3.6,j==0 and sea or iron,"CorrodedMetal")
        for _,k in {-1,1} do block("Steel band",k*2,4,j*4,.32,2.6,3.8,ochre) end
    end
    return mirror
end

function H.wreck(block,x,z,color)
    -- Partly stripped coupe. Everything above the footing comes off on collection.
    block("Door shell",x,2.46,z,7.8,1.46,4,color,"CorrodedMetal")
    block("Smoked windows",x+.4,3.82,z,3.74,1.35,3.24,iron,"Glass")
    block("Crushed roof",x+.4,4.54,z,4,.21,3.45,color,"Metal",false,A(0,0,-.04))
    for _,k in {-1,1} do
        block("Pillar",x+.4,3.84,z+k*1.65,.23,1.42,.11,color)
        block("Hood latch",x-3.11,3.24,z+k,1,.1,.29,iron)
        block("Lamp",x-3.92,2.74,z+k*1.35,.18,.45,.8,lamp,"Glass")
        for _,s in {-1,1} do
            block("Wheel",x+k*2.55,2.02,z+s*2,.56,1.75,1.75,iron,"Rubber",false,A(0,math.pi/2,0)).Shape=Enum.PartType.Cylinder
            block("Hub",x+k*2.55,2.02,z+s*2.29,.12,.96,.96,ochre,"Metal",false,A(0,math.pi/2,0)).Shape=Enum.PartType.Cylinder
        end
    end
end
-- Model junk along both exposed edges of the skip, outside the central wreck.
-- All parts belong to this pile's cleanup list. Props never signal the loot roll.
function H.debris(block,x,z,index,tint)
    local cream,lead,box=C(220,206,169),C(129,139,135),C(178,121,66)
    local up,front=A(0,0,math.pi/2),A(0,math.pi/2,0)
    local function piece(name,a,h,b,w,y,d,c,mat,angle,round)
        local p=block(name,x+a,2+h,z+b,w,y,d,c,mat or "Metal",false,angle)
        if round then p.Shape=Enum.PartType.Cylinder end
    end
    for _,k in {-1,1} do
        piece("Rolled rim",0,-.1,3.5*k,8.2,.24,.22,tint,"DiamondPlate")
        piece("Battered sill",0,-1.68,3.52*k,8.1,.28,.17,oxide,"CorrodedMetal")
        for j=-1,1 do
            piece("Skip brace",j*3.62,-.93,3.53*k,.24,1.66,.19,tint,"Metal",A(0,0,j*.19))
        end
        piece("Folded fender",k*2,.28,-1.75,3.45,.27,2.3,k==1 and oxide or tint,"CorrodedMetal",A(-.22,.16*k,.14*k))
    end
    local s=index%2==0 and 1 or -1
    local u=s*1.05
    if index%3==1 then
        piece("Tube TV",u,.86,2.77,2.32,1.74,1.36,C(105,68,43),"Wood")
        piece("Screen bezel",u-.23,.86,3.47,1.72,1.44,.12,iron)
        piece("Dead phosphor",u-.23,.86,3.55,1.52,1.24,.09,C(91,129,127),"Glass")
        for j=0,3 do piece("Speaker vent",u+.86,.33+j*.12,3.47,.4,.06,.06,iron) end
        for _,k in {-1,1} do
            piece("Selector dial",u+.86,1.18+k*.19,3.52,.2,.29,.29,cream,"Metal",front,true)
            piece("Rabbit ear",u+k*.36,2.14,2.78,.05,1.14,.05,lead,"Metal",A(0,0,-k*.68))
        end
    elseif index%3==2 then
        piece("Forklift cell",u,.63,2.77,2.1,1.26,1.18,iron,"Rubber")
        piece("Battery lid",u,1.28,2.77,2.25,.18,1.29,lead)
        piece("Acid label",u,.64,3.38,1.2,.78,.05,ochre)
        for _,k in {-1,1} do
            piece("Terminal",u+k*.74,1.49,2.77,.28,.32,.32,k==1 and oxide or iron,"Metal",up,true)
            piece("Polarity",u+k*.32,.64,3.42,.34,.08,.05,iron)
        end
        piece("Positive",u+.32,.64,3.42,.08,.34,.05,iron)
    else
        piece("Fuel drum",u,1,2.71,2,1.55,1.55,sea,"CorrodedMetal",up,true)
        for _,h in {.08,.52,1.48,1.96} do
            piece("Rolling hoop",u,h,2.71,.1,1.66,1.66,lead,"Metal",up,true)
        end
        piece("Oil warning",u,1,3.49,.59,.59,.07,ochre,"Metal",A(0,0,.785))
        piece("Bung",u+.39,2.05,2.71,.13,.32,.32,iron,"Metal",up,true)
    end
    -- A torn carton with a shipping label, folded flaps and two empty paint tins.
    local v=-s*1.35
    piece("Parts carton",v,.49,2.77,1.68,.98,1.21,box,"Cardboard")
    piece("Carton inside",v,.98,2.77,1.56,.05,1.1,C(73,47,31),"Cardboard")
    piece("Packing slip",v-.21,.58,3.39,.62,.41,.05,cream,"Cardboard")
    piece("Packing tape",v+.38,.5,3.39,.21,.96,.06,ochre)
    for _,k in {-1,1} do
        piece("Torn flap",v+k*1.01,1.14,2.77,.54,.06,1.18,box,"Cardboard",A(0,0,k*.71))
        piece("Paint tin",v+.33*k,1.07,2.8,.46,.49,.49,k==1 and sea or oxide,"Metal",up,true)
        piece("Tin lip",v+.33*k,1.31,2.8,.06,.52,.52,lead,"Metal",up,true)
        piece("Tail pipe",k*1.6,.57,-2.75,2.84,.88,.88,lead,"CorrodedMetal",A(0,k*.08,.07*k),true)
        piece("Soot",k*3.02,.67,-2.86,.05,.64,.64,iron,"Metal",A(0,k*.08,.07*k),true)
    end
end

return H
