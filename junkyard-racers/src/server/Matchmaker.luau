local PhysicsService=game:GetService("PhysicsService")
local Config=require(game.ReplicatedStorage.Junkyard.Config)

local Bays={}
Bays.__index=Bays

function Bays.new(markers)
    local bays=setmetatable({slots={},byPlayer={},blocked={},characters={}},Bays)
    for _,zone in ipairs(markers:GetChildren()) do
        local index=tonumber(zone.Name)
        if not index then continue end
        local sign=zone.Status.Face.Title
        local riders="BayRiders"..index
        local gate="BayGate"..index
        for _,group in ipairs({riders,gate}) do
            if not PhysicsService:IsCollisionGroupRegistered(group) then PhysicsService:RegisterCollisionGroup(group) end
        end
        zone.Barrier.CollisionGroup=gate
        local bay={index=index,zone=zone,sign=sign,members={},riders=riders,gate=gate,track=Config.TrackOrder[(index-1)%#Config.TrackOrder+1]}
        bays.slots[index]=bay
        bays:UpdateSign(bay)
    end
    for _,bay in ipairs(bays.slots) do
        for _,group in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do
            PhysicsService:CollisionGroupSetCollidable(bay.gate,group.name,group.name==bay.riders)
        end
    end
    return bays
end

function Bays:UpdateSign(bay)
    local count=#bay.members
    bay.sign.Text=count==0 and "STEP INSIDE" or ("%d / %d  •  JOIN IN"):format(count,Config.MaxDrivers)
    if count==Config.MaxDrivers then bay.sign.Text="FULL" end
    bay.sign.TextColor3=count==0 and Color3.fromRGB(255,214,129) or Color3.fromRGB(134,251,190)
end

function Bays:Hold(player,bay)
    local character=player.Character
    if not character then return end
    local previous={}
    local function assign(part)
        if part:IsA("BasePart") and previous[part]==nil then
            previous[part]=part.CollisionGroup
            part.CollisionGroup=bay.riders
        end
    end
    local connection=character.DescendantAdded:Connect(assign)
    for _,part in ipairs(character:GetDescendants()) do assign(part) end
    self.characters[player]={previous=previous,connection=connection}
end

function Bays:Remove(player)
    local bay=self.byPlayer[player]
    if not bay then return false end
    self.byPlayer[player]=nil
    local held=self.characters[player]
    if held then
        held.connection:Disconnect()
        for part,group in pairs(held.previous) do
            if part.Parent and part.CollisionGroup==bay.riders then part.CollisionGroup=group end
        end
        self.characters[player]=nil
    end
    table.remove(bay.members,table.find(bay.members,player))
    self:UpdateSign(bay)
    return true
end

function Bays:At(position)
    if not position then return nil end
    for _,bay in ipairs(self.slots) do
        local zone=bay.zone
        local offset=zone.CFrame:PointToObjectSpace(position)
        if math.abs(offset.X)<=zone.Size.X*.5 and math.abs(offset.Z)<=zone.Size.Z*.5 and math.abs(offset.Y)<7 then
            return bay
        end
    end
    return nil
end

function Bays:Update(player,position,canEnter)
    if not canEnter or not position or self.byPlayer[player] then return false end
    local destination=self:At(position)
    if not destination then
        self.blocked[player]=nil
        return false
    end
    if self.blocked[player]==destination then return false end
    if #destination.members>=Config.MaxDrivers then
        self.blocked[player]=destination
        return false,true
    end
    self.byPlayer[player]=destination
    table.insert(destination.members,player)
    self:Hold(player,destination)
    self:UpdateSign(destination)
    return true
end

function Bays:Leave(player)
    local bay=self.byPlayer[player]
    if not bay then return false end
    self.blocked[player]=bay
    return self:Remove(player)
end

function Bays:Drivers(player,isReady)
    local bay=self.byPlayer[player]
    if not bay or bay.members[1]~=player then return nil end
    local drivers={}
    for _,member in ipairs(bay.members) do
        if isReady(member) then table.insert(drivers,member) end
    end
    if drivers[1]~=player then return nil end
    return drivers,bay.track
end

function Bays:Snapshot(player)
    local bay=self.byPlayer[player]
    if not bay then return nil end
    local members={}
    for i,member in ipairs(bay.members) do
        members[i]={name=member.DisplayName,host=i==1}
    end
    return {index=bay.index,track=bay.track,host=bay.members[1]==player,members=members}
end

return Bays

