from pathlib import Path
def read(n):return Path("src/"+n+".luau").read_text()
def part(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
main=read('server/Main')
race=read('server/Race')
test='''
local Color3={fromRGB=function() return {} end}
local Vector3={}
local mt={}
function Vector3.new(x,y,z) return setmetatable({X=x,Y=y,Z=z},mt) end
Vector3.zero=Vector3.new(0,0,0)
function mt.__add(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function mt.__sub(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function mt.__mul(a,b) return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
function mt.Dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
function mt.Lerp(a,b,t) return a+(b-a)*t end
function mt.__index(a,k)
 if k=="Magnitude" then return math.sqrt(a:Dot(a)) elseif k=="Unit" then return a*(1/a.Magnitude) end
 return mt[k]
end
'''
for key,path in [('Data','shared/TracksData'),('Config','shared/Config'),('Track','shared/Track'),('Handling','shared/Handling')]:
 code=read(path).replace('require(script.Parent.TracksData)','Data')
 test+='local '+key+'=(function()\n'+'\n'.join(l for l in code.splitlines() if 'require(' not in l)+'\nend)()\n'
test+=part(read('server/Profiles'),'local function number','Profiles.Clean')+part(main,'local function benefits','local function effective')+part(main,'local function buyPart','local function equip')+'''
local d=clean({})
local driver={profile={data=d},entitled={}}
assert(d.goldCoins==0)
buyPart(driver,"Frame","TowDog")
assert(not d.owned.TowDog)
d.goldCoins=360
for _,id in {"TowDog","Furnace"} do
 buyPart(driver,"Frame",id)
 buyPart(driver,"Frame",id)
 assert(clean(d).owned[id] and clean(d).equipped.Frame==id)
end
assert(d.goldCoins==0)
assert(benefits(driver).Fleet)
assert(not benefits(driver).Steel)
d.upgrades.Auger=true
assert(benefits(driver).Steel)
local log={}
for _,id in Config.TrackOrder do
 local route=Track.Get(id)
 for _,frame in {"Lunchbox","TowDog","Furnace"} do
 local kit=table.clone(Config.Starter)
 kit.Frame=frame
 local base=Config.Tune(kit)
 kit.finds={}
 for _,mod in Config.Tracks.Hunt.mods do kit.finds[mod.id]=true end
 for k,v in Config.Tune(kit) do assert(v>base[k]) end
 if frame=="Lunchbox" then kit.finds=nil end
 local car=Handling.Spawn(route,kit,1)
 for i=1,12600 do
 Handling.Step(car,route,Handling.AI(car,route,.82,0),1/60)
 if Handling.Finished(car,route) then break end
 end
 assert(Handling.Finished(car,route),id..frame)
 table.insert(log,id..frame.." "..car.checkpoint.."/"..route.data.splits*route.data.laps.." "..tostring(Handling.Finished(car,route)))
 end
end
local Players={}
local workspace={GetServerTimeNow=function()return 123 end}
local delayed
local task={spawn=function(f) f() end,wait=function()end,delay=function(t,f) delayed=f end}
local Enum={HumanoidStateType={}}
local CFrame={lookAt=function(p)return p end}
local noop=function()end
local h={Health=100,SetStateEnabled=noop,ChangeState=noop}
local root={Parent=true,CanSetNetworkOwnership=function()return false end}
local char={FindFirstChildOfClass=function()return h end,FindFirstChild=function()return root end,PivotTo=function(_,p)root.Position=p end}
local player={Parent=Players,Character=char,SetAttribute=noop}
local Race={}
Handling.Frame=noop
local function clock()return 123 end
'''+part(race,'local function rootOf','local function titleplate')+part(race,'local function disableSeat','function Race:Start')+part(race,'function Race:Return(record','function Race:StepHunt')+'''
local returned=0
local arrived,result
local sim=setmetatable({byPlayer={},returning={},sessions={},callback={sync=noop,cue=noop,award=function()return {}end,lobby=function(_,r,ok) returned+=1;arrived=ok;result=r end}},{__index=Race})
local function setup()
 local session={key="Dustbowl",route=Track.Get("Dustbowl"),started=0,id=1,playerCount=1,folder={Destroy=noop}}
 local record={player=player,session=session,modCount=0,car=Handling.Spawn(session.route,Config.Starter,1),model={Parent=true,Destroy=noop,SetAttribute=noop,PrimaryPart={SetAttribute=noop,Exhaust={BoostSparks={}},DirtDust={}}}}
 session.racers={record}
 sim.byPlayer[player]=record
 sim.sessions[1]=session
 return record
end
sim:Finish(setup(),102)
delayed()
assert(returned==1 and arrived and result.finished and not sim.byPlayer[player] and not sim.returning[player])
sim:Review(setup().session)
assert(returned==2 and arrived and result.state=="Results")
setup()
sim:Exit(player)
assert(returned==3 and arrived and result==nil)
player.Character=nil
player.LoadCharacterAsync=function() player.Character=char end
sim:ReturnToYard(player)
assert(returned==4 and arrived)
task.spawn=function()end
sim:ReturnToYard(player)
delayed()
assert(returned==5 and not arrived and not sim.returning[player])
return table.concat(log,"; ")
'''
test=test.replace('return table.concat(log,"; ")','''
task.spawn=function(f)f()end
local Kart={Replace=noop}
local Random={new=function()return {NextInteger=function(_,a,b)return math.random(a,b) end,NextNumber=function(_,a,b)return a+(b-a)*math.random() end} end}
'''+part(race,'function Race:StepHunt','function Race:OnHeartbeat')+'''
sim.callback.huntAward=function(_,record)return {count=record.modCount}end
local broken=setup()
broken.model.Parent=nil
sim:Step(broken.session,1/60,15)
assert(arrived and returned==6 and not sim.byPlayer[player])
local route=Track.Get("Hunt")
for n=1,100 do
    local record=setup()
    local session=record.session
    session.hunt=true
    session.route=route
    record.mods={}
    record.loadout=table.clone(Config.Starter)
    record.loadout.finds={}
'''+part(race,'        local rng=Random.new()', '    local folder=Instance.new("Folder")').rsplit('    end',1)[0]+'''
    for i,mod in session.finds do
        assert(math.abs(mod.lane)<=9 and mod.distance>0 and mod.distance<route.length)
        for j=1,i-1 do assert(math.abs(Track.Delta(route,mod.distance,session.finds[j].distance))>70) end
        record.car.wrapped=mod.distance
        record.car.lateral=mod.lane
        if not sim:StepHunt(record,i) then sim:StepHunt(record,i) end
        assert(record.modCount==i)
    end
    assert(arrived and result.reward.count==8 and not sim.byPlayer[player])
end
return table.concat(log,"; "),"100 hunts passed"
''')
test=test[:test.rindex('return table.concat(log')]+'''
local Y={}
local Arena=(function()
'''+read("server/Arena").split('\n',1)[1]+'''
end)()
'''+part(read("server/Yard"),'function Y.progress','return Y')+part(main,'local function effective','local function reward')+'''
local active={[player]=driver}
local Yard=Y
'''+part(main,'local function reward','race=Race.new')+'''
driver.profile.gold={owned={}}
assert(#d.mounts==1 and Config.Capacity(d)==1)
d.mounts={"RoadGrip","Rattle","StreetRod"}
d.collection={RoadGrip=1,Rattle=2,StreetRod=7}
assert(not effective(driver).mounts.Rattle)
d.upgrades.Slot2=true
assert(effective(driver).mounts.Rattle==2 and not effective(driver).mounts.StreetRod)
driver.entitled.Slot3=true
assert(effective(driver).mounts.StreetRod==7)
assert(clean(d).collection.StreetRod==7 and #clean(d).mounts==3)
local counts={0,0,0,0,0,0,0}
for n=1,1000 do counts[Config.Roll(n)]+=1 end
assert(table.concat(counts,",")=="440,260,160,85,40,13,2")
for i=1,46 do Y.progress(d,"dig") end
assert(d.goldCoins==200)
for i=1,6 do Y.progress(d,"race");Y.progress(d,"win") end
assert(d.goldCoins==435)
d.jobs.day-=1
Y.progress(d)
assert(d.jobs.dig==0 and d.jobs.salvage==46)
for i,rival in Config.Rivals do
 local route=Track.Get(rival[3])
 local kit={Frame=rival[4],Engine=i>2 and "Overdrive" or "Salvaged",Tires="MudLugs"}
 local car=Handling.Spawn(route,kit,2)
 for n=1,12600 do
    Handling.Step(car,route,Handling.AI(car,route,rival[6],0),1/60)
    if Handling.Finished(car,route) then
        table.insert(log,rival[1].." "..math.floor(n/60).."s")
        break
    end
 end
 assert(Handling.Finished(car,route),rival[1])
 local fake={session={key=rival[3],stage=i},splits={},bonus=0}
 assert(reward(player,fake,2,true).gold==15 and d.stage==i-1)
 assert(reward(player,fake,1,true).gold==15+rival[7] and d.stage==i)
 assert(reward(player,fake,1,true).gold==15)
end
local arena={mode="Drag",racers={},bump=noop}
for i=1,4 do
 local rec={player=i==1 and player or nil,car=Handling.Spawn(route,Config.Starter,i),session=arena}
 Arena.place(rec,i)
 arena.racers[i]=rec
end
for i=1,2 do
 local rec=arena.racers[i]
 for n=1,1200 do
    if Arena.step(rec,{throttle=1,boost=n>30},1/60,n/60) then break end
 end
 assert(rec.car.s>=600 and rec.car.pos.Z<=1340)
end
arena.mode="Derby"
for i,rec in arena.racers do Arena.place(rec,i) end
for n=1,900 do
 for _,rec in arena.racers do
    Arena.step(rec,{throttle=1,boost=false,steer=0},1/60,n/60)
    assert(math.abs(rec.car.pos.X)<=62 and math.abs(rec.car.pos.Z-1740)<=62)
 end
end
assert(arena.racers[1].hp<100)
return table.concat(log,"; "),"100 sprints, salvage, mounts, challenges, ladder, drag and derby OK"
'''
test=test[:test.rindex('return table.concat(log')]+'''
local function simulateDig()
 local digTime=0
 local workspace={GetServerTimeNow=function()return digTime end}
 local prompts,readouts={},{}
 local function prompt(p,title,action,fn)
    local q={hit=fn}
    q.PromptButtonHoldBegan={Connect=function(_,callback)q.start=callback end}
    table.insert(prompts,q)
    return q
 end
 local function board(p,title,desc)
    if string.sub(title,1,4)=="PILE" then table.insert(readouts,desc) end
    return {Parent={}}
 end
 local F=function()return 1 end
 local A=F
 local V=F
 local Enum={PartType={}}
 local Instance={new=function()return {}end}
 local ColorSequence={new=noop}
 local Kart={Make=function()return {PivotTo=noop}end}
 Kart.Picture=Kart.Make
 local function room(driver)
    driver.room={origin=1}
    return function()return {CFrame=1}end,driver.room
 end
 local move=noop
 local user={}
 local messages={}
 local function send(p,msg)table.insert(messages,msg)end
'''+part(read("server/Yard"),'function Y.dig','function Y.progress')+'''
 local digger={profile={data=clean({})}}
 local data=digger.profile.data
 for n=1,30 do
    prompts,readouts,messages={},{},{}
    local equipment={Detector=n%2==0,Steel=n%3==1,Auger=n%3==2}
    local initialGold,initialScrap=data.goldCoins,data.scrap
    Y.dig(user,digger,{},equipment,send)
    assert(#prompts==12)
    for i,q in prompts do
        local expected=equipment.Auger and 1 or equipment.Steel and 2 or 3
        assert(q.HoldDuration==expected)
        q.start(user)
        q.hit(user)
        assert(#messages==i-1)
        digTime+=expected
        q.hit({})
        assert(#messages==i-1)
        q.hit(user)
        q.hit(user)
        assert(#messages==i)
        if equipment.Detector then
            if readouts[i]=="EMPTY" then assert(messages[i]=="Empty pile")
            else assert(string.find(messages[i],readouts[i],1,true)==1) end
        else assert(readouts[i]=="HOLD TO DIG") end
    end
    assert(digger.room.left==0)
    local haul=digger.room.haul
    assert(haul.gold==data.goldCoins-initialGold and haul.scrap==data.scrap-initialScrap)
    local found=0
    for _,msg in messages do if msg~="Empty pile" then found+=1 end end
    assert(haul.found==found and haul.better<=found)
 end
 assert(data.dug==360)
end
simulateDig()
return table.concat(log,"; "),"100 sprints, 360 digs, detector, shovels, mounts, challenges, ladder, drag and derby OK"
'''
Path('tests/spec.luau').write_text(test)
