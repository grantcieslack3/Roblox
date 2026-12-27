# Junkyard Racers · Salvage Exchange

Download and extract [the playable ZIP](Junkyard-Racers-Salvage-Exchange-Playable.zip), then open `Junkyard-Racers-Salvage-Exchange.rbxlx` in Roblox Studio and press **Play**.

- **Race bays.** Find each bay by its raised number marker. The large board above the entrance shows the circuit and available slots. Walk into a numbered bay to join. A translucent entrance panel closes behind you. You can move around inside the bay. Press **Leave** to open the gate and walk out. The first driver can start right away. Each bay holds eight players and adds bots to make a four-kart grid when needed. After the race, your avatar returns to Bolt Bay before the results appear. Use **Return to Bolt Bay** if you ever find yourself outside the yard without a kart.
- **Courses.** Crusher Canyon, Rust Rail Yard, and Floodgate Salvage are dirt circuits with banks, salvage piles, and terrain-supported bends. Some side routes can be found by exploring. The courses have separate salvage landmarks, and the yard uses rusted steel, worn planks, checker plate, and concrete.
- **Scrap Hunt.** Use the Scrap Hunt gate behind the lobby spawn. Start with a bare kart, drive over parts to install them, and bring the finished build to your next race. Grab all eight parts before the 60-second timer expires.
- **Kart garage.** Use the yellow lift for the assembly challenge, or change parts and colors at the shelves. The Salvage Exchange has two crates. Finish first for one Salvage Key, or spend three race tickets to roll the Salvage crate. Buy a Gold Key to choose one exclusive cosmetic from the Gold crate. The Salvage crate shows its item odds.

| Device | Drive | Drift | Boost | Reset |
| --- | --- | --- | --- | --- |
| Keyboard | WASD or arrow keys | Space | Shift | R |
| Gamepad | Left stick, R2 gas, L2 brake | R1 | X | B |
| Touch | Auto gas, on-screen steering and brake | DRIFT | BOOST | RESET |

## Edit and publish

Run `python3 package.py` with Python 3.10 or later to generate the place and its terrain data. The generator builds each road from shared-edge dirt sections. The `TerrainBuilder` module fills in native Roblox Terrain from the generated height data. It runs automatically when a generated place starts. To bake the editable terrain into a generated place before saving, run `require(game.ServerScriptService.TerrainBuilder).Build(workspace.Terrain)` from the Studio command bar in Edit mode.

Studio uses temporary player profiles. The bundled cosmetic pass IDs stay at zero until they are set for a published experience.

To enable Gold Key checkout, create a repeatable developer product for the published experience, use it only for the in-game Gold Key prompt, and set its ID in `Config.GoldKeyProduct`. Keep external sales disabled. The Studio demo ships with ID zero. Roblox receipts credit Gold Keys once and save both purchases and redemptions in the player profile.
