# Junkyard Racers

## Ridge Edition

**[Download Ridge Edition for Roblox Studio](https://github.com/grantcieslack3/Roblox/raw/refs/heads/main/junkyard-racers/Junkyard-Racers-Ridge.zip)** (8.4 MB)

Extract the ZIP, open `Junkyard-Racers-Ridge.rbxlx` in Roblox Studio, and press **Play**. The rebuilt Bolt Bay lobby puts Tess and the Home Garage near spawn, with marked paths to eight race bays, drag racing, and demolition derby. Visit the First Pump at the waterworks.

The Ridge archive contains the editable Studio place. The source and build instructions below cover Signal Edition.

## Signal Edition

**[Download Signal Edition for Roblox Studio](https://github.com/grantcieslack3/Roblox/raw/refs/heads/main/junkyard-racers/Junkyard-Racers-Signal.zip)** (3.2 MB)

Extract `Junkyard-Racers-Signal.zip`, then open the included `Iron-Hollow.rbxlx` in Roblox Studio and press **Play**. On Mac, use **⌘O** to select the file from the new folder. The older Industrial Edition uses the same place filename.

Choose **Dig → Start Digging** to see the moving mint arrows and gold pile marker. This edition also includes animated shovels, new scrap models and shop icons.

Studio profiles are temporary. Published servers use the existing JunkyardProfiles_v1 store. Use a staging experience for testing before replacing a live place.

## First shift

Players spawn in Bolt Bay. Open the optional tutorial from Help or Jobs. Use Dig or the Iron Hollow kiosk to equip recovered parts, then choose Start Digging to start the clock. Your current build is parked there. Follow the scrolling mint arrows on foot. They reroute as you walk, skirt the flatbed, climb the ramp and point to a nearby uncleared pile. The gold arrow marks the target. Hold Dig for the shovel strike. Release to cancel. Each private shift lasts 100 seconds or 12 piles. Lobby ends it early. The return notice totals finds, improved parts, scrap and Gold including job bonuses. Finds and payouts are credited immediately. The separate Scrap Sprint gate behind spawn keeps the original 60-second driving event. Its eight bonuses last through your next race.

You start with one salvage mount and a common grip tire. If all slots are full, choose a recovered part, tap Swap Part and choose which fitted part it replaces. Both stay in your collection. Normal chassis, paint, engine, tires and trail are independent of the recovered-part limit. Each grade above Common adds 25% of the part's base bonus. The best grade is kept automatically. Duplicate or lower-grade finds pay 20 extra scrap. The first numbered pile is guaranteed to contain a part. Others have a 20% chance of being empty. Non-empty piles have equal chances of each part type. Grade odds are 44% Common, 26% Uncommon, 16% Rare, 8.5% Epic, 4% Legendary, 1.3% Mythic and 0.2% Secret.

Talk to Mack at the workshop or tap Shop. At Mack’s counter and in Tune, tap the same Gold or scrap price twice within four seconds to confirm. Shovel times are 3 seconds by default, 2 with rail steel and 1 with the power spade. The best owned shovel and detector equip automatically on entry. The detector shows contents within 23 studs. Gear changes neither rarity odds nor the cost of digging, which is free.

Garage teleports you to your private bay. Tune opens an interactive preview. Pick a tile to see the equipped kart with that part. Green numbers show improvements and red numbers show tradeoffs. Turn, grip and drift use index points. Use the arrows under the tiles to see more options. Owned cosmetics appear automatically. Toggle the neon wall from Tune. Store Build and Swap Builds use the extra rack for a second equipment preset. Salvage mounts are shared across presets. The personal plate displays your username.

## Competition

Drive with WASD or arrows, drift with Space, boost with Shift and reset with R on circuits. Controller and touch controls are supported. Regular numbered race bays support multiplayer. Tap Race for Quick Race, Scrap Sprint, drag, derby and the rival ladder. Quick Race starts on Crusher Canyon and rotates through the circuits with three bots. Choose Race Menu on the results screen to pick another event, or Lobby to keep exploring.

- Rivet Run is a 600-stud drag race. Hold gas through the countdown. On touch, gas is automatic. Use the single boost once you build speed. Steering is locked to your lane.
- The Breaker is a 90-second demolition derby. Ram opponents from the side and protect your flanks. Armor percentages appear over the karts and turn red at 30% or less. All three opponents must be wrecked before time runs out.
- The Iron Circuit ladder awards 35, 65, 105 and 180 extra Gold for first victories over Mabel, Axel, Nia and Bruno. Bruno drives the Scrap Titan monster truck and can be challenged again after the final win.

Talking to a rival opens that driver’s preview. Win in order to advance. Jobs pay automatically. Daily goals reset at midnight UTC and weekly goals reset Monday UTC. The Roblox server leaderboard lists wins, digs and rivals defeated.

## Driving and payouts

Rusty barriers mark the road and shortcut edges. Glancing contact sheds speed and slides along the rail. The build exports the same rail lines for collision checks and scenery. Race controls are accepted during the final half second of the countdown and movement starts at GO. The client buffers kart positions according to packet delay and variation. Circuit opponents slow for corners and use boosts on straights. Their speed does not depend on the player’s lead.

Gold, scrap and ticket gains fly to the wallet and count up when the server confirms a payout. The balance shown on first join and currency spent in a shop update directly. Race pickups contribute to the finish payout.

## Design comparison

| Roblox reference | Familiar mechanic | How it fits Bolt Bay |
|---|---|---|
| Driving Empire | A car collection and several ways to race | Quick Race lets one player test a build immediately. Numbered bays keep friends on the same track. |
| Car Crushers 2 | Vehicle combat alongside driving | Derby drivers can attack one another. Side hits, visible armor and collision-powered boosts give players a reason to line up a hit. |
| Fisch | Discovery, collection and tool upgrades | Dig keeps the best grade of each part. Extra copies become scrap toward upgrades. Better shovels save time while the detector helps pick a pile. |
| Bee Swarm Simulator | Repeatable goals that support longer progression | Jobs reward both digging and racing. A player can earn upgrades while pursuing either activity. |

These are comparisons of familiar game mechanics. The table makes no claims about current player counts or how these features affect retention.

## Optional live purchases

All checkout IDs are zero in this build. No Roblox experience or passes have been published. Create separate game passes for your experience in Creator Dashboard. Set actual base prices there, then put the IDs in ReplicatedStorage > Junkyard > Config under Config.PassIds. Source builds use src/shared/Config.luau. Roblox controls the final checkout price, including any regional pricing. Never use developer product IDs for passes.

| Key | Unlock | Suggested Robux | Gold | Scrap |
|---|---|---:|---:|---:|
| Slot2 | Second mount | 149 | 650 | 7000 |
| Slot3 | Third mount, requires second | 299 | 1400 | 15000 |
| Detector | Metal detector | 499 | 2200 | 24000 |
| Plate | Username plate | 49 | 90 | 900 |
| Rack | Build storage | 149 | 260 | 2700 |
| Signs | Neon and wall kit | 199 | 240 | 2600 |
| Club | VIP trim | 299 | 495 | 5200 |
| Fleet | Tow Dog and Furnace GT | 399 | 750 | 8500 |
| Deluxe | Foundry loft | 499 | 950 | 10500 |

Existing individual vehicle and premium finish passes use Config.Shop. Foundry and Ember paint passes can be priced at 99 Robux each. Config.GoldKeyProduct is a separate repeatable developer product for the existing cosmetic crate. Gold Keys and earned Gold are distinct.

## Build and test

Run python3 package.py with Python 3.10 or later. It rebuilds outputs/Iron-Hollow.rbxlx and regenerates GroundData and TracksData. Terrain is built at startup. To bake it in Edit mode, run require(game.ServerScriptService.TerrainBuilder).Build(workspace.Terrain) from the Studio command bar.

For simulated tests, run these commands from the extracted source root.

    npm install --no-save luau-web
    python3 tests/scenery.py
    python3 tests/build_spec.py
    node tests/check.mjs src/*/*.luau tests/*spec.luau

The harness checks arrow motion and routing, shovel poses and cancellation, and purchase icons and confirmation with simulated Roblox objects. It does not render the experience or exercise live MarketplaceService, network ownership, or DataStores. Before release, run a two-client Studio test for private rooms, NPCs, controller and touch layouts, simultaneous digs, seating, race return, control recovery and re-entry. Verify pass entitlements and profile persistence on a published staging server.
