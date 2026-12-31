# Technical Architecture

## Product target

RIFTBOUND is a 3D open-world game targeting Android and desktop PC. The first builds prioritize stable frame time, responsive controls, readable silhouettes, and atmosphere over raw polygon count.

## Engine and language decisions

### Core runtime
- **Godot 4.8 stable** is the engine and scene/runtime foundation.
- **GDScript** is the initial gameplay and orchestration language. It is native to Godot, fast to iterate, and avoids adding a .NET runtime to the first Android build.
- **Godot Mobile renderer** is the initial rendering path. Keep shaders and materials portable; profile real Android devices before increasing effects.

### Native and platform languages
These are deliberate extension points, not a requirement to make every system polyglot:

- **Rust:** candidate for CPU-heavy procedural world generation, deterministic simulation, or data processing through a Godot GDExtension after profiling.
- **C++:** candidate for engine-level GDExtension work or specialized high-performance systems when Rust or GDScript is not the better fit.
- **C#:** optional future route for selected gameplay or editor tools if a concrete benefit justifies the .NET runtime and Android export complexity.
- **Kotlin:** Android-specific integration such as platform services or native Android plugins when the Godot API does not cover a requirement.
- **Dart:** optional companion tooling only; it is not part of the 3D runtime.
- **C:** only for a tightly scoped native library with a clear ABI and measurable need.

Do not duplicate gameplay systems across GDScript, C#, Rust, and C++. One system must have one authoritative implementation.

## Code-generated asset policy

No external 3D models, model packs, or mandatory remote asset downloads are allowed in the core game. Source geometry is produced in-repository using:
- ArrayMesh and procedural vertex/index buffers for terrain and generated geometry.
- PrimitiveMesh types for initial props, characters, rocks, and architecture.
- MultiMeshInstance3D for repeated vegetation and debris.
- StandardMaterial3D and ShaderMaterial for PBR-like surfaces and visual effects.
- Procedural rigs and animation curves for characters and creatures.
- Generated collision shapes that match the visible world.

Generated meshes may be serialized or cached later to reduce load time, but the generator and parameters remain version-controlled.

## World architecture

1. **World seed:** one reproducible seed controls terrain, biome distribution, resource placement, and procedural variation.
2. **Chunk manager:** future world regions are divided into streamable chunks with explicit lifecycle states.
3. **Generation jobs:** heavy generation is split into bounded tasks; scene-tree mutations happen safely on the main thread.
4. **LOD:** terrain and vegetation detail reduce with distance.
5. **Simulation radius:** expensive NPC and creature logic runs near the player; distant agents use simplified simulation.
6. **Persistence:** save player state and world deltas separately from immutable seed-generated data.

## Streaming terrain implementation
- `WorldBuilder` owns the deterministic height function and world seed. Terrain chunks call that shared function so adjacent chunk edges evaluate to the same height.
- `WorldStreamer` tracks the player's current 64m chunk coordinate, queues missing chunks nearest-first, builds a bounded number per frame, and unloads chunks beyond the active radius plus padding.
- Near chunks use a 33 by 33 vertex grid; outer active chunks use a 17 by 17 grid. Both grids align at shared chunk boundaries.
- Each chunk owns its generated ArrayMesh and matching ConcavePolygonShape3D collision.
- Biome-like vertex colours are derived from deterministic moisture and temperature noise fields. They are visual masks, not yet gameplay biome systems.
- Generation is currently incremental on the main thread. Worker-thread generation is intentionally deferred until thread-safe data generation and main-thread resource creation can be tested.

## Living environment implementation
- `EnvironmentController` owns the runtime `WorldEnvironment`, sky material, and sun light independently of terrain generation.
- A normalized world clock drives sun direction, sky/ground colours, ambient energy, and fog. The initial day is configurable and the cycle defaults to 15 minutes.
- A seeded weather scheduler transitions between clear, overcast, rain, and storm states. Each state blends cloud coverage and lighting targets instead of changing the whole scene abruptly.
- Clouds use one code-authored spatial shader on a large plane that follows the player. Rain uses one GPU particle emitter, capped at 220 particles and centered above the active player.
- Weather transitions set target wind strength and a seeded wind direction. The controller smooths wind intensity, updates rain drift, and broadcasts wind state to the world builder.
- The tree-crown shader uses shared wind-strength and direction uniforms, with a light gust variation; trunks remain stable to avoid excessive motion and vertex cost.
- `WorldBuilder` uses a separate deterministic climate-noise seed to estimate regional temperature, altitude cooling, and temperature zones. The controller adds day/night and weather modifiers for the player's current HUD reading.
- The HUD displays time, weather, approximate in-game temperature/climate zone, and normalized wind intensity. These are game-system values, not a real-world weather forecast.
- `WorldBuilder` derives a stable per-chunk RNG seed from the world seed and integer chunk coordinate. Each 64m chunk attempts to place one to three iron ore, quartz, or rare lumen crystal nodes only on suitable, non-water, non-steep ground and outside protected start/anchor areas.
- Static one-area tree/rock placement has been replaced by deterministic chunk-scoped decoration. `WorldBuilder` creates shared trunk, pine crown, broadleaf crown, and rock meshes/materials once; `WorldStreamer` creates per-chunk `MultiMesh` instances, so vegetation and rocks unload with their owning terrain chunk.
- Tree counts are density-derived from the previous tuning exports. Stable per-chunk seeds place trees only on suitable non-water/non-steep ground and outside the start/anchor clearings. Regional temperature and moisture noise select pine versus broadleaf silhouettes, scale, and tint; the shared crown shader continues to receive live wind parameters.
- Tree trunks, pine crowns, broadleaf crowns, and rocks are batched as separate chunk-owned MultiMesh instances. Small nature props do not cast dynamic shadows in the mobile-first prototype; dedicated collision for trees and rocks is not yet implemented.
- `WorldStreamer` creates the generated resource nodes as children of their owning terrain chunk, so nodes are freed with the chunk. Node meshes use primitive spheres/cylinders and code-authored materials; luminous crystals use emission.
- `ResourceNode` joins the shared interactable group and uses repeated E/Use strikes to mine ore. Iron requires two Stone Pickaxe hits, Quartz three, and Lumen four; higher pickaxe tiers add mining power. `WorldBuilder` records stable partial-hit counts, marks completed IDs as collected, and persists both completed and in-progress mining state in the local save slot.
- `ToolWorkbench` is a code-generated interactable near the starting shelter. It upgrades Stone → Iron for 6 Iron Ore + 3 Quartz, then Iron → Crystal for 10 Iron Ore + 6 Quartz + 2 Lumen Crystals. The player's pickaxe tier and generated hand tool are restored from the player save payload.
- `WorldBuilder.get_chunk_gatherable_spawns` deterministically places edible wild-berry bushes in suitable moist lowlands and rarer clear springs on gentle, low-elevation ground. Their silhouettes and surfaces use primitive meshes and authored materials, with no imported plant or water models.
- `RenewableGatherable` uses the shared E/Use interactable contract. Berry bushes add two or three `wild_food` portions; clear springs add two `clean_water` portions. Rations remain the stronger food item, while wild berries restore a smaller hunger amount when no ration remains.
- Each stable gatherable ID has a source-specific Unix-time cooldown (four minutes for berries and six minutes for springs). Shore fishing spots use the same saved cooldown registry (five minutes) and yield two raw-fish portions; unloading a terrain chunk does not reset the source.
- `FishingSpot` creates a small procedural shore marker/ripple and uses the shared E/Use interaction to add raw fish. `CookingCampfire`, generated beside the frontier start, converts one raw fish into one cooked fish. Cooked fish restores 52 hunger and is selected before ration/berry food by F/FOOD. Raw and cooked fish are part of the normal player inventory save payload.

- The player tracks iron, quartz, and lumen totals in the active expedition and the HUD shows the current pouch. Inventory and collected-node state persist in the selected save slot; crafting, expanded storage, and resource respawn timers remain future work.
- `EnvironmentAudio` synthesizes three mono PCM `AudioStreamWAV` loops in code (wind, forest rustle, rain) at 16 kHz. Volume targets blend from live wind strength, daylight, and weather; one shared positional player handles bird chirps to avoid creating one audio player per bird.
- `WorldBuilder` deterministically chooses zero, one, or occasionally two songbirds per chunk using the world seed, regional moisture, temperature, elevation, and protected clearings. `WorldStreamer` attaches each bird to its owning chunk; unloading the chunk removes the bird actor.
- `WildlifeBird` uses a low-poly code-generated body and animated wings, flies in a small orbit around its generated habitat point, and requests occasional spatial chirps through the environment controller. The first songbird slice is ambient wildlife only: no capture, damage, or flock AI. Ground-dwelling herbivore and predator simulation is documented separately below.


## Creature ecology first slices
- `WorldBuilder` selects Mossback lowland or Ridgehorn highland herbivores deterministically from the world seed, chunk climate, and elevation. Mossbacks prefer temperate, moist lowlands; Ridgehorns prefer cooler, higher, rockier slopes. Each candidate is checked against the species' height, temperature, moisture, slope, and protected-area constraints.
- Suitable chunks can spawn a same-species pair. Their stable IDs include chunk coordinates, species, and group index; paired spawn points are clustered so the creatures can react socially without requiring cross-chunk state.
- `WorldStreamer` owns each creature under its terrain chunk, so unload frees the agents. Each populated chunk owns one lightweight `CreatureHerd` coordinator. Existing initial-chunk creatures receive the player target after player creation, and new chunks receive it during streaming.
- `CreatureAgent` builds two distinct low-poly quadruped body plans entirely from primitive meshes. Mossback is a compact, broad herbivore; Ridgehorn has longer legs, a taller neck, a lighter highland coat, and longer swept horns. Both animate their head, tail, and four legs procedurally without imported models, rigs, or animation assets.
- Each species has separate habitat ranges, observation distance, alert radius, roam speed, and flee speed. The current movement uses bounded direct steering, not NavigationServer pathfinding or physical creature collision.
- The chunk-local `CreatureHerd` receives a first-alert event and forwards it to valid members within 26m. Nearby animals flee from the same threat position. Members unregister when they leave the scene tree, preventing stale group entries during chunk unload.
- Players can observe either species through the existing interaction system. Per-object observation ranges preserve the existing 4.6m resource interaction default; Field Notes tracks each discovered species once per expedition and is included in the local save slot.
- A wild herbivore can be bonded by offering Lumen Crystals through the same interaction. Mossback requires two offerings; Ridgehorn requires three. Each successful offering consumes one item from the player's resource pouch and grants a 12-second calm window while bond progress is incomplete. The interaction prompt exposes current progress and the remaining species-specific requirement.
- On completion, `WorldBuilder` records the creature's stable ID, species, display name, current world position, training rank, and FOLLOW/STAY command for the active expedition and persists it in the selected save slot. The agent gains a small code-generated glowing sigil and follows the player at a short offset. Bonded creatures are excluded from the predator prey registry and ignore herd alarm flee signals.
- FOLLOW companions can move beyond their origin chunk. `CreatureAgent` requests transfer when its world position crosses a 64m chunk boundary; `WorldStreamer` reparents the live actor into the destination chunk while preserving its global transform and registering it with the destination herd coordinator. If the destination is not ready, the request is queued and the source chunk is temporarily protected from unloading.
- Chunk spawning suppresses the companion's original deterministic wild spawn and instead reconstructs it from its saved world position. Position and FOLLOW/STAY command are refreshed on transfer and on chunk unload; a recreated companion resumes the recorded command. The companion's stable record is included in the local save, so it returns in its saved chunk with its previous command after the application restarts.
- Each populated creature chunk also receives up to two deterministic food patches. Mossbacks consume generated grass tufts; Ridgehorns consume low-profile alpine moss. Patches hold three servings, visually deplete when exhausted, and regrow after 24 seconds.
- The chunk-local herd coordinator owns a small registry of food sources and returns the nearest available patch compatible with a species. Hungry agents periodically request a nearby patch, move to it, consume one serving, and enter a short eat animation. This avoids scanning every resource or patch every frame and lets food disappear naturally when its chunk unloads.
- A chunk can rarely add one code-generated Shadeprowler only when it already contains a herbivore group. The predator is placed in the same chunk and outside protected start/anchor clearings. The herd coordinator exposes a bounded nearest-prey lookup over registered herbivores; predator AI refreshes its target on a timer rather than scanning every frame.
- Shadeprowler has patrol, pursue, attack, and rest states. Pursuit is local and capped; bite attacks are timed, not per-frame. Herbivores have three health points, flee and abandon food when hit, and are removed from the active scene on defeat. Predators do not target the player and do not persist across chunk unloads.
- `tests/creature_ecology_smoke.gd` is a headless SceneTree test source for deterministic herbivore/predator spawns, habitat bounds, group size/spacing, interaction ranges, Field Notes records, grazing food placement and depletion, Mossback and Ridgehorn bonding thresholds, Follow/Stay companion commands, cross-chunk transfer and position/command restoration, non-lethal capture/relocation, two-rank Trail Training, session record restoration, prey selection, damage/flee response, defeat handling, and herd alarm propagation. It is included for a Godot 4.8-capable validation host; no installation or terminal action is expected from the project owner, and no runtime pass is claimed here.
- Still out of scope: predator loot/harvest, persistent simulation of distant creature needs, and advanced navigation.


- A calm wild Mossback or Ridgehorn can be secured through the Field Capsule without damage. One Lumen Crystal starts a 12-second calm window; one Quartz is consumed to stabilize a successful capture. Only one creature can be carried at a time. Tamed, dead, uncalmed, or already-carried targets are rejected.
- `WorldBuilder` holds transport records with stable wildlife IDs, original habitat suppression, and release coordinates. These records are saved in the active local slot. Safe release search checks the species' altitude, temperature, moisture, slope, and protected clearing constraints. `WorldStreamer` omits captured IDs from their original deterministic habitat and streams released records into their destination chunk; the released creature can be reconstructed after an application restart.
- Desktop uses `C`; Android uses a dedicated CAPSULE button. The same action captures a nearby calm wild creature when empty and releases the carried creature when occupied. Carry data and relocation records are persisted in the selected local save slot.
- Bonded companions support two Trail Training ranks stored in the WorldBuilder record and persisted in the selected local save slot. Rank 1 costs 2 Quartz and rank 2 costs 3 Quartz; the companion must be bonded and within 4.8m. Rank 1 raises follow speed from 2.5 to 3.05 and tightens trailing gap from 2.35m to 2.0m; rank 2 raises follow speed to 3.6 and tightens the gap to 1.65m. Training is restored by the creature ready path after chunk recreation. The training action is T on desktop and a dedicated TRAIN button on Android.

## Build and export workflow

- `export_presets.cfg` defines Android (ARM64), Windows Desktop (x86_64), and Linux/X11 (x86_64) debug exports.
- `.github/workflows/manual-builds.yml` is triggered only by `workflow_dispatch`. It has no push, pull-request, tag, release, or scheduled trigger. The owner chooses one platform or all platforms from the GitHub Actions Run workflow form.
- The Android job provisions Java 17 and Android SDK components, then Godot 4.8.0 plus matching export templates. Windows and Linux export jobs use the same pinned engine/export-template version.
- Build outputs are temporary GitHub Actions artifacts with a one-day retention period. They are debug builds; the Android preset uses the debug signing key and is not a Play Store release.
- Workflow source and preset presence are repository-verified only. The first manual run and target-device smoke tests are still pending.

## Persistent local save system

- `SaveManager` manages three independent versioned JSON slots under `user://riftbound_saves/slot_1.json` through `slot_3.json`, each with a dedicated backup and temporary write file.
- Schema version 1 contains the world seed, collected deterministic resource-node IDs, Field Notes discoveries, bonded companion IDs/species/positions/commands/training ranks, captured or released creature transport records, player world position and heading, camera mode/orientation/sensitivity, resource inventory (including food rations and clean water), survival vitals, and the currently carried Field Capsule record.
- The title menu provides Continue (most recent valid slot), New Expedition (with occupied-slot overwrite confirmation), and Save Slots (load or delete). New expeditions receive a fresh world seed.
- Existing single-save files are detected as a legacy Slot 1 expedition and copied into Slot 1 on first load. The original legacy files are kept until Slot 1 is explicitly deleted.
- The payload contains only JSON-safe primitives and arrays. The initial Rift Anchor completion flag and survival vitals are saved with world/player progress; world-space `Vector3` values are encoded as three-number arrays and restored with validation.
- Every 60 seconds the game writes a checkpoint. Desktop can request a save with F5; Android has an on-screen SAVE action. The game also attempts a save when it receives an application-paused or window-close notification.
- Writes go to a temporary file first. The previous save is moved to a backup before the temporary file is promoted; a failed promotion attempts to restore the previous save. Startup validates the JSON structure and schema version, then falls back to the backup when the primary file is invalid.
- Saves are device-local only. No account, network, or cloud sync is required. Procedural terrain is regenerated from the saved seed; creature hunger/health, weather clock, mission progression beyond the current prototype, and arbitrary building edits are not yet persisted.
- `tests/persistence_smoke.gd` covers JSON schema round-trip, three-slot listing/selection, menu Continue/New Expedition/overwrite confirmation, world seed, collected resources, Field Notes, companion training/position/command, transport registry, player transform/camera, inventory, survival vitals, carried creature, malformed JSON, unsupported versions, and invalid slot IDs. `tests/survival_vitals_smoke.gd` covers vitals drain/recovery, food/water consumption, weather exposure, critical penalties, and stat restoration. `tests/thermal_protection_smoke.gd` covers clothing insulation, sheltered heat moderation, the generated shelter footprint, and gear save/load. `tests/mining_progression_smoke.gd` covers ore hardness, repeated strikes, partial progress persistence, workbench costs, tool tiers, and save restoration. `tests/fishing_cooking_smoke.gd` covers shore source determinism, fishing cooldown persistence, raw-fish inventory, and the explicitly selected optional fish recipe. `tests/plant_based_cooking_smoke.gd` covers Wheat-to-Flour milling, all plant-based recipes, ingredient consumption, selected-recipe persistence, plant-meal nutrition priority, missing-ingredient protection, and optional fish. Source tests still require execution in Godot 4.8 before runtime acceptance.

## Survival vitals first slice

- `SurvivalVitals` is a lightweight `RefCounted` gameplay component owned by `PlayerController`; it has no per-frame scene node or external service.
- Health, stamina, hunger, hydration, and body temperature are bounded values from their defined ranges. Stamina drains during sprinting, regenerates while walking/resting, and gates sprint availability. Low health, hunger, or hydration gradually reduces movement speed.
- Hunger and hydration decay over real in-game seconds. Severe starvation and dehydration damage health. Stable well-fed, hydrated, and temperature-safe conditions provide a very slow health recovery.
- Core temperature is drawn toward an exposure target calculated from the environment controller's current regional temperature, wind, and rain. Sustained hypothermia or heat stress damages health. The starter Trail Cloak reduces cold wind/rain exposure and is saved as a player equipment level. The generated Wayfarer Shelter is placed near the starting area; the world builder exposes a deterministic sheltered-footprint query that moderates cold and heat exposure. Craftable clothing upgrades, portable shelters, and equipment durability remain future work.
- A new expedition starts with three food rations and three clean-water portions. Rations restore hunger; clean water restores hydration and slightly cools an overheated core. Desktop controls are F (eat) and G (drink); Android exposes FOOD and WATER buttons. Renewable food and water gathering are not implemented yet, so the starter stock is intentionally finite for this slice.
- Existing pre-survival saves that lack food/water inventory keys receive the same starter kit during load. Vitals and consumable counts are serialized in the existing slot payload without breaking older schema-version-1 files.
- `tests/survival_vitals_smoke.gd` is a headless SceneTree source test covering drain, stamina recovery, consumption, thermal exposure, starvation/dehydration damage, critical-state handling, and save-state restoration. Godot runtime execution is still pending.

## Rendering and performance

- Prefer instanced geometry over one Node3D per plant or stone.
- Avoid real-time shadows on every small prop.
- Use distance culling and conservative visibility ranges.
- Keep material count low and batch repeated surfaces.
- Use compressed, generated data where it reduces memory without making world generation nondeterministic.
- Maintain mobile quality tiers: Low, Balanced, and High.
- Set measurable budgets after profiling on actual devices; do not claim a frame rate without a test.

## Player controller details
- CharacterBody3D owns movement and collision; movement uses acceleration, braking, air control, floor snap, and a short coyote-time window.
- The visual explorer is a procedural rig made from code-generated mesh primitives. Limb pivots animate from movement speed and a deterministic gait clock.
- Camera obstruction is resolved with a physics ray from the camera pivot to its desired offset; the camera eases toward a safe position.
- Look sensitivity is adjustable at runtime from keyboard and Android touch controls. Invert-Y is exposed as a controller setting for a future settings UI.

## Gameplay modules

Keep modules independent and data-driven:
- Player movement, first-person/third-person camera modes, and input.
- Interaction and world objects.
- Terrain, biomes, and streaming.
- Creature ecology and companion progression.
- Survival, inventory, crafting, and farming.
- Building and settlement simulation.
- Vehicle and spacecraft physics.
- Mission, narrative, and progression.
- Save/load and options.
- Optional networking.

## Testing gates

Every phase should include:
- Project opens in the pinned Godot stable version.
- Main scene starts without script/parser errors.
- No missing required resource paths.
- Input and interaction smoke tests.
- Android export/import check when Android-facing code changes.
- Performance sampling on a physical target device before increasing world complexity.

## Current prototype limitations

The initial frontier is a single generated terrain region, not yet a streamed infinite world. The character is a code-generated placeholder mesh, not a final animated human model. Mobile touch movement and actions are scaffolded, but camera feel, UI scaling, and device performance still need physical-device validation.


## Farming and food-choice implementation
- Three fixed starter plots are code-generated beside the shelter and use the shared interactable system.
- Plot state is owned by WorldBuilder and persisted as validated plot IDs with Unix planting/watering timestamps. Growth takes four minutes after watering and continues while the app is closed.
- A crop consumes one matching starter/recovered seed and one clean-water portion (or one stored rainwater portion through automatic irrigation); crop-specific growth and yields are described in the Seasonal crop system section.
- The FOOD action prioritises vegetables and gathered berries before ration and cooked fish. Hunting, fishing, and meat are optional activities, not survival gates. No dietary identity question or forced choice is presented.


## Orchard and renewable fruit
- `WorldBuilder` deterministically proposes at most one harvestable fruit tree per suitable chunk from the world seed, regional temperature, moisture, elevation, slope, and protected-area checks.
- `WorldStreamer` owns the fruit-tree actors under their terrain chunk. Trees, trunks, canopies, branches, and fruit meshes are generated in GDScript; no external models are required.
- Regional temperature selects Red Apple, Wild Plum, or Golden Citrus. Harvest grants two generic orchard-fruit servings; one stable renewable-source ID uses the shared seven-minute cooldown store and is persisted with world state.
- Orchard fruit restores hunger and is prioritised with vegetables and berries before ration or fish. Hunting and meat remain optional.


## Compost and soil fertility
- Vegetable and orchard harvests add one plant-scrap item. A code-generated starter compost bin converts three scraps into one compost item.
- Compost can be applied to a watered crop before maturity. Each starter plot has a saved soil-fertility rank from 0 to 2; each compost application adds one rank.
- Mature crop yield is based on its crop definition plus the current fertility rank. After harvest, fertility decreases by one rather than resetting completely. This keeps compost optional and gives a modest, bounded benefit.
- Player inventory persists plant scraps and compost; WorldBuilder persists plot fertility separately from active crop growth records. Old saves default both new inventory counts and all fertility ranks to zero.

## Irrigation and rainwater management

- A generated cistern is owned by the starter WorldBuilder farm and receives the live environment controller reference from `main.gd`.
- The cistern reads the current rain-strength value and forwards elapsed time to WorldBuilder. Rainfall adds fractional progress; each 34 rain-intensity-weighted seconds grants one water portion up to an eight-portion capacity.
- Procedural channels connect the cistern to all three starter plots. The channels are generated as simple batched-style mesh pieces, with no imported assets or extra scene dependencies.
- Automatic irrigation is enabled by default. At a 22-second service interval, it waters the next planted/unwatered starter plot and consumes one stored rainwater portion. The cistern interaction toggles automation; when the tank is empty or automation is off, the existing manual clean-water watering path remains available.
- WorldBuilder saves the stored units, fractional rainfall progress, and automation preference. Restore clamps the tank to capacity, bounds fractional progress, and defaults older saves to an empty cistern with automation enabled.
- `tests/irrigation_water_smoke.gd` covers rain collection thresholds, capacity/state persistence, automatic watering, irrigation consumption, manual fallback, cistern interaction, and live environment wiring. Source assertions require Godot 4.8 execution before runtime acceptance.


## Seasonal crop system

- `WorldBuilder` owns a four-season calendar (Spring, Summer, Autumn, Winter). A season lasts 1,800 real seconds, equivalent to two current 15-minute in-game day cycles. Season index and elapsed time are saved; the saved Unix timestamp allows bounded offline catch-up when an expedition is reopened.
- Three data-driven crop definitions are authoritative: Wheat (Spring/Autumn), Carrot (Spring/Autumn/Winter), and Tomato (Spring/Summer). Each defines its seed resource, food resource, safe and ideal temperature bands, base growth duration, base yield, and hunger restoration.
- `CropSeedRack` joins the shared interactable group and cycles the player's selected crop among seed types the player owns. The selected seed and all typed seed/food resources are part of the player save. Existing generic `crop_seed` stock remains a planting fallback for legacy saves.
- `WorldBuilder.can_plant_farm_crop` applies season and local regional-temperature checks. `get_crop_growth_duration` starts from the crop's base time and applies penalties for non-ideal local temperature and low regional moisture. Watering stores an explicit ready-at Unix timestamp, so the selected duration survives chunk/scene recreation and application closure.
- `FarmPlot` creates distinct Wheat, Carrot, and Tomato silhouettes using procedural meshes. Harvest yields the crop-specific food item and replacement seed plus plant scraps; soil fertility remains an optional additive yield bonus. Player FOOD prioritises existing vegetables and all three crop foods, then fruit/berries, before ration or cooked fish. No dietary identity prompt or mandatory hunting/meat path is introduced.
- Older crop records without a crop type are restored as Carrots with their legacy four-minute growth deadline. Typed records are validated and saved crop deadlines are bounded; older generic seeds remain usable for planting any currently selected crop.
- `tests/seasonal_crops_smoke.gd` adds source assertions for season rollover/offline persistence, crop definitions and season/climate gates, growth modifiers, seed rack interaction, typed inventory/save behavior, crop-specific food rewards, and legacy compatibility. These assertions require execution in Godot 4.8 before runtime acceptance.


## Plant-based cooking and kitchen workflow

- `GrainMill` and `KitchenRecipeBoard` are code-generated interactables created beside the starter camp. The mill converts two `wheat_food` portions into one `wheat_flour`; this is an explicit inventory transformation, not a hidden recipe side effect.
- The Recipe Board cycles a persistent selected recipe. The campfire cooks only the currently selected cookbook recipe. The default is Wheat Flatbread; cooked fish is present as a separate explicit optional recipe and is never selected automatically.
- Plant recipes: Wheat Flatbread consumes one flour and one clean-water portion for two servings; Garden Stew consumes one generic vegetable, one carrot, and one tomato; Orchard Fruit Bowl consumes two orchard fruits and one berry portion for two servings; Roasted Vegetables consumes two generic vegetables and one tomato. All four recipes are plant-based.
- Ingredient availability is validated before any ingredient is consumed, preventing partial-loss or free-output cases. Each prepared meal has a separate inventory key, serving count, and nutrition value; those values are bounded by `SurvivalVitals.consume_crop_food`.
- `PlayerController` persists the selected recipe and flour/prepared-meal inventory. The FOOD action prioritises cooked plant meals before raw vegetables, grains, fruit, berries, rations, and optional cooked fish. No dietary identity question or required hunting/fishing/meat step is added.
- `tests/plant_based_cooking_smoke.gd` covers milling, all four plant-based recipes, cookbook cycling, cooked-meal nutrition priority, selected-recipe/inventory save restoration, missing-ingredient protection, and the explicitly selected optional fish recipe.



## Advanced food preservation and expedition provisions

- `FoodDryingRack` and `FoodPreservationBoard` are procedural interactables spawned in the starter frontier camp. The Board cycles the active preservation recipe; the Rack executes that recipe.
- Sun-dried Berries convert three `wild_food` portions into two `dried_berries` servings. Dried Orchard Fruit converts two `orchard_fruit` into two `dried_fruit` servings. Dried Garden Vegetables convert one `farm_food`, one `carrot_food`, and one `tomato_food` into two `dried_vegetables` servings.
- `PlayerController` validates every ingredient before consuming the batch, saves the selected recipe, restores all preserved inventory keys from local save data, and validates legacy/unknown recipe IDs by falling back to dried berries.
- The FOOD action prioritises cooked meals first, then preserved plant provisions, then fresh foods and optional cooked fish. This stage adds shelf-stable inventory products; it intentionally does not claim to simulate spoilage or a time-based decay system.
- `tests/food_preservation_smoke.gd` covers station interaction, all three recipes, ingredient safety, selection/inventory save restoration, and hunger/food priority. Runtime acceptance still requires Godot 4.8.



## Portable Pantry and smart food storage

- `PlayerController` owns a player-carried `_pantry_inventory` separate from the active resource pouch. It persists under `pantry_inventory` in the existing player save; old saves default to an empty pantry.
- Pantry capacity is 24 weighted units. Rations, water, fish, flatbread, and prepared meals weigh two units per portion; fresh produce, flour, and dried provisions weigh one. Only whitelisted food/water resources can be stored.
- `PantryManifestBoard` cycles to an available food/water type, `PantryModeSwitch` toggles Store/Take, and `PortablePantryDock` moves one portion per interaction. Failed stores leave the carried inventory untouched.
- `get_resource_count` reports carried plus pantry stock for food resources. `consume_resource` consumes the carried pouch first, then pantry stock; this makes stored ingredients and meals available while travelling, not only beside the camp dock.
- HUD inventory status shows total available stock and current pantry capacity use. The selected item, transfer mode, and stored quantities are restored with player save data.
- `tests/portable_pantry_smoke.gd` covers item selection, storage and retrieval, weighted capacity enforcement, save/load, legacy compatibility, and FOOD action use from the portable pantry. Godot runtime acceptance remains pending.



## Equipment durability and repair

- Stone, Iron, and Crystal Pickaxes have 80, 120, and 160 durability respectively. Each accepted resource-node strike consumes one durability; rejected hits or attempts against already-collected nodes do not wear the tool.
- A broken pickaxe has zero mining power and cannot damage resource nodes. `ResourceNode` checks tool usability before asking the world to apply a mining hit.
- The Frontier Workbench is also the Repair Bench. Interaction repairs a damaged tool before considering an upgrade. Stone repair costs four `plant_scraps`; Iron repair costs two `iron_ore` and two `plant_scraps`; Crystal repair costs three `iron_ore`, two `quartz`, and one `lumen_crystal`. Costs are validated before any resource is consumed.
- Repairs restore full condition. Upgrading to a new tier also supplies a full-condition tool. Tool tier and durability are saved together; old saves without a durability field default to full condition for their current tier.
- The inventory HUD includes current pickaxe condition. `tests/mining_progression_smoke.gd` validates mining wear, breakage, tiered repair costs, upgrade resets, and save/load. Runtime acceptance still requires Godot 4.8.


## Armor and incoming damage

The player controller owns three independent armor tiers (`helmet`, `chest`, and `boots`). Tier data and material costs are defined in `player_controller.gd`; forging occurs at the procedural `ArmorWorkbench`. The per-slot protection contributions are added and clamped to 40%, then applied in `PlayerController.receive_damage()` before damage reaches `SurvivalVitals.take_damage()`. Any future player-targeted melee, projectile, or creature attack must call this controller entry point instead of applying direct-hit damage to SurvivalVitals.

Armor protection is deliberately separate from `thermal_gear_level` and the SurvivalVitals clothing-insulation calculation. Starvation, dehydration, and temperature exposure continue to reduce health normally. Equipped slot tiers and the next forge-selection index are stored in the player save; missing armor data in older saves restores empty slots. All armor meshes are generated from primitive Godot geometry at runtime.


## Modular player construction

Player construction uses a two-metre X/Z grid. `PlayerController` stores the selected blueprint and exposes desktop/mobile build actions. `WorldBuilder.place_building_piece()` derives a target cell in front of the actor, checks the frontier boundary, four corner height samples, duplicate type/cell records, material availability, and the global piece cap before consuming ingredients. Accepted pieces are recorded as plain JSON-safe dictionaries (`type`, `cell_x`, `cell_z`, `rotation_step`) and instantiated by `BuildingPiece`, a code-generated StaticBody3D with primitive meshes and collision shapes. Quarter-turn rotation is stored as an integer step, not a floating transform.

The world save owns placed structure records; the player save owns the selected blueprint. During world initialization, saved records are restored after terrain configuration, so each piece uses the deterministic terrain height for its grid cell. Missing building data in older world saves defaults to an empty base. Construction is bounded to 120 pieces in the current foundation slice. Storage, production, utilities, and NPC civilization systems are intentionally separate follow-up slices.


## Base power generation and distribution

- `EnvironmentController.get_solar_generation_factor()` exposes the current daylight curve multiplied by the live weather sunlight factor and cloud transmission. Solar power therefore falls to zero at night and is reduced by overcast, rain, and storms using the same state that drives the world lighting.
- `WorldBuilder` owns the base battery and distribution state. The solar array charges a 180-unit battery at a bounded rate of 0.64 energy units per second at full clear-sky output. The starter buffer is 18 units; old world saves without power keys migrate to that safe starting amount.
- The Power Distribution Board toggles base loads without stopping solar charging. Power energy and grid state are included in world save data and clamped during restore.
- Initial consumers are the Grain Mill and Field Fabricator. A mill batch requires two Wheat and six stored power units; fabricating one Precision Component requires two Iron Ore, two Quartz, and ten power. Power and ingredients are validated before each batch is completed; grid-off, reserved-load, or low-energy attempts do not remove ingredients.
- The Solar Array, Battery, and Distribution Board are primitive-geometry interactables created at runtime. The HUD shows grid state, stored charge, and current solar availability. Dedicated station queues and controls are implemented in the Production queues and station buffers section; generator/battery upgrades remain planned.

## Power generation and storage upgrades

- Solar Generator tier 1/2/3 generates 0.64/0.92/1.28 power units per second at full clear-sky sunlight. The existing EnvironmentController daylight and weather transmission factor still scales all tiers; upgrades do not generate power at night.
- Battery tier 1/2/3 stores 180/300/480 energy units. A battery upgrade preserves current charge and only raises the cap; it does not grant free energy.
- Solar and battery upgrades are independent. Solar costs for tiers 2/3 are respectively 8 Iron Ore + 5 Quartz + 1 Precision Component, then 12 Iron Ore + 8 Quartz + 3 Precision Components + 1 Lumen Crystal. Battery costs are 6 Iron Ore + 8 Quartz + 1 Precision Component, then 10 Iron Ore + 10 Quartz + 2 Precision Components + 2 Lumen Crystals.
- Upgrade interactions validate the full recipe against carried inventory plus Base Storage before removing any resources. Failed or max-tier upgrades leave materials and battery charge unchanged. Solar tier, battery tier, and energy persist in the world save; older saves restore both systems at tier 1 and clamp charge to the corresponding capacity.

## Power load management and precision fabrication

- The base power manager recognises `grain_mill` and `field_fabricator` as explicit consumer IDs. Balanced mode allows either load to consume available charge. Mill Priority or Fabricator Priority protects a 24-unit reserve from the non-priority consumer; the priority consumer can still use the protected portion. The Power Priority Selector cycles the three profiles independently from the global grid ON/OFF board.
- The Field Fabricator converts two carried Iron Ore and two carried Quartz into one saved `precision_component`, using ten stored power units. It validates both inputs before requesting power, and the new resource is accepted by the player inventory and weighted Base Storage Chest. Unknown load IDs and priority modes are rejected.
- Grid state, battery energy, and selected priority profile persist in the world save; unknown/legacy priority values safely restore as Balanced. Precision Components persist in the player inventory and can be stored in the Base Storage Chest.

## Production queues and station buffers

- WorldBuilder owns a fixed production-state record for the Grain Mill and Field Fabricator. Each machine has a stopped/running flag, a FIFO queue, current-job progress, a persisted power_paid flag, and an output buffer.
- A queue accepts at most five jobs and at most 24 weighted input units. A job stores a known recipe ID whose ingredients have already been reserved transactionally: the carried pack is used first, then matching Base Storage inventory. All input counts are validated before either store is modified. The queue reservation therefore persists as a compact recipe record rather than duplicating resource stacks.
- Each station has an eight-weighted-unit output capacity. Finished products remain in the station until collected into the player's pack. If the output buffer cannot accept another product, processing pauses before it requests power. If the pack rejects collection, output is not removed.
- Dedicated generated control switches toggle each station without adding more mobile HUD buttons. Machine interaction queues one batch when no output is ready; once an output exists, the same interaction collects one item. The control switch reports current running state, queue count, input use, output use, and waiting/paused conditions.
- A job consumes its recipe's stored power once when processing begins, then advances over six seconds for milling or eight seconds for fabrication. Stopping preserves progress and paid-power state. Save/load sanitizes station IDs, recipe IDs, queue length, input/output capacity, progress, and output item IDs; legacy saves default to empty stopped queues.

## Automated farm-to-factory production

- `WorldBuilder` owns a saved master automation toggle and a bounded 2.5-second automation tick. The generated Farm + Factory Automation Hub enables or pauses automation for both powered production stations.
- Mature starter-farm crops are harvested only after the entire produce + one seed + plant-scraps reward fits the weighted Base Storage capacity. If the storage is full, the crop remains in its plot; no harvest reward is discarded.
- When automation is enabled and the crop remains plantable in the current season/temperature, a stored matching seed and active rainwater irrigation can automatically replant and water the same plot. If those conditions are missing, the seed remains stored and the harvested produce is still kept.
- Grain Mill and Field Fabricator jobs can be created directly from Base Storage after all recipe inputs and queue capacity validate. Completed outputs are moved back to Base Storage only when their weighted item capacity is available; otherwise they remain in the station output buffer.
- Automation state is world-saved. Restoring an enabled automation record also resumes the station run flags; missing keys in legacy saves default to automation off.

## Base storage and water utilities

The world save owns `base_storage_inventory`, a weighted 120-unit store separate from the player's carried resource dictionary and the portable food pantry. The Resource Manifest and Store/Take switch update player selection state, while the Base Storage Chest delegates one-item transfers to `WorldBuilder.transfer_base_storage_resource()`. Deposits require a matching carried stack and enough capacity before the stack is removed; withdrawals add the item to the player before decrementing the world store. Only resource IDs from the explicit storage allowlist are accepted. Restore clamps every item to the remaining weighted capacity.

The Rainwater Utility Station upgrades the cistern capacity tier from 1 (8 units) to 2 (16 units), consuming 6 Iron Ore and 3 Quartz only after all costs validate. The tier is world-saved and loaded before the stored water amount is clamped. Rain collection, fill ratio, and irrigation status all query the current tier capacity, preserving existing irrigation behavior for older saves that omit the tier. This upgrade does not yet represent an electrical power grid or pipe network; those remain later Phase 07 slices.


## Physical factory conveyor network

WorldBuilder creates a procedural FactoryConveyorNetwork with one output route per powered production station. Each route is a polyline over sampled terrain heights and is assembled from primitive mesh decks, guard rails, and rollers. Cargo crates are lightweight visual nodes placed along the route according to a saved travel-progress fraction; resource ownership remains in WorldBuilder, not in the visual nodes.

The _dispatch_one_production_output() transaction validates the station recipe, output buffer, cargo queue limit, and weighted free capacity before removing one finished item from the station buffer. The item is then represented by a bounded cargo record with a unique sequence, station route, resource ID, quantity, duration, and remaining time. The corresponding weighted storage space is reserved immediately. On arrival, the cargo record is removed and the exact item is deposited once; if a future storage rule rejects delivery, the record is restored rather than discarded.

get_base_storage_available_units() subtracts in-transit reservations. This same capacity query is used by player deposits and farm automation, preventing them from spending space already promised to cargo. Save/load validates the station-to-output mapping, resource allowlist, queue cap, sequence uniqueness, time bounds, and reserved capacity. Legacy world saves restore an empty conveyor queue. This first slice is intentionally output-only; input belts, junctions, sorters, and player-assignable routes remain planned.


## Factory input conveyors and automatic sorting

The factory conveyor network now builds paired inward/outward lanes for both production recipes. The inbound lane starts at Base Storage and terminates at its assigned machine; the outbound lane returns finished Flour or Precision Components to storage. Cargo visuals share the route geometry but carry a direction field so they move along the appropriate lane.

Automated input dispatch is a batch transaction. Before any Base Storage count is decremented, the station recipe, complete ingredient quantities, input-capacity use, pending job slots, and free conveyor cargo slots are validated. Ingredients are then removed from storage and represented by separate per-resource cargo records that share a batch ID. Cargo is accounted against the destination station's input capacity while travelling. Each arrival adds its resource to that station's input buffer; a job is appended only when the entire recipe is present. This preserves material ownership through partial deliveries and mid-route save/load.

get_production_input_used_units() includes queued recipe reservations, the station input buffer, and all inbound cargo for that station. Manual queue operations count pending input jobs when checking job slots. The input buffer, pending batch count, cargo direction, resource, sequence, batch identity, and remaining travel time are persisted and validated on restore. Legacy saves default to empty input buffers and no inbound cargo.

The generated Factory Sorter is an interactable routing controller. Balanced mode alternates the next station after each successful shipment; Grain Mill Priority and Fabricator Priority attempt the chosen station first. The selected mode and the next balanced station are saved. Output cargo alone reserves Base Storage return capacity because input cargo has already left storage and is charged to the machine input buffer.


## Player-controlled factory routes and resource filters

Four saved route gates control Grain Mill input, Grain Mill output, Field Fabricator input, and Field Fabricator output independently. Each gate is an interactable at the corresponding machine lane. Closing an input gate prevents new ingredient batches from being removed from Base Storage; closing an output gate leaves finished goods safely buffered. Cargo already in transit is allowed to finish, avoiding stranded or duplicated resources.

The input route filter is recipe-backed rather than a free-form string: the Grain Mill route accepts only Wheat, while the Field Fabricator route accepts Iron Ore and Quartz. Outbound routes accept only the finished resource named by their station recipe. The generated sorter adds visible branch arms and route indicators; green means open and red means paused. Route gate states are stored in the world save. Missing route-state keys in older saves default to open so existing automated production remains compatible.
