local Players=game:GetService("Players")
local MarketplaceService=game:GetService("MarketplaceService")
local storage=game.ReplicatedStorage:WaitForChild("Junkyard")
local Config=require(storage.Config)
local Kart=require(storage.Kart)
local Track=require(storage.Track)
local Profiles=require(script.Parent.Profiles)
local Matchmaker=require(script.Parent.Matchmaker)
local Race=require(script.Parent.Race)
local action,stateEvent,drive,cue,getState=storage.Action,storage.State,storage.Drive,storage.Cue,storage.GetState
local world=workspace:WaitForChild("JunkyardWorld")
local lobby=world:WaitForChild("Lobby")
local stations=lobby:WaitForChild("Stations")
local lobbySpawn=workspace:WaitForChild("SpawnLocation")
local activeModels=Instance.new("Folder")
activeModels.Name,activeModels.Parent="JunkyardRaces",workspace

local active,joining={},{}
local bays=Matchmaker.new(lobby:WaitForChild("RaceBays"))
local alive=true
local leaving=0
local send
local race
local random=Random.new()

require(script.Parent.TerrainBuilder).Build(workspace.Terrain)

local function getDriver(player) return active[player] end

local function effective(driver)
    local chosen={}
    for _,slot in ipairs(Config.Slots) do
        local id=driver.profile.data.equipped[slot]
        local def=Config.ById[id]
        chosen[slot]=def and (driver.profile.data.owned[id] or driver.profile.gold.owned[id] or (def.pass and driver.entitled[def.pass])) and id or Config.Starter[slot]
    end
    return chosen
end

local function reward(player,record,rank,finished)
    local driver=active[player]
    if not driver or record.reward then return nil end
    local data=driver.profile.data
    local earned,tickets,best,keys=0,0,nil,0
    if finished then
        data.races+=1
        if rank==1 then
            data.wins+=1
            data.salvageKeys+=1
            keys=1
        end
        local lap
        for _,time in ipairs(record.splits) do if time>=3 and (not lap or time<lap) then lap=time end end
        if lap then
            local ms=math.floor(lap*1000)
            best=not data.bests[record.session.key] or ms<data.bests[record.session.key]
            if best then data.bests[record.session.key]=ms end
        end
        earned=math.max(75,162-(rank-1)*11)+record.bonus+(best and 16 or 0)
        tickets=rank==1 and 3 or 2
    elseif record.car.checkpoint>=4 then
        earned=24+math.floor(record.bonus*.5)
    end
    data.scrap+=earned
    data.tickets+=tickets
    return {scrap=earned,tickets=tickets,salvageKeys=keys,best=best==true,splits=table.clone(record.splits),finish=finished}
end

race=Race.new(activeModels,{
    playerState=getDriver,
    loadout=effective,
    award=reward,
    huntAward=function(player,record)
        local driver=active[player]
        if not driver then return end
        local count=record.modCount
        local total=#record.session.route.data.mods
        local scrap=count*12+(count==total and 24 or 0)
        if count>0 then driver.huntKit=table.clone(record.loadout) end
        driver.profile.data.scrap+=scrap
        return {scrap=scrap,count=count,total=total,kit=count>0 and table.clone(record.loadout) or nil}
    end,
    sync=function(player) if send then send(player) end end,
    cue=function(player,kind,...) cue:FireClient(player,kind,...) end,
    lobby=function(player,result,arrived)
        local driver=active[player]
        if not driver then return end
        driver.result=result
        if send then
            local message
            if not arrived then message="Use Return to Bolt Bay to try again."
            elseif not result then message="Back at Bolt Bay." end
            send(player,message)
        end
    end,
})

local function readyForRace(player)
    return active[player]~=nil and player.Parent==Players and not race.byPlayer[player] and not race.returning[player]
end

local function snapshot(player)
    local driver=active[player]
    if not driver then return {status=joining[player] and "Loading" or "Unavailable"} end
    local owned={}
    for id,flag in pairs(driver.profile.data.owned) do owned[id]=flag end
    for id,flag in pairs(driver.profile.gold.owned) do owned[id]=flag end
    for _,id in ipairs(Config.ShopOrder) do
        if driver.entitled[id] then
            for _,slot in {"Paint","Trail"} do
                for _,part in ipairs(Config.Parts[slot]) do if part.pass==id then owned[part.id]=true end end
            end
        end
    end
    local d=driver.profile.data
    return {
        status="Ready",scrap=d.scrap,tickets=d.tickets,salvageKeys=d.salvageKeys,goldKeys=driver.profile.gold.keys,
        goldProduct=Profiles.Live and driver.profile.available and Config.GoldKeyProduct or 0,races=d.races,wins=d.wins,crates=d.crates,lastTrack=d.lastTrack,
        equipped=effective(driver),owned=owned,bests=table.clone(d.bests),passes=table.clone(driver.entitled),
        shop=Profiles.Live and driver.profile.available==true,
        bay=bays:Snapshot(player),race=race:Snapshot(player),result=driver.result,returning=race.returning[player]==true,
        build=driver.build and {step=driver.build.step, target=driver.build.target, clock=driver.build.clock, misses=driver.build.misses, ready=driver.build.ready},
        assembled=d.assembled,kit=driver.huntKit,
    }
end
send=function(player,message,screen,reveal)
    if player.Parent==Players then stateEvent:FireClient(player,snapshot(player),message,screen,reveal) end
end
getState.OnServerInvoke=snapshot

local function resyncLobby()
    for player in pairs(active) do if not race.byPlayer[player] then send(player) end end
end

local function character(player)
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local root=c and c:FindFirstChild("HumanoidRootPart")
    return c,h,root
end

local function startRace(drivers,track)
    if not track or not Config.Tracks[track] then return false end
    local started=race:Start(drivers,track)
    if not started then return false end
    for _,player in ipairs(drivers) do
        local driver=active[player]
        if driver then
            driver.profile.data.lastTrack=track
            driver.build=nil
            driver.result=nil
            driver.huntKit=nil
        end
        bays:Remove(player)
    end
    return true
end

local function buyPart(driver,slot,id)
    local def=Config.ById[id]
    if not def or def.slot~=slot or not def.cost then return "This part is earned another way." end
    local d=driver.profile.data
    if d.owned[id] then return nil end
    if d.scrap<def.cost then return ("You need %d more scrap."):format(def.cost-d.scrap) end
    d.scrap-=def.cost
    d.owned[id]=true
    d.equipped[slot]=id
    return "Installed "..def.name.."."
end

local function equip(driver,slot,id)
    local def=Config.ById[id]
    local d=driver.profile.data
    if not def or def.slot~=slot or (not d.owned[id] and not driver.profile.gold.owned[id] and not (def.pass and driver.entitled[def.pass])) then return "Unlock that part first." end
    d.equipped[slot]=id
    return def.name.." equipped."
end

local function openCrate(driver,useKey)
    local data=driver.profile.data
    if useKey then
        if data.salvageKeys<1 then return nil,"Finish first to earn a Salvage Key." end
    elseif data.tickets<Config.CrateCost then
        return nil,"Finish races to earn more race tickets."
    end
    local roll=random:NextInteger(1,100)
    local cumulative,prize=0,nil
    for _,item in ipairs(Config.Crate) do
        cumulative+=item.weight
        if roll<=cumulative then prize=item;break end
    end
    assert(prize,"Crate weights must total one hundred.")
    if useKey then data.salvageKeys-=1 else data.tickets-=Config.CrateCost end
    data.crates+=1
    local duplicate=data.owned[prize.id]==true
    local converted=0
    if duplicate then
        converted=prize.rarity=="Epic" and 110 or prize.rarity=="Rare" and 68 or 42
        data.scrap+=converted
    else
        data.owned[prize.id]=true
    end
    return {id=prize.id,rarity=prize.rarity,duplicate=duplicate,scrap=converted}
end

local function buyGoldKey(player,driver)
    local product=Config.GoldKeyProduct
    if not Profiles.Live or not driver.profile.available or product<=0 then return "Gold Key checkout is unavailable in this place." end
    local remaining=0
    for _,id in ipairs(Config.GoldCrate) do
        if not driver.profile.gold.owned[id] then remaining+=1 end
    end
    if driver.profile.gold.keys>=remaining then return "You have enough Gold Keys for the remaining rewards." end
    if driver.goldPurchasePending then return "Your Gold Key checkout is pending." end
    driver.goldPurchasePending=true
    local ok=pcall(MarketplaceService.PromptProductPurchase,MarketplaceService,player,product)
    if not ok then
        driver.goldPurchasePending=nil
        return "The Gold Key checkout could not open."
    end
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId,productId,purchased)
    if productId==Config.GoldKeyProduct and not purchased then
        local player=Players:GetPlayerByUserId(userId)
        if player and active[player] then active[player].goldPurchasePending=nil end
    end
end)

MarketplaceService.ProcessReceipt=function(receipt)
    if not Profiles.Live or Config.GoldKeyProduct<=0 or receipt.ProductId~=Config.GoldKeyProduct then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local player=Players:GetPlayerByUserId(receipt.PlayerId)
    local driver=player and active[player]
    if not driver or not Profiles.GrantGoldKey(driver.profile,receipt.PurchaseId) then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    driver.goldPurchasePending=nil
    if send and player.Parent==Players then send(player,"Gold Key ready. Pick your reward at the crate station.") end
    return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function checkPass(player,key)
    local driver=active[player]
    local offer=Config.Shop[key]
    if not driver or not Profiles.Live or not offer or offer.id<=0 then return end
    local ok,owns=pcall(MarketplaceService.UserOwnsGamePassAsync,MarketplaceService,player.UserId,offer.id)
    if ok and active[player]==driver then
        driver.entitled[key]=owns==true
        send(player)
    end
end

local function passPurchase(player,driver,id)
    local offer=Config.Shop[id]
    if not offer or offer.id<=0 or not Profiles.Live or not driver.profile.available then return "This offer is unavailable in the demo." end
    if driver.entitled[id] then return "You already own this finish." end
    local ok=pcall(MarketplaceService.PromptGamePassPurchase,MarketplaceService,player,offer.id)
    if not ok then return "Roblox could not open the purchase window." end
    return nil
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player,asset,bought)
    if not bought then return end
    for key,offer in pairs(Config.Shop) do
        if offer.id==asset and offer.id>0 then task.spawn(checkPass,player,key) end
    end
end)

local function cleanString(value,maximum)
    return type(value)=="string" and #value<=maximum
end

action.OnServerEvent:Connect(function(player,verb,a,b)
    local driver=active[player]
    if not driver or driver.profile.closing or not cleanString(verb,24) then return end
    local now=workspace:GetServerTimeNow()
    if now<(driver.nextAction or 0) then return end
    driver.nextAction=now+.17
    if race.byPlayer[player] then
        if verb=="Reset" then race:ResetPlayer(player)
        elseif verb=="ExitRace" then race:Exit(player) end
        return
    end

    if race.returning[player] then return end
    local message,tab,reveal,broadcast
    local data=driver.profile.data
    if verb=="View" and cleanString(a,16) and ({Garage=true,Crates=true,Shop=true})[a] then
        driver.result=nil
        tab=a
    elseif verb=="StartBay" then
        local drivers,track=bays:Drivers(player,function(member)
            return readyForRace(member)
        end)
        if drivers and startRace(drivers,track) then broadcast=true
        else message="Step into a bay. The first driver can start the race." end
    elseif verb=="LeaveBay" then
        broadcast=bays:Leave(player)
    elseif verb=="BackToLobby" then
        driver.result=nil
        local _,_,root=character(player)
        if not bays.byPlayer[player] and (not root or (root.Position-Config.LobbySpawn).Magnitude>150) then
            race:ReturnToYard(player)
        end
    elseif verb=="KeepGarageKart" then
        driver.huntKit=nil
        if driver.result and driver.result.reward then driver.result.reward.kit=nil end
        message="Your garage kart will race next."
    elseif verb=="StartHunt" then
        local _,human,root=character(player)
        if not bays.byPlayer[player] and readyForRace(player) and human and human.Health>0 and root and
            (root.Position-stations.Hunt.Position).Magnitude<=16 then
            driver.build=nil
            driver.result=nil
            race:Start({player},"Hunt")
        else
            message="Use the Scrap Hunt gate in Bolt Bay."
        end
    elseif verb=="BuildPart" or verb=="Tighten" then
        local build=driver.build
        local _,_,root=character(player)
        if not build or a~=build.step or not root or (root.Position-stations.Build.Position).Magnitude>27 then return end
        if verb=="BuildPart" and not build.ready then
            if b==build.target then
                build.ready=true
                build.clock=now+.22
                build.misses=0
            else
                build.misses+=1
                message="Try the part named above the lift."
            end
        elseif verb=="Tighten" and build.ready then
            local clicked=type(b)=="number" and b==b and math.clamp(b,now-.25,now) or now
            local offset=math.abs(Config.BuildNeedle(clicked-build.clock)-.5)
            if offset>Config.BuildWindow(build.misses) then
                build.misses+=1
                message="Try again when the marker reaches the green."
            else
                build.step+=1
                build.clock=now
                build.misses=0
                build.ready=false
                if build.step>#Config.BuildSteps then
                    driver.build=nil
                    if not data.assembled then
                        data.assembled=true
                        data.scrap+=Config.BuildBonus
                        message=("Kart built! +%d scrap"):format(Config.BuildBonus)
                    else message="Kart built! Ready to roll." end
                    tab="Built"
                else
                    build.target=random:NextInteger(1,#Config.BuildSteps)
                end
            end
        end
    elseif verb=="EndBuild" then
        driver.build=nil
    elseif verb=="Buy" and cleanString(a,16) and cleanString(b,25) then
        message=buyPart(driver,a,b)
    elseif verb=="Equip" and cleanString(a,16) and cleanString(b,25) then
        message=equip(driver,a,b)
    elseif verb=="Crate" then
        if now>=(driver.lastCrate or 0)+1.2 then
            driver.lastCrate=now
            reveal,message=openCrate(driver,a=="Key")
        end
    elseif verb=="BuyGoldKey" then
        message=buyGoldKey(player,driver)
    elseif verb=="OpenGoldCrate" and cleanString(a,25) and table.find(Config.GoldCrate,a) then
        if Profiles.RedeemGoldKey(driver.profile,a) then
            reveal={id=a,rarity="Gold",duplicate=false,scrap=0}
        else
            message="Choose an unowned reward and make sure you have a Gold Key."
        end
    elseif verb=="BuyPass" and cleanString(a,25) then
        message=passPurchase(player,driver,a)
    end
    send(player,message,tab,reveal)
    if broadcast then resyncLobby() end
end)

drive.OnServerEvent:Connect(function(player,throttle,steer,drift,boost)
    race:Control(player,throttle,steer,drift,boost)
end)

local promptNames={
    Hunt={"Start a scrap hunt","Scrap Hunt Gate"},
    Build={"Build a kart","Yellow Lift"},
    Garage={"Change parts","Parts Wall"},
    Crates={"Open a crate","Salvage Container"},
    Shop={"Preview paints","Paint Booth"},
}
for _,anchor in ipairs(stations:GetChildren()) do
    local spec=promptNames[anchor.Name]
    if not spec then continue end
    local p=Instance.new("ProximityPrompt")
    p.Name,p.ActionText,p.ObjectText="GaragePrompt",spec[1],spec[2]
    p.RequiresLineOfSight,p.MaxActivationDistance=false,11
    p.Parent=anchor
    p.Triggered:Connect(function(player)
        if not readyForRace(player) or bays.byPlayer[player] then return end
        local _,_,root=character(player)
        if root and (root.Position-anchor.Position).Magnitude<=14 then
            local driver=active[player]
            driver.result=nil
            if anchor.Name=="Build" then
                driver.build={step=1,target=random:NextInteger(1,#Config.BuildSteps),clock=workspace:GetServerTimeNow(),misses=0}
            end
            send(player,nil,anchor.Name)
        end
    end)
end

local function layHuntPickups()
    local route=Track.Get("Hunt")
    local scene=world.Tracks.Hunt.ScrapMarkers
    for i,mod in ipairs(route.data.mods) do
        local definition=Config.ById[mod.id]
        local color=Config.PartColors[definition.slot]
        local position,direction=Track.At(route,mod.fraction,mod.lane)
        local pedestal=Instance.new("Part")
        pedestal.Name="Mod "..i
        pedestal.Size=Vector3.new(.15,7.4,7.4)
        pedestal.Shape=Enum.PartType.Cylinder
        pedestal.CFrame=CFrame.new(position+Vector3.new(0,.31,0))*CFrame.Angles(0,0,math.pi/2)
        pedestal.Color,pedestal.Material=color,Enum.Material.Metal
        pedestal.CanCollide,pedestal.CanQuery,pedestal.CanTouch,pedestal.Anchored=false,false,false,true
        local model=Kart.Picture(definition.slot,pedestal,color)
        model:ScaleTo(1.92)
        local at=position+Vector3.new(0,3.42,0)
        model:PivotTo(CFrame.lookAt(at,at+direction)*CFrame.Angles(0,.75,0))
        local sign=Instance.new("BillboardGui")
        sign.Name="Part sign"
        sign.Size,sign.StudsOffsetWorldSpace=UDim2.fromOffset(160,39),Vector3.new(0,6.3,0)
        sign.AlwaysOnTop,sign.MaxDistance=true,105
        sign.Parent=pedestal
        local label=Instance.new("TextLabel")
        label.Size, label.BackgroundColor3=UDim2.fromScale(1,1),Color3.fromRGB(55,41,31)
        label.TextColor3,label.Font,label.TextScaled=color,Enum.Font.GothamBold,true
        label.Text=definition.name
        label.Parent=sign
        local corners=Instance.new("UICorner")
        corners.CornerRadius=UDim.new(0,8)
        corners.Parent=label
        pedestal.Parent=scene
    end
end

layHuntPickups()

for _,place in ipairs(lobby.Displays:GetChildren()) do
    local variant=place.Name=="VoltDisplay"
    local equipment={Frame=variant and "RollCage" or "Lunchbox",Engine=variant and "Rattle" or "Salvaged",
        Tires=variant and "SlideSet" or "RoadGrip",Paint=variant and "Mint" or "Apricot",Trail="None"}
    local model=Kart.Make(equipment,lobby,variant and "Mint Roll Cage" or "Apricot Lunchbox",false)
    model:PivotTo(place.CFrame*CFrame.Angles(0,variant and -.52 or .55,0))
end

local function load(player)
    if joining[player] or active[player] or not alive then return end
    joining[player]=true
    local profile=Profiles.Open(player.UserId)
    joining[player]=nil
    if not profile or player.Parent~=Players or not alive then
        if profile then Profiles.Save(profile,true) end
        if player.Parent==Players then send(player,"Your save could not be loaded. Rejoin to try again.") end
        return
    end
    player.RespawnLocation=lobbySpawn
    local driver={profile=profile,entitled={}}
    active[player]=driver
    player.CharacterAdded:Connect(function(char)
        char:WaitForChild("HumanoidRootPart",8)
        if race.byPlayer[player] then race:Attach(player) end
    end)
    player.CharacterRemoving:Connect(function()
        if bays:Remove(player) then resyncLobby() end
    end)
    for _,id in ipairs(Config.ShopOrder) do task.spawn(checkPass,player,id) end
    send(player,"Welcome to Bolt Bay.")
    resyncLobby()
end

Players.PlayerAdded:Connect(load)
Players.PlayerRemoving:Connect(function(player)
    bays:Remove(player)
    bays.blocked[player]=nil
    race:Exit(player,true)
    local driver=active[player]
    active[player]=nil
    if driver then
        driver.profile.closing=true
        if Profiles.Live then
            leaving+=1
            for attempt=1,3 do
                if Profiles.Save(driver.profile,true) then break end
                task.wait(attempt)
            end
            leaving-=1
        end
    end
    resyncLobby()
end)
for _,player in ipairs(Players:GetPlayers()) do task.defer(load,player) end

task.spawn(function()
    while alive do
        local changed=false
        local now=workspace:GetServerTimeNow()
        for player,driver in pairs(active) do
            local _,human,root=character(player)
            local position=human and human.Health>0 and root and root.Position or nil
            local ready=readyForRace(player)
            if ready and position and (position-Config.LobbySpawn).Magnitude>330 then
                driver.strandedAt=driver.strandedAt or now
                if now-driver.strandedAt>1.15 and now>=(driver.nextRecovery or 0) then
                    driver.strandedAt=nil
                    driver.nextRecovery=now+12
                    race:ReturnToYard(player,driver.result)
                    ready=false
                end
            else driver.strandedAt=nil end
            local joined,full=bays:Update(player,position,ready)
            if full then send(player,"That bay is full. Walk into another bay.") end
            if joined then
                active[player].build=nil
                active[player].result=nil
                changed=true
            end
        end
        if changed then resyncLobby() end
        task.wait(.12)
    end
end)
if Profiles.Live then
    task.spawn(function()
        while alive do
            task.wait(42)
            for _,driver in pairs(active) do task.spawn(Profiles.Save,driver.profile,false) end
        end
    end)
end
game:BindToClose(function()
    alive=false
    if not Profiles.Live then return end
    local pending=0
    for _,driver in pairs(active) do
        driver.profile.closing=true
        pending+=1
        task.spawn(function() Profiles.Save(driver.profile,true);pending-=1 end)
    end
    local deadline=os.clock()+24
    while (pending>0 or leaving>0) and os.clock()<deadline do task.wait(.1) end
end)
