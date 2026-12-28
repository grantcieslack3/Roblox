# Junkyard Racers • Iron Hollow

Download and extract [Industrial Edition](Iron-Hollow-Industrial.zip). Open Iron-Hollow.rbxlx in Roblox Studio and press Play. Studio profiles are temporary. Published servers use the existing JunkyardProfiles_v1 store. Use a staging experience for testing before replacing a live place.

## First shift

The first visit opens Mack’s tutorial. Reopen it from Tutorial or Jobs. Use Parts / Dig to equip recovered parts, then enter Iron Hollow. Your current build is parked there. Follow the mint beam on foot and hold Dig by a pile. Each private shift lasts 100 seconds or 12 piles. Exit to Lobby ends it early. The return notice totals finds, improved parts, scrap and Gold including job bonuses. Finds and payouts are credited immediately. The separate Scrap Sprint gate behind spawn keeps the original 60-second driving event. Its eight bonuses last through your next race.

You start with one salvage mount and a common grip tire. Use Remove before fitting something else. Normal chassis, paint, engine, tires and trail are independent of the recovered-part limit. Each grade above Common adds 25% of the part's base bonus. The best grade is kept automatically. Duplicate or lower-grade finds pay 20 extra scrap. The first numbered pile is guaranteed to contain a part. Others have a 20% chance of being empty. Non-empty piles have equal chances of each part type. Grade odds are 44% Common, 26% Uncommon, 16% Rare, 8.5% Epic, 4% Legendary, 1.3% Mythic and 0.2% Secret.

Talk to Mack at the workshop or use Mack / Shop. At Mack’s counter, tap the same Gold or scrap price twice within four seconds to confirm. Garage vehicle and part price buttons still buy immediately. Shovel times are 3 seconds by default, 2 with rail steel and 1 with the power spade. The best owned shovel and detector equip automatically on entry. The detector shows contents within 23 studs. Gear changes neither rarity odds nor the cost of digging, which is free.

My Garage teleports you to your private bay. Tune Kart opens the preview and parts list. Owned cosmetics appear automatically. Toggle the neon wall from Tune Kart. Store Build and Swap Builds use the extra rack for a second equipment preset. Salvage mounts are shared across presets. The personal plate displays your username.

## Competition

Drive with WASD or arrows, drift with Space, boost with Shift and reset with R on circuits. Controller and touch controls are supported. Regular numbered race bays support multiplayer. The following events are solo against AI.

- Rivet Run is a 600-stud drag race. Accelerate at GO and time your boost. Steering is locked to your lane.
- The Breaker is a 90-second demolition derby. Ram opponents from the side and protect your flanks. Armor percentages appear over the karts and turn red at 30% or less. All three opponents must be wrecked before time runs out.
- The Iron Circuit ladder awards 35, 65, 105 and 180 extra Gold for first victories over Mabel, Axel, Nia and Bruno. Bruno drives the Scrap Titan monster truck and can be challenged again after the final win.

Jobs pay automatically. Daily goals reset at midnight UTC and weekly goals reset Monday UTC. The Roblox server leaderboard lists wins, digs and rivals defeated.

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
    python3 tests/build_spec.py
    node tests/check.mjs src/*/*.luau tests/spec.luau

The harness uses simulated Roblox objects. It does not render the experience or exercise live MarketplaceService, network ownership, or DataStores. Before release, run a two-client Studio test for private rooms, NPCs, controller and touch layouts, simultaneous digs, seating, race return, control recovery and re-entry. Verify pass entitlements and profile persistence on a published staging server.
