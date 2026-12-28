local shared=game.ReplicatedStorage.Junkyard
local Config=require(shared.Config)
local Kart=require(shared.Kart)
local Hollow=require(script.Parent.Hollow)
local Y={}
local V,C,F,A=Vector3.new,Color3.fromRGB,CFrame.new,CFrame.Angles
local rust,steel,dark,brass,mint,cream=C(160,74,42),C(99,111,111),C(36,40,43),C(244,165,47),C(79,241,192),C(255,229,173)
local function part(g,n,size,cf,c,material,solid)
    local p=Instance.new("Part")
    p.Name,p.Size,p.CFrame,p.Color=n,size,cf,c
    p.Anchored,p.CanCollide,p.CanTouch=true,solid==true,false
    p.Material=Enum.Material[material or "Metal"]
    p.Parent=g
    return p
end
local function board(p,title,sub,height,width)
    local sign=Instance.new("BillboardGui",p)
    sign.Size,sign.StudsOffsetWorldSpace,sign.MaxDistance=UDim2.fromOffset(width or 180,44),V(0,height or 2,0),50
    local label=Instance.new("TextLabel",sign)
    label.Size,label.BackgroundColor3,label.BackgroundTransparency=UDim2.fromScale(1,1),dark,.12
    label.TextColor3,label.TextSize,label.Font=cream,14,Enum.Font.GothamBold
    label.Text=title.."\n"..sub
    Instance.new("UICorner",label).CornerRadius=UDim.new(0,5)
    local stripe=Instance.new("Frame",label)
    stripe.Size,stripe.BackgroundColor3,stripe.BorderSizePixel=UDim2.new(0,4,1,0),brass,0
    return label
end
local function prompt(p,title,action,fn)
    local q=Instance.new("ProximityPrompt")
    q.ObjectText,q.ActionText,q.MaxActivationDistance,q.RequiresLineOfSight=title,action,9,false
    q.Triggered:Connect(function(pl)
        local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
        if root and p.Parent and (root.Position-p.Position).Magnitude<11 then fn(pl) end
    end)
    q.Parent=p
    return q
end

-- Classic six-part Roblox rig with locally built workwear.
function Y.worker(parent,cf,name,title,index,seat)
    local rig=Instance.new("Model")
    rig.Name=name
    local coat=({rust,brass,C(93,132,111),C(61,125,155),C(128,52,42)})[index]
    local skin=({C(185,116,73),C(243,177,120),C(137,83,51),C(229,159,104),C(165,100,61)})[index]
    local function piece(n,x,y,z,w,h,d,c,m,rotation)
        return part(rig,n,V(w,h,d),cf*F(x,y,z)*(rotation or CFrame.identity),c,m or "SmoothPlastic")
    end
    local root=piece("HumanoidRootPart",0,3,0,2,2,1,dark)
    root.Transparency=1
    local torso=piece("Torso",0,3,0,2,2,1,coat,"Fabric")
    local head=piece("Head",0,4.5,0,1.22,1.05,1.18,skin)
    local mesh=Instance.new("SpecialMesh",head)
    mesh.MeshType=Enum.MeshType.Head
    mesh.Scale=V(1.1,1.1,1.1)
    Instance.new("Decal",head).Texture="rbxasset://textures/face.png"
    local function joint(a,b,n)
        local j=Instance.new("Motor6D",a)
        j.Name,j.Part0,j.Part1,j.C0=n,a,b,a.CFrame:ToObjectSpace(b.CFrame)
        b.Anchored=false
    end
    joint(root,torso,"RootJoint")
    joint(torso,head,"Neck")
    for _,k in {-1,1} do
        local side=k<0 and "Left" or "Right"
        joint(torso,piece(side.." Arm",k*1.5,3,0,1,2,1,coat,"Fabric"),side.." Shoulder")
        joint(torso,piece(side.." Leg",k*.5,1,0,1,2,1,dark,"Fabric"),side.." Hip")
        piece("Boot",k*.5,.34,-.08,1.02,.68,1.23,dark,"Rubber")
        piece("Leather glove",k*1.5,2.23,0,1.03,.53,1.04,dark,"Fabric")
        piece("Reflector",k*1.5,2.76,0,1.02,.14,1.02,cream)
        piece("Overall strap",k*.61,3.45,-.52,.25,1.08,.08,dark,"Fabric")
        piece("Buckle",k*.61,3.05,-.58,.22,.2,.09,brass,"Metal")
    end
    piece("Tool belt",0,2.28,0,2.07,.32,1.1,dark)
    piece("Spanner",.74,2.31,-.64,.15,1,.13,steel,"Metal",A(0,0,.24))
    piece("Bib",0,2.78,-.54,1.72,.65,.1,dark,"Fabric")
    piece("Hard hat",0,5.03,0,1.39,.42,1.34,index==1 and brass or coat)
    piece("Peak",0,4.91,-.38,1.47,.12,1.08,dark)
    if index==2 then
        for _,k in {-1,1} do piece("Safety harness",k*.5,3.4,-.59,.14,1.2,.08,cream,"Fabric",A(0,0,k*.54)) end
    elseif index==3 then
        piece("Scrap pack",0,3,.86,1.74,1.77,.7,rust,"CorrodedMetal")
        for j=-1,1 do piece("Coil",j*.4,3.96,.78,.32,.93,.3,brass,"Metal") end
    elseif index==4 then
        piece("Torch canister",0,3,.91,.74,2.08,.74,steel,"DiamondPlate")
        piece("Welding apron",0,2.44,-.64,1.68,1.77,.12,rust,"Fabric")
    elseif index==5 then
        for _,k in {-1,1} do piece("Shoulder armor",k*1.5,3.92,0,1.22,.46,1.22,steel,"DiamondPlate") end
    end
    if index==3 or index==4 then
        for _,k in {-1,1} do piece("Welder lenses",k*.31,4.59,-.63,.55,.32,.1,mint,"Glass") end
    elseif index==5 then piece("Respirator",0,4.24,-.62,.88,.45,.32,steel,"DiamondPlate") end
    rig.PrimaryPart=root
    for _,p in rig:GetChildren() do
        if p:IsA("BasePart") then
            p.Massless=true
            if p~=root and p.Anchored then
                local w=Instance.new("WeldConstraint",p)
                w.Part0,w.Part1=root,p
                p.Anchored=false
            end
        end
    end
    if seat then
        rig:ScaleTo(.64)
        rig:PivotTo(seat.CFrame*F(0,1.86,.36))
        local w=Instance.new("WeldConstraint",root)
        w.Part0,w.Part1=seat,root
        root.Anchored=false
    else
        local h=Instance.new("Humanoid",rig)
        h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
        board(head,name,title,2)
    end
    rig.Parent=parent
    return torso
end

function Y.lobby(open)
    local g=Instance.new("Folder",workspace)
    g.Name="Bolt Bay crew"
    local gate=part(g,"Iron Hollow kiosk",V(11,3.3,3),F(-20,2.02,60),rust,"DiamondPlate",true)
    for _,k in {-1,1} do
        part(g,"Hoist",V(.55,8,.55),F(-20+5*k,4.3,60),brass)
        part(g,"Work lamp",V(2,.28,1),F(-20+3*k,7.1,59),mint,"Neon")
    end
    part(g,"Kiosk roof",V(13,.48,6),F(-20,7.45,60),dark,"CorrodedMetal")
    board(gate,"IRON HOLLOW","DIG FOR PARTS",4)
    prompt(gate,"Iron Hollow","Gear up",function(p)open(p,"Parts")end)
    local mike=Y.worker(g,F(29,.48,51)*A(0,.98,0),"MACK","Master mechanic",1)
    prompt(mike,"Mack","Buy upgrades",function(p)open(p,"Mack")end)
    for i,r in Config.Rivals do
        local x=(i<=2 and -1 or 1)*(15+((i-1)%2)*7)
        local body=Y.worker(g,F(x,.48,26)*A(0,math.pi,0),r[1],r[2],i+1)
        prompt(body,r[1],"Rival ladder",function(p)open(p,"Rival"..i)end)
    end
    for i,k in {-1,1} do
        local cf=F(k*18,.7,45)
        local base=part(g,"Showroom turntable",V(.72,11,11),cf*A(0,0,math.pi/2),dark,"DiamondPlate",true)
        base.Shape=Enum.PartType.Cylinder
        part(g,"Edge light",V(.09,11.1,11.1),base.CFrame,brass,"Neon").Shape=Enum.PartType.Cylinder
        local kit=table.clone(Config.Starter)
        kit.Frame=i==1 and "TowDog" or "Furnace"
        kit.Paint=i==1 and "Mint" or "Foundry"
        local car=Kart.Make(kit,g,"Showroom",false)
        car:PivotTo(cf*F(0,.38,0)*A(0,k*.95,0))
        board(base,Config.ById[kit.Frame].name,"VIEW KART",5)
        prompt(base,"Showcase","Inspect vehicle",function(p)open(p,"Show"..kit.Frame)end)
    end
end

local occupied={}
function Y.clear(driver)
    if driver.room then
        occupied[driver.room.index]=nil
        driver.room.folder:Destroy()
        driver.room=nil
    end
end
local function room(driver,kind)
    Y.clear(driver)
    local i=1
    while occupied[i] do i+=1 end
    occupied[i]=true
    local folder=Instance.new("Folder",workspace)
    folder.Name=kind.." • "..i
    local origin=F(i*200,16,2450)
    driver.room={kind=kind,index=i,folder=folder,origin=origin}
    local function block(n,x,y,z,w,h,d,c,m,solid,rot)
        return part(folder,n,V(w,h,d),origin*F(x,y,z)*(rot or CFrame.identity),c,m,solid)
    end
    local dig=kind=="Dig"
    local radius=dig and 57 or 24
    block("Hardstand",0,-.5,0,2*radius,1,2*radius,dig and C(133,98,70) or steel,dig and "Ground" or "Concrete",true)
    for _,k in {-1,1} do
        block("Wall",k*radius,7,0,1,14,radius*2,rust,"CorrodedMetal",true)
        block("Wall",0,7,k*radius,2*radius,14,1,dark,"DiamondPlate",true)
        for j=-radius+3,radius,6 do
            block("Rib",k*(radius-.6),7,j,.56,14,.44,steel)
            block("Rib",j,7,k*(radius-.6),.44,14,.56,steel)
        end
        for j=-radius+5,radius-4,12 do
            block("Lamp",j,11,k*(radius-1),5,.38,.5,cream,"Neon")
        end
    end
    -- Each private lot fits its own 200-stud allocation, including the skyline.
    local random=Random.new(184+i)
    local colors={rust,steel,dark,brass,C(61,111,116),C(143,50,37)}
    local count=dig and 8 or 5
    local span=(radius+16)*2/count
    for side=0,3 do
        local face=origin*A(0,side*math.pi/2,0)
        for j=1,count do
            local height=random:NextNumber(23,dig and 48 or 34)
            local pile=face*F((j-.5-count*.5)*span,0,radius+16)
            local function scrap(name,pose,w,h,d,color,mat)
                return part(folder,name,V(w,h,d),pile*pose,color,mat or "CorrodedMetal",false)
            end
            scrap("Pressed steel",F(0,height*.39,0),span*1.18,height*.84,17,dark)
            for k=1,3 do
                local color=colors[random:NextInteger(1,#colors)]
                local tilt=A(0,random:NextNumber(-.21,.21),random:NextNumber(-.57,.57))
                scrap("Torn sheet",F((k%2-.5)*6,height*(.36+k*.15),k-10)*tilt,span,7,7,color)
            end
            local crown=F(0,height*.84,-2)*A(0,0,random:NextNumber(-.5,.5))
            if j%2==0 then
                local paint=colors[random:NextInteger(1,#colors)]
                scrap("Impounded shell",crown,13,2.8,6,paint)
                scrap("Smoked windows",crown*F(.5,2,0),7,2,5,dark,"Metal")
                scrap("Roof",crown*F(.5,3,0),7.4,.5,5.5,paint)
                for _,x in {-4,4} do
                    scrap("Flat tire",crown*F(x,-1,-3)*A(0,math.pi/2,0),1,3,3,dark,"Rubber").Shape=Enum.PartType.Cylinder
                end
            else
                scrap("Scrapped rail",crown,span*1.6,1.4,3,steel)
                scrap("Bent strut",crown*A(0,0,.68),span,1,1.6,rust)
            end
        end
    end
    return block,driver.room
end
local function move(p,cf)
    if p.Character then p.Character:PivotTo(cf) end
end
function Y.garage(player,driver,kit,owned,open)
    local old=driver.room
    local data=driver.profile.data
    local style={tostring(data.dim)}
    for _,key in {"Lift","Signs","Rack","Deluxe"} do table.insert(style,tostring(owned[key])) end
    for _,slot in Config.Slots do table.insert(style,data.saved and data.saved[slot] or "-") end
    local signature=table.concat(style,"/")
    local modelKey={tostring(kit.vip),tostring(kit.plate)}
    for _,slot in Config.Slots do table.insert(modelKey,kit[slot]) end
    for _,id in Config.Salvage do table.insert(modelKey,tostring(kit.mounts[id])) end
    local build=table.concat(modelKey,"/")
    if old and old.kind=="Garage" and old.style==signature then
        if old.build~=build then
            local pose=old.car:GetPivot()
            old.car:Destroy()
            old.car=Kart.Make(kit,old.folder,"Current build",false)
            old.car:PivotTo(pose)
            old.build=build
        end
        return
    end
    local block,r=room(driver,"Garage")
    r.style,r.build=signature,build
    local height=owned.Lift and 3 or .52
    for _,k in {-1,1} do
        block("Steel runner",3*k,height-.23,0,2.6,.45,12,brass,"DiamondPlate",true)
        block("Jack",5*k,4,0,1,8,1.6,owned.Lift and brass or steel,"Metal",true)
        block("Piston",4.45*k,3.4,0,.33,6.8,.7,cream)
        block("Tool chest",k*16,2,-18,9,4,4,rust,"Metal",true)
        for j=1,5 do block("Drawer pull",k*16,j*.71,-15.93,7,.14,.18,cream) end
        for j=1,8 do block("Hazard marking",k*7,.04,j*2-8,1.3,.06,.65,brass,"Metal",false,A(0,.5,0)) end
    end
    local car=Kart.Make(kit,r.folder,"Current build",false)
    r.car=car
    car:PivotTo(r.origin*F(0,height,0)*A(0,math.pi,0))
    -- Reclaimed shop fittings, staged along the back wall.
    for _,k in {-1,1} do
        local x=k*16
        block("Perforated tool panel",x,7.4,-20.2,9,6,.28,dark,"DiamondPlate")
        for j=-3,3 do
            local len=2.2+j*.29
            block("Spanner",x+j,8.3-len/2,-20,.19,len,.16,steel)
            block("Box end",x+j,8.37,-19.96,.22,.55,.55,cream,"Metal",false,A(0,math.pi/2,0)).Shape=Enum.PartType.Cylinder
            block("Rubber grip",x+j,8.3-len,-20,.3,.73,.19,j%2==0 and rust or brass,"Rubber")
        end
        block("Inspection boom",k*5,11,0,.6,6,.65,steel)
        local strip=block("Inspection light",k*5,10,0,.76,.26,11,cream,"Neon")
        local light=Instance.new("PointLight",strip)
        light.Range,light.Brightness,light.Color=16,1.45,cream
        block("Drain grate",k*9,.028,0,.9,.05,18,dark,"DiamondPlate")
        for j=1,4 do
            block("Spare tire",-17,j*1.16-.53,k*3,1.14,4,4,dark,"Rubber",false,A(0,0,math.pi/2)).Shape=Enum.PartType.Cylinder
        end
        block("Reclaimed rim",-17,4.64,k*3,.16,2.4,2.4,steel,"Metal",false,A(0,0,math.pi/2)).Shape=Enum.PartType.Cylinder
    end
    for j=-4,4 do
        local can=block("Enamel tin",j*1.2,3.92,-15,1.26,.91,.91,({steel,brass,rust,mint})[j%4+1],"Metal",false,A(0,0,math.pi/2))
        can.Shape=Enum.PartType.Cylinder
        block("Tin lid",j*1.2,4.58,-15,.11,.95,.95,dark,"Metal",false,A(0,0,math.pi/2)).Shape=Enum.PartType.Cylinder
    end
    local header=block("Nameplate",0,8,-20,20,4,.6,dark,"DiamondPlate")
    board(header,player.DisplayName.."  /  CUSTOMS","SERVICE BAY  01",0,235)
    local bench=block("Parts bench",0,1.6,-15,14,3,4,rust,"WoodPlanks",true)
    prompt(bench,"Service bench","Tune kart",function(p)if player==p then open(p,"Garage")end end)
    if owned.Signs and not driver.profile.data.dim then
        for k=-10,10 do
            for j=1,3 do block("Checkers",k,6+j,-22,1,1,.4,(k+j)%2==0 and cream or dark) end
        end
        for _,k in {-1,1} do block("Tube",k*22,6,0,.5,.48,42,mint,"Neon") end
    end
    if owned.Rack then
        block("Storage",15,.6,3,11,1.2,13,dark,"DiamondPlate",true)
        Kart.Make(driver.profile.data.saved or Config.Starter,r.folder,"Stored kart",false):PivotTo(r.origin*F(15,1.2,3)*A(0,2.6,0))
    end
    if owned.Deluxe then
        block("Copper roof",0,14,0,49,1,49,C(177,100,57),"Metal")
        for j=-18,18,6 do block("Rafter",0,13,j,48,.6,.5,brass) end
        for j=-2,2 do
            block("Trophy foot",j*2,3.5,-13.55,1.3,.5,1,dark)
            block("Trophy cup",j*2,4.2,-13.55,1,.95,1,brass).Shape=Enum.PartType.Ball
        end
        local engine=Kart.Picture("Engine",r.folder,brass)
        engine:ScaleTo(2.3)
        engine:PivotTo(r.origin*F(-16,6,-18))
    end
    if not old or old.origin~=r.origin then move(player,r.origin*F(0,3.5,14)) end
end

function Y.dig(player,driver,kit,owned,send)
    local block,r=room(driver,"Dig")
    local rng=Random.new()
    local d=driver.profile.data
    local sec=owned.Auger and 1 or owned.Steel and 2 or 3
    r.left=12
    r.haul={found=0,better=0,gold=0,scrap=0}
    r.used={}
    Kart.Make(kit,r.folder,"Salvage hauler",false):PivotTo(r.origin*F(9,.1,44)*A(0,-.7,0))
    for _,k in {-1,1} do
        block("Gantry",k*41,13,-38,3,26,3,brass,"DiamondPlate",true)
        for j=-36,36,12 do
            block("Container",k*50,4,j,9,8,11,j%24==0 and rust or steel,"CorrodedMetal",true)
            for n=-4,4 do block("Rib",k*45.4,4,j+n,.3,8,.22,dark) end
        end
    end
    block("Crane",0,26,-38,86,2,3,brass)
    local mirror=Hollow.build(block,board,rng)
    board(block("Yard sign",0,9,-53,22,6,1,dark),"IRON HOLLOW","DIG  •  SALVAGE  •  FIT")
    local function tool(hand,p,offset)
        p.CFrame=hand.CFrame*offset
        p.Massless=true
        local w=Instance.new("WeldConstraint",p)
        w.Part0,w.Part1=hand,p
        p.Anchored=false
    end
    if owned.Detector and player.Character then
        local left=player.Character:FindFirstChild("LeftHand") or player.Character:FindFirstChild("Left Arm")
        if left then
            local angle=A(.56,0,-.22)
            tool(left,block("Detector rod",0,0,0,.14,3,.14,dark),angle*F(0,-1,0))
            tool(left,block("Readout",0,0,0,.53,.35,.55,mint,"Neon"),angle*F(0,-.16,0))
            for i=1,10 do
                local a=i*math.pi/5
                tool(left,block("Search coil",0,0,0,.51,.13,.14,brass),angle*F(0,-2.5,0)*A(-.56,a,0)*F(0,0,.68))
            end
        end
    end
    local hand=player.Character and (player.Character:FindFirstChild("RightHand") or player.Character:FindFirstChild("Right Arm"))
    if hand then
        local handle=block("Shovel shaft",0,0,0,.18,3.72,.18,sec==3 and rust or steel,sec==3 and "Wood" or "Metal")
        local rest=F(0,hand.Name=="Right Arm" and -.76 or -.12,0)*A(.66,0,.12)
        handle.CFrame=hand.CFrame*rest
        handle.CanQuery,handle.Massless,handle.Anchored=false,true,false
        local grip=Instance.new("Motor6D")
        grip.Name,grip.C0="DigGrip",rest
        grip.Part0,grip.Part1=hand,handle
        grip.Parent=handle
        local function fitting(name,y,w,h,depth,color,material,x,z,rot)
            local p=block(name,0,0,0,w,h,depth,color,material)
            p.CanQuery=false
            tool(handle,p,F(x or 0,y,z or 0)*(rot or CFrame.identity))
        end
        fitting("Blade",-2.16,1.08,1.05,.14,sec==1 and brass or steel,"DiamondPlate")
        fitting("Cutting edge",-2.71,.91,.15,.20,cream,"Metal")
        fitting("Socket",-1.67,.32,.63,.26,dark,"Metal")
        fitting("Grip",1.99,.95,.23,.22,dark,"Rubber")
        for _,k in {-1,1} do
            fitting("Blade lip",-2.17,.13,.92,.28,steel,"Metal",k*.53,-.09)
            fitting("Grip brace",1.77,.12,.55,.15,brass,"Metal",k*.21,0,A(0,0,-k*.63))
        end
        if sec==1 then
            fitting("Motor",-1,.62,.73,.54,rust,"DiamondPlate")
            fitting("Charge light",-1,.47,.13,.57,mint,"Neon")
        end
    end
    local spots={{0,27},{-21,33},{-33,18},{-19,10},{-34,-6},{-11,-8},{13,-7},{32,9},{33,-8},{26,-34},{3,-39},{-26,-34}}
    r.piles=spots
    for i=1,12 do
        local x,z=mirror*spots[i][1]+rng:NextInteger(-2,2),spots[i][2]+rng:NextInteger(-2,2)
        spots[i]={x,z}
        local floor=i>=10 and 4 or 0
        local make=block
        local debris={}
        local function block(name,bx,by,bz,...)
            local piece=make(name,bx,by+floor,bz,...)
            if name:sub(1,6)~="Scrap " then table.insert(debris,piece) end
            return piece
        end
        local id=Config.Salvage[rng:NextInteger(1,#Config.Salvage)]
        local grade=Config.Roll(rng:NextInteger(1,1000))
        local empty=i~=1 and rng:NextInteger(1,5)==1
        local pile=block("Scrap "..i,x,1,z,8,2,7,dark,"CorrodedMetal",true)
        local tint=({rust,brass,steel})[i%3+1]
        Hollow.debris(block,x,z,i,tint)
        if i<=4 then
            Hollow.wreck(block,x,z,tint)
        elseif i%3==0 then
            for j=1,2 do
                block("Discarded radial",x+1.3,2.37+j*.72,z,.76,3,3,dark,"Rubber",false,A(.17,0,math.pi/2)).Shape=Enum.PartType.Cylinder
            end
            block("Rim",x+1.3,3.94,z,.58,1.87,1.87,steel,"Metal",false,A(.17,0,math.pi/2)).Shape=Enum.PartType.Cylinder
        elseif i%3==1 then
            block("Radiator",x,3.06,z,4,2.14,.71,dark,"CorrodedMetal")
            for j=-3,3 do block("Fin",x+j*.51,3.07,z+.4,.22,1.95,.22,steel) end
        else
            for j=-1,1 do
                block("Cut pipe",x+j*1.22,2.56,z,3.45,1.12,1.12,steel,"Metal",false,A(0,math.pi/2,0)).Shape=Enum.PartType.Cylinder
                block("Pipe core",x+j*1.22,2.56,z+1.74,.07,.84,.84,dark,"Metal",false,A(0,math.pi/2,0)).Shape=Enum.PartType.Cylinder
            end
        end
        local item=Config.Grades[grade].." "..Config.FindBonus[id][1]
        local label=board(pile,"PILE "..i,owned.Detector and (empty and "EMPTY" or item) or "HOLD TO DIG",5.2,205)
        label.Parent.MaxDistance=23
        local began
        local q
        q=prompt(pile,"Scrap "..i,"Dig",function(p)
            local now=workspace:GetServerTimeNow()
            if p~=player or driver.room~=r or r.used[i] or now>r.deadline or r.digging~=i or not began or now-began<sec-.22 or now<(r.nextDig or 0) then return end
            r.digging=nil
            r.nextDig=now+sec-.22
            r.used[i]=true
            r.left-=1
            q.Enabled=false
            label.Text="CLEARED"
            spots[i][3]=true
            for _,piece in debris do piece:Destroy() end
            pile.CanCollide=false
            pile.Size=V(8,.24,7)
            pile.CFrame=pile.CFrame*F(0,-.87,0)
            local goldBefore,scrapBefore=d.goldCoins,d.scrap
            d.dug+=1
            local message=empty and "Empty pile" or item
            if not empty then
                local improved=(d.collection[id] or 0)<grade
                d.collection[id]=math.max(d.collection[id] or 0,grade)
                r.haul.found+=1
                if improved then r.haul.better+=1 end
                local payout=grade*9+(improved and 0 or 20)
                d.scrap+=payout
                d.goldCoins+=grade*2
                message..=(improved and "  •  Saved" or "  •  Recycled").."  +"..payout.." scrap  +"..(grade*2).." Gold"
                local model=Kart.Picture(Config.ById[id].slot,r.folder,brass)
                model:ScaleTo(1.65)
                model:PivotTo(pile.CFrame*F(0,2.5,0)*A(0,-.7,0))
                label.Text=item.."\n"..(improved and "SAVED" or "RECYCLED")
            end
            Y.progress(d,"dig")
            r.haul.gold+=d.goldCoins-goldBefore
            r.haul.scrap+=d.scrap-scrapBefore
            send(player,message)
        end)
        q.Name="SalvageDig"
        q.HoldDuration=sec
        q.PromptButtonHoldBegan:Connect(function(p)
            if p==player and driver.room==r then
                began=workspace:GetServerTimeNow()
                r.digging=i
            end
        end)
    end
    r.deadline=workspace:GetServerTimeNow()+100
    move(player,r.origin*F(0,3.5,43))
end

function Y.progress(d,kind)
    local j=d.jobs
    local day=math.floor(os.time()/86400)
    local week=math.floor((day+3)/7)
    if j.day~=day then j.day,j.dig,j.race=day,0,0 end
    if j.week~=week then j.week,j.salvage,j.wins=week,0,0 end
    local function add(key,goal,gold)
        j[key]+=1
        if j[key]==goal then d.goldCoins+=gold end
    end
    if kind=="dig" then add("dig",5,30);add("salvage",45,170)
    elseif kind=="race" then add("race",2,35)
    elseif kind=="win" then add("wins",5,200) end
end
return Y
