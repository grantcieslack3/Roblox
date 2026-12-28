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
        goldCoins=number(value.goldCoins,0,100000000),
        scrap=number(value.scrap,Config.StartingScrap,100000000),
        tickets=number(value.tickets,Config.StartingTickets,100000),
        salvageKeys=number(value.salvageKeys,0,100000),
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
            if (item.gold or not item.pass) and owned[item.id]==true then writable.owned[item.id]=true end
        end
        writable.owned[Config.Starter[slot]]=true
        local chosen=type(value.equipped)=="table" and value.equipped[slot] or nil
        local def=type(chosen)=="string" and Config.ById[chosen] or nil
        writable.equipped[slot]=def and def.slot==slot and (writable.owned[chosen] or def.pass or def.premium) and chosen or Config.Starter[slot]
    end
    if type(value.bests)=="table" then
        for _,id in ipairs(Config.TrackOrder) do
            local ms=number(value.bests[id],0,1800000)
            if ms>=3000 then writable.bests[id]=ms end
        end
    end
    writable.upgrades={}
    writable.collection={RoadGrip=1}
    writable.mounts={}
    writable.jobs={}
    for key in pairs(Config.Goods) do
        if type(value.upgrades)=="table" and value.upgrades[key]==true then writable.upgrades[key]=true end
    end
    for _,id in ipairs(Config.Salvage) do
        local level=number(type(value.collection)=="table" and value.collection[id],0,7)
        if level>0 then writable.collection[id]=level end
    end
    for _,id in ipairs(type(value.mounts)=="table" and value.mounts or {"RoadGrip"}) do
        if writable.collection[id] and not table.find(writable.mounts,id) and #writable.mounts<3 then table.insert(writable.mounts,id) end
    end
    for _,k in {"day","week","dig","race","salvage","wins"} do
        writable.jobs[k]=number(type(value.jobs)=="table" and value.jobs[k],0,10000000)
    end
    writable.stage=number(value.stage,0,#Config.Rivals)
    writable.dug=number(value.dug,0,100000000)
    writable.dim=value.dim==true
    writable.trained=value.trained==true
    if type(value.saved)=="table" then
        writable.saved={}
        for _,slot in ipairs(Config.Slots) do
            local id=value.saved[slot]
            writable.saved[slot]=Config.ById[id] and Config.ById[id].slot==slot and id or Config.Starter[slot]
        end
    end
    return writable
end
Profiles.Clean=clean

local function goldData(value)
    value=type(value)=="table" and value or {}
    return {
        keys=number(value.keys,0,1000000),
        receipts=type(value.receipts)=="table" and table.clone(value.receipts) or {},
        owned=type(value.owned)=="table" and table.clone(value.owned) or {},
    }
end

function Profiles.Open(userId)
    if not store then return {data=clean(),gold=goldData(),testing=true} end
    local key="Racer_"..userId
    for attempt=1,5 do
        local ok,record=pcall(function()
            return store:UpdateAsync(key,function(current)
                current=type(current)=="table" and current or {}
                if current.session and current.session~=lock and (current.expires or 0)>os.time() then return nil end
                return {data=clean(current.data),gold=current.gold,session=lock,expires=os.time()+LEASE}
            end)
        end)
        if ok and record and record.session==lock then
            return {data=clean(record.data),gold=goldData(record.gold),key=key,available=true}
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
            return {data=copy,gold=current.gold,session=release and "" or lock,expires=release and 0 or os.time()+LEASE}
        end)
    end)
    profile.available=ok and result~=nil
    if profile.available and release then profile.released=true end
    profile.writing=false
    return profile.available
end

local function updateGold(profile,transform)
    if profile.testing then return transform(profile.gold) end
    while profile.writing do task.wait(.08) end
    if profile.closing or profile.released then return false end
    profile.writing=true
    local changed
    local ok,result=pcall(function()
        return store:UpdateAsync(profile.key,function(current)
            if type(current)~="table" or current.session~=lock then return nil end
            local gold=goldData(current.gold)
            changed=transform(gold)
            current.gold=gold
            current.expires=os.time()+LEASE
            return current
        end)
    end)
    if ok and result then profile.gold=goldData(result.gold) end
    profile.writing=false
    return ok and result~=nil and changed==true
end

function Profiles.GrantGoldKey(profile,purchaseId)
    if type(purchaseId)~="string" or purchaseId=="" then return false end
    return updateGold(profile,function(gold)
        if gold.receipts[purchaseId] then return true end
        gold.receipts[purchaseId]=true
        gold.keys+=1
        return true
    end)
end

function Profiles.RedeemGoldKey(profile,id)
    if not table.find(Config.GoldCrate,id) then return false end
    return updateGold(profile,function(gold)
        if gold.keys<1 or gold.owned[id] then return false end
        gold.keys-=1
        gold.owned[id]=true
        return true
    end)
end

return Profiles

