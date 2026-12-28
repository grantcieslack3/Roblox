local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local SoundService=game:GetService("SoundService")

local player=Players.LocalPlayer
local storage=ReplicatedStorage:WaitForChild("Junkyard")
local Config=require(storage:WaitForChild("Config"))
require(script.Parent:WaitForChild("DigMotion"))
local Trail=require(script.Parent:WaitForChild("Trail"))
local Workshop=require(script.Parent:WaitForChild("Workshop"))
local Interface=require(script.Parent:WaitForChild("Interface"))
local action=storage:WaitForChild("Action")
local stateEvent=storage:WaitForChild("State")
local cue=storage:WaitForChild("Cue")
local drive=storage:WaitForChild("Drive")
local getState=storage:WaitForChild("GetState")
local poses=storage:WaitForChild("Poses")

local function instance(class,parent,props)
    local i=Instance.new(class)
    for name,value in pairs(props or {}) do i[name]=value end
    i.Parent=parent
    return i
end

local device=instance("AudioDeviceOutput",SoundService,{Name="JunkyardOutput"})
local audio={}
for name,id in pairs(Config.Audio) do
    local source=instance("AudioPlayer",SoundService,{Name="Junkyard_"..name,Asset=id,Volume=.12})
    instance("Wire",source,{SourceInstance=source,TargetInstance=device})
    audio[name]=source
end
local engine=instance("AudioPlayer",SoundService,{
    Name="Junkyard_Engine",Asset="rbxassetid://140685075",Looping=true,Volume=.08,PlaybackSpeed=.8,
})
instance("Wire",engine,{SourceInstance=engine,TargetInstance=device})

local muted=false
local function play(name,volume,speed)
    if name=="Mute" then
        muted=true
        engine:Stop()
        for _,player in pairs(audio) do player:Stop() end
        return
    elseif name=="Unmute" then muted=false;return end
    local source=audio[name]
    if not source or muted then return end
    source:Stop()
    source.TimePosition=0
    source.PlaybackSpeed=speed or 1
    source.Volume=volume or .14
    source:Play()
end
local function call(name,a,b) action:FireServer(name,a,b) end

local ui=Interface.new(player,call,play)
local state={status="Loading"}
local riding,model,lastFrame,cameraPos,cameraFocus
local localSpeed=0
local keys,touch,changedMarkers={},{},{}
local axes={steer=0,gas=0,brake=0}
local pulse=-100
local beeps=0
local lastSend=0
local controls
local frames={}
local hidden={}
local nextVisibility=0

local function visibility(session)
    local keep={}
    local function muteModel(other)
        if not other then return end
        for _,part in ipairs(other:GetDescendants()) do
            if part:IsA("BasePart") or part:IsA("ParticleEmitter") or part:IsA("BillboardGui") then
                keep[part]=true
                if hidden[part]==nil then
                    if part:IsA("BasePart") then
                        hidden[part]=part.LocalTransparencyModifier
                        part.LocalTransparencyModifier=1
                    else
                        hidden[part]=part.Enabled
                        part.Enabled=false
                    end
                elseif not part:IsA("BasePart") then
                    part.Enabled=false
                end
            end
        end
    end
    if session then
        local holder=workspace:FindFirstChild("JunkyardRaces")
        for _,folder in ipairs(holder and holder:GetChildren() or {}) do
            if folder.Name~="Race "..session then muteModel(folder) end
        end
        for _,other in ipairs(Players:GetPlayers()) do
            local theirRace=other:GetAttribute("JunkyardRace")
            if theirRace and theirRace~=session then muteModel(other.Character) end
        end
    end
    for part,value in pairs(hidden) do
        if not keep[part] then
            if part.Parent then
                if part:IsA("BasePart") then part.LocalTransparencyModifier=value
                else part.Enabled=value end
            end
            hidden[part]=nil
        end
    end
end

local function drawPose(history,time)
    local last=history[#history]
    for i=2,#history do
        local to=history[i]
        if time<=to.clock then
            local from=history[i-1]
            local fraction=math.clamp((time-from.clock)/(to.clock-from.clock),0,1)
            return from.frame:Lerp(to.frame,fraction),from.speed+(to.speed-from.speed)*fraction
        end
    end
    local previous=history[#history-1]
    if not previous then return last.frame,last.speed end
    local advance=math.clamp(time-last.clock,0,.038)/(last.clock-previous.clock)
    return last.frame+(last.frame.Position-previous.frame.Position)*advance,last.speed
end

-- Measure transit time as packets arrive. Adjust playback rate instead of
-- jumping backwards when jitter requires a deeper interpolation buffer.
local function enqueue(history,stamp,pose,now)
    local last=history[#history]
    if last and stamp<=last.clock then return end
    if last and (last.reset~=pose[3] or stamp-last.clock>.36) then
        table.clear(history)
        last=nil
    end
    local delay=math.clamp(now-stamp,0,.25)
    local mean=history.delay or delay
    history.jitter=(history.jitter or 0)*.87+math.abs(delay-mean)*.13
    history.delay=mean+(delay-mean)*.12
    local previous=history.cursor and last and history.cursor>last.clock and drawPose(history,history.cursor)
    table.insert(history,{clock=stamp,frame=pose[1],speed=pose[2],reset=pose[3]})
    if #history>12 then table.remove(history,1) end
    if previous then
        -- Ease out small extrapolation errors after a delayed packet.
        local predicted=drawPose(history,history.cursor)
        local offset=previous.Position-predicted.Position
        if offset.Magnitude<5 then history.correction=(history.correction or Vector3.zero)+offset end
    end
end

local function playback(history,now,dt)
    local buffer=math.clamp(history.delay+.034+history.jitter*1.8,.052,.185)
    local goal=now-buffer
    local cursor=history.cursor or goal-dt
    local advance=dt*math.clamp(1+6*(goal-cursor-dt),.89,1.11)
    history.cursor=math.min(history[#history].clock+.038,math.max(history[1].clock,cursor+advance))
    local frame,speed=drawPose(history,history.cursor)
    if history.correction then
        history.correction*=math.exp(-dt*13)
        frame+=history.correction
        if history.correction.Magnitude<.005 then history.correction=nil end
    end
    return frame,speed
end

poses.OnClientEvent:Connect(function(session,serverClock,batch)
    if session~=riding then return end
    local now=workspace:GetServerTimeNow()
    for id,pose in pairs(batch) do
        local history=frames[id]
        if not history then history={};frames[id]=history end
        enqueue(history,serverClock,pose,now)
    end
end)

task.spawn(function()
    local scripts=player:WaitForChild("PlayerScripts")
    local package=scripts:WaitForChild("PlayerModule",12)
    if package then
        local okay,lib=pcall(require,package)
        if okay then
            controls=lib:GetControls()
            if riding and controls then controls:Disable() end
        end
    end
end)

local function markTrack(key,index,prefix)
    local world=workspace:FindFirstChild("JunkyardWorld")
    local folder=world and world.Tracks:FindFirstChild(key)
    local marker=folder and folder.ScrapMarkers:FindFirstChild(prefix..index)
    if not marker then return end
    local function hide(part)
        if changedMarkers[part]~=nil then return end
        if part:IsA("BasePart") then
            changedMarkers[part]=part.LocalTransparencyModifier
            part.LocalTransparencyModifier=prefix=="Mod " and 1 or .83
        elseif part:IsA("BillboardGui") then
            changedMarkers[part]=part.Enabled
            part.Enabled=false
        end
    end
    hide(marker)
    for _,part in ipairs(marker:GetDescendants()) do hide(part) end
end

local function resetMarkers()
    for part,alpha in pairs(changedMarkers) do
        if part.Parent then
            if part:IsA("BasePart") then part.LocalTransparencyModifier=alpha
            else part.Enabled=alpha end
        end
    end
    table.clear(changedMarkers)
end

local function switchDrive(enabled)
    if (riding~=nil)==enabled and (not enabled or riding==state.race.id) then return end
    local camera=workspace.CurrentCamera
    resetMarkers()
    table.clear(touch)
    table.clear(frames)
    if enabled then
        riding=state.race.id
        lastFrame,cameraPos,cameraFocus,model=nil,nil,nil,nil
        if controls then controls:Disable() end
        local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if h then h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false) end
        if camera then camera.CameraType=Enum.CameraType.Scriptable end
        if not muted then engine:Play() end
        beeps=0
        visibility(riding)
        nextVisibility=0
    else
        riding,model,lastFrame=nil,nil,nil
        engine:Stop()
        visibility(nil)
        if controls then controls:Enable() end
        local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if h then h:SetStateEnabled(Enum.HumanoidStateType.Jumping,true) end
        if camera then
            camera.CameraType=Enum.CameraType.Custom
            if h then camera.CameraSubject=h end
            camera.FieldOfView=70
        end
    end
end

-- Rebind the camera if a fallback respawn replaced the old Humanoid.
player.CharacterAdded:Connect(function(character)
    local h=character:WaitForChild("Humanoid",8)
    if h and player.Character==character and not riding and workspace.CurrentCamera then
        workspace.CurrentCamera.CameraSubject=h
        workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
        if controls then controls:Enable() end
    end
end)

local lastGate
local function showGate(index)
    if lastGate==index then return end
    lastGate=index
    local world=workspace:FindFirstChild("JunkyardWorld")
    local lobby=world and world:FindFirstChild("Lobby")
    local bays=lobby and lobby:FindFirstChild("RaceBays")
    if not bays then return end
    for _,bay in ipairs(bays:GetChildren()) do
        local gate=bay:FindFirstChild("Gate")
        if not gate then continue end
        for _,part in ipairs(gate:GetChildren()) do
            if part:IsA("BasePart") then part.LocalTransparencyModifier=tonumber(bay.Name)==index and 0 or 1 end
        end
    end
end
showGate(0)

local lastUpdate=os.clock()
local function apply(packet,message,screen,reveal)
    if not packet then return end
    if packet.status~="Ready" and state.status=="Ready" then return end
    lastUpdate=os.clock()
    state=packet
    showGate(not state.race and state.bay and state.bay.index or 0)
    switchDrive(state.race~=nil)
    ui:Apply(packet,message,screen,reveal)
    Workshop.Apply(packet)
end

stateEvent.OnClientEvent:Connect(apply)
-- Recover a stale race camera or return overlay without overwriting a newer event.
task.spawn(function()
    while task.wait(2) do
        if (state.race or state.returning) and os.clock()-lastUpdate>3 then
            local previous=state
            local ok,packet=pcall(function()return getState:InvokeServer()end)
            if ok and state==previous and packet and packet.status=="Ready" then
                apply(packet)
            end
        end
    end
end)
task.spawn(function()
    for _=1,3 do
        local ok,packet=pcall(function() return getState:InvokeServer() end)
        if ok and packet and state.status~="Ready" then apply(packet) end
        if state.status=="Ready" then break end
        task.wait(1.1)
    end
end)

cue.OnClientEvent:Connect(function(kind,value,label)
    if kind=="Scrap" then
        if state.race then markTrack(state.race.key,value,"Scrap ") end
        play("Scrap",.22,1.38)
    elseif kind=="Mod" then
        ui:Notice("Picked up "..label)
        play("Select",.20,1.24)
    elseif kind=="Go" then play("Start",.19,1.40)
    elseif kind=="Boost" then pulse=os.clock();play("Boost",.16,1.13)
    elseif kind=="Bump" then play("Skid",.10,.98)
    elseif kind=="Lap" then play("Select",.17,1.04)
    elseif kind=="Finish" then play("Win",.19,1.06)
    elseif kind=="Reset" then play("Ui",.13,.79)
    end
end)

local resetKeys={[Enum.KeyCode.R]=true,[Enum.KeyCode.ButtonB]=true}
UserInputService.InputBegan:Connect(function(input,processed)
    if processed or UserInputService:GetFocusedTextBox() then return end
    keys[input.KeyCode]=true
    if riding and resetKeys[input.KeyCode] then call("Reset") end
end)
UserInputService.InputEnded:Connect(function(input)
    keys[input.KeyCode]=nil
end)
UserInputService.InputChanged:Connect(function(input)
    local key=input.KeyCode
    if key==Enum.KeyCode.Thumbstick1 then axes.steer=math.abs(input.Position.X)>.12 and input.Position.X or 0
    elseif key==Enum.KeyCode.ButtonR2 then axes.gas=input.Position.Z
    elseif key==Enum.KeyCode.ButtonL2 then axes.brake=input.Position.Z end
end)
UserInputService.GamepadDisconnected:Connect(function()
    axes.steer,axes.gas,axes.brake=0,0,0
end)
for key,b in pairs(ui.touchButtons) do
    b.InputBegan:Connect(function(input)
        if input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        touch[key]=input
        local connection
        connection=input:GetPropertyChangedSignal("UserInputState"):Connect(function()
            if input.UserInputState==Enum.UserInputState.End or input.UserInputState==Enum.UserInputState.Cancel then
                if touch[key]==input then touch[key]=nil end
                if connection then connection:Disconnect() end
            end
        end)
    end)
    b.InputEnded:Connect(function(input)
        if touch[key]==input then touch[key]=nil end
    end)
end
UserInputService.WindowFocusReleased:Connect(function()
    table.clear(keys)
    table.clear(touch)
    axes.steer,axes.gas,axes.brake=0,0,0
end)

local function held(...)
    for _,key in ipairs({...}) do if keys[key] then return true end end
    return false
end

local function input()
    local device=UserInputService.PreferredInput
    if device==Enum.PreferredInput.Touch then
        return touch.Brake and -1 or 1,(touch.Right and 1 or 0)-(touch.Left and 1 or 0),
            touch.Drift~=nil,touch.Boost~=nil
    elseif device==Enum.PreferredInput.Gamepad then
        local gas=math.max(axes.gas,keys[Enum.KeyCode.ButtonR2] and .8 or 0)
        local brake=math.max(axes.brake,keys[Enum.KeyCode.ButtonL2] and .8 or 0)
        return math.clamp(gas-brake,-1,1),axes.steer,keys[Enum.KeyCode.ButtonR1]==true,keys[Enum.KeyCode.ButtonX]==true
    end
    local gas=held(Enum.KeyCode.W,Enum.KeyCode.Up)
    local brake=held(Enum.KeyCode.S,Enum.KeyCode.Down)
    local right=held(Enum.KeyCode.D,Enum.KeyCode.Right)
    local left=held(Enum.KeyCode.A,Enum.KeyCode.Left)
    return (gas and 1 or 0)-(brake and 1 or 0),(right and 1 or 0)-(left and 1 or 0),
        held(Enum.KeyCode.Space),held(Enum.KeyCode.LeftShift,Enum.KeyCode.RightShift)
end

local function kartModel(race)
    local holder=workspace:FindFirstChild("JunkyardRaces")
    local match=holder and holder:FindFirstChild("Race "..race.id)
    return match and match:FindFirstChild(race.driver)
end

RunService:BindToRenderStep("JunkyardKarts",Enum.RenderPriority.Camera.Value-1,function(dt)
    local worldClock=workspace:GetServerTimeNow()
    ui:Frame(worldClock)
    local char=player.Character
    Trail.dig(state,char and char:FindFirstChild("HumanoidRootPart"),worldClock)
    local race=state.race
    if not race then return end
    if not model or not model.Parent or model:GetAttribute("SessionId")~=race.id then
        model=kartModel(race)
    end
    if worldClock>=nextVisibility then
        visibility(race.id)
        nextVisibility=worldClock+.45
    end
    local holder=workspace:FindFirstChild("JunkyardRaces")
    local match=holder and holder:FindFirstChild("Race "..race.id)
    local targetFrame,targetSpeed
    if match then
        for _,kart in ipairs(match:GetChildren()) do
            local history=frames[kart.Name]
            if history and kart.PrimaryPart then
                local frame,speed=playback(history,worldClock,dt)
                kart.PrimaryPart.CFrame=frame
                if kart==model then targetFrame,targetSpeed=frame,speed end
            end
        end
    end
    local camera=workspace.CurrentCamera
    local r=model and model.PrimaryPart
    if r and camera then
        local goal=targetFrame or r.CFrame
        if race.hunt then Workshop.Draw(race,goal.Position,worldClock) end
        local snap=lastFrame and (lastFrame.Position-goal.Position).Magnitude>17
        lastFrame=lastFrame and not snap and lastFrame:Lerp(goal,1-math.exp(-dt*28)) or goal
        if snap then cameraPos,cameraFocus=nil,nil end
        local forward=lastFrame.LookVector
        local target=lastFrame.Position
        if cameraPos and (cameraPos-target).Magnitude>77 then cameraPos,cameraFocus=nil,nil end
        local speed=math.abs(targetSpeed or model:GetAttribute("Speed") or 0)
        localSpeed+=(speed-localSpeed)*(1-math.exp(-dt*9))
        local distance=10.8+localSpeed*.044
        local flat=Vector3.new(forward.X,0,forward.Z).Unit
        local slope=math.clamp(forward.Y,-.19,.19)*.62
        local chase=flat+Vector3.new(0,slope,0)
        local into=target+chase*(8.4+localSpeed*.033)+Vector3.new(0,1.39,0)
        local behind=target-chase*distance+Vector3.new(0,5.85+localSpeed*.013,0)
        cameraPos=cameraPos and cameraPos:Lerp(behind,1-math.exp(-dt*9)) or behind
        cameraFocus=cameraFocus and cameraFocus:Lerp(into,1-math.exp(-dt*13)) or into
        camera.CFrame=CFrame.lookAt(cameraPos,cameraFocus)
        camera.Focus=CFrame.new(target)
        local kick=(os.clock()-pulse)<.31 and 5.0 or 0
        local fov=66+math.min(10,localSpeed*.12)+(race.boost and 5 or 0)+kick
        camera.FieldOfView+=(fov-camera.FieldOfView)*math.min(1,dt*6.7)
        if not muted then
            if not engine.IsPlaying then engine:Play() end
            engine.PlaybackSpeed=math.clamp(.72+localSpeed*.009,.7,1.65)
            engine.Volume=race.state=="Running" and (.035+math.min(localSpeed*.001,.081)) or .028
        end
    end
    if race.state=="Grid" then
        local left=math.min(3,math.ceil(race.go-worldClock))
        if left>0 and left~=beeps then beeps=left;play("Ui",.125,.79+(3-left)*.12) end
    end
    local canDrive=race.state=="Running" or (race.state=="Grid" and worldClock>=race.go-.45)
    if canDrive and not race.finished and os.clock()-lastSend>=.030 then
        lastSend=os.clock()
        local t,s,d,b=input()
        drive:FireServer(t,s,d,b)
    end
end)

