# RIFTBOUND: Infinite Worlds

A code-first, semi-realistic 3D open-world universe built in one repository. The long-term vision combines wilderness survival, evolving civilizations, creature discovery, dimensional anomalies, spacecraft engineering, and multi-planet exploration.

## Project decisions

- **Engine:** Godot 4.8 stable.
- **Initial platforms:** Android and desktop PC.
- **Rendering:** Godot Mobile renderer, with performance budgets designed for mobile first.
- **Visual direction:** grounded, premium semi-realistic 3D. The target is believable shapes, materials, lighting, atmosphere, and responsive movement—not an unrealistic promise of photorealism.
- **Asset policy:** no downloaded or imported 3D models. Terrain, vegetation, rocks, structures, characters, props, and effects are created from code-generated meshes, primitive geometry, materials, and shaders. Generated assets may be cached later for performance, but their source remains in this repository.
- **Repository policy:** this repository is the single source of truth for the game.

## First playable foundation

The first vertical slice is a small frontier region containing:

- Deterministic 64m terrain chunks with near/far mesh resolution and vertex-colour biome masks.
- Code-generated pine/broadleaf forests and rocks generated per streamed chunk with deterministic biome/climate variation and MultiMesh batching.
- Seeded iron ore, quartz, and rare lumen crystal nodes generated inside streamed terrain chunks, collectible with the existing interact action.
- A resource pouch with live HUD totals; collected node IDs and inventory persist across app restarts in the local save.
- A base solar array supports three upgrade tiers (0.64 / 0.92 / 1.28 power units per second at full clear sunlight), while its battery independently upgrades from 180 to 300 and 480 units. The solar and battery stations show the next tier costs; upgrade materials may come from the carried pack and Base Storage. A distribution board can switch the grid, while a separate selector chooses Balanced, Mill Priority, or Fabricator Priority. Priority mode protects a 24-unit reserve for the selected station from other loads. The Grain Mill queues two Wheat into one Flour; the Field Fabricator queues two Iron Ore plus two Quartz into one Precision Component. A Farm + Factory Automation Hub can harvest mature crops into Base Storage, replant with stored seeds and rainwater, feed both production queues, and return finished items to the chest. Each machine has a five-job queue, 24 weighted input units, an eight-unit output buffer, and its own generated Start/Stop switch. Work consumes power once when a job begins; full output buffers pause safely, and finished items remain at the station until collected. Battery charge, solar/battery tiers, grid state, priority, queues, progress, and outputs persist in the local world save. Battery upgrades preserve existing charge and do not grant free energy.
- A dynamic day/night sky, animated sun and ambient lighting, atmospheric fog, and water.
- Procedural moving clouds plus scheduled clear, overcast, rain, and storm weather.
- A player-following GPU rain effect, weather-driven wind, and moving tree crowns.
- Seeded regional climate and altitude-based temperature zones, with live in-game temperature and wind readings.
- Procedural ambient wind, forest and rain audio plus chunk-based code-generated songbirds with spatial chirps; no imported audio or 3D models.
- Two code-generated herbivores—Mossback lowland grazer and Ridgehorn highland grazer—with distinct habitats, herd alarm response, species-matched grass/alpine-moss foraging, regrowing food patches, Field Notes discovery, Lumen-based taming, interactive Follow/Stay companion commands with cross-chunk travel and save-slot position restoration, two-rank Trail Training, and non-lethal Field Capsule transport.
- A rare code-generated Shadeprowler predator that patrols local territories, detects nearby wild herbivores, chases and bites them; wounded prey flee and can be defeated after repeated attacks. Bonded companions are excluded from its prey registry.
- A third-person player controller with keyboard/mouse input.
- Mobile touch movement and action controls.
- A code-generated Rift Anchor that can be activated in-world.
- A lightweight HUD showing the current objective, interaction prompt, resource pouch, and survival vitals.
- A survival core tracking health, stamina, hunger, hydration, and body temperature. Running drains stamina; rest recovers it; hunger and hydration drain slowly; cold, heat, wind, and rain affect core temperature. A starter Trail Cloak reduces cold exposure, while the code-generated Wayfarer Shelter blocks much of the wind/rain and moderates heat.
- Mining requires repeated E/USE strikes: iron takes two, quartz three, and rare Lumen four with a Stone Pickaxe. A Frontier Repair Bench near the starting shelter upgrades the pickaxe to Iron (6 Iron + 3 Quartz) and then Crystal (10 Iron + 6 Quartz + 2 Lumen). Stone, Iron, and Crystal Pickaxes have 80/120/160 durability; every accepted mining strike costs one point. Repair at the bench using 4 Plant Scraps (Stone), 2 Iron + 2 Plant Scraps (Iron), or 3 Iron + 2 Quartz + 1 Lumen (Crystal). Broken tools cannot mine. Tool tier, current durability, and partial mining are saved.
- Three starter food rations, three clean-water portions, and starter Wheat, Carrot, and Tomato seed packets per new expedition. A generated three-bed farm has a Seed Rack for changing the selected crop. Four seasons cycle every 30 real-world minutes; Wheat grows in Spring/Autumn, Carrots in Spring/Autumn/Winter, and Tomatoes in Spring/Summer. Regional temperature and soil moisture decide whether a crop can be planted and can extend its growth time. Base growth times are 5 minutes for Wheat, 4 for Carrots, and 6 for Tomatoes; crops continue growing while the game is closed. Each crop has its own seed and food inventory, visuals, and harvest yield. Harvests and fruit gathering also return plant scraps; convert three scraps into compost at the starter compost bin. Apply optional compost to a growing crop to improve soil fertility up to rank 2, adding to the crop's base yield. Fertility is saved and naturally drops by one after each harvest. Renewable wild berries, clear springs, rainwater irrigation, coastal fishing, and climate-suited wild fruit trees remain available. Harvest apples, plums, or golden citrus from streamed orchard trees; each tree regrows fruit after seven minutes. The Stone Mill turns two Wheat into Flour; the Cookbook Board selects Flatbread, Garden Stew, Fruit Bowl, or Roasted Vegetables at the campfire. Cooked plant meals are eaten before raw plant foods. Fish is a separate explicit optional recipe; hunting and meat are never required for survival progression. A code-generated Sun-drying Rack and Preservation Board also turn gathered berries, orchard fruit, and harvested vegetables into shelf-stable dried provisions.
- A title menu with three independent save slots, Continue, New Expedition, overwrite confirmation, and slot deletion.

This is a foundation, not a claim that the full multi-planet game is already complete.

## Run the project

1. Install the **standard (non-.NET) Godot 4.8 stable editor**.
2. Clone or download this repository.
3. Open the repository folder in Godot using **Import** and select `project.godot`.
4. Press **F6/F5** or the editor's Run Project button.

### Controls

| Action | Desktop |
|---|---|
| Move | W / A / S / D |
| Look | Mouse (click the game to capture; Esc releases) |
| Sprint | Shift |
| Jump | Space |
| Interact / mine / repair bench / fish / cook / mill / cookbook / food drying / pantry | E |
| Capture / release a calm wild creature | C |
| Train a nearby bonded companion | T |
| Cycle building blueprint | N |
| Place selected building piece | B |
| Cycle base storage resource | At Resource Manifest |
| Switch base storage Store / Take | At Mode Switch |
| Transfer one selected resource | At Base Storage Chest |
| Upgrade rainwater capacity | At Water Utility Station |
| Inspect solar generation and battery | At Solar Array / Battery |
| Switch base power distribution | At Power Distribution Board |
| Cycle power-load priority | At Power Priority Selector |
| Craft Precision Components | At Field Fabricator |
| Eat available food (cooked plant meals first) | F |
| Drink clean water | G |
| Save game | F5 |
| Switch first/third person | V |
| Decrease look sensitivity | [ |
| Increase look sensitivity | ] |

On Android, use the on-screen virtual joystick, Jump, Run, Use, Capsule, TRAIN, BUILD, FOOD, WATER, SAVE, View, LOOK-, and LOOK+ controls. BUILD places the current snapped construction piece and automatically advances to the next blueprint after a successful placement. Use continues to handle mining, fishing, workbench upgrades/repairs, cooking, farming, pantry stations, and the new power infrastructure. The SAVE button writes a local checkpoint. Trail Training costs 2 Quartz for rank 1 and 3 Quartz for rank 2; each rank improves following speed and keeps the companion closer in trail formation. Calm a wild creature with one Lumen Crystal, then use CAPSULE to secure it (1 Quartz). Use the same control to release it in suitable habitat. Drag on the right side of the screen to look around.

## Save slots, Continue, and New Expedition

The game opens with a local expedition menu. It provides **Continue**, **New Expedition**, and **Save Slots**. Three independent local slots can hold separate worlds. Continue opens the most recently saved valid slot; Save Slots lets you load or delete a selected expedition. Starting a new expedition in an occupied slot requires an explicit overwrite confirmation.

Each slot stores its own versioned JSON save and recovery backup under Godot's `user://riftbound_saves/` directory. A 60-second autosave, desktop **F5**, Android **SAVE**, and app pause/close notifications write to the active slot. The save contains the world seed, collected resource IDs, renewable-source cooldowns, Field Notes, companions and their positions/commands/training, Field Capsule transport state, production queues and station buffers/progress, player position/camera, resource inventory (including typed crop seeds, Wheat Flour, prepared plant meals, dried berries/fruit/vegetables, Precision Components, crop-specific food, fruit, plant scraps, compost, forage, and optional fish), selected crop seed, selected cooking recipe, selected preservation recipe, pantry contents and transfer selection/mode, current season/calendar progress, rainwater storage, and automatic-irrigation settings, survival vitals, starter food/water stock, Rift Anchor objective state, player-built structure type/grid/rotation records, and the selected construction blueprint, base chest inventory, and rainwater capacity tier.

The previous single-save format is detected as a legacy expedition and copied into Slot 1 on first load; the original legacy file is left in place until Slot 1 is explicitly deleted. Starting a new expedition generates a new world seed. All saves stay on the device—there is no account or cloud sync.

Procedural terrain and assets are regenerated from the selected world's seed. Wild berry and clear-spring cooldowns are saved per source, so chunk reloads and application restarts do not reset their regrowth timers. Partial ore-mining strikes and the equipped pickaxe tier and current durability are also saved. Detailed creature hunger/health, day/night and weather progression, future mission systems, and advanced base systems beyond the current modular construction pieces are not yet persisted. Player-built Foundations, Walls, Roofs, and Pillars are stored in the world save. The separate four-season crop calendar is persisted and catches up while the game is closed. Full weather/time progression and broader production recipes remain future survival slices.

## Rainwater irrigation and farming

A generated rainwater cistern beside the starter farm collects water during live rain and stores up to eight portions. Generated channels connect the cistern to all three crop beds. Automatic irrigation is enabled by default and waters one planted crop at a time from stored rainwater; the cistern can be interacted with to toggle the system. When the tank is empty or automation is disabled, crops can still be watered manually using clean water. Tank volume, partial rainfall collection, and the toggle setting are persisted in the world save.

## Seasonal crops

The frontier farm contains Wheat, Carrot, and Tomato seed packets, and its Seed Rack changes the selected seed with the normal **E / USE** interaction. The world cycles through Spring, Summer, Autumn, and Winter every 30 minutes (a two-hour full cycle). Wheat is plantable in Spring/Autumn, Carrots in Spring/Autumn/Winter, and Tomatoes in Spring/Summer. Crop planting checks local temperature limits; non-ideal temperature and low regional moisture increase the growth duration. Base growth is 5 minutes for Wheat, 4 for Carrots, and 6 for Tomatoes. Crop type, growth deadline, seed inventory, harvested food, selected seed, and season calendar are saved. Old generic crop records are restored as Carrots, and old generic seeds remain usable as a compatibility fallback.

## Plant-based cooking and recipes

The generated Stone Mill turns two harvested Wheat servings into one Wheat Flour. The Cookbook Board cycles the campfire's selected recipe. The default recipe is plant-based: Wheat Flatbread uses one flour and one clean-water portion (two servings); Garden Stew combines one vegetable, one carrot, and one tomato; Orchard Fruit Bowl combines two fruits and one berry portion (two servings); Roasted Vegetables uses two vegetables and one tomato. Meals have their own inventory and nutrition values, and cooked plant meals are prioritised by F/FOOD before raw plant foods. Recipe selection and all ingredient/output inventory are saved. An optional cooked-fish recipe appears on the cookbook only as an explicit choice; there is no forced fishing, hunting, or meat step.

## Food preservation and expedition provisions

The starter frontier camp has a code-generated Sun-drying Rack and a separate Preservation Board. Use the board to cycle three plant-only recipes, then interact with the rack to prepare the selected batch: three berry portions become two dried-berry servings; two orchard fruits become two dried-fruit servings; or one generic vegetable, one carrot, and one tomato become two dried-vegetable servings. Missing ingredients are checked before any are consumed. Preserved provisions are shelf-stable inventory items and the FOOD action prioritises them after cooked meals but before fresh ingredients. Recipe selection and preserved inventory are stored in each local save slot. The current survival system does not yet simulate fresh-food spoilage; this phase adds preserved provisions without inventing a spoilage timer for resources that have no decay model.

## Portable Pantry and smart food storage

The frontier camp has a Portable Pantry Dock, a Pantry Manifest Board, and a Store/Take switch. The storage belongs to the player and travels with the expedition: use the Manifest Board to select an available food/water item, set Store or Take on the mode switch, then interact with the Dock to move one portion. Capacity is 24 weighted units; water, rations, fish, and prepared meals use two units per portion, while produce, flour, and dried foods use one. Food and recipe actions consume carried stock first and can use the portable pantry when needed, so stored provisions remain available away from camp. Pantry stock, the selected item, and transfer mode are saved in every local expedition slot. Legacy saves simply start with an empty pantry.

## Manual multi-platform builds

Android ARM64 debug APK, Windows x86_64, and Linux x86_64 exports are available through GitHub Actions. The Android preset uses Gradle Build and ETC2/ASTC texture import for Godot 4.8. Manual dispatch remains available for all platforms; a one-off Android attempt is also gated to the current marked commit that updates the build workflow. Ordinary gameplay pushes do not start builds.

On GitHub mobile: open **Actions** → **RIFTBOUND Manual Builds** → **Run workflow** → choose a platform (or `all`) → tap **Run workflow**. Download the selected output from the run's **Artifacts** section. The Android APK artifact is retained for seven days; desktop artifacts are retained for one day.

See [docs/BUILD_WORKFLOW.md](docs/BUILD_WORKFLOW.md) for the step-by-step guide and build limitations. The workflow has been committed but no build has been started or claimed successful yet.

## Creature ecology validation

The repository includes `tests/creature_ecology_smoke.gd`, `tests/persistence_smoke.gd`, `tests/survival_vitals_smoke.gd`, `tests/renewable_gathering_smoke.gd`, `tests/thermal_protection_smoke.gd`, `tests/mining_progression_smoke.gd`, `tests/fishing_cooking_smoke.gd`, `tests/orchard_fruit_smoke.gd`, `tests/farming_agriculture_smoke.gd`, `tests/compost_soil_smoke.gd`, `tests/irrigation_water_smoke.gd`, and `tests/seasonal_crops_smoke.gd`, and `tests/plant_based_cooking_smoke.gd`, and `tests/food_preservation_smoke.gd`, and `tests/portable_pantry_smoke.gd` for a Godot 4.8-capable validation host; the persistence test also covers the three-slot manager and slot selection. It checks deterministic herbivore and Shadeprowler generation, protected clearings, group size and spacing, species-specific observation range, Field Notes, grazing food compatibility/depletion, Lumen-based taming thresholds, Follow/Stay companion commands, two-rank companion training, non-lethal capture and safe relocation, session record restoration, predator prey selection, damage, fleeing, and defeat handling. All listed test files are committed as source, but none has been executed in this environment. The renewable-gathering source test covers deterministic spawn output, safe-source types, cooldown claims, save restoration, and wild-food consumption. The farming source test covers seed use, crop growth, harvesting, and plant-food priority. The compost source test covers scrap conversion, optional fertilising, and bounded yield. The irrigation source test covers rain collection, tank capacity, saved storage, automatic watering, manual clean-water fallback, and cistern interaction. The seasonal-crops source test covers season rollover and offline persistence, crop catalog and season limits, local climate growth modifiers, typed seed selection, crop-specific harvest/food, and legacy-save compatibility. The plant-based cooking source test covers wheat milling, flatbread, garden stew, fruit bowls, roasted vegetables, recipe selection, nutrition priority, inventory persistence, missing-ingredient protection, and explicit optional fish cooking. The food-preservation source test covers the drying rack and recipe board, berry/fruit/vegetable batches, ingredient validation, selected-recipe and inventory save/load, and preserved-food nutrition priority. The portable-pantry source test covers interactable station wiring, item selection, Store/Take transfer, weighted capacity limits, save restoration, legacy compatibility, and remote FOOD consumption. The thermal-protection source test covers cold protection from clothing and shelter, hot-weather shelter moderation, shelter boundary checks, and equipment save restoration. The mining-progression source test covers node hardness, multi-hit collection, partial-damage persistence, workbench upgrades, tool costs, and pickaxe save restoration. The fishing/cooking source test covers deterministic shore-source placement, fishing cooldown persistence, raw-fish inventory, campfire conversion, cooked-fish nutrition, and player save/load. The project owner does not need to install Godot or run a terminal command for source development to continue; runtime acceptance remains explicitly pending.

## Verification status

- Repository-level checks confirm that the configured main scene, script preloads, input actions, and HUD/player signals are connected.
- Camera ray-query, procedural shaders, streamed chunk wiring, living-environment signals, wind-to-foliage shader parameters, climate calculation wiring, chunk resource spawning, chunk-owned vegetation/rock batching, procedural PCM audio setup, and chunk wildlife/audio links were checked by repository inspection.
- **Still required:** complete the gated Android export attempt, install the debug APK on an ARM64 Android device, and validate touch controls and frame time. Creature behavior, discovery, chunk lifecycle, and Android performance also still require runtime validation. No runtime pass is claimed yet.

## Development principles

1. Build one playable vertical slice at a time.
2. Profile on a real Android device before increasing world density or visual effects.
3. Prefer procedural instancing and chunk streaming over thousands of separate nodes.
4. Keep gameplay deterministic where possible and keep random seeds reproducible.
5. Add Rust/C++ native extensions only when profiling proves GDScript is a bottleneck.
6. Use Kotlin only for Android platform integration where Godot APIs are insufficient. C# is an optional future gameplay/tooling route, not a second parallel gameplay stack. Avoid adding languages without a measured reason.
7. Do not add paid APIs, remote asset dependencies, or mandatory online services to the offline single-player foundation.

## Status

**Prototype stage — creature ecology, companion travel, three-slot expedition menu, local save/load, and survival vitals added in source; engine/runtime acceptance pending. Manual platform build workflow is configured but remains unvalidated.**

See [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/TECHNICAL_ARCHITECTURE.md](docs/TECHNICAL_ARCHITECTURE.md) for the full direction.


## Armor and equipment protection

- Add a procedural Frontier Armor Forge beside the starting camp crafting stations.
- Forge three independent equipment slots: helmet, chest armor, and boots.
- Upgrade each slot through Trailweave, Ironbound, and Crystalguard tiers using plant scraps, iron ore, quartz, and Lumen Crystal.
- Route direct player hits through `PlayerController.receive_damage()`; equipped armor reduces those hits by a weighted amount capped at 40% for a complete Crystalguard set.
- Keep armor separate from Trail Cloak thermal insulation. Hunger, dehydration, and body-temperature health loss remain environmental survival effects and are not reduced by armor.
- Persist each equipped slot and the next forge selection; legacy saves restore empty armor slots.
- Add `tests/armor_protection_smoke.gd` for crafting costs, slot progression, damage reduction, save/load, and invalid save values.
- Source validation is documented separately from Godot 4.8 runtime acceptance; this phase has not been device/runtime validated.


## Modular player building — Phase 07 foundation

- Use **N / NEXT** to cycle the Foundation, Wall, Roof, and Pillar blueprints; use **B / BUILD** to place the selected piece on the two-metre world grid in front of the explorer. Android exposes matching NEXT and BUILD touch buttons.
- All pieces use code-generated geometry and collision—no imported 3D models. Foundations, walls, roofs, and support pillars can be combined into modular shelters and base layouts.
- Construction validates the buildable world boundary, ground slope, duplicate piece type/cell, inventory costs, and a 120-piece player-build limit before placement. Failed validation consumes no materials.
- Foundation costs 3 Plant Scraps + 1 Iron Ore; Wall costs 2 Plant Scraps + 1 Iron Ore; Roof costs 2 Plant Scraps + 1 Quartz; Pillar costs 2 Plant Scraps + 1 Iron Ore.
- Placed structures and the selected blueprint are saved in the existing local world/player save slots. Older saves safely load with no player-built structures.
- This is the first construction slice. Storage containers, utilities, production chains, defensive systems, NPC settlements, and civilization progression remain subsequent work.
- Source smoke-test coverage is in `tests/building_system_smoke.gd`; Godot 4.8 runtime and device acceptance remain pending.


## Base storage and water utility upgrade

- The starter base now has a separate **Base Storage Chest** with a 120-unit capacity. It stores all gathered resource types, including ores, crystals, seeds, provisions, compost, and prepared food; the 24-unit Portable Pantry remains a separate carried food-and-water cache.
- Use the **Resource Manifest** to cycle through resource types currently in your pack or chest, the **Store / Take** switch to choose direction, and the **Base Storage Chest** to transfer one item at a time. Only carried pack items are deposited; portable pantry items remain in their own system.
- Base storage uses weighted capacity: Iron Ore and Quartz use two units, Lumen Crystal uses three, and other resources use one or two units. Storage inventory is saved with the world and restored with a capacity-safe clamp.
- The **Rainwater Utility Station** upgrades the rainwater cistern from 8 to 16 units for 6 Iron Ore + 3 Quartz. Existing stored water and irrigation state are preserved; the larger capacity is saved with the world.
- These utilities are starter-base infrastructure. The broader power grid, pipes to player-built structures, automated production chains, and settlement services remain future work.


## Physical Factory Conveyor Network — first slice

- Two fully procedural 3D roller-belt lanes connect the Grain Mill and Field Fabricator output areas to Base Storage. Guard rails, rollers, route labels, and moving cargo crates use built-in Godot geometry; no imported models are required.
- Automated Flour and Precision Component outputs leave a machine only after a matching conveyor cargo record is created. Cargo travels for 4.5 seconds and is delivered exactly once on arrival.
- Destination capacity is reserved while cargo is in transit. Manual deposits and farm automation see the reserved capacity, so they cannot overfill the chest; when capacity is unavailable, output stays in the machine buffer.
- Conveyor cargo sequence, route, item, and remaining travel time are saved and restored. Older saves default to no in-transit cargo.
- Source smoke coverage extends the automated production test with moving visuals, mid-route save/load, capacity reservation, successful arrival, and full-storage protection. Godot 4.8 runtime and Android validation remain pending.


## Factory Input Conveyors and Automatic Sorter — Phase 2

- Each powered production machine now has a dedicated inward lane from Base Storage as well as its existing outward output lane. The twin lanes share a terrain-following route but carry cargo in opposite directions.
- Farm + Factory Automation dispatches complete ingredient batches into individually tracked input cargo records. Wheat arrives at the Grain Mill; Iron Ore and Quartz arrive at the Field Fabricator. A recipe is queued only after all of its required ingredients have reached that station's input buffer.
- Dispatch validates every ingredient, machine input capacity, available job slots, and total belt cargo space before removing any stock from Base Storage. A shipment is persisted with its route, direction, resource, batch identity, quantity, and travel time.
- The Factory Sorter can cycle Balanced, Grain Mill Priority, and Fabricator Priority routing. Balanced mode alternates stations fairly; the selected mode and next balanced station are saved.
- In-transit and buffered inputs count against the station's 24-unit input capacity. Manual queue requests also respect pending conveyor batches. Output cargo alone reserves Base Storage return capacity.
- Source smoke coverage now includes input delivery, multi-ingredient fabrication, sorter priority and persistence, input-capacity protection, and the earlier output conveyor tests. Godot 4.8 runtime and Android validation remain pending.


## Player-controlled factory route gates — Phase 3 foundation

- Add four physical interactable route switches: Grain Mill input/output and Field Fabricator input/output. Players can pause or reopen each lane independently without discarding cargo already in transit.
- Each input route displays and enforces a recipe-specific filter: Wheat for the Grain Mill, Iron Ore + Quartz for the Field Fabricator. Output routes accept only their own finished product.
- The factory sorter now has visible branching junction geometry and live green/open or red/paused route indicators.
- Route open/paused states persist with the world; older saves default every lane to open. Pausing an output route leaves finished goods in the machine buffer, and pausing an input route keeps materials in Base Storage.
- Source smoke coverage is in `tests/factory_route_controls_smoke.gd`. Godot 4.8 runtime and Android validation remain pending until the build workflow completes.
