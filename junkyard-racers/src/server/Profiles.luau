local DataStoreService=game:GetService("DataStoreService")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local Config=require(game.ReplicatedStorage.Junkyard.Config)

local Profiles={}
Profiles.Live=game.GameId~=0 and not RunService:IsStudio()
local store=Profiles.Live and DataStoreService:GetDataStore("JunkyardProfiles_v1") or nil
local lock=game.JobId~="" and game.JobId or HttpService:GenerateGUID(false)
local LEASE=125

local function number(value,default,maximum)
    if type(value)~="number" or value~=value or value==math.huge or value==-math.huge then return default end
    return math.clamp(math.floor(value),0,maximum)
end

local function clean(value)
    value=type(value)=="table" and value or {}
    local writable={
        scrap=number(value.scrap,Config.StartingScrap,100000000),
        tickets=number(value.tickets,Config.StartingTickets,100000),
        races=number(value.races,0,1000000),
        wins=number(value.wins,0,1000000),
        crates=number(value.crates,0,1000000),
        equipped={},owned={},bests={},lastTrack="Dustbowl",
        assembled=value.assembled==true,
    }
    if type(value.lastTrack)=="string" and Config.Tracks[value.lastTrack] then writable.lastTrack=value.lastTrack end
    for _,slot in ipairs(Config.Slots) do
        local owned=type(value.owned)=="table" and value.owned or {}
        for _,item in ipairs(Config.Parts[slot]) do
            if not item.pass and owned[item.id]==true then writable.owned[item.id]=true end
        end
        writable.owned[Config.Starter[slot]]=true
        local chosen=type(value.equipped)=="table" and value.equipped[slot] or nil
        local def=type(chosen)=="string" and Config.ById[chosen] or nil
        writable.equipped[slot]=def and def.slot==slot and (writable.owned[chosen] or def.pass) and chosen or Config.Starter[slot]
    end
    if type(value.bests)=="table" then
        for _,id in ipairs(Config.TrackOrder) do
            local ms=number(value.bests[id],0,1800000)
            if ms>=3000 then writable.bests[id]=ms end
        end
    end
    return writable
end
Profiles.Clean=clean

function Profiles.Open(userId)
    if not store then return {data=clean(),testing=true} end
    local key="Racer_"..userId
    for attempt=1,5 do
        local ok,record=pcall(function()
            return store:UpdateAsync(key,function(current)
                current=type(current)=="table" and current or {}
                if current.session and current.session~=lock and (current.expires or 0)>os.time() then return nil end
                return {data=clean(current.data),session=lock,expires=os.time()+LEASE}
            end)
        end)
        if ok and record and record.session==lock then
            return {data=clean(record.data),key=key,available=true}
        end
        if attempt<5 then task.wait(1.2*attempt) end
    end
    return nil
end

function Profiles.Save(profile,release)
    if profile.testing then return true end
    if profile.released then return release==true end
    while profile.writing do task.wait(.08) end
    if profile.released then return release==true end
    if profile.closing and not release then return false end
    profile.writing=true
    local copy=clean(profile.data)
    local ok,result=pcall(function()
        return store:UpdateAsync(profile.key,function(current)
            if type(current)~="table" or current.session~=lock then return nil end
            return {data=copy,session=release and "" or lock,expires=release and 0 or os.time()+LEASE}
        end)
    end)
    profile.available=ok and result~=nil
    if profile.available and release then profile.released=true end
    profile.writing=false
    return profile.available
end

return Profiles
