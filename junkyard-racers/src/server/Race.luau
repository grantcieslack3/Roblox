local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local shared=game.ReplicatedStorage.Junkyard
local Config=require(shared.Config)
local Track=require(shared.Track)
local poses=shared.Poses
local Handling=require(shared.Handling)
local Kart=require(shared.Kart)

local Race={}
Race.__index=Race
local names={"Sprocket","Moxie","Rivet","Juno","Gauge","Clutch","Bolt","Patch"}
local botFrames={"Lunchbox","StreetRod","RollCage","Lunchbox"}
local botPaints={"Mint","Grape","Sky","Jelly","Rust","Aurora"}
local neutral={throttle=0,steer=0,boost=false,drift=false}
local STEP=1/60
local POSE_INTERVAL=1/30

local function clock()
    return workspace:GetServerTimeNow()
end

local function rootOf(player)
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local root=c and c:FindFirstChild("HumanoidRootPart")
    if h and root and h.Health>0 then return c,h,root end
    return nil
end

local function titleplate(model, name, bot)
    local plate=Instance.new("BillboardGui")
    plate.Name,plate.Size,plate.StudsOffsetWorldSpace="NamePlate",UDim2.fromOffset(136,20),Vector3.new(0,4.12,0)
    plate.AlwaysOnTop,plate.MaxDistance,plate.Adornee=false,67,model.PrimaryPart
    plate.Parent=model
    local label=Instance.new("TextLabel")
    label.Size,label.BackgroundTransparency,label.Text=UDim2.fromScale(1,1),1,name
    label.TextColor3=bot and Color3.fromRGB(255,210,131) or Color3.fromRGB(244,252,255)
    label.TextStrokeTransparency,label.Font,label.TextSize=.43,Enum.Font.GothamBold,12
    label.Parent=plate
end

local function dummy(model,variant)
    local base=model.PrimaryPart
    local body=Instance.new("Part")
    body.Name,body.Size,body.Color="Bot jacket",Vector3.new(1.0,1.0,.79),Color3.fromRGB(81,98,116)
    body.CFrame=base.CFrame*CFrame.new(0,1.90,.47)
    body.CanCollide,body.CanTouch,body.CanQuery,body.Massless=false,false,false,true
    body.Parent=model
    local head=Instance.new("Part")
    head.Name,head.Size,head.Shape="Bot helmet",Vector3.new(.90,.85,.90),Enum.PartType.Ball
    head.Color=Color3.fromHSV((variant*.15)%1,.56,.97)
    head.CFrame=base.CFrame*CFrame.new(0,2.62,.40)
    head.CanCollide,head.CanTouch,head.CanQuery,head.Massless=false,false,false,true
    head.Parent=model
    local visor=Instance.new("Part")
    visor.Name,visor.Size,visor.Color="Helmet visor",Vector3.new(.68,.23,.13),Color3.fromRGB(41,52,72)
    visor.CFrame=base.CFrame*CFrame.new(0,2.66,-.02)
    visor.CanCollide,visor.CanTouch,visor.CanQuery,visor.Massless=false,false,false,true
    visor.Parent=model
    for _,part in ipairs({body,head,visor}) do
        local weld=Instance.new("WeldConstraint")
        weld.Part0,weld.Part1,weld.Parent=base,part,base
    end
end

function Race.new(container, callback)
    local self=setmetatable({container=container,callback=callback,sessions={},byPlayer={},returning={},serial=0,acc=0},Race)
    self.connection=RunService.Heartbeat:Connect(function(dt) self:OnHeartbeat(dt) end)
    return self
end

function Race:Attach(player)
    local record=self.byPlayer[player]
    if not record or record.dropped or record.finished or not record.model.Parent then return false end
    local char,humanoid=rootOf(player)
    if not char then return false end
    local seat=record.seat
    if seat.Occupant==humanoid then return true end
    if humanoid.SeatPart==seat then return true end
    if humanoid.SeatPart then humanoid.Sit=false end
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    char:PivotTo(record.model.PrimaryPart.CFrame*CFrame.new(0,2.6,.4))
    seat:Sit(humanoid)
    return true
end

local function disableSeat(seat)
    if not seat or not seat.Parent then return end
    seat.Disabled=true
    local weld=seat:FindFirstChild("SeatWeld")
    if weld then weld:Destroy() end
end

local function placeInLobby(player,character,humanoid,root)
    humanoid.Sit=false
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
    root.Anchored=true
    local spawn=Config.LobbySpawn
    character:PivotTo(CFrame.lookAt(spawn,spawn+Vector3.new(0,0,-1)))
    task.wait()
    if root.Parent then
        root.Anchored=false
        if root:CanSetNetworkOwnership() then root:SetNetworkOwner(nil) end
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    task.wait(.38)
    if player.Character~=character or not root.Parent then return false end
    local arrived=(root.Position-spawn).Magnitude<20 and humanoid.SeatPart==nil and humanoid.Health>0
    if arrived then
        if root:CanSetNetworkOwnership() then root:SetNetworkOwnershipAuto() end
    end
    return arrived
end

function Race:ReturnToYard(player,result)
    if self.byPlayer[player] or self.returning[player] or player.Parent~=Players then return end
    self.returning[player]=true
    self.callback.sync(player)
    task.spawn(function()
        local success=false
        for _=1,3 do
            if player.Parent~=Players then break end
            local character,humanoid,root=rootOf(player)
            if character then
                local ok,arrived=pcall(placeInLobby,player,character,humanoid,root)
                if ok and arrived then success=true;break end
            else
                task.wait(.25)
            end
        end
        if not success and player.Parent==Players then
            local ok=pcall(player.LoadCharacterAsync,player)
            local character,humanoid,root=rootOf(player)
            if ok and character then
                local placed,arrived=pcall(placeInLobby,player,character,humanoid,root)
                success=placed and arrived==true
            end
        end
        self.returning[player]=nil
        if player.Parent==Players then self.callback.lobby(player,result,success) end
    end)
end

function Race:Start(players,key)
    if #players==0 then return nil end
    local hunt=key=="Hunt"
    local route=Track.Get(key)
    if not route then return nil end
    self.serial+=1
    local session={
        id=self.serial,key=key,route=route,started=clock()+Config.RaceCountdown+.65,
        racers={},state="Grid",lastBroadcast=0,playerCount=0,hunt=hunt,
    }
    local folder=Instance.new("Folder")
    folder.Name="Race "..session.id
    folder.Parent=self.container
    session.folder=folder
    self.sessions[session.id]=session

    local total=hunt and 1 or math.max(#players,4)
    for index=1,total do
        local player=players[index]
        local driver=player and self.callback.playerState(player)
        if player and (not driver or self.byPlayer[player] or self.returning[player]) then continue end
        local loadout
        if hunt then
            loadout=table.clone(Config.HuntStarter)
        elseif driver then
            loadout=driver.huntKit and table.clone(driver.huntKit) or self.callback.loadout(driver)
        else
            loadout={Frame=botFrames[(index-1)%#botFrames+1],Engine="Salvaged",Tires="RoadGrip",
                Paint=botPaints[(index-1)%#botPaints+1],Trail="None"}
        end
        local id=player and ("P"..player.UserId) or ("Bot"..index)
        local label=player and player.DisplayName or names[(index-1)%#names+1]
        local model=Kart.Make(loadout,folder,id,player~=nil)
        local car=Handling.Spawn(route,loadout,index)
        model:PivotTo(Handling.Frame(car))
        model:SetAttribute("RacerId",id)
        model:SetAttribute("SessionId",session.id)
        model:SetAttribute("Speed",0)
        model:SetAttribute("Lap",1)
        model:SetAttribute("Boosting",false)
        model:SetAttribute("Driver",player and player.UserId or 0)
        titleplate(model,label,player==nil)
        if not player then dummy(model,index) end
        local record={
            id=id,name=label,model=model,seat=model:FindFirstChild("DriverSeat"),
            player=player,session=session,car=car,scrapHits={},mods=hunt and table.create(#route.data.mods,false) or {},modCount=0,tiers={},loadout=loadout,bonus=0,splits={},lapAt=session.started,
            control=neutral,inputAt=0,nextReset=0,pace=.76+(index%4)*.055,lane=(index%3-1)*2.8,
        }
        table.insert(session.racers,record)
        if player then
            self.byPlayer[player]=record
            player:SetAttribute("JunkyardRace",session.id)
            session.playerCount+=1
            self:Attach(player)
        end
    end
    if session.playerCount==0 then self:Destroy(session);return nil end
    self:Broadcast(session)
    return session
end

function Race:Control(player, throttle, steer, drift, boost)
    local record=self.byPlayer[player]
    if not record or record.finished or record.dropped or record.session.state~="Running" then return end
    local now=clock()
    if now-record.inputAt<.018 then return end
    if type(throttle)~="number" or type(steer)~="number" or not (math.abs(throttle)<=1.001 and math.abs(steer)<=1.001) then return end
    record.control={throttle=throttle,steer=steer,drift=drift==true,boost=boost==true}
    record.inputAt=now
end

function Race:ResetPlayer(player)
    local record=self.byPlayer[player]
    local now=clock()
    if not record or record.finished or record.dropped or record.session.state~="Running" or now<record.nextReset then return end
    record.nextReset=now+2.0
    Handling.Reset(record.car,record.session.route)
    record.model.PrimaryPart.CFrame=Handling.Frame(record.car)
    record.teleport=(record.teleport or 0)+1
    self:Attach(player)
    self.callback.cue(player,"Reset")
end

function Race:Return(record,result,disconnected)
    local player=record.player
    if not player or self.byPlayer[player]~=record then return end
    self.byPlayer[player]=nil
    player:SetAttribute("JunkyardRace",nil)
    record.session.playerCount-=1
    disableSeat(record.seat)
    if record.model.Parent then record.model:Destroy() end
    if not disconnected then self:ReturnToYard(player,result) end
end

function Race:Exit(player,disconnected)
    local record=self.byPlayer[player]
    if not record then return end
    record.dropped=true
    self:Return(record,nil,disconnected)
    if record.session.playerCount==0 then self:Destroy(record.session) end
end

local function ranking(session)
    local entries=table.clone(session.racers)
    table.sort(entries,function(a,b)
        if a.finished and b.finished then return a.finishTime<b.finishTime end
        if a.finished~=b.finished then return a.finished==true end
        if a.dropped~=b.dropped then return not a.dropped end
        if a.car.s==b.car.s then return a.id<b.id end
        return a.car.s>b.car.s
    end)
    return entries
end

function Race:Snapshot(player)
    local record=self.byPlayer[player]
    if not record then return nil end
    local session=record.session
    local all=ranking(session)
    local position=table.find(all,record) or #all
    local line={}
    for _,driver in ipairs(all) do
        table.insert(line,{id=driver.id,name=driver.name,bot=driver.player==nil,finished=driver.finished==true,
            dropped=driver.dropped==true,elapsed=driver.finishTime,delta=driver.car.s})
    end
    local car=record.car
    local length=session.route.length
    return {
        id=session.id,key=session.key,name=session.route.data.name,state=session.state,
        hunt=session.hunt,modCount=record.modCount,modTotal=session.hunt and #session.route.data.mods or 0,
        mods=session.hunt and table.clone(record.mods) or nil,
        go=session.started,driver=record.id,total=#all,place=position,
        speed=math.floor(math.abs(car.speed)*1.52+.5),energy=math.floor(car.energy*100+.5),
        boost=car.boost>0,drift=car.drift,offroad=car.offroad,wrong=car.wrong>1.15,
        airborne=car.air~=nil,shortcut=car.shortcut,
        lap=math.clamp(math.floor(math.max(0,car.s)/length)+1,1,session.route.data.laps),
        laps=session.route.data.laps,lapProgress=math.clamp(car.s,0,length*session.route.data.laps),
        scrap=record.bonus,finished=record.finished==true,elapsed=record.finishTime,
        remaining=math.max(0,(session.cutoff or session.started+(session.hunt and Config.HuntDuration or Config.RaceTimeout))-clock()),
        reward=record.reward,drivers=line,
    }
end

function Race:Broadcast(session)
    for _,driver in ipairs(session.racers) do
        if driver.player and self.byPlayer[driver.player]==driver then
            self.callback.sync(driver.player)
        end
    end
end

local function activePlayers(session)
    for _,record in ipairs(session.racers) do
        if record.player and not record.dropped and not record.finished then return true end
    end
    return false
end

function Race:Finish(record,now)
    local session=record.session
    record.finished=true
    record.finishTime=math.max(0,now-session.started)
    record.car.speed=0
    record.model.PrimaryPart.CFrame=Handling.Frame(record.car)
    record.model.PrimaryPart:SetAttribute("Flag",true)
    record.model:SetAttribute("Speed",0)
    record.model:SetAttribute("Boosting",false)
    record.model.PrimaryPart.Exhaust.BoostSparks.Enabled=false
    record.model.PrimaryPart.DirtDust.Enabled=false
    if record.player then
        local rank=table.find(ranking(session),record) or #session.racers
        record.reward=self.callback.award(record.player,record,rank,true)
        self.callback.cue(record.player,"Finish")
        if not session.cutoff then session.cutoff=now+65 end
        self:Return(record,self:Snapshot(record.player))
    end
end

function Race:Review(session)
    if session.state=="Results" then return end
    session.state="Results"
    for rank,record in ipairs(ranking(session)) do
        if record.player and not record.finished and not record.dropped then
            record.reward=self.callback.award(record.player,record,rank,false)
            self:Return(record,self:Snapshot(record.player))
        end
    end
    self:Destroy(session)
end

function Race:Destroy(session)
    if self.sessions[session.id]~=session then return end
    self.sessions[session.id]=nil
    for _,record in ipairs(session.racers) do
        self:Return(record)
    end
    session.folder:Destroy()
end

function Race:StepHunt(record,now)
    local route=record.session.route
    local car=record.car
    for i,mod in ipairs(route.data.mods) do
        if record.mods[i] or math.abs(Track.Delta(route,car.wrapped,route.length*mod.fraction))>=6.5
            or math.abs(car.lateral-mod.lane)>=4.8 then continue end
        record.mods[i]=true
        record.modCount+=1
        local definition=Config.ById[mod.id]
        local slot=definition.slot
        if mod.tier>(record.tiers[slot] or 0) then
            record.tiers[slot]=mod.tier
            record.loadout[slot]=mod.id
            car.tune=Config.Tune(record.loadout)
            Kart.Replace(record.model,record.loadout)
        end
        car.energy=math.min(1,car.energy+.18)
        self.callback.cue(record.player,"Mod",i,definition.name)
    end
    if record.modCount==#route.data.mods or now>=record.session.started+Config.HuntDuration then
        record.finished=true
        record.finishTime=math.max(0,now-record.session.started)
        record.reward=self.callback.huntAward(record.player,record)
        self.callback.cue(record.player,"Finish")
        self:Return(record,self:Snapshot(record.player))
        self:Destroy(record.session)
        return true
    end
    return false
end

function Race:Step(session,dt,now)
    if session.state=="Results" then return end
    if session.state=="Grid" then
        if now>=session.started then
            session.state="Running"
            for _,record in ipairs(session.racers) do
                if record.player and not record.dropped then self.callback.cue(record.player,"Go") end
            end
        else
            for _,record in ipairs(session.racers) do
                if record.player and not record.dropped and now>=(record.nextSeat or 0) then
                    record.nextSeat=now+.65
                    self:Attach(record.player)
                end
            end
            return
        end
    end
    local route=session.route
    for _,record in ipairs(session.racers) do
        if record.finished or record.dropped or not record.model.Parent then continue end
        if record.player and now>=(record.nextSeat or 0) then
            record.nextSeat=now+.8
            self:Attach(record.player)
        end
        local control
        if record.player then
            control=now-record.inputAt<.42 and record.control or neutral
        else
            control=Handling.AI(record.car,route,record.pace,record.lane)
        end
        local car=record.car
        local wasBoost=car.boost>0
        Handling.Step(car,route,control,dt)

        if now>=(record.nextAttr or 0) then
            record.nextAttr=now+.12
            record.model:SetAttribute("Speed",math.abs(car.speed))
            record.model:SetAttribute("Lap",math.clamp(math.floor(math.max(0,car.s)/route.length)+1,1,route.data.laps))
            record.model:SetAttribute("Boosting",car.boost>0)
            record.model.PrimaryPart.Exhaust.BoostSparks.Enabled=car.boost>0
            local dust=record.model.PrimaryPart.DirtDust
            dust.Enabled=math.abs(car.speed)>24 and not car.air
            dust.Rate=car.drift and 34 or car.offroad and 23 or 11
        end
        if session.hunt then
            if self:StepHunt(record,now) then return end
        end
        if record.player then
            if not wasBoost and car.boost>0 then self.callback.cue(record.player,"Boost") end
            if car.hit and now>=(record.nextHit or 0) then
                record.nextHit=now+.75
                self.callback.cue(record.player,"Bump")
            end
            local lap=math.floor(math.max(0,car.s)/route.length)
            if not session.hunt and lap>#record.splits and car.checkpoint>=lap*route.data.splits then
                table.insert(record.splits,now-record.lapAt)
                record.lapAt=now
                if lap<route.data.laps then self.callback.cue(record.player,"Lap") end
            end
            for i,fraction in ipairs(route.data.scrap) do
                local lane=(i%2==1 and -1 or 1)*3.8
                if not record.scrapHits[i] and math.abs(Track.Delta(route,car.wrapped,route.length*fraction))<4.2
                    and math.abs(car.lateral-lane)<4.2 and car.speed>8 and not car.shortcut then
                    record.scrapHits[i]=true
                    record.bonus+=8
                    car.energy=math.min(1,car.energy+.13)
                    self.callback.cue(record.player,"Scrap",i)
                end
            end
        end
        if not session.hunt and Handling.Finished(car,route) then self:Finish(record,now) end
    end
    if now>=session.started+Config.RaceTimeout or (session.cutoff and now>=session.cutoff) or not activePlayers(session) then
        self:Review(session)
    end
end

function Race:OnHeartbeat(dt)
    self.acc=math.min(self.acc+dt,STEP*4)
    local now=clock()
    while self.acc>=STEP do
        self.acc-=STEP
        for _,session in pairs(self.sessions) do self:Step(session,STEP,now) end
    end
    for _,session in pairs(self.sessions) do
        if session.state=="Running" and now>=(session.nextPose or 0) then
            session.nextPose=now+POSE_INTERVAL-.002
            local batch={}
            for _,record in ipairs(session.racers) do
                if record.dropped or not record.model.Parent then continue end
                local frame=Handling.Frame(record.car)
                record.model.PrimaryPart.CFrame=frame
                batch[record.id]={frame,record.car.speed,record.teleport or 0}
            end
            for _,record in ipairs(session.racers) do
                if record.player and not record.dropped then poses:FireClient(record.player,session.id,now,batch) end
            end
        end
        if now>=session.lastBroadcast then
            session.lastBroadcast=now+(session.state=="Running" and .19 or .46)
            self:Broadcast(session)
        end
    end
end

return Race
