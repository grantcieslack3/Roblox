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
test+=part(read('server/Profiles'),'local function number','Profiles.Clean')+part(main,'local function benefits','local function effective')+part(main,'local function buyPart','local function openCrate')+'''
local d=clean({})
local driver={profile={data=d},entitled={}}
assert(d.goldCoins==0)
driver.profile.gold={owned={}}
driver.entitled.TowDog=true
equip(driver,"Frame","TowDog")
assert(d.equipped.Frame=="TowDog")
driver.entitled.TowDog=nil
equip(driver,"Frame","Lunchbox")
equip(driver,"Frame","TowDog")
assert(d.equipped.Frame=="Lunchbox")
d.collection.Overdrive=2
assert(swapMount(d,{},{"RoadGrip","Overdrive"}))
assert(d.mounts[1]=="Overdrive" and d.collection.RoadGrip==1 and #d.mounts==1)
assert(not swapMount(d,{},{"Overdrive","Steam"}))
assert(not swapMount(d,{},{"Overdrive","Overdrive"}))
assert(swapMount(d,{},{"Overdrive","RoadGrip"}))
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
for _,id in Config.TrackOrder do
 local route=Track.Get(id)
 local cut=route.shortcut
 local driver=Handling.Spawn(route,Config.Starter,1)
 local start=cut.enter-3
 local unused
 driver.pos,unused,driver.hint=Track.At(route,start,0)
 driver.s,driver.wrapped=start,start
 driver.checkpoint=math.floor(start/route.checkDistance)
 local accepted=false
 local previous=driver.pos
 for i=0,200 do
    local pos,dir=Track.At(cut,i/201*cut.length,0)
    local delta=Track.Flat(pos-previous)
    driver.yaw=Track.Angle(dir)
    driver.speed=delta.Magnitude*60
    driver.vel=delta*60
    Handling.Step(driver,route,{throttle=1},1/60)
    accepted=accepted or driver.shortcut
    previous=driver.pos
 end
 assert(accepted and math.abs(driver.s-cut.exit)<2 and driver.checkpoint==math.floor(cut.exit/route.checkDistance),id)
end
local log={}
assert(Config.NextCircuit({races=0,lastTrack="Dustbowl"})=="Dustbowl")
for i,key in Config.TrackOrder do
 assert(Config.NextCircuit({races=1,lastTrack=key})==Config.TrackOrder[i%#Config.TrackOrder+1])
end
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
d.jobs.race,d.jobs.wins=1,4
local goldBefore=d.goldCoins
local paid=reward(player,{session={key="Neon"},splits={},bonus=0},1,true)
assert(paid.jobGold==235 and paid.gold==15 and d.goldCoins==goldBefore+250)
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
local botDuel=false
for n=1,900 do
 for _,rec in arena.racers do
    if rec.hp<=0 then rec.dropped=true;continue end
    Arena.step(rec,{throttle=1,boost=false,steer=0},1/60,n/60)
    if rec.target and not rec.target.player then botDuel=true end
    assert(math.abs(rec.car.pos.X)<=62 and math.abs(rec.car.pos.Z-1740)<=62)
 end
end
assert(botDuel and arena.racers[1].hp<100)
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
 local CFrame={identity=1}
 local grip
 local Instance={new=function(class)
    if class=="Motor6D" then grip={};return grip end
    return {}
 end}
 local ColorSequence={new=noop}
 local Hollow=(function()
 local Color3={fromRGB=F}
 local CFrame={Angles=A}
 local Tween={Create=function() return {Play=noop,Cancel=noop}end}
 local TweenInfo={new=F}
 local Vector3={new=F}
 Enum.EasingStyle={}
 Enum.EasingDirection={}
'''+read('server/Hollow').split('\n',1)[1]+'''
 end)()
 local Kart={Make=function()return {PivotTo=noop,ScaleTo=noop}end}
 Kart.Picture=Kart.Make
 local function room(driver)
    driver.room={origin=1}
    local points={}
    return function(name,x,y,z)
       if string.match(name,"^Scrap %d") then
           assert(math.abs(x)<=36 and z>=-41 and z<=35)
           assert(y==(z< -26 and 5 or 1))
           for _,pt in points do assert(math.abs(x-pt[1])>=9 or math.abs(z-pt[2])>=8) end
           table.insert(points,{x,z})
       end
       return {CFrame=1,Destroy=noop,Destroying={Once=noop}}
    end,driver.room
 end
 local move=noop
 local user={Character={FindFirstChild=function(_,name)return {Name=name,CFrame=1}end}}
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
    assert(#prompts==12 and grip.Name=="DigGrip" and grip.Part1.Massless)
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
    for _,spot in digger.room.piles do assert(spot[3]) end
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
# Exercise client hold, cancellation and prompt cleanup without a Studio renderer.
motion="""
local now,emits=0,0
local os={clock=function()return now end}
local function signal()
 return {Connect=function(self,f) self.fire=f end}
end
local prompts={PromptButtonHoldBegan=signal(),PromptButtonHoldEnded=signal(),PromptHidden=signal(),PromptTriggered=signal()}
local run={PreSimulation=signal(),PreAnimation=signal()}
local player={CharacterRemoving=signal()}
local game={Players={LocalPlayer=player},GetService=function(self,n)
 if n=="Debris" then return {AddItem=function()end} end
 return n=="RunService" and run or prompts
end}
local frame={}
frame.__index=frame
local function cf(t) return setmetatable({x=t},frame) end
function frame:Inverse()return cf(-self.x)end
function frame.__mul(a,b)return cf(a.x+b.x)end
function frame:Lerp(b,t)return cf(self.x+t*(b.x-self.x))end
local CFrame={Angles=cf}
local Instance={new=function()return {Emit=function(_,n)emits+=n end}end}
local Vector3={new=cf}
local Vector2,ColorSequence,NumberSequence,NumberRange=Vector3,Vector3,Vector3,Vector3
local Color3={fromRGB=cf}
local function init()
""" + read("client/DigMotion") + """
end
init()
for rig,name in {"Right Shoulder","RightShoulder","RightShoulder"} do
 local base={Rotation=cf(0)}
 local neutral,rest=cf(0),cf(.66)
 local joint={Parent=true,Name=name,C0=base,Transform=neutral,IsA=function()return rig<3 end,
    ClassName="AnimationConstraint",Attachment0={CFrame=base}}
 local grip={Parent=true,C0=rest}
 local shaft={FindFirstChild=function(_,id)assert(id=="DigGrip");return grip end}
 local room={FindFirstChild=function(_,id)return id=="Shovel shaft" and shaft or {Parent=true} end}
 player.Character={FindFirstChild=function()return {Parent=true}end,GetDescendants=function()return {joint}end}
 local q={Name="SalvageDig",Parent={Parent=room},HoldDuration=rig,Enabled=true}
 for _,event in {prompts.PromptButtonHoldEnded,prompts.PromptHidden,prompts.PromptTriggered,player.CharacterRemoving} do
    local before=emits
    prompts.PromptButtonHoldBegan.fire(q,player)
    now+=.27
    run.PreSimulation.fire()
    assert(joint.Transform.x>1 and grip.C0.x>rest.x)
    run.PreAnimation.fire()
    assert(joint.Transform==neutral)
    now+=.29
    run.PreSimulation.fire()
    assert(joint.Transform.x<.65 and grip.C0.x<rest.x and emits==before+13)
    now+=.07
    run.PreAnimation.fire()
    run.PreSimulation.fire()
    assert(emits==before+13)
    event.fire(q)
    assert(joint.Transform==neutral and grip.C0==rest)
 end
end
return "R6/R15 lift, impact, cancel and pose reset OK"
"""
Path('tests/motion_spec.luau').write_text(motion)
trail=test[:test.index("local Data=")]+"""
local V=Vector3.new
local Enum={Material={Neon=1}}
local workspace={CurrentCamera={CFrame={Position=V(0,25,40)}}}
local objects={}
local function frame(p)
 return setmetatable({Position=p},{__mul=function(a,b)return frame(a.Position+b.Position)end})
end
local CFrame={lookAt=frame,Angles=function()return frame(Vector3.zero)end,new=function(...)return frame(V(...))end}
local Instance={new=function(class,parent)
 local p={Parent=parent,Destroy=function(t)t.dead=true end}
 table.insert(objects,p)
 return p
end}
local Trail=(function()
"""+read("client/Trail")+"""
end)()
for _,side in {-1,1} do
 local path=Trail.route(V(side*2,0,20),{{0,-33}})
 assert(#path==4 and path[2].X*side>0)
 for i=2,#path do
    for j=0,100 do
        local pt=path[i-1]:Lerp(path[i],j/100)
        assert(math.abs(pt.X)>=6 or math.abs(pt.Z)>=8.5)
    end
 end
end
assert(Trail.height(-14)==0 and Trail.height(-20)==2 and Trail.height(-26)==4)
local close=Trail.route(V(5,0,0),{{-11,0}})
assert(#close==4 and close[1].X>=6)
local piles={{-11,29},{11,29}}
local _,id=Trail.route(V(-1,0,29),piles,2)
assert(id==2)
_,id=Trail.route(V(-4,0,29),piles,2)
assert(id==1)
local data={room="Dig",digOrigin=V(0,0,0),piles=piles,left=2}
local root={Position=V(-10,3,45)}
Trail.dig(data,root,.9)
local first=objects[2].CFrame.Position
local total=#objects
assert(first.Z<45 and objects[total].CFrame.Position.X<0)
Trail.dig(data,root,1)
assert(objects[2].CFrame.Position.Z<first.Z)
root.Position=V(-7,3,42)
Trail.dig(data,root,1.2)
assert(objects[2].CFrame.Position.X>first.X+1)
piles[1][3]=true
Trail.dig(data,root,1.3)
assert(#objects==total and objects[total].CFrame.Position.X>0)
data.left=0
Trail.dig(data,root,1.4)
assert(objects[1].dead)
return "Trail movement, routing, ramp, retargeting and cleanup OK"
"""
Path('tests/trail_spec.luau').write_text(trail)
assert 'screen="Tour"' not in read('client/Client')
assert 'not profile.data.trained and "Tour"' not in main
assert main.count('Yard.dig(')==1 and 'Yard.dig(' in part(main,'elseif a=="Dig"','elseif a=="Mount"')

# Lightweight Roblox UI doubles exercise navigation and mode switches.
ui=test[:test.index('local d=clean({})')]+'''
local function noop()end
local function signal()return {Connect=function(self,fn)self.fire=fn end} end
local function dims(...)return {...}end
local Enum=setmetatable({},{__index=function(t,k)
 t[k]=setmetatable({},{__index=function(_,v)return v end})
 return t[k]
end})
local Vector2={new=function(x,y)return Vector3.new(x,y,0)end,zero=Vector3.zero}
local CFrame={new=dims,Angles=dims,lookAt=dims}
local UDim,UDim2={new=dims},{new=dims,fromOffset=dims,fromScale=dims}
local UserInputService={PreferredInput="Touch",GetPropertyChangedSignal=signal}
local Instance={}
local nodes={}
function Instance.new(class)
 local obj={AbsolutePosition=Vector2.zero,AbsoluteSize=Vector2.new(640,310),Activated=signal(),GetPropertyChangedSignal=signal,
    Destroy=noop,ClearAllChildren=noop,GetChildren=function()return {}end,Visible=true}
 table.insert(nodes,obj)
 return setmetatable(obj,{__newindex=function(t,k,v)
   rawset(t,k,v)
   if k=="Parent" and v and t.Name then rawset(v,t.Name,t) end
 end})
end
local calls={}
local task={delay=noop,spawn=function(f)table.insert(calls,f)end}
local game={GetService=function(_,service)
 assert(service=="MarketplaceService")
 return {GetProductInfoAsync=function(_,id)
    assert(id==1001)
    return {IsForSale=true,PriceInRobux=499}
 end}
end}
local Kart={Picture=noop,Make=function()return {PivotTo=noop}end}
local player={WaitForChild=function()return {}end}
local UI=(function()
'''+read('client/Interface')[read('client/Interface').index('local UI={}'):]+'''
end)()
local events={}
local ui=UI.new(player,function(a,b)table.insert(events,{a,b})end,noop)
local data=clean({})
data.status="Ready"
data.passes={}
data.equipped=table.clone(Config.Starter)
ui:Apply(data)
ui:Frame(0)
assert(#events==0 and ui.nav.Visible)
for i,page in {[2]="Parts",[3]="Mack",[4]="Events",[5]="Jobs",[6]="Tour"} do
 ui.navButtons[i].button.Activated.fire()
 assert(ui.page==page and not ui.nav.Visible)
 ui:Close()
end
assert(#events==0)
for _,pair in {{"QUICK RACE","Quick"},{"START DIGGING","Dig"},{"SCRAP SPRINT","Sprint"}} do
 ui:Show(pair[2]=="Dig" and "Parts" or "Events")
 for i=#nodes,1,-1 do
    local b=nodes[i]
    if b.Name=="Open" and string.sub(b.Text,1,#pair[1])==pair[1] then b.Activated.fire();break end
 end
 assert(events[#events][1]=="Yard" and events[#events][2]==pair[2])
end
for _,room in {"Dig","Garage"} do
 local d=table.clone(data)
 d.room,d.deadline,d.left=room,100,12
 ui:Apply(d)
 ui:Frame(1)
 assert(ui.navButtons[1].caption.Text=="LOBBY")
 assert(ui.navButtons[4].button.Visible==(room=="Garage"))
end
ui.navButtons[6].button.Activated.fire()
assert(ui.page=="Garage")
ui:Close()
for i,mode in {"Drag","Derby","Circuit"} do
 local d=table.clone(data)
 d.race={id=i,mode=mode,state="Running",distance=4,hp=75,name=mode,key="Dustbowl",speed=1,
    lap=1,laps=2,go=10,energy=2,place=1,total=4,drivers={},scrap=0}
 ui:Apply(d)
 ui:Frame(20)
 assert(ui.touch.Visible and not ui.nav.Visible)
 assert(ui.touchButtons.Drift.Visible==(i==3))
 assert(ui.touchButtons.Left.Visible==(i~=1))
 assert(ui.raceHud.ResetKart.Visible==(i==3))
end
local d=table.clone(data)
d.result={id=4,drivers={},finished=true,place=1,reward={finish=true,scrap=25,gold=15,tickets=2,jobGold=35}}
ui:Apply(d)
ui:Frame(21)
assert(ui.result.Visible and not ui.nav.Visible and string.find(ui.resultDetail.Text,"35 job Gold"))
ui.result.Next.Activated.fire()
assert(events[#events][1]=="View" and events[#events][2]=="Events")
ui:Apply(data,nil,"Events")
assert(ui.page=="Events" and not ui.result.Visible)
local buy={Text="35 GOLD"}
assert(not ui:Confirm(buy,buy.Text) and ui:Confirm(buy,"35 GOLD"))
local function find(name)
 for i=#nodes,1,-1 do if nodes[i].Name==name then return nodes[i] end end
 error("Missing "..name)
end
for _,size in {Vector2.new(320,570),Vector2.new(672,300),Vector2.new(960,640)} do
 ui.root.AbsoluteSize=size
 ui:Layout()
 ui:Show("ShowTowDog")
 assert(ui.slot=="Frame" and ui.pick==1 and ui.page=="Garage")
 ui:Show("ShowFurnace")
 assert(ui.slot=="Frame" and ui.pick==2)
 ui:Show("Rival3")
 assert(ui.page=="Events" and ui.rivalTab and ui.pick==3)
 assert(string.find(ui.heading.Text,"Nia"))
 find("Offer1").Activated.fire()
 assert(ui.pick==1)
 ui:Show("Mack")
 for i=1,4 do
    find("Section"..i).Activated.fire()
    assert(ui.shelf==i)
    find("Option2").Activated.fire()
 end
 ui:Show("Garage")
 for i,slot in Config.Slots do
    find("Section"..i).Activated.fire()
    assert(ui.slot==slot)
    find("Option2").Activated.fire()
    assert(ui.pick==2)
 end
 ui:Show("Parts")
 find("Page").Activated.fire()
 assert(ui.sheet==2 and ui.pick==5)
 ui:Close()
end
local initial=table.clone(data)
local payout=table.clone(initial)
payout.returning=true
payout.goldCoins+=24
payout.scrap+=125
payout.tickets+=3
ui:Apply(payout)
ui:AnimateWallet(1)
assert(not ui.wallet[1].token)
payout.returning=false
ui:Apply(payout)
ui:AnimateWallet(2)
assert(ui.wallet[1].token and ui.wallet[3].token)
ui:Apply(payout)
ui:AnimateWallet(2.8)
assert(ui.wallet[1].shown>initial.goldCoins and ui.wallet[1].shown<payout.goldCoins)
payout.goldCoins+=5
ui:Apply(payout)
ui:AnimateWallet(3)
ui:AnimateWallet(4.3)
assert(ui.wallet[1].shown==payout.goldCoins and ui.wallet[2].shown==payout.scrap and ui.wallet[3].shown==payout.tickets)
payout.scrap-=25
ui:Apply(payout)
assert(ui.wallet[2].shown==payout.scrap and not ui.wallet[2].token)
ui:Show("Tour")
find("Guide2").Activated.fire()
assert(events[#events][2]=="Tour")
ui.data.goldKeys,ui.data.goldProduct,ui.data.goldCoins=0,0,200
ui.shelf=1
ui:Show("Mack")
local button=find("Offer1")
local before=#events
assert(find("CostGold").Parent.Parent==button and find("CostScrap"))
button.Activated.fire()
assert(#events==before and not button.CostFace.Visible)
button.Activated.fire()
assert(#events==before+1 and events[#events][2]=="Gold")
ui:Show("Crates")
assert(find("CostKey") and find("CostTicket"))
find("GOLD").Activated.fire()
assert(find("BuyGoldKey"))
ui:Show("Shop")
assert(find("BuyFoundry"))
Config.Shop.Foundry.id=1001
ui.data.shop=true
ui:Show("Shop")
local price=find("Amount")
assert(price.Text=="VIEW" and find("CostRobux").Parent==price.Parent)
assert(#calls==1)
calls[1]()
assert(price.Text=="499")
find("BuyFoundry").Activated.fire()
assert(events[#events][1]=="BuyPass" and events[#events][2]=="Foundry")
return "Three viewport sizes, NPCs, shop, garage, race modes, payouts and spending OK"
'''
Path('tests/ui_spec.luau').write_text(ui)

# Drive the same pose sampler and rail contacts that run in the place.
client=read("client/Client")
road=test[:test.index("local d=clean({})")]+part(client,"local function drawPose","poses.OnClientEvent:Connect")+'''
local Pose={}
local function pose(x)
 return setmetatable({Position=Vector3.new(x,0,0)},Pose)
end
Pose.__index=Pose
function Pose.__add(p,v)return pose(p.Position.X+v.X)end
function Pose:Lerp(q,t)return pose(self.Position.X+(q.Position.X-self.Position.X)*t)end
local history={}
local sent,previous,atRest=0,0,0
for n=1,420 do
 local now=n/60
 -- Vary transit delay and drop every ninth sample.
 local delay=.055+.025*math.sin(n*.21)
 while sent/30<=now-delay do
    local stamp=sent/30
    if sent%9~=8 then enqueue(history,stamp,{pose(stamp*69),69,0},now) end
    sent+=1
 end
 if #history>0 then
    local frame=playback(history,now,1/60)
    local change=frame.Position.X-previous
    assert(change>=-.0001 and change<3.1,"position jump "..change)
    if n>30 and change<.001 then atRest+=1 end
    previous=frame.Position.X
 end
end
assert(atRest<20,atRest)
enqueue(history,6,{pose(-50),0,1},7)
assert(history[#history].reset==0)
enqueue(history,7.01,{pose(-50),0,1},7.1)
assert(#history==1 and playback(history,7.11,1/60).Position.X==-50)
local Race={}
local raceClock=14
local function clock()return raceClock end
'''+part(race,"function Race:Control","function Race:ResetPlayer")+'''
local player={}
local record={session={state="Grid",started=15},inputAt=0}
local sim=setmetatable({byPlayer={[player]=record}},{__index=Race})
sim:Control(player,1,0,false,false)
assert(record.control==nil)
raceClock=14.82
sim:Control(player,1,0,false,false)
assert(record.control.throttle==1)
local hits=0
for id,def in pairs(Config.Tracks) do
 local route=Track.Get(id)
 for _,side in {-1,1} do
    for i=0,31 do
        local car=Handling.Spawn(route,Config.Starter,1)
        local s=route.length*i/32
        local dir,right
        car.pos,dir,car.hint,right=Track.At(route,s,side*def.width*.45)
        car.s,car.wrapped=s,s
        car.yaw=Track.Angle(dir+right*side)
        car.speed=84
        car.vel=Track.Forward(car.yaw)*84
        for n=1,55 do
            local before=car.pos
            Handling.Step(car,route,{steer=0,throttle=1,boost=n==1},1/60)
            assert(Track.Flat(car.pos-before).Magnitude<2.2,"teleport "..id)
            local closest=Track.Project(route,car.pos,car.hint)
            assert(closest.gap<def.width*.5+5.55 or (route.shortcut and Track.Project(route.shortcut,car.pos).gap<11.55),id.." breached rail "..i)
            if car.hit then hits+=1 end
        end
    end
 end
end
assert(hits>150)
local Arena=(function()
'''+read("server/Arena").split('\n',1)[1]+'''
end)()
local function drag(bot,delay,boost)
 local kit=table.clone(Config.Starter)
 if bot then kit.Frame="StreetRod" end
 local record={session={mode="Drag",started=0},player=not bot,car=Handling.Spawn(Track.Get("Dustbowl"),kit,1)}
 Arena.place(record,bot and 2 or 1)
 for n=1,900 do
    if Arena.step(record,{throttle=n/60>delay and 1 or 0,boost=n/60>=boost},1/60,n/60) then return n/60 end
 end
 error("drag timeout")
end
local bot=drag(true,0,0)
assert(drag(false,.25,3)<bot and bot<drag(false,0,12))
local times={}
for _,id in Config.TrackOrder do
 local route=Track.Get(id)
 for i=2,4 do
    local kit=table.clone(Config.Starter)
    kit.Frame=({"Lunchbox","StreetRod","RollCage","Lunchbox"})[i]
    local car=Handling.Spawn(route,kit,i)
    for n=1,5400 do
        Handling.Step(car,route,Handling.AI(car,route,Config.GridPace[i],(i%3-1)*2.8),1/60)
        if Handling.Finished(car,route) then
            table.insert(times,id.." bot "..i.." "..math.floor(n/60).."s")
            break
        end
    end
    assert(Handling.Finished(car,route))
 end
end
return "rail contacts "..hits,"drag bot "..bot.."s",table.concat(times,", "),"stalled frames "..atRest
'''
Path('tests/road_spec.luau').write_text(road)
