local Config = {}

Config.Title = "JUNKYARD RACERS"
Config.MaxDrivers = 8
Config.RaceCountdown = 3
Config.RaceTimeout = 210
Config.HuntDuration = 60
Config.StartingScrap = 90
Config.StartingTickets = 0
Config.CrateCost = 3
-- Set to the repeatable Gold Key developer product ID for this experience.
Config.GoldKeyProduct = 0
Config.GoldCrate = {"CopperPatina","OilSlick","VerdigrisSpark","HotMetalSpark"}
Config.LobbySpawn = Vector3.new(0, 3.5, 39)

Config.BuildSteps = {
    {part="Frame", label="CHASSIS", hint="Set the frame on the lift."},
    {part="Tires", label="WHEELS", hint="Fit four wheels to the axles."},
    {part="Engine", label="ENGINE", hint="Bolt the engine onto the frame."},
    {part="Paint", label="BODYWORK", hint="Fit the painted panels."},
}
Config.BuildBonus = 90

function Config.BuildNeedle(elapsed)
    return 1-math.abs(math.max(0,elapsed)*.70%2-1)
end

function Config.BuildWindow(misses)
    return math.min(.33,.17+misses*.055)
end

Config.TrackOrder = {"Dustbowl", "Neon", "Floodgate"}
Config.Tracks = require(script.Parent.TracksData)

Config.Slots = {"Frame", "Engine", "Tires", "Paint", "Trail"}
Config.Starter = {Frame="Lunchbox", Engine="Salvaged", Tires="RoadGrip", Paint="Apricot", Trail="None"}
-- Hunt finds add to the existing equipment for one race.
Config.FindBonus={
    RoadGrip={"Grip tires","offroad",.05,"Grip"},
    Rattle={"Starter motor","accel",2,"Launch"},
    Lunchbox={"Light chassis","accel",2,"Launch"},
    MudLugs={"Mud tires","offroad",.06,"Grip"},
    RollCage={"Brace kit","steer",.08,"Steering"},
    Steam={"Twin pipes","drift",.12,"Drift charge"},
    Overdrive={"Blower motor","speed",3,"Speed"},
    StreetRod={"Aero chassis","speed",2,"Speed"},
}
Config.Parts = {
    Frame = {
        {id="TowDog",name="Tow Dog",note="Reinforced cage and floodlights",gold=120,pass="TowDog",speed=2,steer=.12,accel=4},
        {id="Furnace",name="Furnace GT",note="Long hood and a twin wing",gold=240,pass="Furnace",speed=6,steer=.04,accel=3},
        {id="Lunchbox", name="Lunchbox", note="A compact, rounded kart with balanced handling.", cost=0, speed=0, steer=0, accel=0},
        {id="RollCage", name="Roll Cage", note="Sharper steering and a chunky off-road silhouette.", cost=160, speed=-3, steer=.19, accel=2},
        {id="StreetRod", name="Street Rod", note="Long nose, higher top speed, wider turns.", cost=320, speed=5, steer=-.13, accel=-2},
    },
    Engine = {
        {id="Salvaged", name="Salvaged Six", note="Balanced torque and speed.", cost=0, speed=0, accel=0},
        {id="Rattle", name="Rattle Rocket", note="Jumps off the line. Lower top speed.", cost=140, speed=-4, accel=13},
        {id="Overdrive", name="Overdrive", note="Higher top speed on long straights.", cost=290, speed=6, accel=-7},
    },
    Tires = {
        {id="RoadGrip", name="Road Grip", note="A dependable set for every track.", cost=0, steer=0, offroad=0, drift=0},
        {id="MudLugs", name="Mud Lugs", note="Keep more speed when you run wide.", cost=150, steer=-.07, offroad=.16, drift=-.06},
        {id="SlideSet", name="Slide Set", note="Build boost faster while drifting.", cost=270, steer=.07, offroad=-.05, drift=.25},
    },
    Paint = {
        {id="Apricot", name="Apricot", note="Burnt orange with a cream stripe.", cost=0, tint=Color3.fromRGB(250,143,68), stripe=Color3.fromRGB(255,229,173)},
        {id="Mint", name="Mint Shift", note="Seafoam with a dark evergreen stripe.", cost=80, tint=Color3.fromRGB(59,201,172), stripe=Color3.fromRGB(20,81,82)},
        {id="Sky", name="Blue Monday", note="Weathered sky blue with a white stripe.", cost=80, tint=Color3.fromRGB(111,169,250), stripe=Color3.fromRGB(235,241,255)},
        {id="Grape", name="Grape Crush", note="A purple finish with a citrus stripe.", crate=true, tint=Color3.fromRGB(163,111,228), stripe=Color3.fromRGB(244,228,139)},
        {id="Rust", name="Hot Rust", note="A copper finish with a deep charcoal stripe.", crate=true, tint=Color3.fromRGB(194,103,65), stripe=Color3.fromRGB(63,52,66)},
        {id="Jelly", name="Jelly Punch", note="A punchy pink finish with a cyan stripe.", crate=true, tint=Color3.fromRGB(235,100,178), stripe=Color3.fromRGB(113,251,222)},
        {id="Aurora", name="Aurora", note="A rare turquoise paint with violet accents.", crate=true, tint=Color3.fromRGB(41,215,201), stripe=Color3.fromRGB(176,124,252)},
        {id="CopperPatina",name="Copper Patina",note="Weathered copper and deep green trim.",premium=true,tint=Color3.fromRGB(183,112,71),stripe=Color3.fromRGB(69,135,117)},
        {id="OilSlick",name="Oil Slick",note="Graphite enamel with ultraviolet pinstripes.",premium=true,tint=Color3.fromRGB(50,61,65),stripe=Color3.fromRGB(170,122,198)},
        {id="Foundry", name="Foundry Gold", note="The Foundry pass finish with a black stripe.", pass="Foundry", tint=Color3.fromRGB(252,196,79), stripe=Color3.fromRGB(30,34,45)},
        {id="Ember", name="Ember Chrome", note="The Ember pass finish with peach pinstripes.", pass="Ember", tint=Color3.fromRGB(244,83,73), stripe=Color3.fromRGB(255,204,149)},
    },
    Trail = {
        {id="None", name="No trail", note="Keep your exhaust clear.", cost=0},
        {id="Steam", name="Steam Puff", note="Pale clouds when you hit boost.", cost=90, glow=Color3.fromRGB(213,237,249)},
        {id="Lime", name="Lime Spark", note="Lemon-lime sparks from your pipes.", crate=true, glow=Color3.fromRGB(188,247,83)},
        {id="Bubble", name="Bubblegum", note="Bubblegum-pink boost trail.", crate=true, glow=Color3.fromRGB(246,117,194)},
        {id="Comet", name="Blue Comet", note="Icy blue boost trail.", crate=true, glow=Color3.fromRGB(104,196,255)},
        {id="VerdigrisSpark",name="Verdigris Sparks",note="Mint-green sparks from scavenged exhausts.",premium=true,glow=Color3.fromRGB(95,255,186)},
        {id="HotMetalSpark",name="Hot Metal Sparks",note="Bright copper sparks as you boost.",premium=true,glow=Color3.fromRGB(255,111,49)},
        {id="Molten", name="Molten Trail", note="The Foundry pass boost trail.", pass="Foundry", glow=Color3.fromRGB(252,157,49)},
        {id="Flare", name="Ember Flare", note="The Ember pass boost trail.", pass="Ember", glow=Color3.fromRGB(255,106,111)},
    },
}

Config.ById = {}
for slot, parts in pairs(Config.Parts) do
    for _, item in ipairs(parts) do
        Config.ById[item.id] = item
        item.slot = slot
    end
end

Config.ById.Bare={id="Bare",name="Angle-Iron Frame",slot="Frame",speed=-8,accel=-6,steer=.10}
Config.ById.Mower={id="Mower",name="Old Mower Engine",slot="Engine",speed=-9,accel=-8}
Config.ById.Spare={id="Spare",name="Bald Spares",slot="Tires",steer=-.12,offroad=-.06}

Config.PartColors={
    Frame=Color3.fromRGB(252,184,85),
    Engine=Color3.fromRGB(229,117,86),
    Tires=Color3.fromRGB(163,222,190),
    Paint=Color3.fromRGB(223,146,163),
    Trail=Color3.fromRGB(163,202,228),
}

Config.Crate = {
    {id="Grape", weight=22, rarity="Common"},
    {id="Rust", weight=23, rarity="Common"},
    {id="Lime", weight=23, rarity="Common"},
    {id="Jelly", weight=13, rarity="Rare"},
    {id="Bubble", weight=12, rarity="Rare"},
    {id="Aurora", weight=4, rarity="Epic"},
    {id="Comet", weight=3, rarity="Epic"},
}

Config.ShopOrder = {"Foundry", "Ember"}
Config.Shop = {
    TowDog={id=0}, Furnace={id=0},
    Foundry={id=0, name="Foundry Finish", description="Foundry Gold paint and Molten Trail. Cosmetic. Permanent."},
    Ember={id=0, name="Ember Finish", description="Ember Chrome paint and Ember Flare trail. Cosmetic. Permanent."},
}

Config.Audio = {
    Ui="rbxasset://sounds/volume_slider.ogg",
    Scrap="rbxassetid://9116673334",
    Boost="rbxassetid://9117700543",
    Crate="rbxassetid://9113106645",
    Select="rbxassetid://9112751536",
    Skid="rbxassetid://9114109300",
    Start="rbxassetid://9120626543",
    Win="rbxassetid://9113107729",
}

function Config.Tune(loadout)
    local f=Config.ById[loadout.Frame] or Config.ById.Lunchbox
    local e=Config.ById[loadout.Engine] or Config.ById.Salvaged
    local t=Config.ById[loadout.Tires] or Config.ById.RoadGrip
    local stats={
        speed=69+(f.speed or 0)+(e.speed or 0),
        accel=38+(f.accel or 0)+(e.accel or 0),
        steer=1.95+(f.steer or 0)+(t.steer or 0),
        offroad=.55+(t.offroad or 0),
        drift=1+(t.drift or 0),
    }
    for id in pairs(loadout.finds or {}) do
        local bonus=Config.FindBonus[id]
        stats[bonus[2]]+=bonus[3]
    end
    for id,grade in pairs(loadout.mounts or {}) do
        local bonus=Config.FindBonus[id]
        stats[bonus[2]]+=bonus[3]*(1+.25*(grade-1))
    end
    return stats
end

Config.Grades={"Common","Uncommon","Rare","Epic","Legendary","Mythic","Secret"}
Config.Salvage={"RoadGrip","Lunchbox","Rattle","MudLugs","RollCage","Steam","Overdrive","StreetRod"}
Config.Rivals={
    {"Mabel","Breaker Crew Chief","Dustbowl","RollCage","Mint",.69,35},
    {"Axel","Scrap Junkie","Neon","StreetRod","Rust",.79,65},
    {"Nia","Salvage Engineer","Floodgate","TowDog","Sky",.88,105},
    {"Bruno","Scrap Titan","Dustbowl","Furnace","Foundry",.97,180},
}
-- key, display name, gold, scrap, suggested pass price, benefit
Config.Stock={
    {"Slot2","Second mount",650,7000,149,"Fit a second recovered part."},
    {"Slot3","Third mount",1400,15000,299,"Fit a third part after buying the second mount."},
    {"Steel","Rail steel shovel",80,800,0,"Dig in 2 seconds instead of 3."},
    {"Auger","Power spade",320,3600,0,"Clear a pile in one second."},
    {"Detector","Metal detector",2200,24000,499,"Read the part and rarity or see EMPTY before digging."},
    {"Lift","Hydraulic lift",180,1950,0,"Raise your car and add a service bay."},
    {"Signs","Neon & wall kit",240,2600,199,"Mint tube lighting, wall art and checkered flags."},
    {"Plate","Personal plate",90,900,49,"Stamp your Roblox username on your rear bumper."},
    {"Rack","Extra storage",260,2700,149,"Display a second saved build in your garage."},
    {"Club","Salvage VIP",495,5200,299,"Gold trim and a VIP crest on your car."},
    {"Fleet","Wrecker collection",750,8500,399,"Unlock Tow Dog and Furnace GT together."},
    {"Deluxe","Foundry loft",950,10500,499,"A copper canopy, engine display and trophy gallery."},
}
-- Use distinct Roblox game pass IDs from this experience. Prices are set in Creator Dashboard.
Config.PassIds={
    Slot2=0, Slot3=0, Detector=0, Signs=0, Plate=0, Rack=0, Club=0, Fleet=0, Deluxe=0,
}
Config.Goods={}
for _,item in ipairs(Config.Stock) do
    Config.Goods[item[1]]=item
    if item[5]>0 then Config.Shop[item[1]]={id=Config.PassIds[item[1]] or 0} end
end
function Config.Owns(d,key)
    return d.upgrades[key] or (d.passes and d.passes[key]) or false
end
function Config.Capacity(d)
    return Config.Owns(d,"Slot2") and (Config.Owns(d,"Slot3") and 3 or 2) or 1
end
function Config.Roll(n)
    for i,limit in ipairs({440,700,860,945,985,998,1000}) do
        if n<=limit then return i end
    end
end
return Config

