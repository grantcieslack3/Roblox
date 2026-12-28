local TweenService=game:GetService("TweenService")
local UserInputService=game:GetService("UserInputService")
local storage=game.ReplicatedStorage:WaitForChild("Junkyard")
local Config=require(storage.Config)
local Track=require(storage.Track)
local Kart=require(storage.Kart)

local UI={}
UI.__index=UI
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local ink,slate,slateLight=rgb(40,33,27),rgb(62,50,38),rgb(84,65,47)
local paper,muted,edge=rgb(255,246,225),rgb(228,205,174),rgb(131,104,76)
local amber,teal,blue,rose=rgb(249,179,84),rgb(110,235,191),rgb(123,190,255),rgb(249,125,125)
local white=rgb(251,252,244)
local center=Enum.TextXAlignment.Center
local right=Enum.TextXAlignment.Right
local headings={Mack="Mack’s supply counter",Events="Iron circuit",Jobs="Shift log",Parts="Recovered parts",Tour="Welcome to Bolt Bay",Build="Build a kart",Built="Build a kart",Garage="Bolt Bay Customs",Crates="Race crates",Shop="Paint shop",Hunt="Scrap sprint"}
local icons={Frame="FRAME",Engine="ENGINE",Tires="TIRES",Paint="PAINT",Trail="TRAIL"}

local function make(class,parent,props)
    local object=Instance.new(class)
    for name,value in pairs(props or {}) do object[name]=value end
    object.Parent=parent
    return object
end
local function round(object,pixels,stroke)
    make("UICorner",object,{CornerRadius=UDim.new(0,pixels)})
    if stroke then make("UIStroke",object,{Color=stroke,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
end
local function limit(object,width,height)
    make("UISizeConstraint",object,{MaxSize=Vector2.new(width,height)})
end
local function box(parent,name,position,size,fill,stroke)
    local frame=make("Frame",parent,{Name=name,Position=position,Size=size,BackgroundColor3=fill or slate,BorderSizePixel=0})
    round(frame,12,stroke)
    return frame
end
local function text(parent,value,position,size,pixels,bold,shade,side)
    local label=make("TextLabel",parent,{
        Text=value,Position=position,Size=size,TextSize=pixels,Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
        TextColor3=shade or white,TextXAlignment=side or Enum.TextXAlignment.Left,BackgroundTransparency=1,
    })
    return label
end
local function button(parent,name,label,position,size,color,foreground)
    local b=make("TextButton",parent,{
        Name=name,Text=label,Position=position,Size=size,TextColor3=foreground or ink,
        Font=Enum.Font.GothamBold,TextSize=13,TextScaled=true,BackgroundColor3=color or amber,AutoButtonColor=true,
    })
    make("UITextSizeConstraint",b,{MinTextSize=8,MaxTextSize=14})
    make("UIPadding",b,{PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,4)})
    round(b,8)
    return b
end
local function line(parent,x,y,w,h,tint)
    return make("Frame",parent,{
        Position=UDim2.new(x,0,y,0),Size=UDim2.new(w,0,h,0),BackgroundColor3=tint,BorderSizePixel=0,
    })
end
local function fmt(value)
    local s=tostring(math.floor(value or 0))
    while true do
        local changed
        s,changed=s:gsub("^(-?%d+)(%d%d%d)","%1,%2")
        if changed==0 then return s end
    end
end
local function timeString(seconds)
    if not seconds then return "—" end
    local n=math.max(0,math.floor(seconds*100))
    return ("%02d:%02d.%02d"):format(math.floor(n/6000),math.floor(n/100)%60,n%100)
end

local function artView(parent,loadout,position,size)
    local view=make("ViewportFrame",parent,{
        Name="KartPreview",Position=position,Size=size,BorderSizePixel=0,BackgroundColor3=rgb(78,61,48),
        Ambient=rgb(174,185,202),LightColor=rgb(254,241,206),LightDirection=Vector3.new(-1,-.75,-1),
    })
    round(view,11,edge)
    local world=make("WorldModel",view)
    local model=Kart.Make(loadout,world,"Preview",false)
    local camera=make("Camera",view,{
        FieldOfView=34,CFrame=CFrame.lookAt(Vector3.new(8.1,5.3,-9.2),Vector3.new(0,1,0)),
    })
    view.CurrentCamera=camera
    return model
end

local function picture(parent,kind,position,size,tint)
    local view=make("ViewportFrame",parent,{
        Name=kind.."Picture",Position=position,Size=size,BackgroundTransparency=1,
        Ambient=rgb(180,171,155),LightColor=rgb(255,239,201),LightDirection=Vector3.new(-1,-1,-2),
    })
    Kart.Picture(kind,view,tint)
    local camera=make("Camera",view,{FieldOfView=38,CFrame=CFrame.lookAt(Vector3.new(3.3,2.4,-4.0),Vector3.zero)})
    view.CurrentCamera=camera
    return view
end

local function trackMap(parent,route,tint,position,size)
    local surface=make("Frame",parent,{Name="Map",Position=position,Size=size,BackgroundTransparency=1,ClipsDescendants=false})
    local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
    for _,s in ipairs(route.segments) do
        minX,maxX=math.min(minX,s.a.X),math.max(maxX,s.a.X)
        minZ,maxZ=math.min(minZ,s.a.Z),math.max(maxZ,s.a.Z)
    end
    local dim=math.max(maxX-minX,maxZ-minZ)*1.22
    local midX,midZ=(minX+maxX)*.5,(minZ+maxZ)*.5
    local function coord(p)
        return Vector2.new(.5+(p.X-midX)/dim,.5+(p.Z-midZ)/dim)
    end
    for i=1,#route.segments,3 do
        local a=coord(route.segments[i].a)
        local b=coord(route.segments[((i+2)%#route.segments)+1].a)
        local delta=b-a
        local mid=a:Lerp(b,.5)
        local part=make("Frame",surface,{
            AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(mid.X,mid.Y),
            Size=UDim2.new(delta.Magnitude,1,0,3),Rotation=math.deg(math.atan2(delta.Y,delta.X)),
            BackgroundColor3=tint,BorderSizePixel=0,
        })
        round(part,2)
    end
    local start=coord(route.segments[1].a)
    local startDot=make("Frame",surface,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(start.X,start.Y),
        Size=UDim2.fromOffset(5,5),BackgroundColor3=white,BorderSizePixel=0})
    round(startDot,4)
    return surface,coord
end

function UI.new(player,onAction,playSound)
    local self=setmetatable({player=player,action=onAction,sound=playSound,page=nil,slot="Frame",data={status="Loading"},stamp="",offers={}},UI)
    local pg=player:WaitForChild("PlayerGui")
    local root=make("ScreenGui",pg,{Name="JunkyardHUD",ResetOnSpawn=false,DisplayOrder=11,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    self.root=root
    self.brand=box(root,"Brand",UDim2.fromOffset(12,9),UDim2.new(.52,0,0,65),ink,edge)
    limit(self.brand,305,65)
    local flag=text(self.brand,"BOLT BAY   //   SALVAGE DIVISION",UDim2.fromOffset(11,7),UDim2.new(1,-22,0,14),10,true,amber)
    for i=1,4 do
        make("Frame",self.brand,{Position=UDim2.new(1,-10-i*8,0,8),Size=UDim2.fromOffset(4,13),Rotation=24,BackgroundColor3=amber,BorderSizePixel=0})
    end
    flag.Size=UDim2.new(1,-61,0,14)
    self.brandText=text(self.brand,"JUNKYARD RACERS",UDim2.fromOffset(10,23),UDim2.new(1,-18,0,32),23,true,white)
    self.brandText.TextScaled=true
    make("UITextSizeConstraint",self.brandText,{MinTextSize=10,MaxTextSize=25})
    flag.TextTruncate=Enum.TextTruncate.AtEnd
    self.purse=box(root,"Wallet",UDim2.new(1,-12,0,9),UDim2.new(.38,0,0,43),ink,edge)
    self.purse.AnchorPoint=Vector2.new(1,0)
    limit(self.purse,174,43)
    picture(self.purse,"Scrap",UDim2.new(0,3,.5,-13),UDim2.fromOffset(26,26),amber)
    picture(self.purse,"Ticket",UDim2.new(.52,0,.5,-13),UDim2.fromOffset(26,26),teal)
    self.scrap=text(self.purse,"0",UDim2.fromOffset(26,5),UDim2.new(.5,-28,1,-10),14,true,amber,center)
    self.tickets=text(self.purse,"0",UDim2.new(.52,24,0,5),UDim2.new(.48,-25,1,-10),14,true,teal,center)
    for _,amount in ipairs({self.scrap,self.tickets}) do
        amount.TextScaled=true
        make("UITextSizeConstraint",amount,{MinTextSize=8,MaxTextSize=15})
    end
    self.brandGold=text(self.purse,"",UDim2.new(0,0,1,4),UDim2.new(1,0,0,24),12,true,amber,center)
    self.brandGold.BackgroundTransparency=.06
    self.brandGold.BackgroundColor3=ink
    round(self.brandGold,7,edge)
    self.guide=box(root,"YardGuide",UDim2.new(.5,0,1,-14),UDim2.new(.90,0,0,40),ink,edge)
    self.guide.AnchorPoint=Vector2.new(.5,1)
    limit(self.guide,542,40)
    self.guideText=text(self.guide,"Visit Bolt Bay Customs to upgrade your kart or try Scrap Sprint behind spawn.",UDim2.fromOffset(7,1),
        UDim2.new(1,-14,1,-2),14,true,paper,center)
    self.guideText.TextWrapped=true

    self.bayPanel=box(root,"RaceBay",UDim2.new(.5,0,1,-15),UDim2.new(.87,0,0,150),ink,edge)
    self.bayPanel.AnchorPoint=Vector2.new(.5,1)
    limit(self.bayPanel,440,150)
    self.bayPanel.Visible=false
    self.bayTrack=box(self.bayPanel,"TrackPicture",UDim2.fromOffset(9,12),UDim2.fromOffset(67,62),slate,edge)
    self.bayTitle=text(self.bayPanel,"",UDim2.fromOffset(79,6),UDim2.new(1,-88,0,28),16,true,amber,center)
    self.bayTitle.TextScaled=true
    make("UITextSizeConstraint",self.bayTitle,{MinTextSize=10,MaxTextSize=19})
    self.bayCount=text(self.bayPanel,"",UDim2.fromOffset(81,38),UDim2.new(1,-92,0,19),14,true,teal,center)
    self.bayHost=text(self.bayPanel,"",UDim2.fromOffset(81,60),UDim2.new(1,-92,0,20),13,true,paper,center)
    self.bayHost.TextTruncate=Enum.TextTruncate.AtEnd
    self.bayStart=button(self.bayPanel,"Start","START RACE",UDim2.fromOffset(8,90),UDim2.new(.70,-12,0,48),amber)
    self.bayStart.Activated:Connect(function() self.action("StartBay") end)
    button(self.bayPanel,"Leave","LEAVE",UDim2.new(.70,2,0,90),UDim2.new(.30,-10,0,48),slateLight,paper)
        .Activated:Connect(function() self.action("LeaveBay") end)

    self.panel=box(root,"Panel",UDim2.new(.5,0,.50,0),UDim2.new(.94,0,1,-93),ink,edge)
    self.panel.AnchorPoint=Vector2.new(.5,.5)
    limit(self.panel,650,610)
    self.panel.Visible=false
    self.heading=text(self.panel,"GARAGE",UDim2.fromOffset(13,8),UDim2.new(1,-65,0,34),24,true,white)
    self.close=button(self.panel,"Close","×",UDim2.new(1,-44,0,11),UDim2.fromOffset(32,30),slateLight,paper)
    self.close.Activated:Connect(function() self:Close() end)
    self.scroll=make("ScrollingFrame",self.panel,{
        Name="Content",Position=UDim2.fromOffset(8,49),Size=UDim2.new(1,-16,1,-59),
        BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=4,ScrollBarImageColor3=teal,
    })
    self.list=make("UIListLayout",self.scroll,{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder})
    self.padding=make("UIPadding",self.scroll,{PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,7),PaddingBottom=UDim.new(0,5)})

    self.toast=box(root,"Toast",UDim2.new(.5,0,0,79),UDim2.new(.92,0,0,38),slate,edge)
    self.toast.AnchorPoint=Vector2.new(.5,0)
    self.toast.ZIndex=20
    limit(self.toast,495,38)
    self.toast.Visible=false
    self.toastText=text(self.toast,"",UDim2.fromOffset(9,2),UDim2.new(1,-18,1,-4),12,true,teal,center)
    self.toastText.TextWrapped=true
    self.toastText.ZIndex=21

    self.returning=box(root,"ReturningToYard",UDim2.fromScale(.5,.55),UDim2.new(.75,0,0,52),ink,edge)
    self.returning.AnchorPoint=Vector2.new(.5,.5)
    self.returning.ZIndex=24
    self.returning.Visible=false
    limit(self.returning,370,52)
    text(self.returning,"RETURNING TO BOLT BAY",UDim2.fromOffset(6,0),UDim2.new(1,-12,1,0),17,true,amber,center)
    self.recover=button(root,"RecoverToYard","RETURN TO BOLT BAY",UDim2.new(.5,0,1,-82),UDim2.fromOffset(210,44),amber)
    self.recover.AnchorPoint=Vector2.new(.5,1)
    self.recover.Visible=false
    self.recover.Activated:Connect(function() self.action("BackToLobby") end)
    self.nav=make("Frame",root,{Position=UDim2.fromOffset(10,84),Size=UDim2.new(.31,0,.53,0),BackgroundTransparency=1})
    limit(self.nav,162,300)
    self.navButtons={}
    for i,label in {"MY GARAGE","PARTS  /  DIG","MACK  /  SHOP","EVENTS","JOBS","TUTORIAL"} do
        local b=button(self.nav,"Nav"..i,label,UDim2.new(0,0,(i-1)/6,0),UDim2.new(1,0,1/6,-5),i==1 and amber or i==2 and teal or ink,i<=2 and ink or paper)
        self.navButtons[i]=b
        b.Activated:Connect(function()
            if i==1 then self.action("Yard",self.data.room and "Home" or "Personal")
            elseif i==6 and self.data.room=="Garage" then self:Show("Garage")
            else self:Show(({"","Parts","Mack","Events","Jobs","Tour"})[i]) end
        end)
    end
    self:BuildRace(root)
    self:Layout()
    UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function() self:Layout() end)
    return self
end

function UI:Layout()
    local phone=UserInputService.PreferredInput==Enum.PreferredInput.Touch
    self.guide.Position=UDim2.new(.5,0,1,phone and -83 or -15)
    self.bayPanel.Position=UDim2.new(.5,0,1,phone and -78 or -15)
    self.centerHud.Position=UDim2.new(.5,0,1,phone and -109 or -18)
    self.touch.Visible=phone and self.raceHud.Visible and self.data.race and self.data.race.state~="Results" or false
end

function UI:Notice(message)
    if not message or message=="" then return end
    self.toastText.Text=message
    self.toast.Visible=true
    self.toastAt=os.clock()+3.7
end

function UI:Show(page)
    if self.data.status~="Ready" or self.data.race then return end
    self.tryPart,self.angle=nil,nil
    self.nav.Visible=false
    self.pendingBuy=nil
    self.page=page
    self.preview=nil
    self.panel.Visible=true
    self.guide.Visible=false
    self.bayPanel.Visible=false
    self.sound("Ui",.10)
    self.stamp=""
    self:Render(true)
end

function UI:Close()
    if self.page=="Build" then self.action("EndBuild") end
    self.pendingBuy=nil
    self.page=nil
    self.preview=nil
    self.panel.Visible=false
    self.guide.Visible=not self.data.race and not self.data.bay
    self:UpdateBay(self.data.bay)
end

function UI:Row(name,height,fill)
    self.index+=1
    local r=box(self.scroll,name,UDim2.new(),UDim2.new(1,0,0,height),fill or slate,edge)
    r.LayoutOrder=self.index
    return r
end

function UI:Copy(row,title,description,pixels)
    local headline=text(row,title,UDim2.fromOffset(10,5),UDim2.new(1,-20,0,22),pixels or 15,true,white)
    headline.TextTruncate=Enum.TextTruncate.AtEnd
    local caption=text(row,description,UDim2.fromOffset(10,28),UDim2.new(1,-20,0,36),12,false,muted)
    caption.TextWrapped=true
    caption.TextYAlignment=Enum.TextYAlignment.Top
    return headline,caption
end

function UI:BuildRace(parent)
    local race=make("Frame",parent,{Name="RaceHUD",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false})
    self.raceHud=race
    local score=box(race,"RaceClock",UDim2.fromOffset(12,9),UDim2.new(.52,0,0,65),ink,edge)
    limit(score,300,65)
    self.raceLap=text(score,"LAP 1 / 2",UDim2.fromOffset(10,5),UDim2.new(.55,-13,0,25),17,true,amber)
    self.raceTime=text(score,"00:00.00",UDim2.new(.48,0,0,5),UDim2.new(.52,-10,0,25),16,true,paper,right)
    self.raceTrack=text(score,"DUSTBOWL DASH",UDim2.fromOffset(10,34),UDim2.new(1,-20,0,20),11,true,muted)
    self.racePlace=box(race,"Position",UDim2.new(1,-12,0,9),UDim2.new(.40,0,0,65),ink,edge)
    self.racePlace.AnchorPoint=Vector2.new(1,0)
    limit(self.racePlace,134,65)
    self.placeLabel=text(self.racePlace,"1 / 4",UDim2.fromOffset(9,4),UDim2.new(1,-18,0,35),24,true,teal,center)
    self.placeCaption=text(self.racePlace,"POSITION",UDim2.fromOffset(9,38),UDim2.new(1,-18,0,16),10,true,muted,center)
    self.mapBox=box(race,"Minimap",UDim2.new(1,-12,0,85),UDim2.fromOffset(109,109),ink,edge)
    self.mapBox.AnchorPoint=Vector2.new(1,0)
    local centerHud=box(race,"BoostGauge",UDim2.new(.5,0,1,-18),UDim2.new(.83,0,0,75),ink,edge)
    centerHud.AnchorPoint=Vector2.new(.5,1)
    limit(centerHud,342,75)
    self.centerHud=centerHud
    self.speed=text(centerHud,"0 KM/H",UDim2.fromOffset(11,4),UDim2.new(.55,-11,0,25),17,true,paper)
    self.raceScrap=text(centerHud,"0 SCRAP",UDim2.new(.53,0,0,5),UDim2.new(.47,-10,0,26),11,true,amber,right)
    local track=box(centerHud,"BoostTrack",UDim2.fromOffset(11,33),UDim2.new(1,-22,0,13),slateLight)
    track.ClipsDescendants=true
    self.energy=line(track,0,0,0,1,teal)
    self.energyNote=text(centerHud,"DRIFT TO CHARGE",UDim2.fromOffset(11,53),UDim2.new(1,-22,0,15),10,true,muted,center)
    local controls=box(race,"ControlHint",UDim2.new(.5,0,1,-99),UDim2.new(.84,0,0,24),ink,edge)
    controls.AnchorPoint=Vector2.new(.5,1)
    limit(controls,355,24)
    self.controlHint=text(controls,"",UDim2.fromOffset(4,1),UDim2.new(1,-8,1,-2),10,true,muted,center)
    self.count=box(race,"Countdown",UDim2.new(.5,0,.35,0),UDim2.new(.63,0,0,93),ink,edge)
    self.count.AnchorPoint=Vector2.new(.5,.5)
    limit(self.count,265,93)
    self.countWord=text(self.count,"3",UDim2.fromOffset(7,6),UDim2.new(1,-14,0,54),43,true,amber,center)
    self.countDetail=text(self.count,"GET READY",UDim2.fromOffset(7,63),UDim2.new(1,-14,0,19),13,true,teal,center)
    self.raceTip=box(race,"RaceTip",UDim2.new(.5,0,.17,0),UDim2.new(.84,0,0,38),slate,edge)
    self.raceTip.AnchorPoint=Vector2.new(.5,0)
    limit(self.raceTip,330,38)
    self.raceTipText=text(self.raceTip,"",UDim2.fromOffset(8,2),UDim2.new(1,-16,1,-4),12,true,amber,center)
    self.raceTip.Visible=false
    self.touch=make("Frame",race,{Name="TouchDrive",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false})
    self.touchButtons={}
    local rows={
        {"Left","◀",UDim2.new(0,12,1,-13),amber,ink},
        {"Right","▶",UDim2.new(0,83,1,-13),amber,ink},
        {"Drift","DRIFT",UDim2.new(1,-151,1,-13),slateLight,paper},
        {"Boost","BOOST",UDim2.new(1,-77,1,-13),teal,ink},
        {"Brake","BRAKE",UDim2.new(1,-77,1,-76),rose,ink},
    }
    for _,v in ipairs(rows) do
        local b=button(self.touch,v[1],v[2],v[3],UDim2.fromOffset(65,54),v[4],v[5])
        b.AnchorPoint=Vector2.new(0,1)
        self.touchButtons[v[1]]=b
    end
    self.exit=button(race,"LeaveRace","EXIT",UDim2.new(0,12,.32,0),UDim2.fromOffset(58,27),slateLight,paper)
    self.exit.Activated:Connect(function()
        if self.confirmExit and os.clock()<self.confirmExit then self.action("ExitRace")
        else self.confirmExit=os.clock()+2.5;self:Notice("Tap Exit again to leave this race.") end
    end)
    local reset=button(race,"ResetKart","RESET",UDim2.new(0,12,.385,0),UDim2.fromOffset(58,27),slateLight,paper)
    reset.Activated:Connect(function() self.action("Reset") end)

    self.result=box(parent,"Results",UDim2.fromScale(.5,.47),UDim2.new(.93,0,1,-180),ink,edge)
    self.result.AnchorPoint=Vector2.new(.5,.5)
    self.result.ZIndex=8
    limit(self.result,590,481)
    self.result.Visible=false
    self.resultTitle=text(self.result,"RACE COMPLETE",UDim2.fromOffset(12,8),UDim2.new(1,-24,0,36),24,true,amber)
    self.resultDetail=text(self.result,"",UDim2.fromOffset(13,47),UDim2.new(1,-26,0,27),13,true,teal)
    self.resultDetail.TextTruncate=Enum.TextTruncate.AtEnd
    self.resultRows=make("ScrollingFrame",self.result,{Position=UDim2.fromOffset(9,82),Size=UDim2.new(1,-18,1,-140),
        BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4})
    self.resultList=make("UIListLayout",self.resultRows,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
    button(self.result,"Return","BACK TO THE YARD",UDim2.new(.5,-112,1,-44),UDim2.fromOffset(224,34),amber,ink)
        .Activated:Connect(function() self.action("BackToLobby") end)
    self.huntStrip=box(race,"HuntParts",UDim2.new(.5,0,0,83),UDim2.new(.70,0,0,36),ink,edge)
    limit(self.huntStrip,340,36)
    self.huntStrip.AnchorPoint=Vector2.new(.5,0)
    self.huntStrip.Visible=false
    self.huntIcons={}
    for i,mod in ipairs(Config.Tracks.Hunt.mods) do
        local slot=Config.ById[mod.id].slot
        local item=picture(self.huntStrip,slot,UDim2.fromScale((i-1)/8,0),UDim2.new(1/8,0,1,0),Config.PartColors[slot])
        self.huntIcons[i]=item
    end
end

function UI:ShowResults(race)
    self.result.Visible=true
    local reward=race.reward or {}
    self.resultTitle.Text=race.hunt and "SCRAP SPRINT COMPLETE" or race.finished and ("FINISHED  /  #"..race.place) or "CHECKERED FLAG"
    if race.mode=="Derby" then self.resultTitle.Text=race.finished and "LAST KART RUNNING" or "DERBY OVER" end
    if race.mode=="Rival" then self.resultTitle.Text=race.finished and race.place==1 and "RIVAL BEATEN" or "REMATCH READY" end
    if race.hunt then
        self.resultDetail.Text=("%d / %d parts  •  +%d scrap  •  +%d Gold"):format(race.modCount,race.modTotal,reward.scrap or 0,reward.gold or 0)
        local signature=race.id..":"..tostring(reward.kit~=nil)
        if self.resultStamp==signature then return end
        self.resultStamp=signature
        for _,c in ipairs(self.resultRows:GetChildren()) do if c~=self.resultList then c:Destroy() end end
        if reward.kit then
            local card=box(self.resultRows,"FoundKart",UDim2.new(),UDim2.new(1,-8,0,128),slate,edge)
            artView(card,reward.kit,UDim2.fromOffset(7,4),UDim2.new(1,-14,0,87))
            text(card,"This kart is ready for your next race.",UDim2.fromOffset(7,93),UDim2.new(1,-14,0,27),13,true,teal,center)
            local choice=box(self.resultRows,"Choice",UDim2.new(),UDim2.new(1,-8,0,49),slate,edge)
            choice.LayoutOrder=2
            button(choice,"KeepGarageKart","RACE WITH MY GARAGE KART INSTEAD",UDim2.fromOffset(6,5),UDim2.new(1,-12,0,37),slateLight,paper)
                .Activated:Connect(function() self.action("KeepGarageKart") end)
        end
        return
    end
    self.resultDetail.Text=(" +%s scrap  ·  +%s tickets %s"):format(fmt(reward.scrap),fmt(reward.tickets),reward.best and " ·  PERSONAL BEST" or "")
    if reward.finish then self.resultDetail.Text..="  ·  +"..(reward.gold or 15).." Gold" end
    if (reward.salvageKeys or 0)>0 then self.resultDetail.Text=self.resultDetail.Text.."  ·  +1 Salvage Key" end
    local signature=race.id..":"..tostring(reward.scrap)
    if self.resultStamp==signature then return end
    self.resultStamp=signature
    for _,c in ipairs(self.resultRows:GetChildren()) do if c~=self.resultList then c:Destroy() end end
    for i,driver in ipairs(race.drivers) do
        local row=box(self.resultRows,"Result"..i,UDim2.new(),UDim2.new(1,-7,0,35),driver.id==race.driver and slateLight or slate)
        row.LayoutOrder=i
        local name=text(row,("%d   %s%s"):format(i,driver.name,driver.bot and "  •  CPU" or ""),UDim2.fromOffset(8,3),UDim2.new(.66,-8,1,-6),12,true,driver.id==race.driver and teal or paper)
        name.TextTruncate=Enum.TextTruncate.AtEnd
        text(row,driver.finished and timeString(driver.elapsed) or (driver.dropped or race.state=="Results") and "DNF" or "ON TRACK",UDim2.new(.66,0,0,3),UDim2.new(.34,-8,1,-6),11,true,muted,right)
    end
end

local buildGroups={
    ["Floor pan"]=1,["Front crash bar"]=1,["Rear crash bar"]=1,["Seat shell"]=1,["Seat back"]=1,
    Tire=2,Rim=2,Hub=2,Tread=2,
    ["Engine bed"]=3,["Engine casing"]=3,["Cooling fin"]=3,["Exhaust tube"]=3,["Exhaust bore"]=3,
}

function UI:RenderHunt()
    local intro=self:Row("HuntKart",176,slateLight)
    artView(intro,self.data.equipped,UDim2.fromOffset(7,6),UDim2.new(1,-14,0,113))
    local instructions=text(intro,"Follow the mint line. Drive over parts for Gold and upgrades that last through your next race.",UDim2.fromOffset(8,121),UDim2.new(1,-16,0,46),14,true,paper,center)
    instructions.TextWrapped=true
    local row=self:Row("StartHunt",63)
    button(row,"GoHunt","START 60-SECOND SPRINT",UDim2.fromOffset(8,8),UDim2.new(1,-16,0,47),amber)
        .Activated:Connect(function() self.action("StartHunt") end)
end

function UI:RenderBuild()
    local build=self.data.build
    local complete=self.page=="Built"
    if not build and not complete then self:Close();return end
    local step=complete and #Config.BuildSteps or build.step
    local spec=Config.BuildSteps[step]
    local preview=self:Row("KartOnLift",131,slateLight)
    local prompt=complete and "KART COMPLETE!" or ("%d / %d    FIT THE %s"):format(step,#Config.BuildSteps,spec.label)
    local heading=text(preview,prompt,UDim2.fromOffset(5,3),UDim2.new(1,-10,0,24),17,true,complete and teal or amber,center)
    heading.TextScaled=true
    make("UITextSizeConstraint",heading,{MinTextSize=11,MaxTextSize=18})
    local model=artView(preview,self.data.equipped,UDim2.fromOffset(6,30),UDim2.new(1,-12,1,-36))
    local installed=complete and #Config.BuildSteps or step-1
    for _,part in ipairs(model:GetChildren()) do
        if part:IsA("BasePart") and part~=model.PrimaryPart then
            local section=buildGroups[part.Name] or (part.Name:find("Roll cage") and 1) or 4
            if section>installed then part.Transparency=section==step and .71 or 1 end
        end
    end
    self.preview=model
    if complete then
        local done=self:Row("LeaveLift",64)
        button(done,"BackToYard","BACK TO THE YARD",UDim2.fromOffset(8,9),UDim2.new(1,-16,0,46),teal)
            .Activated:Connect(function() self:Close() end)
        return
    end
    if build.ready then
        local row=self:Row("Wrench",122)
        local label=text(row,"Tap when the marker is on green!",UDim2.fromOffset(8,4),UDim2.new(1,-16,0,24),14,true,paper,center)
        label.TextScaled=true
        make("UITextSizeConstraint",label,{MinTextSize=11,MaxTextSize=15})
        local gauge=box(row,"BoltTiming",UDim2.fromOffset(12,35),UDim2.new(1,-24,0,18),ink,edge)
        local width=Config.BuildWindow(build.misses)*2
        local hot=line(gauge,(1-width)*.5,0,width,1,teal)
        round(hot,5)
        self.needle=make("Frame",gauge,{Name="Needle",AnchorPoint=Vector2.new(.5,0),Size=UDim2.new(0,5,1,4),
            Position=UDim2.new(0,0,0,-2),BackgroundColor3=white,BorderSizePixel=0})
        button(row,"Tighten","TIGHTEN BOLT",UDim2.fromOffset(8,63),UDim2.new(1,-16,0,48),amber)
            .Activated:Connect(function() self.action("Tighten",step,workspace:GetServerTimeNow()) end)
    else
        local choices=self:Row("PartsTray",157)
        text(choices,spec.hint,UDim2.fromOffset(9,4),UDim2.new(1,-18,0,22),14,true,paper,center)
        local nextOther=1
        for i=1,#Config.BuildSteps do
            local item=spec
            if i~=build.target then
                if nextOther==step then nextOther+=1 end
                item=Config.BuildSteps[nextOther]
                nextOther+=1
            end
            local col,row=(i-1)%2,math.floor((i-1)/2)
            local pick=button(choices,"Fit"..i,"",UDim2.new(col*.5,7,0,26+row*61),UDim2.new(.5,-14,0,56),slateLight,paper)
            picture(pick,item.part,UDim2.fromOffset(3,2),UDim2.new(.49,0,1,-4))
            local name=text(pick,item.label,UDim2.new(.46,0,0,0),UDim2.new(.54,-5,1,0),12,true,paper,center)
            name.TextScaled=true
            make("UITextSizeConstraint",name,{MinTextSize=8,MaxTextSize=12})
            pick.Activated:Connect(function() self.action("BuildPart",step,i) end)
        end
    end
end

function UI:UpdateBay(bay)
    self.bayPanel.Visible=bay~=nil and not self.page and not self.data.race
    if not bay then return end
    local track=Config.Tracks[bay.track]
    if self.bayMapKey~=bay.track then
        self.bayMapKey=bay.track
        if self.bayMap then self.bayMap:Destroy() end
        self.bayMap=trackMap(self.bayTrack,Track.Get(bay.track),track.color,UDim2.fromOffset(5,3),UDim2.new(1,-10,1,-6))
    end
    self.bayTitle.Text=("BAY %d   •   %s"):format(bay.index,track.name:upper())
    local count=#bay.members
    local fill=math.max(0,4-count)
    self.bayCount.Text=("%d %s%s"):format(count,count==1 and "driver" or "drivers",
        fill>0 and (" + %d bots"):format(fill) or "")
    if bay.host then
        self.bayHost.Text=self.data.kit and "Your Scrap Sprint kart is ready." or "Gate closed. Start or leave."
    else
        self.bayHost.Text=bay.members[1].name.." is hosting."
    end
    self.bayStart.Visible=bay.host
end

function UI:RenderYard()
    local d=self.data
    local function card(title,desc,tint)
        local row=self:Row(title,79)
        local h,n=self:Copy(row,title,desc)
        h.TextColor3=tint or amber
        n.TextWrapped=true
        n.Size=UDim2.new(1,-20,0,46)
    end
    local function choose(label,fn,color)
        local row=self:Row(label,49)
        button(row,"Open",label,UDim2.fromOffset(5,4),UDim2.new(1,-10,1,-8),color or amber).Activated:Connect(fn)
    end
    local function go(action)
        return function()self:Close();self.action("Yard",action)end
    end
    if self.page=="Tour" then
        card("01   /   Mack • Master mechanic","Start with a free grip tire mounted. Open Parts to swap it. Buy two more mounts from me when you have enough Gold or scrap.")
        card("02   /   Dig in Iron Hollow","Enter on foot. Follow the mint line and hold Dig beside a pile. You have 100 seconds. Better parts save automatically. Duplicates pay scrap.",teal)
        card("03   /   Make it yours","MY GARAGE takes you to your bay. Use Tune to test a build. Open Mack for tools, decorations and the detector.")
        card("04   /   Beat the crew","Walk into a numbered race bay, or open Events to challenge rivals. The Scrap Sprint gate behind spawn offers temporary race boosts.",teal)
        choose("OPEN PARTS   /   START TRAINING",function()self.action("Yard","Tour")end)
    elseif self.page=="Parts" then
        local cap=Config.Capacity(d)
        card(("MOUNTS   /   %d of %d"):format(#d.mounts,cap),"Choose parts before digging. Each rarity adds 25% of the base bonus. Your best copy stays in your collection.")
        choose("IRON HOLLOW   /   START DIGGING   •   100s",go("Dig"),teal)
        local colors={paper,teal,rgb(113,192,255),rgb(204,151,255),amber,rose,rgb(255,231,121)}
        for _,id in ipairs(Config.Salvage) do
            local level=d.collection[id]
            local info=Config.FindBonus[id]
            local row=self:Row(id,74)
            local tint=level and colors[level] or muted
            picture(row,Config.ById[id].slot,UDim2.fromOffset(4,8),UDim2.fromOffset(51,54),tint)
            local title=text(row,info[1],UDim2.fromOffset(60,4),UDim2.new(1,-151,0,25),14,true,tint)
            title.TextScaled=true
            make("UITextSizeConstraint",title,{MaxTextSize=15})
            local desc=level and Config.Grades[level].." • +"..string.format("%.3g",info[3]*(1+.25*(level-1))).." "..info[4] or "Find in a pile"
            text(row,desc,UDim2.fromOffset(60,30),UDim2.new(1,-151,0,36),12,false,paper).TextWrapped=true
            if level then
                local equipped=table.find(d.mounts,id)
                button(row,"Mount",equipped and "REMOVE" or "FIT",UDim2.new(1,-84,0,17),UDim2.fromOffset(76,38),equipped and teal or amber)
                    .Activated:Connect(function()self.action("Yard","Mount",id)end)
            end
        end
        choose("MACK   /   MOUNTS & TOOLS",function()self:Show("Mack")end)
        card("Salvage ledger","Common 44% • Uncommon 26% • Rare 16% • Epic 8.5% • Legendary 4% • Mythic 1.3% • Secret 0.2% of non-empty piles.")
    elseif self.page=="Mack" then
        card("MACK   /   "..fmt(d.goldCoins).." GOLD   •   "..fmt(d.scrap).." SCRAP","Tap a price twice to confirm. Upgrades are permanent. Your best shovel equips automatically.",teal)
        for _,item in ipairs(Config.Stock) do
            local key=item[1]
            local has=d.upgrades[key]
            local robux=d.shop and Config.Shop[key] and Config.Shop[key].id>0
            local locked=key=="Slot3" and not d.upgrades.Slot2
            local row=self:Row(key,(has or locked) and 80 or 122)
            local title,desc=self:Copy(row,item[2]..(has and "   /   OWNED" or locked and "   /   LOCKED" or ""),item[6])
            title.TextColor3=has and teal or amber
            desc.TextWrapped=true
            desc.Size=UDim2.new(1,-20,0,43)
            if not has and not locked then
                local width=robux and 1/3 or .5
                for i,currency in ipairs({"Gold","Scrap"}) do
                    local price=item[i+2]
                    local balance=i==1 and d.goldCoins or d.scrap
                    local label=fmt(price).." "..currency
                    local buy=button(row,currency,label,UDim2.new((i-1)*width,5,0,77),UDim2.new(width,-10,0,37),
                        balance<price and slateLight or i==1 and amber or teal,balance<price and muted or ink)
                    buy.Activated:Connect(function()
                        if balance<price then self:Notice("Need "..fmt(price-balance).." more "..currency);return end
                        if self.pendingBuy==buy then
                            self.pendingBuy=nil
                            buy.Text=label
                            self.action("Yard",currency,key)
                            return
                        end
                        if self.pendingBuy then self.pendingBuy.Text=self.pendingLabel end
                        self.pendingBuy=buy
                        self.pendingLabel=label
                        buy.Text="CONFIRM  "..label
                        task.delay(4,function()
                            if self.pendingBuy==buy then self.pendingBuy=nil;buy.Text=label end
                        end)
                    end)
                end
                if robux then
                    button(row,"Pass","ROBUX  ›",UDim2.new(2/3,5,0,77),UDim2.new(width,-10,0,37),slateLight,paper)
                        .Activated:Connect(function()self.action("BuyPass",key)end)
                end
            end
        end
        choose("PREMIUM PAINTS",function()self:Show("Shop")end)
    elseif self.page=="Events" then
        choose("DRAG STRIP   /   600 STUDS",go("Drag"))
        choose("DEMOLITION DERBY   /   3 BOTS",go("Derby"),teal)
        card("Last kart running","Hit the side of a rival with your bumper to deal more damage. Survive and wreck all three opponents in 90 seconds.")
        for i,r in ipairs(Config.Rivals) do
            local row=self:Row(r[1],112)
            local kit=table.clone(Config.Starter)
            kit.Frame,kit.Paint,kit.monster,kit.Tires=r[4],r[5],i==4,"MudLugs"
            artView(row,kit,UDim2.fromOffset(5,6),UDim2.new(.35,-8,1,-12))
            local note=r[1].."  /  "..r[2].."\n"..Config.Tracks[r[3]].name.."   •   +"..r[7].." Gold"
            text(row,note,UDim2.new(.35,4,0,2),UDim2.new(.65,-10,0,63),13,true,paper).TextWrapped=true
            local ready=i==math.min(4,d.stage+1)
            local b=button(row,"Rival",i<=d.stage and (ready and "REMATCH" or "BEATEN") or ready and "CHALLENGE" or "LOCKED",UDim2.new(.35,4,0,68),UDim2.new(.65,-10,0,36),ready and amber or slateLight,ready and ink or muted)
            if ready then b.Activated:Connect(go("Rival")) end
        end
        card("Crew ladder","Beat each driver to unlock the next. First wins pay bonus Gold. Bruno drives the Scrap Titan monster truck.")
    else
        local j=d.jobs
        card("SHIFT LOG   /   "..fmt(d.goldCoins).." GOLD","Gold is paid automatically. Daily jobs reset at midnight UTC. Weekly jobs reset on Monday.",teal)
        for _,job in {{"DAILY","Dig piles",j.dig,5,30},{"DAILY","Finish races",j.race,2,35},{"WEEKLY","Dig piles",j.salvage,45,170},{"WEEKLY","Win races",j.wins,5,200}} do
            local row=self:Row(job[2],73)
            local pct=math.min(1,job[3]/job[4])
            self:Copy(row,job[1].."   /   "..job[2],math.min(job[3],job[4]).." / "..job[4].."    •    +"..job[5].." Gold"..(pct==1 and "   PAID" or ""))
            line(row,0,.90,pct,.08,teal)
        end
        choose("SHOW TUTORIAL",function()self:Show("Tour")end)
    end
end

function UI:RenderGarage()
    local d=self.data
    local build=table.clone(d.equipped)
    local trial=self.tryPart and Config.ById[self.tryPart]
    if trial and trial.slot==self.slot and build[self.slot]~=trial.id then
        build[self.slot]=trial.id
    else
        trial=nil
    end
    local banner=self:Row("Build sheet",40)
    local title=trial and "TEST FIT  /  "..trial.name or Config.ById[build.Frame].name.."  /  EQUIPPED"
    text(banner,title,UDim2.fromOffset(8,2),UDim2.new(1,-104,1,-4),13,true,teal)
    text(banner,fmt(d.goldCoins).." GOLD",UDim2.new(1,-96,0,2),UDim2.new(0,88,1,-4),13,true,amber,right)
    local hero=self:Row("Kart",214,slateLight)
    self.preview=artView(hero,build,UDim2.fromOffset(7,7),UDim2.new(1,-14,0,133))
    for _,side in {-1,1} do
        button(hero,"Turn",side<0 and "‹" or "›",UDim2.new(side<0 and 0 or 1,side<0 and 12 or -48,0,56),UDim2.fromOffset(36,38),slate,paper)
            .Activated:Connect(function()
                self.angle=(self.angle or workspace:GetServerTimeNow()*.43)+side*math.pi/4
            end)
    end
    local tune=Config.Tune(build)
    local base=Config.Tune(d.equipped)
    local change=trial and ("Speed %+.0f   Accel %+.0f   Steering %+.2f"):format((tune.speed-base.speed)*1.52,tune.accel-base.accel,tune.steer-base.steer)
        or (d.kit and "Sprint upgrades ready for the next race" or "Earn Gold in Scrap Sprint and races")
    text(hero,change,UDim2.fromOffset(4,188),UDim2.new(1,-8,0,22),12,true,paper,center)
    local stats={"TOP SPEED","ACCEL","STEERING"}
    local values={("%d km/h"):format(math.floor(tune.speed*1.52+.5)),("%d"):format(tune.accel),("%.2f"):format(tune.steer)}
    for i,label in ipairs(stats) do
        local left=(i-1)/3
        text(hero,label,UDim2.new(left,4,0,145),UDim2.new(1/3,-8,0,15),10,true,muted,center)
        text(hero,values[i],UDim2.new(left,4,0,164),UDim2.new(1/3,-8,0,23),15,true,i==1 and amber or teal,center)
    end
    if d.upgrades.Signs then
        local lighting=self:Row("Lighting",46)
        button(lighting,"Lighting","TOGGLE NEON & CHECKER WALL",UDim2.fromOffset(6,4),UDim2.new(1,-12,0,38),teal)
            .Activated:Connect(function()self.action("Yard","Lights")end)
    end
    if d.upgrades.Rack then
        local controls=self:Row("Rack",46)
        for i,key in {"Save","Recall"} do
            button(controls,key,i==1 and "STORE BUILD" or "SWAP BUILDS",UDim2.new((i-1)*.5,5,0,4),UDim2.new(.5,-10,0,38),teal)
                .Activated:Connect(function()self.action("Yard",key)end)
        end
    end
    local tools=self:Row("PartGroups",61)
    for i,slot in ipairs(Config.Slots) do
        local selected=self.slot==slot
        local tab=button(tools,slot,"",UDim2.new((i-1)/5,4,0,5),UDim2.new(.20,-8,0,51),selected and teal or slateLight)
        picture(tab,slot,UDim2.fromOffset(3,0),UDim2.new(1,-6,0,34))
        local label=text(tab,icons[slot],UDim2.fromOffset(1,34),UDim2.new(1,-2,0,14),9,true,selected and ink or paper,center)
        label.TextScaled=true
        make("UITextSizeConstraint",label,{MinTextSize=6,MaxTextSize=9})
        tab.Activated:Connect(function()
            self.slot=slot
            self.tryPart=nil
            self.stamp=""
            self:Render(true)
            self.sound("Ui",.12)
        end)
    end
    for _,part in ipairs(Config.Parts[self.slot]) do
        local equipped=d.equipped[self.slot]==part.id
        local owned=d.owned[part.id]
        local offer=part.gold and Config.Shop[part.id]
        local checkout=offer and offer.id>0 and d.shop and not owned
        local row=self:Row(part.id,checkout and 118 or 75,equipped and slateLight or slate)
        local test=button(row,"Inspect","",UDim2.fromOffset(4,6),UDim2.new(1,-99,0,62),slateLight)
        test.BackgroundTransparency=1
        test.Activated:Connect(function()
            self.tryPart=self.tryPart~=part.id and part.id or nil
            self:Render(true)
        end)
        if checkout then
            button(row,"Robux","BUY WITH ROBUX  ·  VIEW PRICE",UDim2.fromOffset(7,75),UDim2.new(1,-14,0,36),teal)
                .Activated:Connect(function() self.action("BuyPass",part.id) end)
        end
        local title,detail=self:Copy(row,part.name,part.note)
        if part.gold then
            local sample=table.clone(d.equipped)
            sample.Frame=part.id
            artView(row,sample,UDim2.fromOffset(3,3),UDim2.fromOffset(49,48))
        else
            picture(row,part.slot,UDim2.fromOffset(4,3),UDim2.fromOffset(49,48),part.tint or part.glow)
        end
        text(row,trial==part and "UNDO" or "VIEW",UDim2.fromOffset(3,52),UDim2.fromOffset(49,17),10,true,teal,center)
        test.ZIndex=4
        title.Position=UDim2.fromOffset(55,5)
        title.Size=UDim2.new(1,-147,0,22)
        detail.Position=UDim2.fromOffset(55,28)
        detail.Size=UDim2.new(1,-150,0,40)
        local caption=equipped and "EQUIPPED" or owned and "EQUIP" or part.crate and "CRATE" or part.premium and "GOLD CRATE" or part.gold and fmt(part.gold).." GOLD" or part.pass and "SHOP" or fmt(part.cost).." SCRAP"
        local ok=owned or (part.gold and d.goldCoins>=part.gold) or (part.cost and d.scrap>=part.cost)
        local item=button(row,"Part"..part.id,caption,UDim2.new(1,-88,0,18),UDim2.fromOffset(80,38),
            equipped and teal or ok and amber or slateLight,equipped and ink or ok and ink or paper)
        if not equipped then
            item.Activated:Connect(function()
                self.tryPart=nil
                if owned then self.action("Equip",self.slot,part.id)
                elseif part.crate or part.premium then self.goldTab=part.premium;self:Show("Crates")
                elseif part.gold then self.action("Buy","Frame",part.id)
                elseif part.pass then self:Show("Shop")
                else self.action("Buy",self.slot,part.id) end
            end)
        end
    end
end

function UI:RenderGoldCrate()
    local d=self.data
    local intro=self:Row("GoldCrate",135,slateLight)
    picture(intro,"Crate",UDim2.fromOffset(7,5),UDim2.fromOffset(74,74),amber)
    local title,description=self:Copy(intro,"Gold crate","One Gold Key unlocks one cosmetic you choose.")
    title.Position,title.Size=UDim2.fromOffset(82,7),UDim2.new(1,-91,0,22)
    description.Position,description.Size=UDim2.fromOffset(82,30),UDim2.new(1,-91,0,34)
    text(intro,("%d GOLD KEYS"):format(d.goldKeys),UDim2.fromOffset(82,63),UDim2.new(1,-91,0,20),13,true,amber)
    local remaining=0
    for _,id in ipairs(Config.GoldCrate) do if not d.owned[id] then remaining+=1 end end
    local price=self.goldPrice
    local canBuy=d.goldProduct>0 and price and d.goldKeys<remaining
    local caption=remaining==0 and "COLLECTION COMPLETE" or d.goldKeys>=remaining and "KEYS READY"
        or d.goldProduct==0 and "CHECKOUT UNAVAILABLE IN DEMO" or price and ("BUY GOLD KEY  ·  "..fmt(price).." ROBUX") or "PRICE UNAVAILABLE"
    button(intro,"BuyGoldKey",caption,UDim2.fromOffset(8,88),UDim2.new(1,-16,0,37),canBuy and amber or slate,canBuy and ink or paper)
        .Activated:Connect(function() if canBuy then self.action("BuyGoldKey") end end)
    if d.goldProduct>0 and not self.goldPriceRequested then
        self.goldPriceRequested=true
        task.spawn(function()
            local svc=game:GetService("MarketplaceService")
            local ok,info=pcall(svc.GetProductInfoAsync,svc,d.goldProduct,Enum.InfoType.Product)
            if ok and info and info.IsForSale and type(info.PriceInRobux)=="number" then
                self.goldPrice=info.PriceInRobux
                if self.page=="Crates" then self:Render(false) end
            end
        end)
    end
    for _,id in ipairs(Config.GoldCrate) do
        local def=Config.ById[id]
        local row=self:Row(id,66)
        picture(row,def.slot,UDim2.fromOffset(6,4),UDim2.fromOffset(52,56),def.tint or def.glow)
        local label=text(row,def.name,UDim2.fromOffset(60,3),UDim2.new(1,-160,1,-6),13,true,white)
        label.TextWrapped=true
        local enabled=d.goldKeys>0 and not d.owned[id]
        button(row,"Redeem"..id,d.owned[id] and "OWNED" or "CHOOSE",UDim2.new(1,-89,0,14),UDim2.fromOffset(80,38),
            enabled and amber or slateLight,enabled and ink or paper).Activated:Connect(function()
                if enabled then self.action("OpenGoldCrate",id) end
            end)
    end
end

function UI:RenderCrates()
    local tab=self:Row("CrateTiers",52)
    for i,key in ipairs({"SALVAGE","GOLD"}) do
        local isGold=i==2
        local selected=(self.goldTab==true)==isGold
        button(tab,key,key,UDim2.new((i-1)*.5,6,0,6),UDim2.new(.5,-12,0,40),
            selected and amber or slateLight,selected and ink or paper).Activated:Connect(function()
            self.goldTab=isGold
            self:Render(true)
        end)
    end
    if self.goldTab then self:RenderGoldCrate();return end
    local d=self.data
    local intro=self:Row("Crate",151,slateLight)
    picture(intro,"Crate",UDim2.fromOffset(7,5),UDim2.fromOffset(74,74),amber)
    local title,description=self:Copy(intro,"Salvage crate","Finish first to earn a Salvage Key. Each crate rolls one cosmetic.")
    title.Position,title.Size=UDim2.fromOffset(82,7),UDim2.new(1,-91,0,22)
    description.Position,description.Size=UDim2.fromOffset(82,30),UDim2.new(1,-91,0,39)
    text(intro,("%d KEYS  ·  %d TICKETS"):format(d.salvageKeys,d.tickets),UDim2.fromOffset(82,72),UDim2.new(1,-91,0,21),13,true,teal)
    local keyReady=d.salvageKeys>=1
    local ticketsReady=d.tickets>=Config.CrateCost
    button(intro,"SpendSalvageKey","USE 1 SALVAGE KEY",UDim2.fromOffset(8,104),UDim2.new(.5,-12,0,37),keyReady and amber or slate,keyReady and ink or paper)
        .Activated:Connect(function() if keyReady then self.action("Crate","Key") end end)
    button(intro,"SpendTickets","USE "..Config.CrateCost.." TICKETS",UDim2.new(.5,4,0,104),UDim2.new(.5,-12,0,37),ticketsReady and amber or slate,ticketsReady and ink or paper)
        .Activated:Connect(function() if ticketsReady then self.action("Crate","Tickets") end end)
    local odds=self:Row("Crate odds",50)
    self:Copy(odds,"Every crate’s odds","Duplicates turn into scrap.")
    for _,prize in ipairs(Config.Crate) do
        local def=Config.ById[prize.id]
        local row=self:Row(def.id,41)
        local paint=def.tint or def.glow or teal
        picture(row,def.slot,UDim2.fromOffset(5,2),UDim2.fromOffset(42,37),paint)
        local label=text(row,def.name.."  ·  "..prize.rarity,UDim2.fromOffset(48,4),UDim2.new(1,-102,1,-8),12,true,white)
        label.TextTruncate=Enum.TextTruncate.AtEnd
        text(row,("%d%%"):format(prize.weight),UDim2.new(1,-49,0,4),UDim2.fromOffset(39,33),13,true,paint,right)
    end
end

function UI:RenderShop()
    self:Copy(self:Row("Shop Info",72,slateLight),"Guaranteed cosmetics","Every offer shows exactly what it includes. All performance parts are earned with scrap.")
    for _,id in ipairs(Config.ShopOrder) do
        local offer=Config.Shop[id]
        local row=self:Row(id,109)
        local title,description=self:Copy(row,offer.name,offer.description)
        local tint=Config.ById[id].tint
        picture(row,"Paint",UDim2.fromOffset(5,4),UDim2.fromOffset(59,55),tint)
        title.Position,title.Size=UDim2.fromOffset(65,5),UDim2.new(1,-74,0,21)
        description.Position,description.Size=UDim2.fromOffset(65,27),UDim2.new(1,-74,0,38)
        local owned=self.data.passes[id]
        local price=self.offers[id]
        local caption=owned and "OWNED" or price and (fmt(price).." ROBUX") or "UNAVAILABLE IN DEMO"
        local b=button(row,"Buy"..id,caption,UDim2.fromOffset(8,68),UDim2.new(1,-16,0,32),price and not owned and amber or slateLight,price and not owned and ink or paper)
        b.Activated:Connect(function() if price and not owned then self.action("BuyPass",id) end end)
        if self.data.shop and offer.id>0 and self.offers[id]==nil and not (self.priceRequests and self.priceRequests[id]) then
            self.priceRequests=self.priceRequests or {}
            self.priceRequests[id]=true
            task.spawn(function()
                local svc=game:GetService("MarketplaceService")
                local ok,info=pcall(svc.GetProductInfoAsync,svc,offer.id,Enum.InfoType.GamePass)
                if ok and info and info.IsForSale and type(info.PriceInRobux)=="number" then
                    self.offers[id]=info.PriceInRobux
                    if self.page=="Shop" then self:Render(false) end
                end
            end)
        end
    end
    local settings=self:Row("Settings",48)
    button(settings,"Mute",self.muted and "SOUND OFF" or "SOUND ON",UDim2.fromOffset(7,6),UDim2.new(1,-14,0,35),teal)
        .Activated:Connect(function()
            self.muted=not self.muted
            self.sound(self.muted and "Mute" or "Unmute",0)
            self.stamp=""
            self:Render(false)
        end)
end

function UI:Signature()
    local d=self.data
    local page=self.page
    local s={page}
    if page=="Build" then
        local build=d.build
        if build then
            table.insert(s,tostring(build.step))
            table.insert(s,tostring(build.ready))
            table.insert(s,tostring(build.clock))
            table.insert(s,tostring(build.misses))
        end
    elseif page=="Garage" then
        table.insert(s,tostring(d.goldCoins))
        table.insert(s,self.slot)
        table.insert(s,tostring(d.scrap))
        for _,slot in ipairs(Config.Slots) do table.insert(s,d.equipped[slot]) end
        for _,item in ipairs(Config.Parts[self.slot]) do table.insert(s,tostring(d.owned[item.id])) end
    elseif page=="Crates" then
        table.insert(s,table.concat({d.tickets,d.salvageKeys,d.goldKeys,d.goldProduct,tostring(self.goldPrice)},":"))
        for _,id in ipairs(Config.GoldCrate) do table.insert(s,tostring(d.owned[id])) end
    elseif page=="Shop" then
        for _,key in ipairs(Config.ShopOrder) do table.insert(s,tostring(self.offers[key])..tostring(d.passes[key])) end
        table.insert(s,tostring(d.shop))
    end
    return table.concat(s,":")
end

function UI:Render(newPage)
    if not self.page or self.data.status~="Ready" then return end
    local stamp=self:Signature()
    if stamp==self.stamp and not newPage then return end
    self.pendingBuy=nil
    self.stamp=stamp
    local old=newPage and Vector2.zero or self.scroll.CanvasPosition
    for _,child in ipairs(self.scroll:GetChildren()) do
        if child~=self.list and child~=self.padding then child:Destroy() end
    end
    self.index=0
    self.preview=nil
    self.needle=nil
    self.heading.Text=headings[self.page]
    if self.page=="Hunt" then self:RenderHunt()
    elseif self.page=="Build" or self.page=="Built" then self:RenderBuild()
    elseif self.page=="Garage" then self:RenderGarage()
    elseif self.page=="Crates" then self:RenderCrates()
    elseif self.page=="Shop" then self:RenderShop()
    else self:RenderYard() end
    self.scroll.CanvasPosition=old
end

function UI:Reveal(info)
    if self.reveal then self.reveal:Destroy() end
    local prize=Config.ById[info.id]
    if not prize then return end
    self.sound("Crate",.18)
    local overlay=make("Frame",self.root,{
        Name="CrateReveal",Size=UDim2.fromScale(1,1),BackgroundColor3=ink,BackgroundTransparency=.28,ZIndex=25,
    })
    self.reveal=overlay
    local card=box(overlay,"Reward",UDim2.fromScale(.5,.49),UDim2.new(.91,0,0,319),ink,edge)
    card.AnchorPoint=Vector2.new(.5,.5)
    limit(card,470,319)
    local award=prize.tint or prize.glow or teal
    text(card,info.rarity:upper(),UDim2.fromOffset(12,12),UDim2.new(1,-24,0,23),14,true,award,center)
    local loadout=table.clone(self.data.equipped)
    loadout[prize.slot]=info.id
    local model=artView(card,loadout,UDim2.fromOffset(11,39),UDim2.new(1,-22,0,162))
    self.revealModel=model
    text(card,prize.name,UDim2.fromOffset(11,210),UDim2.new(1,-22,0,36),22,true,white,center)
    local s=info.duplicate and ("DUPLICATE  ·  +"..fmt(info.scrap).." SCRAP") or "ADDED TO YOUR GARAGE"
    text(card,s,UDim2.fromOffset(11,250),UDim2.new(1,-22,0,19),11,true,award,center)
    button(card,"Done","BACK TO THE GARAGE",UDim2.new(.5,-94,1,-42),UDim2.fromOffset(188,32),amber)
        .Activated:Connect(function()
            self.revealModel=nil
            overlay:Destroy()
            self.reveal=nil
            self:Show("Garage")
            self.slot=prize.slot
            self:Render(true)
        end)
end

function UI:Apply(data,message,screen,reveal)
    local oldRoom=self.data.room
    self.data=data or self.data
    if oldRoom~=self.data.room then self:Close() end
    if self.page=="Mack" or self.page=="Jobs" or self.page=="Parts" then self.stamp="" end
    if message then self:Notice(message) end
    if self.data.status~="Ready" then
        self.guideText.Text=self.data.status=="Unavailable" and "Loading your garage. Rejoin if it stays unavailable." or "Opening your garage…"
        return
    end
    self.guideText.Text="Upgrade at Bolt Bay Customs or try Scrap Sprint behind spawn."
    self.brandGold.Text=fmt(self.data.goldCoins).." GOLD"
    self.scrap.Text=fmt(self.data.scrap)
    self.tickets.Text=fmt(self.data.tickets)
    local running=self.data.race~=nil
    self.returning.Visible=self.data.returning==true
    self.raceHud.Visible=running
    self.brand.Visible=not running
    self.purse.Visible=not running
    self.guide.Visible=not running and not self.data.returning and not self.data.bay and not self.page
    if running then
        self:Close()
        if self.reveal then self.reveal:Destroy(); self.reveal=nil; self.revealModel=nil end
        self.result.Visible=false
    else
        if self.data.result then self:ShowResults(self.data.result)
        else self.result.Visible=false;self.resultStamp=nil end
        self:UpdateBay(self.data.bay)
        if screen and screen~=self.page then self:Show(screen) else self:Render(false) end
    end
    if reveal then self:Reveal(reveal) end
    self:Layout()
end

function UI:RaceFrame(race,t)
    if not race then return end
    local device=UserInputService.PreferredInput
    self.placeLabel.Text=race.hunt and ("%d / %d"):format(race.modCount,race.modTotal) or ("%d / %d"):format(race.place,race.total)
    self.placeCaption.Text=race.hunt and "PARTS" or "POSITION"
    self.huntStrip.Visible=race.hunt and race.state=="Running"
    if race.hunt then
        for i,icon in ipairs(self.huntIcons) do icon.ImageTransparency=race.mods[i] and 0 or .68 end
    end
    self.raceLap.Text=race.hunt and "TIME LEFT" or ("LAP %d / %d"):format(race.lap,race.laps)
    self.raceTime.Text=race.hunt and ("%ds"):format(math.max(0,math.ceil(race.go+Config.HuntDuration-math.max(race.go,t))))
        or timeString(race.elapsed or math.max(0,t-race.go))
    self.raceTrack.Text=string.upper(race.name)
    self.speed.Text=fmt(race.speed).." KM/H"
    self.raceScrap.Text=fmt(race.scrap).." SCRAP"
    self.energy.Size=UDim2.new(race.energy/100,0,1,0)
    self.energy.BackgroundColor3=race.boost and amber or teal
    self.energyNote.Text=race.boost and "BOOST!" or race.drift and "DRIFT CHARGING" or race.energy>=32 and "BOOST READY" or "DRIFT TO CHARGE"
    self.raceTip.Visible=race.state=="Running" and not race.hunt and (race.wrong or race.offroad or race.finished or race.airborne)
    self.raceTipText.Text=race.finished and "FINISHED  ·  WAITING FOR THE GRID" or race.wrong and "WRONG WAY" or race.offroad and "OFF ROAD"
        or "AIRBORNE!"
    if race.hunt then
        self.raceTrack.Text=race.wrong and "TURN AROUND" or race.modCount==0 and "FOLLOW THE MINT LINE" or "DRIVE OVER PARTS"
        self.raceScrap.Text=(" +%d GOLD"):format(race.modCount*4)
    end
    if race.mode=="Rival" then
        for _,r in race.drivers do
            if r.bot then self.raceTrack.Text=string.upper(r.name) end
        end
    end
    local pre=math.ceil(race.go-t)
    self.count.Visible=(race.state=="Grid" or (t-race.go<.74 and race.state=="Running")) and not race.finished
    self.countWord.Text=pre>0 and tostring(math.min(3,pre)) or "GO!"
    local onTouch=device==Enum.PreferredInput.Touch
    local onPad=device==Enum.PreferredInput.Gamepad
    self.countDetail.Text=onTouch and "AUTO GAS  ·  STEER TO RACE" or "STEER  ·  DRIFT  ·  BOOST"
    self.controlHint.Parent.Visible=not onTouch and race.state~="Results"
    self.controlHint.Text=onPad and "R2 GAS   /   STICK STEER   /   R1 DRIFT   /   X BOOST"
        or "WASD DRIVE   /   SPACE DRIFT   /   SHIFT BOOST"
    self.exit.Visible=race.state~="Results"
    if race.mode=="Derby" or race.mode=="Drag" then
        self.mapBox.Visible=false
        local derby=race.mode=="Derby"
        self.placeLabel.Text=derby and tostring(race.hp) or tostring(math.max(0,math.ceil(600-race.distance)))
        self.placeCaption.Text=derby and "ARMOR" or "STUDS LEFT"
        self.raceLap.Text=derby and "SURVIVE" or "BOOST TO WIN"
        if derby then self.raceTime.Text=math.clamp(math.ceil(90+race.go-t),0,90).."s" end
        if derby then
            local opponents=0
            for _,r in race.drivers do if r.bot and not r.dropped then opponents+=1 end end
            self.raceScrap.Text=opponents.." RIVALS"
        else
            for _,r in race.drivers do
                if r.bot then self.raceScrap.Text=("%+d STUDS"):format(math.floor(race.distance-r.delta)) end
            end
        end
        self.raceHud.ResetKart.Visible=false
        return
    end
    self.raceHud.ResetKart.Visible=true
    self.mapBox.Visible=race.state~="Results"
    if self.mapKey~=race.key or self.mapSession~=race.id then
        self.mapSession=race.id
        self.mapKey=race.key
        self.mapBox:ClearAllChildren()
        round(self.mapBox,12,edge)
        local route=Track.Get(race.key)
        self.map,self.coord=trackMap(self.mapBox,route,route.data.color,UDim2.fromOffset(6,6),UDim2.fromOffset(97,97))
        self.dots={}
    end
    if race.hunt then
        for i,mod in ipairs(race.finds) do
            local key="find"..i
            if not self.dots[key] then
                local point=self.coord(Track.At(Track.Get("Hunt"),mod.distance,mod.lane))
                local dot=make("Frame",self.map,{
                    AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(5,5),
                    BackgroundColor3=teal,BorderSizePixel=0,Rotation=45,ZIndex=2,
                })
                self.dots[key]=dot
                dot.Position=UDim2.fromScale(point.X,point.Y)
            end
            self.dots[key].Visible=not race.mods[i]
        end
    end
    if self.map and self.coord then
        local route=Track.Get(race.key)
        for _,driver in ipairs(race.drivers) do
            local dot=self.dots[driver.id]
            if not dot then
                dot=make("Frame",self.map,{
                    AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(driver.id==race.driver and 7 or 5,driver.id==race.driver and 7 or 5),
                    BackgroundColor3=driver.id==race.driver and amber or white,BorderSizePixel=0,ZIndex=3,
                })
                round(dot,5)
                self.dots[driver.id]=dot
            end
            local v=self.coord(Track.At(route,driver.delta,0))
            dot.Position=UDim2.fromScale(v.X,v.Y)
            dot.Visible=not driver.dropped
        end
    end
end

function UI:Frame(t)
    local d=self.data
    self.nav.Visible=d.status=="Ready" and not self.page and not d.race and not d.returning and not d.bay and not self.result.Visible and not self.reveal
    self.navButtons[1].Text=d.room and "EXIT TO LOBBY" or "MY GARAGE"
    self.navButtons[6].Text=d.room=="Garage" and "TUNE KART" or "TUTORIAL"
    for i=2,6 do self.navButtons[i].Visible=d.room~="Dig" end
    if d.room=="Dig" then
        self.guideText.Text=("%ds   /   %d piles left   •   Hold Dig near a pile. Follow the mint line."):format(math.max(0,math.ceil(d.deadline-t)),d.left)
    elseif d.room=="Garage" then self.guideText.Text="Your private bay   /   Tune Kart to install parts • Mack for upgrades" end
    if self.toast.Visible and os.clock()>(self.toastAt or 0) then self.toast.Visible=false end
    if self.preview and self.preview.Parent then self.preview:PivotTo(CFrame.Angles(0,self.angle or t*.43,0)) end
    if self.revealModel and self.revealModel.Parent then self.revealModel:PivotTo(CFrame.Angles(0,t*.82,0)) end
    if self.needle and self.needle.Parent and self.data.build then
        self.needle.Position=UDim2.new(Config.BuildNeedle(t-self.data.build.clock),0,0,-2)
    end
    local race=self.data.race
    if race then self:RaceFrame(race,t) end
    local char=self.player.Character
    local avatarRoot=char and char:FindFirstChild("HumanoidRootPart")
    self.recover.Visible=self.data.status=="Ready" and not self.data.room and not race and not self.data.returning and not self.data.bay and
        not self.result.Visible and avatarRoot~=nil and (avatarRoot.Position-Config.LobbySpawn).Magnitude>110
end

return UI

