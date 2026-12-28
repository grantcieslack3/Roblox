-- Apply the pose after the Animator and remove it before the next animation pass.
local prompts=game:GetService("ProximityPromptService")
local run=game:GetService("RunService")
local player=game.Players.LocalPlayer
local A=CFrame.Angles
local current
local function restore(m)
    for _,entry in ipairs(m.joints) do
        local joint=entry.joint
        if entry.original and joint.Parent then joint.Transform=entry.original end
        entry.original=nil
    end
end
local function stop(q)
    if not current or (q and current.prompt~=q) then return end
    local m=current
    current=nil
    restore(m)
    if m.grip and m.grip.Parent then m.grip.C0=m.rest end
end

local function chips(blade)
    local a=Instance.new("Attachment",blade)
    a.Position=Vector3.new(0,-.55,0)
    local e=Instance.new("ParticleEmitter",a)
    e.Rate=0
    e.Texture="rbxasset://textures/particles/smoke_main.dds"
    e.Color=ColorSequence.new(Color3.fromRGB(209,152,88),Color3.fromRGB(95,75,58))
    e.Size=NumberSequence.new(.35,1.5)
    e.Transparency=NumberSequence.new(.23,1)
    e.Speed=NumberRange.new(4,9)
    e.Acceleration=Vector3.new(0,-16,0)
    e.SpreadAngle=Vector2.new(65,65)
    e.Lifetime=NumberRange.new(.2,.48)
    e:Emit(13)
    game:GetService("Debris"):AddItem(a,.6)
end

local names={RightShoulder="arm",["Right Shoulder"]="arm",RightElbow="elbow",
    RightWrist="wrist",Waist="body",RootJoint="body",LeftShoulder="brace",["Left Shoulder"]="brace"}
local function start(q,who)
    if q.Name~="SalvageDig" or (who and who~=player) or not q.Parent then return end
    if current and current.prompt==q then return end
    stop()
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local m={root=root,prompt=q,start=os.clock(),joints={},last=-1}
    for _,joint in ipairs(char:GetDescendants()) do
        local role=names[joint.Name]
        if role and (joint:IsA("Motor6D") or joint.ClassName=="AnimationConstraint") then
            local basis
            if joint:IsA("Motor6D") then basis=joint.C0.Rotation
            elseif joint.Attachment0 then basis=joint.Attachment0.CFrame.Rotation end
            if basis then table.insert(m.joints,{joint=joint,role=role,basis=basis}) end
        end
    end
    current=m
end

prompts.PromptButtonHoldBegan:Connect(start)
prompts.PromptButtonHoldEnded:Connect(stop)
prompts.PromptHidden:Connect(stop)
prompts.PromptTriggered:Connect(stop)
player.CharacterRemoving:Connect(function()stop()end)
run.PreAnimation:Connect(function()
    if current then restore(current) end
end)

local function ease(t)
    t=math.clamp(t,0,1)
    return t*t*(3-2*t)
end
run.PreSimulation:Connect(function()
    local m=current
    if not m then return end
    local q=m.prompt
    local elapsed=os.clock()-m.start
    if not m.root.Parent or not q.Parent or not q.Enabled or elapsed>=q.HoldDuration+.08 then stop();return end
    if not m.grip then
        local room=q.Parent.Parent
        local shaft=room and room:FindFirstChild("Shovel shaft")
        local grip=shaft and shaft:FindFirstChild("DigGrip")
        if grip then
            m.grip,m.rest=grip,grip.C0
            m.blade=room:FindFirstChild("Blade")
        end
    end
    local beat=elapsed%1
    local weight=ease(elapsed/.13)*ease((q.HoldDuration-elapsed)/.12)
    -- Lift, drive the blade down, pull back, then toss the dirt to the side.
    local lift=ease(beat/.30)-ease((beat-.30)/.23)
    local scoop=ease((beat-.55)/.24)-ease((beat-.79)/.21)
    local dip=ease((beat-.30)/.22)-ease((beat-.54)/.25)
    if m.grip and m.grip.Parent then
        m.grip.C0=m.rest*A((.08+.50*lift-.28*dip+.33*scoop)*weight,-.42*scoop*weight,.12*lift*weight)
    end
    for _,entry in ipairs(m.joints) do
        local j=entry.joint
        if not j.Parent then continue end
        local pose
        if entry.role=="arm" then pose=A(.80+.69*lift-.25*dip+.52*scoop,-.4*scoop,.09)
        elseif entry.role=="elbow" then pose=A(.12+.46*lift+.38*scoop,0,0)
        elseif entry.role=="wrist" then pose=A(-.18*lift,0,.15*scoop)
        elseif entry.role=="brace" then pose=A(.34+.39*dip,.06,-.28)
        else pose=A(-.08-.4*dip,.23*(scoop-lift),-.08*dip) end
        entry.original=j.Transform
        local basis=entry.basis
        j.Transform=entry.original:Lerp(basis:Inverse()*pose*basis,weight)
    end
    if beat>=.51 and m.last~=math.floor(elapsed) and m.blade and m.blade.Parent then
        m.last=math.floor(elapsed)
        chips(m.blade)
    end
end)
return {}
