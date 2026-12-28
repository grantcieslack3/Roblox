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
local headings={Mack="Mack’s shop",Events="Race",Jobs="Jobs",Parts="Dig & equip",Tour="Quick help",Build="Build a kart",Built="Build a kart",Garage="Bolt Bay Customs",Crates="Race crates",Shop="Paint shop",Hunt="Scrap sprint"}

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
-- Draw on a 24-unit grid so icons work even when asset downloads are slow.
local function symbol(parent,kind,tint)
    local g=make("Frame",parent,{Name=kind,BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.fromScale(.5,.34),Size=UDim2.fromScale(.9,.54)})
    make("UIAspectRatioConstraint",g,{AspectRatio=1,DominantAxis=Enum.DominantAxis.Height})
    local function stroke(x,y,w,h,angle,cut)
        local bar=line(g,(x-w/2)/24,(y-h/2)/24,w/24,h/24,cut and parent.BackgroundColor3 or tint)
        bar.Rotation=angle or 0
    end
    if kind=="Gold" then
        for _,angle in {0,45} do stroke(12,12,16,16,angle) end
        stroke(12,12,9,9,45,true)
        stroke(12,12,4,4,45)
    elseif kind=="Scrap" then
        for _,angle in {0,45,90,135} do stroke(12,12,22,5,angle) end
        stroke(12,12,13,13,45)
        stroke(12,12,7,7,45,true)
    elseif kind=="Ticket" then
        stroke(12,12,22,14)
        for _,x in {1,15,23} do
            if x==15 then
                for y=7,17,5 do stroke(x,y,2,3,0,true) end
            else stroke(x,12,5,5,45,true) end
        end
    elseif kind=="Key" then
        stroke(7.5,7.5,10,10,45)
        stroke(7.5,7.5,4,4,45,true)
        stroke(15.5,15.5,16,3.7,45)
        stroke(18,20,6,3,-45);stroke(14,16,6,3,-45)
    elseif kind=="Robux" then
        for _,angle in {0,60,120} do stroke(12,12,11,19,angle) end
        stroke(12,12,8,8,0,true)
    elseif kind=="Lock" then
        stroke(12,8,12,12);stroke(12,8,6,6,0,true)
        stroke(12,16,18,12);stroke(12,16,3,6,0,true)
    elseif kind=="Check" then
        stroke(6,14,11,4,45);stroke(15,12,19,4,-47)
    elseif kind=="Clock" then
        for _,angle in {0,45} do stroke(12,12,16,16,angle) end
        for _,angle in {0,45} do stroke(12,12,12,12,angle,true) end
        stroke(12,9,2.5,8);stroke(15,13,7,2.5,23)
    elseif kind=="Boost" then
        stroke(10,8,5,14,35);stroke(12,12,12,4);stroke(14,16,5,14,35)
    elseif kind=="Garage" then
        stroke(6,6,14,3,-31);stroke(18,6,14,3,31)
        stroke(4,15,3,13);stroke(20,15,3,13)
        for y=11,21,5 do stroke(12,y,10,3) end
    elseif kind=="Lobby" then
        stroke(13,12,19,4);stroke(7,8,13,4,-45);stroke(7,16,13,4,45)
    elseif kind=="Dig" then
        stroke(13,11,3,17,42);stroke(19,5,8,3,42)
        stroke(7,17,9,8,42);stroke(5,20,5,4,42)
    elseif kind=="Shop" then
        stroke(12,15,19,13);stroke(12,13,14,5,0,true)
        stroke(12,5,20,4);stroke(12,12,3,7)
        for x=4,20,8 do stroke(x,7,5,5) end
    elseif kind=="Race" then
        stroke(3,12,2,22)
        for i=0,3 do for j=0,2 do
            if (i+j)%2==0 then stroke(6+i*5,4+j*5,5,5) end
        end end
    elseif kind=="Jobs" then
        stroke(12,13,18,20);stroke(12,13,13,14,0,true);stroke(12,4,10,6)
        stroke(10,15,6,3,45);stroke(14,13,9,3,-48)
    elseif kind=="Tune" then
        for i=1,3 do stroke(12,i*6,20,2);stroke(i%2==0 and 16 or 7,i*6,4,5) end
    else
        local mark=text(g,"?",UDim2.new(),UDim2.fromScale(1,1),24,true,tint,center)
        mark.TextScaled=true
    end
    return g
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
    local function link(start,finish,color,weight)
        local a,b=coord(start),coord(finish)
        local delta=b-a
        local mid=a:Lerp(b,.5)
        local part=make("Frame",surface,{
            AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(mid.X,mid.Y),
            Size=UDim2.new(delta.Magnitude,1,0,weight),Rotation=math.deg(math.atan2(delta.Y,delta.X)),
            BackgroundColor3=color,BorderSizePixel=0,
        })
        round(part,2)
    end
    for i=1,#route.segments,3 do
        link(route.segments[i].a,route.segments[math.min(i+2,#route.segments)].b,tint,3)
    end
    if route.shortcut then
        local edges=route.shortcut.segments
        for i=1,#edges,4 do link(edges[i].a,edges[math.min(i+2,#edges)].b,teal,2) end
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
    local flag=text(self.brand,"BOLT BAY",UDim2.fromOffset(11,7),UDim2.new(1,-22,0,14),10,true,amber)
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
    self.guideText=text(self.guide,"Loading…",UDim2.fromOffset(7,1),
        UDim2.new(1,-14,1,-2),14,true,paper,center)
    self.guideText.TextWrapped=true
    self.guideIcon=symbol(self.guide,"Dig",teal)
    self.guideIcon.Size=UDim2.fromOffset(25,25)
    self.guideIcon.Position=UDim2.new(0,20,.5,0)
    self.guideIcon.Visible=false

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
    self.panel.ZIndex=6
    self.heading=text(self.panel,"GARAGE",UDim2.fromOffset(13,8),UDim2.new(1,-65,0,34),24,true,white)
    self.heading.TextScaled=true
    make("UITextSizeConstraint",self.heading,{MinTextSize=13,MaxTextSize=24})
    self.close=button(self.panel,"Close","×",UDim2.new(1,-48,0,5),UDim2.fromOffset(41,40),slateLight,paper)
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
    text(self.returning,"→ LOBBY",UDim2.fromOffset(6,0),UDim2.new(1,-12,1,0),17,true,amber,center)
    self.recover=button(root,"RecoverToYard","LOBBY",UDim2.new(.5,0,1,-82),UDim2.fromOffset(210,44),amber)
    self.recover.AnchorPoint=Vector2.new(.5,1)
    self.recover.Visible=false
    self.recover.Activated:Connect(function() self.action("BackToLobby") end)
    self.nav=make("Frame",root,{Name="Shortcuts",Position=UDim2.fromOffset(10,84),BackgroundTransparency=1})
    self.navButtons={}
    for i,label in {"Garage","Dig","Shop","Race","Jobs","Help"} do
        local color=i==4 and amber or i==2 and teal or ink
        local b=button(self.nav,"Nav"..i,"",UDim2.new(),UDim2.new(),color)
        local shade=color==ink and paper or ink
        local caption=text(b,string.upper(label),UDim2.fromScale(0,.62),UDim2.fromScale(1,.33),12,true,shade,center)
        caption.TextScaled=true
        make("UITextSizeConstraint",caption,{MinTextSize=9,MaxTextSize=13})
        local icon=symbol(b,label,color==ink and (i==1 and amber or teal) or ink)
        local alt=i==1 and symbol(b,"Lobby",amber) or i==6 and symbol(b,"Tune",teal)
        if alt then alt.Visible=false end
        self.navButtons[i]={button=b,caption=caption,icon=icon,alt=alt}
        b.Activated:Connect(function()
            if i==1 then self.action("Yard",self.data.room and "Home" or "Personal")
            elseif i==6 and self.data.room=="Garage" then self:Show("Garage")
            else self:Show(({"","Parts","Mack","Events","Jobs","Tour"})[i]) end
        end)
    end
    self:BuildRace(root)
    self:Layout()
    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        self:Layout()
        if self.page then self:Render(true) end
    end)
    UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function() self:Layout() end)
    return self
end

function UI:Layout()
    local phone=UserInputService.PreferredInput==Enum.PreferredInput.Touch
    local size=self.root.AbsoluteSize
    local short=size.Y<435
    local cols=short and 3 or 2
    local w=math.clamp(math.floor(size.X*.18),64,80)
    local h=short and 51 or math.clamp(math.floor(size.Y*.14),59,76)
    self.panel.Size=UDim2.new(.97,0,1,short and -14 or -38)
    self.nav.Size=UDim2.fromOffset(w*cols,h*6/cols)
    for i,entry in ipairs(self.navButtons) do
        entry.button.Position=UDim2.fromOffset((i-1)%cols*w,math.floor((i-1)/cols)*h)
        entry.button.Size=UDim2.fromOffset(w-5,h-5)
    end
    self.guide.Position=UDim2.new(.5,0,1,phone and not short and -83 or -15)
    self.guide.Size=UDim2.new(phone and short and .5 or .9,0,0,42)
    self.guideText.TextSize=short and 12 or 14
    self.raceTip.Position=UDim2.new(.5,0,0,82)
    self.raceTip.Size=UDim2.new(1,-184,0,38)
    self.raceTipText.TextWrapped=true
    self.toast.Position=UDim2.new(.5,0,0,self.raceHud.Visible and 123 or 79)
    self.huntStrip.Size=UDim2.new(1,-184,0,36)
    self.count.Position=UDim2.fromScale(.5,short and .46 or .35)
    self.count.Size=UDim2.new(1,-180,0,short and 76 or 93)
    self.countWord.Size=UDim2.new(1,-14,0,short and 39 or 54)
    self.countDetail.Position=UDim2.fromOffset(7,short and 49 or 63)
    self.countDetail.TextScaled=true
    local landscape=phone and size.X>=520 and size.X>size.Y
    local bw=math.clamp(math.floor((size.X-32)/5),42,landscape and 79 or 71)
    self.centerHud.Size=landscape and UDim2.fromOffset(math.min(280,size.X-4*bw-48),75)
        or UDim2.new(.83,0,0,75)
    self.speed.TextScaled=true
    self.raceScrap.TextScaled=true
    self.mapBox.Size=UDim2.fromOffset(short and 78 or 109,short and 78 or 109)
    self.result.Size=UDim2.new(.93,0,1,short and -88 or -158)
    self.result.Position=UDim2.new(.5,0,.5,short and 35 or 12)
    if phone then
        local mode=self.data.race and self.data.race.mode
        local drag=mode=="Drag"
        local drift=not drag and mode~="Derby"
        for i,key in {"Left","Right","Brake","Drift","Boost"} do
            local b=self.touchButtons[key]
            b.Size=UDim2.fromOffset(bw-5,landscape and 61 or 54)
            if i<=2 or (drag and key=="Brake") then
                b.Position=UDim2.new(0,10+(i==2 and bw or 0),1,-10)
            elseif key=="Brake" and landscape and drift then
                b.Position=UDim2.new(1,-6-bw*2,1,-78)
            else
                local index=key=="Boost" and 1 or key=="Brake" and drift and 3 or 2
                b.Position=UDim2.new(1,-6-bw*index,1,-10)
            end
        end
    end
    self.bayPanel.Position=UDim2.new(.5,0,1,phone and -78 or -15)
    self.centerHud.Position=UDim2.new(.5,0,1,landscape and -7 or phone and -72 or -18)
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
    local rival=tonumber(string.match(page,"^Rival(%d+)$"))
    self.pick,self.sheet,self.swap,self.angle=rival,nil,nil,nil
    self.rivalTab=rival~=nil
    if rival then page="Events" end
    if page=="ShowTowDog" or page=="ShowFurnace" then
        self.slot="Frame"
        for i,part in ipairs(Config.Parts.Frame) do
            if "Show"..part.id==page then self.pick=i end
        end
        page="Garage"
    end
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
    self.guide.Visible=(self.data.room~=nil or self.afterDig==true) and not self.data.race and not self.data.bay and not self.data.result and not self.data.returning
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
    make("UITextSizeConstraint",self.speed,{MaxTextSize=17})
    make("UITextSizeConstraint",self.raceScrap,{MaxTextSize=13})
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
    make("UITextSizeConstraint",self.countDetail,{MinTextSize=8,MaxTextSize=13})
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
        if v[1]=="Boost" then
            b.Text=""
            self.bolt=symbol(b,"Boost",ink)
            self.boostLabel=text(b,"BOOST",UDim2.fromScale(0,.63),UDim2.fromScale(1,.33),12,true,ink,center)
        end
        self.touchButtons[v[1]]=b
    end
    self.exit=button(race,"LeaveRace","EXIT",UDim2.fromOffset(12,84),UDim2.fromOffset(65,42),slateLight,paper)
    self.exit.Activated:Connect(function()
        if self.confirmExit and os.clock()<self.confirmExit then self.action("ExitRace")
        else self.confirmExit=os.clock()+2.5;self:Notice("Tap again to exit") end
    end)
    local reset=button(race,"ResetKart","RESET",UDim2.fromOffset(12,132),UDim2.fromOffset(65,42),slateLight,paper)
    reset.Activated:Connect(function() self.action("Reset") end)

    self.result=box(parent,"Results",UDim2.fromScale(.5,.47),UDim2.new(.93,0,1,-180),ink,edge)
    self.result.AnchorPoint=Vector2.new(.5,.5)
    self.result.ZIndex=8
    limit(self.result,590,481)
    self.result.Visible=false
    self.resultTitle=text(self.result,"RACE COMPLETE",UDim2.fromOffset(12,8),UDim2.new(1,-24,0,36),24,true,amber)
    self.resultDetail=text(self.result,"",UDim2.fromOffset(13,47),UDim2.new(1,-26,0,27),13,true,teal)
    self.resultDetail.TextWrapped=true
    self.resultDetail.TextScaled=true
    make("UITextSizeConstraint",self.resultDetail,{MinTextSize=10,MaxTextSize=14})
    self.resultTitle.TextScaled=true
    make("UITextSizeConstraint",self.resultTitle,{MinTextSize=12,MaxTextSize=24})
    self.resultRows=make("ScrollingFrame",self.result,{Position=UDim2.fromOffset(9,82),Size=UDim2.new(1,-18,1,-140),
        BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4})
    self.resultList=make("UIListLayout",self.resultRows,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
    button(self.result,"Next","RACE MENU",UDim2.new(.5,3,1,-48),UDim2.new(.5,-14,0,40),amber,ink)
        .Activated:Connect(function() self.action("View","Events") end)
    button(self.result,"Return","LOBBY",UDim2.new(0,11,1,-48),UDim2.new(.5,-14,0,40),slateLight,paper)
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
    self.resultTitle.Text=race.hunt and "SPRINT COMPLETE" or race.finished and ("FINISHED  /  #"..race.place) or "CHECKERED FLAG"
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
            text(card,"Next race ✓",UDim2.fromOffset(7,93),UDim2.new(1,-14,0,27),13,true,teal,center)
            local choice=box(self.resultRows,"Choice",UDim2.new(),UDim2.new(1,-8,0,49),slate,edge)
            choice.LayoutOrder=2
            button(choice,"KeepGarageKart","USE GARAGE KART",UDim2.fromOffset(6,5),UDim2.new(1,-12,0,37),slateLight,paper)
                .Activated:Connect(function() self.action("KeepGarageKart") end)
        end
        return
    end
    self.resultDetail.Text=(" +%s scrap  ·  +%s tickets %s"):format(fmt(reward.scrap),fmt(reward.tickets),reward.best and " ·  NEW BEST" or "")
    if reward.finish then self.resultDetail.Text..="  ·  +"..(reward.gold or 15).." Gold" end
    if (reward.jobGold or 0)>0 then self.resultDetail.Text..="  + "..reward.jobGold.." job Gold" end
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
    local instructions=text(intro,"Follow arrows → Collect parts\nBoosts last 1 race",UDim2.fromOffset(8,121),UDim2.new(1,-16,0,46),14,true,paper,center)
    instructions.TextWrapped=true
    local row=self:Row("StartHunt",63)
    button(row,"GoHunt","START • 60s",UDim2.fromOffset(8,8),UDim2.new(1,-16,0,47),amber)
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
        button(done,"BackToYard","LOBBY",UDim2.fromOffset(8,9),UDim2.new(1,-16,0,46),teal)
            .Activated:Connect(function() self:Close() end)
        return
    end
    if build.ready then
        local row=self:Row("Wrench",122)
        local label=text(row,"Tap on green",UDim2.fromOffset(8,4),UDim2.new(1,-16,0,24),14,true,paper,center)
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
        self.bayHost.Text=self.data.kit and "Boosts ready" or "Ready"
    else
        self.bayHost.Text=bay.members[1].name.." is hosting."
    end
    self.bayStart.Visible=bay.host
end

function UI:Confirm(buy,label,face)
    local armed=self.pendingBuy
    if armed then
        armed.button.Text=armed.face and "" or armed.label
        if armed.face then armed.face.Visible=true end
        self.pendingBuy=nil
        if armed.button==buy then return true end
    end
    local pending={button=buy,label=label,face=face}
    self.pendingBuy=pending
    if face then face.Visible=false end
    buy.Text="BUY?\n"..label
    task.delay(4,function()
        if self.pendingBuy==pending then
            self.pendingBuy=nil
            buy.Text=face and "" or label
            if face then face.Visible=true end
        end
    end)
    return false
end

-- Wide phones show the choices beside the preview. Portrait stacks them.
local function fit(parent,label,pos,size,color,maxSize)
    local item=text(parent,label,pos,size,maxSize,true,color,center)
    item.TextScaled=true
    item.TextWrapped=true
    make("UITextSizeConstraint",item,{MinTextSize=10,MaxTextSize=maxSize})
    return item
end

local function badge(parent,kind,x,y,size,shade)
    local g=symbol(parent,kind,shade)
    g.Position=UDim2.new(0,x,.5,y)
    g.Size=UDim2.fromOffset(size,size)
    return g
end

-- Keep prices readable on the three-way Gold / scrap / Robux row.
local function costFace(b,kind,amount,unit)
    b.Text=""
    local face=make("Frame",b,{Name="CostFace",BackgroundTransparency=1,BackgroundColor3=b.BackgroundColor3,
        AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1)})
    limit(face,145,42)
    local tint=b.TextColor3
    local icon=badge(face,kind,12,0,20,tint)
    icon.Name="Cost"..kind
    local top=fit(face,amount,UDim2.fromOffset(23,1),UDim2.new(1,-24,.56,-1),tint,16)
    top.Name="Amount"
    fit(face,unit,UDim2.new(0,23,.56,-1),UDim2.new(1,-24,.44,-1),tint,12).Name="Currency"
    return face,top
end

local function markButton(b,kind,label)
    b.Text=""
    local face=make("Frame",b,{Name="ActionFace",BackgroundTransparency=1,BackgroundColor3=b.BackgroundColor3,
        AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1)})
    limit(face,160,42)
    badge(face,kind,11,0,18,b.TextColor3)
    fit(face,label,UDim2.fromOffset(22,0),UDim2.new(1,-24,1,0),b.TextColor3,14)
end

local function balanceRow(ui)
    local row=ui:Row("Balance",42,ink)
    for i,c in ipairs({{"Gold",ui.data.goldCoins,amber},{"Scrap",ui.data.scrap,teal}}) do
        local cell=box(row,c[1].."Total",UDim2.new((i-1)*.5,3,0,2),UDim2.new(.5,-6,1,-4),slate)
        badge(cell,c[1],18,0,23,c[3])
        fit(cell,fmt(c[2]).." "..c[1],UDim2.fromOffset(34,0),UDim2.new(1,-38,1,0),c[3],15)
    end
end

function UI:Tabs(labels,selected,onPick,art)
    local row=self:Row("Sections",46,ink)
    for i,label in ipairs(labels) do
        local picked=i==selected
        local b=button(row,"Section"..i,label,UDim2.new((i-1)/#labels,2,0,1),UDim2.new(1/#labels,-4,1,-2),
            picked and teal or slateLight,picked and ink or paper)
        if art then
            b.Text=""
            picture(b,art[i],UDim2.new(.5,-13,0,0),UDim2.fromOffset(26,26),picked and ink or amber)
            fit(b,label,UDim2.fromOffset(0,25),UDim2.new(1,0,0,17),picked and ink or paper,12)
        end
        b.Activated:Connect(function()
            onPick(i)
            self.pick,self.sheet=nil,nil
            self:Render(true)
        end)
    end
end

function UI:Deck(entries,default)
    local size=self.root.AbsoluteSize
    local wide=size.X>=505
    local h=wide and math.clamp(size.Y-131,184,285) or 214
    local total=math.ceil(#entries/4)
    local picked=math.clamp(self.pick or default or 1,1,#entries)
    local sheet=math.clamp(self.sheet or math.ceil(picked/4),1,total)
    local row=self:Row("Choose",h,ink)
    local left=make("Frame",row,{Size=UDim2.new(wide and .48 or 1,-3,1,0),BackgroundTransparency=1})
    local detail=wide and box(row,"Preview",UDim2.new(.48,4,0,0),UDim2.new(.52,-4,1,0),slate,edge)
        or self:Row("Preview",228,slate)
    local grid=make("Frame",left,{Size=UDim2.new(1,0,1,total>1 and -43 or 0),BackgroundTransparency=1})
    for i=(sheet-1)*4+1,math.min(sheet*4,#entries) do
        local entry=entries[i]
        local j=(i-1)%4
        local selected=i==picked
        local b=button(grid,"Option"..i,"",UDim2.new(j%2*.5,2,math.floor(j/2)*.5,2),UDim2.new(.5,-5,.5,-5),
            selected and slateLight or slate)
        if selected then make("UIStroke",b,{Thickness=2,Color=amber,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
        local shade=entry.tint or (selected and amber or paper)
        picture(b,entry.icon,UDim2.new(0,0,0,1),UDim2.new(1,0,1,-35),shade)
        if entry.status=="LOCKED" or entry.status=="OWNED" or entry.status=="FITTED" or entry.status=="BEATEN" then
            local locked=entry.status=="LOCKED"
            local stamp=badge(b,locked and "Lock" or "Check",10,0,16,locked and muted or teal)
            stamp.Position=UDim2.fromOffset(10,12)
        end
        fit(b,entry.name,UDim2.new(0,0,1,-35),UDim2.new(1,0,0,18),paper,14)
        fit(b,entry.status,UDim2.new(0,0,1,-17),UDim2.new(1,0,0,15),entry.ready and teal or amber,12)
        b.Activated:Connect(function()
            self.pick,self.swap=i,nil
            self:Render(true)
        end)
    end
    if total>1 then
        for _,dir in {-1,1} do
            local b=button(left,"Page",dir<0 and "‹" or "›",UDim2.new(dir<0 and 0 or .7,1,1,-41),UDim2.new(.3,-3,0,40),slateLight,paper)
            b.Activated:Connect(function()
                self.sheet=(sheet-1+dir)%total+1
                self.pick=(self.sheet-1)*4+1
                self:Render(true)
            end)
        end
        fit(left,sheet.." / "..total,UDim2.new(.3,0,1,-40),UDim2.new(.4,0,0,40),paper,15)
    end
    return detail,entries[picked]
end

local function offer(panel,i,count,label,fn,color)
    local b=button(panel,"Offer"..i,label,UDim2.new((i-1)/count,5,1,-50),UDim2.new(1/count,-10,0,44),color or amber,
        color==slateLight and paper or ink)
    if label=="OWNED" or label=="FITTED" then markButton(b,"Check",label)
    elseif label=="UPGRADES" then markButton(b,"Tune",label)
    elseif label=="EQUIP" or label=="FIT PART" then markButton(b,"Check",label)
    elseif label=="VIEW SHOP" or label=="OPEN PAINT SHOP" then markButton(b,"Shop","SHOP") end
    if fn then b.Activated:Connect(function()fn(b)end) end
    return b
end

function UI:Price(panel,index,count,currency,price,balance,fn)
    local caption=fmt(price).." "..currency
    local face
    local b=offer(panel,index,count,"",function(target)
        if price>balance then self:Notice("Need "..fmt(price-balance).." "..currency);return end
        if self:Confirm(target,caption,face) then fn() end
    end,price>balance and slateLight or currency=="Gold" and amber or teal)
    face=costFace(b,currency,fmt(price),currency)
end

-- Only show a numeric Robux price when supplied by Roblox.
function UI:PassFace(b,id)
    local _,amount=costFace(b,"Robux",self.offers[id] and fmt(self.offers[id]) or "VIEW","Robux")
    if self.offers[id] then return end
    local pass=Config.Shop[id]
    if not self.data.shop or not pass or pass.id<=0 then return end
    self.priceFaces=self.priceFaces or {}
    self.priceFaces[id]=amount
    self.priceRequests=self.priceRequests or {}
    if self.priceRequests[id] then return end
    self.priceRequests[id]=true
    task.spawn(function()
        local svc=game:GetService("MarketplaceService")
        local ok,info=pcall(svc.GetProductInfoAsync,svc,pass.id,Enum.InfoType.GamePass)
        self.priceRequests[id]=nil
        if ok and info and info.IsForSale and type(info.PriceInRobux)=="number" then
            self.offers[id]=info.PriceInRobux
            local latest=self.priceFaces[id]
            if latest and latest.Parent then latest.Text=fmt(info.PriceInRobux) end
        end
        self.priceFaces[id]=nil
    end)
end

local function inspect(panel,title,desc,icon,tint)
    fit(panel,title,UDim2.fromOffset(7,5),UDim2.new(1,-14,0,25),tint or amber,19)
    picture(panel,icon,UDim2.fromOffset(5,30),UDim2.new(.34,-5,1,-88),tint or amber)
    fit(panel,desc,UDim2.new(.34,3,0,31),UDim2.new(.66,-12,1,-89),paper,15)
end

local shelves={
    {"Steel","Auger","Detector"},
    {"Slot2","Slot3","Plate","Fleet"},
    {"Lift","Rack","Signs","Deluxe"},
    {"Club","Paint"},
}
function UI:Mechanic()
    local d=self.data
    local tab=self.shelf or 1
    self:Tabs({"TOOLS","KART","GARAGE","STYLE"},tab,function(i)self.shelf=i end,{"Steel","Car","Lift","Paint"})
    local entries={}
    for _,id in ipairs(shelves[tab]) do
        local item=Config.Goods[id]
        local has=d.upgrades[id]
        local locked=id=="Slot3" and not d.upgrades.Slot2
        local can=item and (d.goldCoins>=item[3] or d.scrap>=item[4])
        table.insert(entries,{id=id,name=item and item[2] or "Paint shop",icon=id=="Fleet" and "Truck" or id,
            ready=has or (can and not locked),status=has and "OWNED" or locked and "LOCKED" or not item and "OPEN" or can and "AVAILABLE" or "SAVE UP"})
    end
    local panel,choice=self:Deck(entries)
    local id=choice.id
    local item=Config.Goods[id]
    if not item then
        inspect(panel,"Paint shop","Paint + trail","Paint",teal)
        offer(panel,1,1,"OPEN PAINT SHOP",function() self:Show("Shop") end)
        return
    end
    local desc=item[6]
    if id=="Steel" or id=="Auger" then
        local current=d.upgrades.Auger and 1 or d.upgrades.Steel and 2 or 3
        desc=(d.upgrades[id] or current==1) and ("Dig time\n"..current.."s per pile") or ("Dig time\n"..current.."s  →  "..(id=="Steel" and 2 or 1).."s per pile")
    elseif id=="Slot2" or id=="Slot3" then
        desc="Slots\n"..Config.Capacity(d).." / 3\n"..desc
    end
    inspect(panel,item[2],desc,choice.icon,d.upgrades[id] and teal or amber)
    if d.upgrades[id] then
        offer(panel,1,1,"OWNED",nil,teal)
    elseif id=="Slot3" and not d.upgrades.Slot2 then
        offer(panel,1,1,"VIEW SLOT 2",function()self.pick=1;self:Render(true)end)
    else
        local pass=d.shop and Config.Shop[id] and Config.Shop[id].id>0
        for i,currency in {"Gold","Scrap"} do
            local price=item[i+2]
            local balance=i==1 and d.goldCoins or d.scrap
            self:Price(panel,i,pass and 3 or 2,currency,price,balance,function()
                self.action("Yard",currency,id)
            end)
        end
        if pass then
            local b=offer(panel,3,3,"",function()self.action("BuyPass",id)end,slateLight)
            self:PassFace(b,id)
        end
    end
    balanceRow(self)
end

function UI:Rivals()
    local d=self.data
    local nextStage=math.min(#Config.Rivals,d.stage+1)
    local entries={}
    for i,r in ipairs(Config.Rivals) do
        entries[i]={name=r[1],icon=i==4 and "Truck" or "Car",tint=Config.ById[r[5]].tint,
            status=i==nextStage and "READY" or i<=d.stage and "BEATEN" or "LOCKED",ready=i==nextStage,index=i}
    end
    local panel,selected=self:Deck(entries,nextStage)
    local i=selected.index
    local r=Config.Rivals[i]
    self.heading.Text=r[1].." • "..r[2]
    local kit=table.clone(Config.Starter)
    kit.Frame,kit.Paint,kit.monster,kit.Tires=r[4],r[5],i==4,"MudLugs"
    self.preview=artView(panel,kit,UDim2.fromOffset(6,6),UDim2.new(1,-12,1,-102))
    fit(panel,Config.Tracks[r[3]].name.."\n"..(i<=d.stage and "First win paid" or "First win  +"..r[7].." Gold"),UDim2.new(0,4,1,-94),UDim2.new(1,-8,0,40),paper,15)
    if i==nextStage then
        offer(panel,1,1,i<=d.stage and "REMATCH" or "CHALLENGE",function()self:Close();self.action("Yard","Rival")end)
    else
        offer(panel,1,1,"FACE "..string.upper(Config.Rivals[nextStage][1]),function()self.pick=nextStage;self:Render(true)end,teal)
    end
end

function UI:Salvage()
    local d=self.data
    local cap=Config.Capacity(d)
    local row=self:Row("Dig options",50,ink)
    button(row,"Open","START DIGGING",UDim2.fromOffset(2,2),UDim2.new(.59,-5,1,-4),teal).Activated:Connect(function()
        self:Close();self.action("Yard","Dig")
    end)
    button(row,"Mounts","SLOTS  "..#d.mounts.." / "..cap,UDim2.new(.59,2,0,2),UDim2.new(.41,-4,1,-4),amber).Activated:Connect(function()
        self.shelf=2;self:Show("Mack")
    end)
    local colors={paper,teal,rgb(113,192,255),rgb(204,151,255),amber,rose,rgb(255,231,121)}
    local entries={}
    for _,id in ipairs(Config.Salvage) do
        local grade=d.collection[id]
        local fitted=table.find(d.mounts,id)
        table.insert(entries,{id=id,name=Config.FindBonus[id][1],tint=grade and colors[grade] or muted,
            status=fitted and "FITTED" or grade and Config.Grades[grade] or "MISSING",
            ready=fitted,icon=Config.ById[id].slot})
    end
    local panel,e=self:Deck(entries)
    local grade=d.collection[e.id]
    local bonus=Config.FindBonus[e.id]
    local change=grade and ("+%.3g %s"):format(bonus[3]*(1+.25*(grade-1)),bonus[4])
    local desc=grade and Config.Grades[grade].."\n"..change or "Find in piles"
    inspect(panel,e.name,desc,e.icon,e.tint)
    if not grade then
        offer(panel,1,1,"HOW TO DIG",function()self:Show("Tour")end,slateLight)
    elseif e.ready or #d.mounts<cap then
        offer(panel,1,1,e.ready and "REMOVE" or "FIT PART",function()self.action("Yard","Mount",e.id)end)
    elseif self.swap==e.id then
        for i,old in ipairs(d.mounts) do
            offer(panel,i,#d.mounts,"REPLACE "..string.upper(Config.FindBonus[old][1]),function()
                self.swap=nil
                self.action("Yard","SwapMount",{old,e.id})
            end,teal)
        end
    else
        offer(panel,1,1,"SWAP PART",function()self.swap=e.id;self:Render(true)end)
    end
    local note=self:Row("Dig help",62)
    fit(note,"100s • Hold Dig • Keep all finds",UDim2.fromOffset(7,2),UDim2.new(1,-14,1,-4),paper,15)
end

function UI:RaceChoices()
    local d=self.data
    local rival=self.rivalTab
    self:Tabs({"EVENTS","RIVALS"},rival and 2 or 1,function(i)self.rivalTab=i==2 end)
    if rival then self:Rivals();return end
    local row=self:Row("Events",math.clamp(self.root.AbsoluteSize.Y-131,180,270),ink)
    local nextTrack=Config.Tracks[Config.NextCircuit(d)]
    local choices={
        {"QUICK RACE",nextTrack.name,"Race","Quick"},
        {"SCRAP SPRINT","Collect boosts","Dig","Sprint"},
        {"DRAG STRIP","Hold gas • Tap boost","Tune","Drag"},
        {"DERBY","Hit their sides","Garage","Derby"},
    }
    for i,v in ipairs(choices) do
        local j=i-1
        local tint=i==1 and amber or i==2 and teal or slateLight
        local shade=i<3 and ink or paper
        local tile=box(row,v[4],UDim2.new(j%2*.5,4,math.floor(j/2)*.5,4),UDim2.new(.5,-8,.5,-8),tint)
        local icon=symbol(tile,v[3],shade)
        icon.Position=UDim2.fromScale(.5,.22)
        icon.Size=UDim2.fromScale(.75,.34)
        local label=button(tile,"Open",v[1],UDim2.fromScale(0,.4),UDim2.fromScale(1,.32),tint,shade)
        fit(tile,v[2],UDim2.fromScale(.02,.72),UDim2.fromScale(.96,.23),shade,14)
        local function launch()self:Close();self.action("Yard",v[4])end
        label.Activated:Connect(launch)
        local hit=button(tile,"Play","",UDim2.new(),UDim2.fromScale(1,1),tint)
        hit.BackgroundTransparency=1
        hit.ZIndex=3
        label.Selectable=false
        hit.Activated:Connect(launch)
    end
    local note=self:Row("Multiplayer",48)
    fit(note,d.kit and "Boosts ready" or "Friends → Same race bay",UDim2.fromOffset(6,2),UDim2.new(1,-12,1,-4),paper,14)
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
    if self.page=="Tour" then
        local row=self:Row("QuickGuide",math.clamp(self.root.AbsoluteSize.Y-90,195,280),ink)
        for i,option in ipairs({
            {"Race","RACE","Drive solo or with friends","Events"},
            {"Dig","DIG","Follow arrows • Hold Dig","Parts"},
            {"Garage","TUNE","Fit parts","Garage"},
            {"Shop","SHOP","Tools & upgrades","Mack"},
        }) do
            local j=i-1
            local fill=i==1 and amber or i==2 and teal or slateLight
            local tint=i<=2 and ink or paper
            local tile=button(row,"Guide"..i,"",UDim2.new(j%2*.5,3,math.floor(j/2)*.5,3),UDim2.new(.5,-6,.5,-6),fill)
            local icon=symbol(tile,option[1],tint)
            icon.Position=UDim2.fromScale(.5,.24)
            icon.Size=UDim2.fromScale(.7,.38)
            fit(tile,option[2],UDim2.fromScale(0,.46),UDim2.fromScale(1,.23),tint,18)
            fit(tile,option[3],UDim2.fromScale(.01,.70),UDim2.fromScale(.98,.27),tint,13)
            tile.Activated:Connect(function()
                if option[4]=="Parts" then self.action("Yard","Tour") else self:Show(option[4]) end
            end)
        end
    elseif self.page=="Parts" then
        self:Salvage()
        card("Part odds","Common 44% • Uncommon 26% • Rare 16% • Epic 8.5% • Legendary 4% • Mythic 1.3% • Secret 0.2% of non-empty piles.")
    elseif self.page=="Mack" then
        self:Mechanic()
    elseif self.page=="Events" then
        self:RaceChoices()
    else
        local j=d.jobs
        local reset=self:Row("Reset",39)
        badge(reset,"Clock",18,0,20,teal)
        fit(reset,"Daily 00:00 UTC   •   Weekly Mon",UDim2.fromOffset(32,0),UDim2.new(1,-38,1,0),muted,13)
        for _,job in {{"DAILY","Dig piles",j.dig,5,30},{"DAILY","Finish races",j.race,2,35},{"WEEKLY","Dig piles",j.salvage,45,170},{"WEEKLY","Win races",j.wins,5,200}} do
            local row=self:Row(job[2],73)
            local pct=math.min(1,job[3]/job[4])
            badge(row,pct==1 and "Check" or job[2]=="Dig piles" and "Dig" or "Race",24,-3,30,teal)
            fit(row,job[1].." • "..job[2],UDim2.fromOffset(46,6),UDim2.new(1,-54,0,24),paper,15)
            fit(row,math.min(job[3],job[4]).." / "..job[4],UDim2.fromOffset(46,32),UDim2.new(.5,-46,0,26),teal,15)
            local payout=make("Frame",row,{Position=UDim2.fromScale(.52,.44),Size=UDim2.fromScale(.46,.34),BackgroundColor3=slate,BackgroundTransparency=1})
            badge(payout,"Gold",11,0,20,amber)
            fit(payout,pct==1 and "PAID" or "+"..job[5],UDim2.fromOffset(25,0),UDim2.new(1,-26,1,0),amber,15)
            line(row,0,.90,pct,.08,teal)
        end
        choose("HELP",function()self:Show("Tour")end)
    end
end

function UI:RenderGarage()
    local d=self.data
    local slot=self.slot
    local selected=table.find(Config.Slots,slot)
    self:Tabs({"KART","ENGINE","TIRES","PAINT","TRAIL"},selected,function(i)
        self.slot=Config.Slots[i]
        self.angle=nil
    end,{"Car","Engine","Tires","Paint","Trail"})
    local entries={}
    local current
    for i,part in ipairs(Config.Parts[slot]) do
        local owned=d.owned[part.id]
        if d.equipped[slot]==part.id then current=i end
        local price=part.gold or part.cost
        local status=current==i and "FITTED" or owned and "OWNED" or part.premium and "GOLD CRATE" or part.crate and "CRATE"
            or price and (fmt(price)..(part.gold and " GOLD" or " SCRAP")) or "SHOP"
        local icon=slot
        if slot=="Frame" then icon=(part.id=="TowDog" or part.id=="RollCage") and "Truck" or "Car" end
        entries[i]={name=part.name,icon=icon,tint=part.tint or part.glow or Config.PartColors[slot],
            status=status,ready=owned,part=part}
    end
    local hero,entry=self:Deck(entries,current)
    local part=entry.part
    local equipped=d.equipped[slot]==part.id
    local build=table.clone(d.equipped)
    build[slot]=part.id
    self.heading.Text=(equipped and "Fitted" or "Preview").." • "..part.name
    self.preview=artView(hero,build,UDim2.fromOffset(4,4),UDim2.new(1,-8,1,-113))
    for _,side in {-1,1} do
        button(hero,"Turn",side<0 and "‹" or "›",UDim2.new(side<0 and 0 or 1,side<0 and 6 or -43,.5,-74),UDim2.fromOffset(37,40),slate,paper)
            .Activated:Connect(function()
                self.angle=(self.angle or workspace:GetServerTimeNow()*.43)+side*math.pi/4
            end)
    end
    local base,tune=Config.Tune(d.equipped),Config.Tune(build)
    if slot=="Paint" or slot=="Trail" then
        fit(hero,part.note,UDim2.new(0,6,1,-107),UDim2.new(1,-12,0,53),paper,14)
    else
        local stats=slot=="Tires" and {{"steer","TURN",100},{"offroad","GRIP",100},{"drift","DRIFT",100}}
            or {{"speed","KM/H",1.52},{"accel","LAUNCH",1},{"steer","TURN",100}}
        for i,stat in ipairs(stats) do
            local before=math.floor(base[stat[1]]*stat[3]+.5)
            local after=math.floor(tune[stat[1]]*stat[3]+.5)
            local change=after-before
            local shade=change>0 and teal or change<0 and rose or paper
            local delta=change==0 and "" or (" (%+d)"):format(change)
            fit(hero,stat[2],UDim2.new((i-1)/3,1,1,-107),UDim2.new(1/3,-2,0,19),muted,12)
            fit(hero,after..delta,UDim2.new((i-1)/3,1,1,-87),UDim2.new(1/3,-2,0,24),shade,16)
            local indicator=line(hero,(i-1)/3+.025,0,.28,0,shade)
            indicator.Position=UDim2.new((i-1)/3+.025,0,1,-60)
            indicator.Size=UDim2.new(.28,0,0,3)
        end
    end
    local pass=part.gold and Config.Shop[part.id]
    local checkout=pass and pass.id>0 and d.shop and not d.owned[part.id]
    if equipped then
        offer(hero,1,1,"FITTED",nil,teal)
    elseif d.owned[part.id] then
        offer(hero,1,1,"EQUIP",function()self.action("Equip",slot,part.id)end)
    elseif part.crate or part.premium then
        offer(hero,1,1,entry.status,function()self.goldTab=part.premium;self:Show("Crates")end)
    elseif part.pass and not part.gold then
        offer(hero,1,1,"VIEW SHOP",function()self:Show("Shop")end)
    else
        local price=part.gold or part.cost
        local money=part.gold and d.goldCoins or d.scrap
        self:Price(hero,1,checkout and 2 or 1,part.gold and "Gold" or "Scrap",price,money,function()
            self.action("Buy",slot,part.id)
        end)
        if checkout then
            local b=offer(hero,2,2,"",function()self.action("BuyPass",part.id)end,slateLight)
            self:PassFace(b,part.id)
        end
    end
    balanceRow(self)
    local salvage=self:Row("Salvage",55)
    offer(salvage,1,2,"PARTS   "..#d.mounts.." / "..Config.Capacity(d),function()self:Show("Parts")end,teal)
    offer(salvage,2,2,"UPGRADES",function()self:Show("Mack")end)
    if d.upgrades.Signs then
        local lighting=self:Row("Lighting",46)
        button(lighting,"Lighting","NEON ON / OFF",UDim2.fromOffset(6,4),UDim2.new(1,-12,0,38),teal)
            .Activated:Connect(function()self.action("Yard","Lights")end)
    end
    if d.upgrades.Rack then
        local controls=self:Row("Rack",46)
        for i,key in {"Save","Recall"} do
            button(controls,key,i==1 and "STORE BUILD" or "SWAP BUILDS",UDim2.new((i-1)*.5,5,0,4),UDim2.new(.5,-10,0,38),teal)
                .Activated:Connect(function()self.action("Yard",key)end)
        end
    end
end

function UI:RenderGoldCrate()
    local d=self.data
    local intro=self:Row("GoldCrate",135,slateLight)
    picture(intro,"Crate",UDim2.fromOffset(7,5),UDim2.fromOffset(74,74),amber)
    local title,description=self:Copy(intro,"Gold crate","1 key → Pick 1 reward")
    title.Position,title.Size=UDim2.fromOffset(82,7),UDim2.new(1,-91,0,22)
    description.Position,description.Size=UDim2.fromOffset(82,30),UDim2.new(1,-91,0,34)
    text(intro,("%d GOLD KEYS"):format(d.goldKeys),UDim2.fromOffset(82,63),UDim2.new(1,-91,0,20),13,true,amber)
    local remaining=0
    for _,id in ipairs(Config.GoldCrate) do if not d.owned[id] then remaining+=1 end end
    local price=self.goldPrice
    local canBuy=d.goldProduct>0 and price and d.goldKeys<remaining
    local buy=button(intro,"BuyGoldKey","",UDim2.fromOffset(8,86),UDim2.new(1,-16,0,44),canBuy and amber or slate,canBuy and ink or paper)
    if canBuy then
        costFace(buy,"Robux",fmt(price).." Robux","1 Gold Key")
        buy.Activated:Connect(function()self.action("BuyGoldKey")end)
    elseif remaining==0 or d.goldKeys>=remaining then
        markButton(buy,"Check",remaining==0 and "COMPLETE" or "KEYS READY")
    else
        markButton(buy,"Lock",d.goldProduct==0 and "SHOP OFFLINE" or "NO PRICE")
    end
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
        local redeem=button(row,"Redeem"..id,"",UDim2.new(1,-98,0,11),UDim2.fromOffset(92,44),
            enabled and amber or slateLight,enabled and ink or paper)
        if d.owned[id] then markButton(redeem,"Check","OWNED")
        else costFace(redeem,"Key","1","Gold Key") end
        redeem.Activated:Connect(function()
            if enabled then self.action("OpenGoldCrate",id)
            elseif not d.owned[id] then self:Notice("Need 1 Gold Key") end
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
    local intro=self:Row("Crate",159,slateLight)
    picture(intro,"Crate",UDim2.fromOffset(7,5),UDim2.fromOffset(74,74),amber)
    local title,description=self:Copy(intro,"Salvage crate","Win → Key • 1 random item")
    title.Position,title.Size=UDim2.fromOffset(82,7),UDim2.new(1,-91,0,22)
    description.Position,description.Size=UDim2.fromOffset(82,30),UDim2.new(1,-91,0,39)
    text(intro,("%d KEYS  ·  %d TICKETS"):format(d.salvageKeys,d.tickets),UDim2.fromOffset(82,72),UDim2.new(1,-91,0,21),13,true,teal)
    local keyReady=d.salvageKeys>=1
    local ticketsReady=d.tickets>=Config.CrateCost
    local key=button(intro,"SpendSalvageKey","",UDim2.fromOffset(8,106),UDim2.new(.5,-12,0,45),keyReady and amber or slate,keyReady and ink or paper)
    costFace(key,"Key","1","Salvage Key")
    key.Activated:Connect(function()
        if keyReady then self.action("Crate","Key") else self:Notice("Win a race for a key") end
    end)
    local tickets=button(intro,"SpendTickets","",UDim2.new(.5,4,0,106),UDim2.new(.5,-12,0,45),ticketsReady and teal or slate,ticketsReady and ink or paper)
    costFace(tickets,"Ticket",fmt(Config.CrateCost),"Tickets")
    tickets.Activated:Connect(function()
        if ticketsReady then self.action("Crate","Tickets") else self:Notice("Finish races for tickets") end
    end)
    local odds=self:Row("Crate odds",50)
    self:Copy(odds,"Drop rates","Duplicates → Scrap")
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
    local row=self:Row("Finishes",218,ink)
    for i,id in ipairs(Config.ShopOrder) do
        local spec=Config.Shop[id]
        local card=box(row,id,UDim2.new((i-1)*.5,3,0,3),UDim2.new(.5,-6,1,-6),slate,edge)
        local tint=Config.ById[id].tint
        local trailTint=Config.ById[id=="Foundry" and "Molten" or "Flare"].glow
        fit(card,spec.name,UDim2.fromOffset(4,6),UDim2.new(1,-8,0,25),tint,17)
        picture(card,"Paint",UDim2.fromScale(.01,.16),UDim2.fromScale(.52,.35),tint)
        picture(card,"Trail",UDim2.fromScale(.46,.16),UDim2.fromScale(.53,.35),trailTint)
        fit(card,spec.description,UDim2.fromOffset(5,109),UDim2.new(1,-10,0,47),paper,13)
        local owned=self.data.passes[id]
        local enabled=self.data.shop and spec.id>0 and not owned
        local b=button(card,"Buy"..id,"",UDim2.new(0,5,1,-50),UDim2.new(1,-10,0,44),enabled and amber or slateLight,enabled and ink or paper)
        if enabled then
            self:PassFace(b,id)
            b.Activated:Connect(function()self.action("BuyPass",id)end)
        else markButton(b,owned and "Check" or "Lock",owned and "OWNED" or "OFFLINE") end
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
    elseif page=="Mack" then
        table.insert(s,tostring(d.goldCoins))
        table.insert(s,tostring(d.scrap))
        for _,item in ipairs(Config.Stock) do table.insert(s,tostring(d.upgrades[item[1]])) end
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
    local s=info.duplicate and ("DUPLICATE  ·  +"..fmt(info.scrap).." SCRAP") or "SAVED ✓"
    text(card,s,UDim2.fromOffset(11,250),UDim2.new(1,-22,0,19),11,true,award,center)
    button(card,"Done","GARAGE",UDim2.new(.5,-94,1,-42),UDim2.fromOffset(188,32),amber)
        .Activated:Connect(function()
            self.revealModel=nil
            overlay:Destroy()
            self.reveal=nil
            self:Show("Garage")
            self.slot=prize.slot
            self:Render(true)
        end)
end

-- The server owns the balance. Animate only confirmed increases, never the
-- opening snapshot, a purchase, or a repeated packet with the same totals.
local balances={
    {"goldCoins","brandGold"," GOLD",amber,"Gold"},
    {"scrap","scrap","",paper,"Scrap"},
    {"tickets","tickets","",teal,"Ticket"},
}

function UI:SyncWallet(data)
    self.wallet=self.wallet or {}
    for i,def in ipairs(balances) do
        local amount=data[def[1]]
        local label=self[def[2]]
        local entry=self.wallet[i]
        if not entry then
            entry={shown=amount,target=amount,base=label.TextColor3}
            self.wallet[i]=entry
            label.Text=fmt(amount)..def[3]
        elseif entry.target~=amount then
            if entry.token then entry.token:Destroy();entry.token=nil end
            local gain=amount-entry.target
            entry.target=amount
            entry.started=nil
            label.TextColor3=entry.base
            if gain>0 then
                entry.gain=gain
                entry.from=entry.shown
            else
                entry.gain=nil
                entry.shown=amount
                label.Text=fmt(amount)..def[3]
            end
        end
    end
end

function UI:AnimateWallet(now)
    if not self.wallet or self.data.returning or self.data.race or self.reveal then return end
    local active=false
    for i,entry in ipairs(self.wallet) do
        if not entry.gain then continue end
        active=true
        local def=balances[i]
        local label=self[def[2]]
        if not entry.started then
            entry.started=now
            local tag=box(self.root,"Payout",UDim2.new(),UDim2.fromOffset(100,34),ink,def[4])
            tag.AnchorPoint=Vector2.new(.5,.5)
            tag.ZIndex=32
            picture(tag,def[5],UDim2.fromOffset(1,1),UDim2.fromOffset(32,32),def[4])
            local amount=text(tag,"+"..fmt(entry.gain),UDim2.fromOffset(33,0),UDim2.new(1,-38,1,0),16,true,def[4],center)
            amount.TextScaled=true
            make("UITextSizeConstraint",amount,{MaxTextSize=18})
            entry.token=tag
        end
        local age=now-entry.started
        local t=math.clamp((age-.24)/.55,0,1)
        local ease=t*t*(3-2*t)
        local root=self.root.AbsoluteSize
        local origin=label.AbsolutePosition-self.root.AbsolutePosition+label.AbsoluteSize*.5
        local x=math.clamp(root.X*.5+(i-2)*106,50,root.X-50)
        local y=root.Y*.57
        entry.token.Position=UDim2.fromOffset(x+(origin.X-x)*ease,y+(origin.Y-y)*ease-28*math.sin(t*math.pi))
        entry.token.Visible=t<.96
        local count=math.clamp((age-.59)/.56,0,1)
        entry.shown=math.floor(entry.from+(entry.target-entry.from)*(1-(1-count)^2)+.5)
        label.Text=fmt(entry.shown)..def[3]
        label.TextColor3=count>0 and count<1 and white or entry.base
        if count>=1 then
            entry.token:Destroy()
            entry.gain,entry.started,entry.token=nil,nil,nil
        end
    end
    self.purse.ZIndex=active and 30 or 1
end

function UI:Apply(data,message,screen,reveal)
    local oldRoom=self.data.room
    self.data=data or self.data
    if oldRoom~=self.data.room then self:Close() end
    if self.page=="Jobs" or self.page=="Parts" then self.stamp="" end
    if message then self:Notice(message) end
    if self.data.status~="Ready" then
        self.guideText.Text=self.data.status=="Unavailable" and "Load failed • Rejoin" or "Loading…"
        return
    end
    if oldRoom=="Dig" then self.afterDig=true end
    if self.data.race or self.data.room then self.afterDig=false end
    self.guideText.Text=self.afterDig and "Dig → Fit parts" or ""
    self:SyncWallet(self.data)
    local running=self.data.race~=nil
    self.returning.Visible=self.data.returning==true
    self.raceHud.Visible=running
    if running then self.purse.ZIndex=1 end
    self.brand.Visible=not running
    self.purse.Visible=not running
    self.guide.Visible=(self.data.room~=nil or self.afterDig==true) and not running and not self.data.returning and not self.data.bay and not self.data.result and not self.page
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
    self.raceTipText.Text=race.finished and "FINISHED" or race.wrong and "WRONG WAY" or race.offroad and "OFF ROAD"
        or "AIRBORNE!"
    if race.hunt then
        self.raceTrack.Text=race.wrong and "TURN AROUND" or race.modCount==0 and "FOLLOW ARROWS" or "COLLECT PARTS"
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
    self.countDetail.Text=onTouch and "AUTO GAS" or "HOLD GAS"
    self.controlHint.Parent.Visible=not onTouch and race.state~="Results"
    self.controlHint.Text=onPad and "R2 GAS   /   STICK STEER   /   R1 DRIFT   /   X BOOST"
        or "WASD   •   SPACE drift   •   SHIFT boost"
    self.exit.Visible=race.state~="Results"
    if self.exitSession~=race.id then
        self.confirmExit=nil
        self.exitSession=race.id
    end
    self.exit.Text=self.confirmExit and os.clock()<self.confirmExit and "LEAVE?" or "EXIT"
    local drag=race.mode=="Drag"
    local boostKey=self.touchButtons.Boost
    local charged=race.energy>=32
    boostKey.BackgroundColor3=race.boost and amber or charged and teal or slateLight
    self.bolt.Visible=race.boost or charged
    self.boostLabel.TextColor3=(race.boost or charged) and ink or muted
    self.boostLabel.Position=UDim2.fromScale(0,(race.boost or charged) and .63 or .33)
    self.boostLabel.Text=drag and not charged and not race.boost and "USED" or "BOOST"
    self.touchButtons.Drift.Visible=not drag and race.mode~="Derby"
    self.touchButtons.Left.Visible=not drag
    self.touchButtons.Right.Visible=not drag
    if race.mode=="Derby" or drag then
        self.countDetail.Text=drag and (onTouch and "AUTO GAS   •   TAP BOOST" or "HOLD GAS   •   ONE BOOST") or "RAM THEIR SIDES"
        self.controlHint.Text=(onPad and "R2 GAS   •   X BOOST" or "W GAS   •   SHIFT BOOST")..(drag and "" or (onPad and "   •   STICK STEERS" or "   •   A / D STEER"))
        if not race.boost and race.energy<32 then
            self.energyNote.Text=drag and "BOOST USED" or "HIT TO CHARGE"
        elseif drag and not race.boost and race.state=="Running" and race.distance>85 then
            self.energyNote.Text=onTouch and "TAP BOOST NOW" or onPad and "X → BOOST" or "SHIFT → BOOST"
        end
        self.mapBox.Visible=false
        local derby=race.mode=="Derby"
        self.placeLabel.Text=derby and tostring(race.hp) or tostring(math.max(0,math.ceil(600-race.distance)))
        self.placeCaption.Text=derby and "ARMOR" or "STUDS LEFT"
        self.raceLap.Text=derby and "SURVIVE" or "DRAG"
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
        self.map,self.coord=trackMap(self.mapBox,route,route.data.color,UDim2.fromOffset(6,6),UDim2.new(1,-12,1,-12))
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
            local v=self.coord(driver.position or Track.At(route,driver.delta,0))
            dot.Position=UDim2.fromScale(v.X,v.Y)
            dot.Visible=not driver.dropped
        end
    end
end

function UI:Frame(t)
    self:AnimateWallet(os.clock())
    local d=self.data
    self.nav.Visible=d.status=="Ready" and not self.page and not d.race and not d.returning and not d.bay and not self.result.Visible and not self.reveal
    if self.navRoom~=d.room then
        self.navRoom=d.room
        for i,entry in ipairs(self.navButtons) do
            entry.button.Visible=i==1 or d.room~="Dig"
            if entry.alt then
                entry.alt.Visible=(i==1 and d.room~=nil) or d.room=="Garage"
                entry.icon.Visible=not entry.alt.Visible
                entry.caption.Text=string.upper(entry.alt.Visible and entry.alt.Name or entry.icon.Name)
            end
        end
    end
    self.guideIcon.Visible=d.room=="Dig" or self.afterDig==true
    if d.room=="Dig" then
        self.guideText.Text=("%ds   •   %d left   •   Hold Dig"):format(math.max(0,math.ceil(d.deadline-t)),d.left)
    elseif d.room=="Garage" then self.guideText.Text="Tune → Fit parts" end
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

