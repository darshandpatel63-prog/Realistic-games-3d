# RIFTBOUND — Production Roadmap

The game is developed as one repository and one coherent project. Each milestone must end with a runnable build, a focused test pass, and a short technical review before the next feature expands scope.

## Phase 01 — Playable frontier foundation
- [x] Godot project and main scene.
- [x] Procedural height-field terrain and terrain collision.
- [x] Code-generated vegetation and rocks using MultiMesh instancing.
- [x] Sky, sunlight, atmospheric fog, and water plane.
- [x] Third-person player capsule controller and camera.
- [x] First-person / third-person camera toggle.
- [x] Desktop input and Android touch controls.
- [x] Interactable Rift Anchor and objective HUD.
- [ ] Run in Godot 4.8 editor and validate on a physical Android device.
- [ ] Tune initial frame-time and memory budgets.

## Phase 02 — Character feel and world quality
- [x] Tuned acceleration and braking with air control and coyote-time jumping.
- [x] Grounded movement settings for consistent slope handling and floor snapping.
- [x] Third-person camera collision recovery with smoothly eased camera placement.
- [x] Code-generated explorer rig with torso, head, arm, leg, and boot geometry.
- [x] Procedural idle, walk, run, and airborne limb animation.
- [x] Sprint feedback with subtle dynamic field-of-view response.
- [x] Shoreline ground-colour transition and code-shader foliage wind response.
- [x] Runtime look-sensitivity controls on desktop and Android.
- [ ] Step-up handling, input remapping, invert-Y settings UI, and physical-device validation.

## Phase 03 — Streaming open world
- [x] Replace the single fixed terrain surface with player-following 64m terrain chunks.
- [x] Queue chunk creation with a bounded per-frame generation budget.
- [x] Unload chunks outside the configured streaming radius.
- [x] Use higher vertex resolution near the player and lower resolution farther away.
- [x] Keep chunk collision aligned with each generated terrain mesh.
- [x] Use one reproducible world seed for terrain noise and initial procedural vegetation placement.
- [x] Add deterministic moisture/temperature-inspired biome colour masks to terrain.
- [x] Move terrain vegetation, rocks, and mineral nodes into chunk-owned streaming lifecycle.
- [ ] Add worker-thread data generation with safe main-thread mesh/collision creation.
- [ ] Add river, lake, coastline, cave, and traversable mountain-pass systems.
- [x] Persist the world seed and collected-node world deltas in the versioned local save.
- [ ] Validate chunk seams, long-distance traversal, memory use, and Android frame time in Godot.

## Phase 04 — Living environment
- [x] Continuous day/night clock with animated sun direction, sky colours, ambient light, and fog.
- [x] Deterministic-seed weather scheduler with clear, overcast, rain, and storm states.
- [x] Moving code-shader cloud layer with weather-driven coverage and opacity.
- [x] Player-following GPU rain emitter with a bounded 220-particle budget.
- [x] In-game HUD clock and current weather status.
- [x] Weather-driven wind strength updates rain direction and procedural tree-crown sway.
- [x] Deterministic regional climate noise, altitude cooling, day/night and weather temperature modifiers, and Frost/Cold/Temperate/Warm/Hot zones.
- [x] Seeded iron ore, quartz, and rare lumen crystal nodes generated inside 64m streamed terrain chunks.
- [x] Interact to collect minerals into a session resource pouch, with live HUD totals.
- [x] Keep collected node IDs in the active world session so chunk unload/reload does not recreate collected nodes.
- [x] Stream shared-MultiMesh pine/broadleaf foliage and rocks per chunk, with temperature/moisture-driven species and tint variation.
- [x] Deterministic chunk-based songbird wildlife with code-generated flying visuals and spatial chirps.
- [x] Procedural wind, forest, and rain ambience with weather/daylight-aware volume transitions; no imported audio files.
- [ ] Validate transitions, GPU particle cost, sky shader compatibility, and Android performance in Godot 4.8.

## Phase 05 — Creatures and ecology

### Implemented in source; runtime acceptance pending
- Mossback lowland herbivore and Ridgehorn highland herbivore, each with distinct code-generated proportions, coat materials, head/neck shapes, legs, horns, habitat limits, alert ranges, and movement speeds.
- Procedural head, tail, and four-leg animation for both species; no imported rig, model, or animation.
- Deterministic species selection and chunk-owned habitat spawns filtered by moisture, temperature, elevation, slope, and protected clearings.
- Small same-species groups of up to two creatures in suitable chunks, with stable per-chunk IDs and clustered spawn positions.
- Graze/roam behavior, bounded habitat movement, and species-specific player sensing that triggers a flee response.
- Deterministic chunk-local grass and alpine-moss food patches matched to the resident herbivore species; each patch has three servings and regrows after a short depletion period.
- Hunger-driven seek-food, consume, and eat states. A chunk-local herd coordinator finds the nearest compatible available patch so creatures do not scan the full world every frame.
- A lightweight per-chunk Herd Coordinator. When one creature detects the player, nearby group members within 26m receive an alarm and flee from the same threat.
- Rare deterministic Shadeprowler predator spawns only in chunks with herbivores, positioned away from protected clearings and within a local hunting territory.
- Code-generated Shadeprowler patrol, local prey lookup, bounded chase, timed bite attacks, and rest behaviour. The predator only hunts herbivores in its owning chunk.
- Herbivore health, predator damage response, flee reaction when wounded, and removal from the active scene after three standard bites.
- Per-species observation range, observe interaction, and Field Notes discovery records persisted in the selected local save slot.
- Lumen-based taming: Mossbacks bond after two Lumen Crystal offerings; Ridgehorns need three. Each offering briefly calms a partially bonded wild creature, giving the player a short window to approach again. Bonded records persist across application restarts in the active save slot.
- Bonded companions receive a small generated glowing sigil, follow the player across streamed terrain chunks, ignore normal herd/predator targeting, and are restored from the active local save slot when their current chunk is streamed again.
- Interacting with a bonded companion toggles its command between FOLLOW and STAY. Position and command are retained across chunk unload/reload and application restarts; a recreated companion resumes its stored command from the active slot.
- A calm wild herbivore can be secured non-lethally in a one-creature Field Capsule after one Lumen Crystal calms it; one Quartz stabilizes the capsule. The player can carry one creature and release it only in a suitable species habitat. Relocated IDs suppress their original habitat spawn and are recreated in the destination chunk after an application restart.
- Bonded companions support two persistent Trail Training ranks stored in the active local slot. Rank 1 costs two Quartz; rank 2 costs three Quartz. Each rank increases bounded follow speed and tightens the trailing gap; training is restored when the creature's chunk reloads.
- Player inventory supports safe resource consumption for gameplay interactions, with live HUD totals refreshed after each offering. A versioned local JSON save now preserves inventory, world seed, collected node IDs, Field Notes, companion records/positions/commands/training, Field Capsule transport state, and player transform/camera state across app restarts.
- Expanded headless smoke-test source at `tests/creature_ecology_smoke.gd` covers deterministic herbivore/predator spawns, habitat constraints, group density, food seeking/depletion, Lumen bonding thresholds for both species, Follow/Stay commands, two-rank Trail Training, companion follow, same-session record restoration, prey lookup, damage/flee response, distinct Field Notes records, and herd alarm propagation.

### Remaining work
- [ ] Execute the creature and persistence smoke tests in a Godot 4.8-capable validation environment and resolve any engine/parser/runtime errors. No Godot installation or command is expected from the project owner.
- [ ] Validate actual creature visibility, herd response, and chunk unload/reload in a runnable build.
- [ ] Validate interaction and flee behavior on a physical Android device.
- [x] Add deterministic species-matched edible grass/alpine-moss patches, bounded foraging search, consumption, and timed regrowth.
- [x] Add rare local Shadeprowler predators, herbivore targeting, timed attacks, prey damage/fleeing, and defeat handling.
- [x] Add Lumen Crystal-based trust/taming for Mossback (2 offerings) and Ridgehorn (3 offerings), short calm windows, generated bond sigil, and within-chunk companion follow.
- [x] Restore bonded status from stable creature IDs using local save data when a terrain chunk is recreated; bonded companions are not predator prey.
- [x] Add interaction-based Follow/Stay commands with contextual prompts and HUD confirmation for bonded companions.
- [x] Add non-lethal one-creature Field Capsule capture, Quartz stabilization, safe habitat release, and persistent relocation records in the active local slot.
- [x] Add two-rank Trail Training, Quartz costs, follow-speed and food-sense bonuses, and persistent training restoration from the active local slot.
- [x] Add cross-chunk companion travel with deferred destination loading, safe actor reparenting, stable IDs, and same-session position/command restoration.
- [x] Add a versioned local save with atomic temporary-file replacement, a rotating backup, corruption checks, and startup recovery.
- [ ] Profile creature count, processing cost, and Android frame time on a physical device.

## Phase 06 — Survival and crafting

### Survival and renewable gathering implemented in source; runtime acceptance pending
- [x] Add a focused `SurvivalVitals` component for Health, Stamina, Hunger, Hydration, and Body Temperature.
- [x] Drain stamina while sprinting, regenerate it while walking/resting, and prevent sprinting when exhausted or critically dehydrated/starving.
- [x] Drain hunger and hydration gradually; low reserves reduce movement efficiency and eventually damage health.
- [x] Derive body-temperature exposure from the live regional temperature, wind, and rain; sustained cold/heat causes health loss.
- [x] Add three starter food rations and three clean-water portions, with desktop F/G and Android FOOD/WATER consumption controls.
- [x] Persist all survival vitals and starter consumable inventory in the selected local save slot; grant starter supplies to legacy saves that predate survival data.
- [x] Add `tests/survival_vitals_smoke.gd` for drain, recovery, consumption, environment exposure, critical penalties, and state persistence.

### Remaining work
- [ ] Execute survival, gathering, and persistence smoke tests in a Godot 4.8 validation environment.
- [x] Add deterministic renewable wild-berry forage and rare clear-spring sources to streamed chunks; berry harvests restore as smaller food portions and springs refill clean-water portions.
- [x] Persist per-source regrowth cooldowns in the active save slot so gathering remains consistent across chunk streaming and application restarts.
- [x] Reuse the existing E/USE interaction and FOOD action; desktop F eats rations first, then wild berries, while G drinks clean water.
- [x] Add a starter Trail Cloak with cold-weather insulation and persist the equipped gear level.
- [x] Add a code-generated Wayfarer Shelter near the frontier start; sheltered positions receive wind/rain protection and moderated heat exposure.
- [ ] Add craftable clothing upgrades, portable shelters, and equipment durability.
- [x] Add tool-gated multi-hit mining for iron, quartz, and lumen nodes, plus saved partial mining progress.
- [x] Add a generated Frontier Workbench with Stone → Iron → Crystal Pickaxe upgrades, resource costs, and saved tool tier.
- [x] Add deterministic shore fishing spots in suitable low coastal terrain, renewable raw-fish catches, and per-spot cooldown persistence.
- [x] Add a generated starter campfire that converts one raw fish into one cooked fish; cooked fish restores 52 hunger and is consumed before rations/berries.
- [x] Add starter farming, orchard, compost, and soil-fertility progression.
- [x] Add broader plant-based cooking recipes with Wheat Flour, vegetable meals, and fruit recipes; keep fish an explicit optional recipe.
- [ ] Add craftable resource/tool recipes and portable storage.
- [ ] Balance survival drain and recovery rates on an actual Android device.

## Phase 07 — Building and civilization
- Modular code-generated building pieces and snap placement.
- Player bases, utilities, storage, production, and defensive systems.
- NPC schedules, needs, jobs, trading, settlements, and reputation.
- Civilization growth driven by player choices and world simulation.

## Phase 08 — Vehicles and engineering
- Ground vehicles, boats, aircraft, and physics-based handling.
- Modular vehicle assembly, repair, energy, fuel, and cargo.
- Engineering progression and blueprints.

## Phase 09 — Spacecraft and planet travel
- Buildable spacecraft with modular engines, hulls, tanks, life support, and navigation.
- Launch sequence, orbit/space travel, landing, and emergency procedures.
- Resource and environmental constraints between planets.

## Phase 10 — Planets and dimensions
- Planet-scale procedural region generation and distinct biomes.
- Local gravity, atmosphere, temperature, and environmental hazards.
- Rift gates, shifting dimensions, floating landmasses, and controlled gravity anomalies.

## Phase 11 — Story, missions, and combat
- Main narrative, side missions, discoveries, faction relationships, and mysteries.
- Non-lethal and combat tools, enemy behavior, boss encounters, and reward balance.
- Optional arena, time-trial, and challenge events.

## Phase 12 — Multiplayer architecture
- Server-authoritative networking design and abuse-resistant validation.
- Optional co-op exploration and shared building.
- Separate competitive modes such as team deathmatch and battle royale only after core movement and combat are stable.
- No mandatory online dependency for the base single-player game.

## Phase 13 — Optimization and platform readiness
- [x] Add a manually triggered GitHub Actions workflow for Android ARM64 debug APK, Windows x86_64, and Linux x86_64 builds; no push/PR/schedule triggers.
- [ ] Manually run each export and verify the resulting install/package on its target platform.
- Android device tiers, adaptive resolution, LOD, batching, and memory budgets.
- PC graphics settings and input profiles.
- Save/load reliability, crash recovery, accessibility, and performance regression tests.

## Phase 14 — Release preparation
- Full gameplay test matrix, balance, onboarding, and settings.
- Android and desktop export validation.
- Privacy, store listing, licensing, and release documentation.

## Scope guardrails
- Do not build all systems at once.
- Do not introduce multiplayer servers before the offline gameplay loop is enjoyable.
- Do not add imported model packs as a shortcut. All 3D geometry must remain generated from code.
- Only add native Rust/C++ components after profiling demonstrates a real bottleneck.
- A roadmap checkbox is not complete until the feature works in a runnable build.


## Phase — Farming and food choice
- [x] Add three code-generated starter crop beds near the frontier camp.
- [x] Plant crop-specific seeds, water crops using clean water or the rainwater cistern, and grow crops over a climate-adjusted four-to-six-minute base window.
- [x] Preserve planted/watered crop timestamps in world saves so growth continues while offline.
- [x] Harvest crop-specific food yields and return the matching replacement seed plus plant scraps.
- [x] Add vegetables to survival nutrition and prioritise plant-based food when using the shared FOOD action.
- [x] Keep fishing and cooking optional; no hunting or meat consumption is required to survive.
- [ ] Validate crop visuals, save/load and interaction on Godot 4.8 and Android.


## Phase — Orchard and renewable fruit
- [x] Generate deterministic fruit-tree candidates in suitable temperate and warm, moist terrain.
- [x] Add code-generated apple, plum, and golden-citrus tree visuals without imported models.
- [x] Stream fruit trees with their owning terrain chunks and clean them up on chunk unload.
- [x] Harvest two servings of fruit per interaction and regrow after seven minutes using persistent renewable-source cooldowns.
- [x] Add fruit to saved inventory and survival nutrition; keep it in the plant-food priority path.
- [ ] Validate seasonal visuals, harvest cooldown and chunk reload in Godot 4.8 on Android.


## Phase — Compost and soil fertility
- [x] Return plant scraps from vegetable and fruit harvests.
- [x] Add a code-generated compost bin that converts three plant scraps into one compost.
- [x] Allow compost to be applied optionally during crop growth, with a two-rank fertility cap.
- [x] Add bounded soil-fertility yield bonuses on top of each crop's base harvest quantity.
- [x] Persist soil fertility per starter plot; fertility declines by one after each harvest.
- [ ] Validate compost crafting, soil visuals, save/load, and yield balance in Godot 4.8 on Android.


## Phase — Irrigation and rainwater management
- [x] Add a code-generated rainwater cistern with an eight-portion storage cap.
- [x] Collect water from live rain intensity, with fractional collection progress preserved.
- [x] Generate channels from the cistern to the three starter farm plots.
- [x] Add optional automatic irrigation that waters planted crops from stored rainwater.
- [x] Keep manual clean-water watering as a fallback when automation is disabled or the tank is empty.
- [x] Persist tank volume, collection progress, and automation preference in the world save.
- [ ] Validate rain collection, irrigation timing, visuals, and save/load in Godot 4.8 on Android.


## Phase — Seasonal crops and crop diversity
- [x] Add a saved four-season calendar with 30-minute seasons and offline catch-up.
- [x] Add Wheat, Carrot, and Tomato crop definitions with distinct planting seasons.
- [x] Gate planting by seasonal availability and local temperature tolerance.
- [x] Adjust growth duration using crop-specific ideal temperature ranges and regional soil moisture.
- [x] Add an interactable Seed Rack and persistent selected crop type.
- [x] Save typed seed and crop-food inventories; return the corresponding seed after harvest.
- [x] Add crop-specific generated plant visuals and distinct harvest yields/nutrition.
- [x] Keep plant-based crops ahead of meat foods in the shared FOOD action; keep hunting and meat optional.
- [x] Restore legacy generic seed inventories and older generic crop records safely.
- [ ] Validate season transitions, crop visuals, climate gates, and saves in Godot 4.8 on Android.


## Phase — Plant-based cooking and food recipes
- [x] Add a code-generated Stone Mill that turns two harvested Wheat into one Wheat Flour.
- [x] Add a Cookbook Board to select the active campfire recipe.
- [x] Add Wheat Flatbread, Garden Stew, Orchard Fruit Bowl, and Roasted Vegetables recipes using plant ingredients and clean water only.
- [x] Give prepared meals distinct inventory resources, serving counts, and hunger nutrition values.
- [x] Prioritise cooked plant meals before raw plant foods in the shared FOOD action.
- [x] Persist recipe selection, flour, ingredients, and prepared meals in the player save.
- [x] Keep cooked fish as an explicit optional cookbook recipe; do not auto-select it or require fishing/hunting/meat.
- [ ] Validate milling, recipe interactions, meal visuals/feedback, save/load, and nutrition balance in Godot 4.8 on Android.


## Phase — Advanced food preservation and expedition provisions
- [x] Add a procedural Sun-drying Rack and a separate interactable Preservation Board at the starter frontier camp.
- [x] Add plant-only dried berry, dried orchard fruit, and dried vegetable recipes with shelf-stable inventory outputs.
- [x] Validate every ingredient before consumption so incomplete batches cannot lose ingredients or create free output.
- [x] Persist the selected preservation recipe and all dried-food resources in each player save slot, with a safe default for legacy saves.
- [x] Prioritise preserved provisions after cooked meals and before fresh ingredients in the shared FOOD action.
- [x] Add Godot smoke-test source for station interaction, all recipes, inventory/save restoration, missing ingredients, and hunger priority.
- [ ] Validate drying station placement, visuals, recipe feedback, save/load, and hunger balance in Godot 4.8 on Android.


## Phase — Portable Pantry and smart food storage
- [x] Add a player-carried pantry inventory with a 24-unit weighted capacity, independent from the regular carried pack.
- [x] Add procedural Pantry Dock, Manifest Board, and Store/Take switch interactables to the starter camp.
- [x] Allow selection and one-portion transfer of food and water into/out of the portable pantry.
- [x] Define bounded item weights and reject transfers that would exceed remaining capacity.
- [x] Make cooking, recipe ingredients, hydration, and FOOD consumption read carried items first and pantry stock second.
- [x] Persist pantry contents, selected item, and transfer mode; restore older saves with an empty pantry.
- [x] Add Godot smoke-test source for transfer, capacity, save/load, legacy saves, and remote food use.
- [ ] Validate station interactions, inventory HUD, capacity balance, and three-slot save/load in Godot 4.8 on Android.


## Phase — Equipment durability and repair
- [x] Add tier-based Stone/Iron/Crystal Pickaxe durability with a bounded mining-wear cost per accepted strike.
- [x] Prevent mining when a pickaxe is broken and provide clear repair feedback.
- [x] Add repair operations to the existing Frontier Workbench with tier-scaled material costs.
- [x] Restore a repaired tool to full tier durability and reset durability when upgrading to a new tool tier.
- [x] Persist current durability and default older saves to a full-condition pickaxe.
- [x] Show pickaxe condition in the inventory HUD and add smoke-test source for wear, breakage, repairs, upgrades, and save/load.
- [ ] Validate durability balance, repair interactions, visuals, and mining feedback in Godot 4.8 on Android.


## Phase 06 add-on — Armor and equipment protection

- [x] Add a code-generated Frontier Armor Forge at the starter camp.
- [x] Add separate Helmet, Chest, and Boots slots with Trailweave, Ironbound, and Crystalguard tiers.
- [x] Add material-validated crafting and tier upgrades; incomplete recipes consume no ingredients.
- [x] Apply weighted direct-hit damage reduction through `PlayerController.receive_damage()`, with a 40% full-set cap.
- [x] Save and restore armor tiers and the next forge slot; legacy saves default to empty armor.
- [x] Add source smoke coverage for forging, costs, all slots, damage, save/load, and invalid values.
- [ ] Connect future player-targeted creature/combat attacks to `PlayerController.receive_damage()` and validate hit feedback in a runnable Godot 4.8 build.
- [ ] Validate generated armor visibility, animation fit, and mobile readability on a physical Android device.


## Phase 07 add-on — Modular building foundation

- [x] Add code-generated Foundation, Wall, Roof, and Pillar pieces with physical collision.
- [x] Add two-metre grid snapping, quarter-turn orientation, frontier bounds, slope checks, duplicate-cell rejection, and a 120-piece limit.
- [x] Add inventory-validated construction costs; failed placement leaves materials untouched.
- [x] Add desktop B/ N controls and Android BUILD/NEXT touch controls.
- [x] Persist selected blueprint and placed structure records; restore structures when the world is rebuilt and default legacy saves to an empty base.
- [x] Add source smoke coverage for placement, costs, snapping, rotation, rejection, and persistence.
- [ ] Run construction smoke tests in Godot 4.8 and validate collision/mesh fit on Android.
- [ ] Add storage, utilities, crafting production, repair/defense, and base upgrade progression.
- [ ] Add NPC schedules, needs, jobs, trade, settlements, and world-driven civilization systems.


## Phase 07 add-on — Base storage and water utilities

- [x] Add a world-owned 120-unit Base Storage Chest for all gathered resource types, separate from the portable 24-unit food pantry.
- [x] Add a Resource Manifest to select carried or stored resource types and a Store/Take mode switch.
- [x] Transfer one resource per interaction using carried-pack-only deposits; prevent capacity overflow and preserve failed transfers.
- [x] Persist base storage inventory with the world save and safely clamp restored stock to its weighted capacity.
- [x] Add a Rainwater Utility Station to upgrade the cistern from 8 to 16 units for 6 Iron Ore + 3 Quartz.
- [x] Persist the water utility tier and preserve existing stored water/irrigation state on upgrade.
- [x] Add source smoke coverage for transfers, weight capacity, save/load, legacy defaults, and utility upgrades.
- [ ] Run the new and existing storage/irrigation smoke tests in Godot 4.8 and validate starter-base station spacing on Android.
- [x] Add solar power generation, battery storage, global distribution switching, load priority, and the first powered production/fabrication stations.
- [ ] Add storage upgrades, production queues/automation, and utility links to player-built structures.


## Phase 07 add-on — Power load management and fabrication

### Implemented in source; runtime acceptance pending
- [x] Add explicit Grain Mill and Field Fabricator power-load IDs.
- [x] Add Balanced, Mill Priority, and Fabricator Priority profiles, with a 24-unit reserve for the selected load.
- [x] Add an interactable selector independent from the global Power Distribution ON/OFF board.
- [x] Add a generated Field Fabricator that crafts one Precision Component from two Iron Ore, two Quartz, and ten stored power units.
- [x] Add Precision Component to player inventory saving and weighted Base Storage resources.
- [x] Persist and validate the selected power-priority profile with safe legacy fallback.
- [x] Extend power smoke source for reserve protection, successful powered fabrication, ingredient safety, and load-profile save/load.
- [ ] Run updated power, storage, and crafting smoke tests in Godot 4.8 and inspect interactions/HUD on Android.

### Production Queue System — implemented in source; runtime acceptance pending
- [x] Add bounded queues for Grain Mill and Field Fabricator; each station accepts at most five queued jobs.
- [x] Reserve recipe ingredients from the carried pack first, then Base Storage, only after validating every input.
- [x] Count reserved ingredients against a 24-weighted-unit input capacity; restore validates recipe IDs and capacity.
- [x] Add an eight-weighted-unit output buffer per station; a full output buffer pauses work before any power is consumed.
- [x] Add separate code-generated Start/Stop switches for the Grain Mill and Field Fabricator.
- [x] Process jobs over time, charge power once when a job starts, preserve progress/power-paid state, and keep jobs safe across save/load.
- [x] Collect finished output only after the player's pack accepts it; failed collection leaves the output buffer unchanged.
- [x] Add source smoke coverage for queue capacity, mixed pack/Base Storage inputs, pause/resume, output collection, power protection, and save migration.
- [ ] Run production and existing power/storage smoke tests in Godot 4.8 and validate station spacing and interaction prompts on Android.

### Generator and battery upgrades — implemented in source; runtime acceptance pending
- [x] Add independent three-tier Solar Generator output at 0.64 / 0.92 / 1.28 power units per second.
- [x] Add independent three-tier Battery storage at 180 / 300 / 480 energy units.
- [x] Add tier-specific material costs using Iron Ore, Quartz, Precision Components, and Lumen Crystals.
- [x] Validate all upgrade costs across carried inventory and Base Storage before any item is removed.
- [x] Preserve existing energy during battery upgrades; do not grant free charge.
- [x] Persist and clamp upgraded tiers and battery charge; legacy saves default to tier one.
- [x] Add source smoke coverage for upgrade costs, rejected upgrades, mixed storage, capacity, save/load, and max tiers.
- [ ] Run power-upgrade and production smoke tests in Godot 4.8 and validate interaction prompts on Android.

### Automated Farm-to-Factory Chain — implemented in source; runtime acceptance pending
- [x] Add a code-generated Farm + Factory Automation Hub with one master enable/pause interaction.
- [x] Automatically harvest mature starter-farm crops into Base Storage with weighted capacity checks for produce, seed, and plant scraps.
- [x] Automatically replant the same crop when the season, stored seed, irrigation toggle, and rainwater supply allow it.
- [x] Auto-feed Grain Mill and Field Fabricator queues directly from Base Storage without requiring a player inventory proxy.
- [x] Auto-route finished Flour and Precision Components back into Base Storage; full storage leaves output safely buffered.
- [x] Save the automation toggle and restore running/stopped state with legacy-safe defaults.
- [x] Add source smoke coverage for farm harvest, rainwater replant, automatic milling, output routing, storage-full behavior, and persistence.
- [ ] Run automated production, queue, farming, and storage smoke tests in Godot 4.8 and validate the new hub on Android.

### Physical Factory Conveyor Network — first slice implemented in source; runtime acceptance pending
- [x] Add procedural roller-belt geometry with separate Grain Mill and Field Fabricator output routes to Base Storage.
- [x] Move Flour and Precision Component outputs as tracked cargo records with visible 3D crates travelling for 4.5 seconds.
- [x] Reserve weighted Base Storage capacity while cargo is moving; full storage leaves machine output untouched.
- [x] Save and restore cargo route, resource, sequence, and remaining travel time with legacy-safe empty defaults.
- [x] Extend automated production source smoke coverage for belt visuals, item delivery, no-duplicate behavior, storage reservations, and full-storage protection.
- [ ] Run conveyor and production smoke tests in Godot 4.8 and validate belt clearance, camera visibility, and touch interactions on Android.

### Factory Input Conveyors and Automatic Sorter — implemented in source; runtime acceptance pending
- [x] Add inward 3D conveyor lanes from Base Storage to both powered production stations, alongside each station's existing output lane.
- [x] Transfer Wheat to the Grain Mill and Iron Ore + Quartz to the Field Fabricator as tracked multi-resource input batches.
- [x] Queue a production recipe only after its complete input batch reaches the station; include in-transit and buffered materials in the 24-unit input capacity.
- [x] Add a physical interactable sorter with Balanced, Grain Mill Priority, and Fabricator Priority modes; Balanced routing alternates stations.
- [x] Persist input cargo, pending batch counts, station input buffers, sorter mode, and fair-routing state with legacy-safe defaults.
- [x] Extend the automated production source smoke test to 72 assertions covering input cargo, delivery, sorting, save/load, and capacity safety.
- [ ] Run conveyor, automation, production, and storage smoke tests in Godot 4.8; validate belt alignment, sorter access, and Android performance.

### Planned next
- [ ] Add player-assignable routes, more storage destinations, branching junctions, and smart resource filters for new production stations.


### Player-controlled factory routes — implemented in source; runtime acceptance pending
- [x] Add four interactable route switches for both directions of each production station.
- [x] Let the player pause/re-open inbound and outbound lanes independently without destroying in-transit cargo.
- [x] Add recipe-specific smart filters: Wheat to the Grain Mill; Iron Ore + Quartz to the Fabricator; each finished product returns only from its own machine.
- [x] Add visible splitter-branch geometry and live route-open/paused indicators at the factory junction.
- [x] Persist route gate states; legacy saves default all four routes to open.
- [x] Add a route-control smoke test and include it in the Android build workflow.
- [ ] Validate route switch interactions, belt visuals, and full Android gameplay after the one-off APK build.
