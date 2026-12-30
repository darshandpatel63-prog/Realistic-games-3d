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
- A session resource pouch with live HUD totals; collections survive chunk unload/reload during the same run but are not yet saved after exit.
- A dynamic day/night sky, animated sun and ambient lighting, atmospheric fog, and water.
- Procedural moving clouds plus scheduled clear, overcast, rain, and storm weather.
- A player-following GPU rain effect, weather-driven wind, and moving tree crowns.
- Seeded regional climate and altitude-based temperature zones, with live in-game temperature and wind readings.
- Procedural ambient wind, forest and rain audio plus chunk-based code-generated songbirds with spatial chirps; no imported audio or 3D models.
- A first code-generated Mossback herbivore with deterministic habitat spawns, procedural quadruped animation, roaming, player-aware fleeing, and observe-based Field Notes species discovery.
- A third-person player controller with keyboard/mouse input.
- Mobile touch movement and action controls.
- A code-generated Rift Anchor that can be activated in-world.
- A lightweight HUD showing the current objective and interaction prompt.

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
| Interact | E |
| Switch first/third person | V |
| Decrease look sensitivity | [ |
| Increase look sensitivity | ] |

On Android, use the on-screen virtual joystick, Jump, Run, Use, View, LOOK-, and LOOK+ controls. Drag on the right side of the screen to look around.

## Headless creature smoke test

With the standard Godot 4.8 executable available, run:

```sh
godot --headless --path . --script res://tests/creature_ecology_smoke.gd
```

The script checks deterministic creature habitat generation, protected spawn areas, Mossback registration, the observation interaction range, one-time Field Notes discovery, and the player-proximity flee response. A successful run exits with code 0; failures exit non-zero. This command has been added to the project but has not yet been executed in this environment.

## Verification status

- Repository-level checks confirm that the configured main scene, script preloads, input actions, and HUD/player signals are connected.
- Camera ray-query, procedural shaders, streamed chunk wiring, living-environment signals, wind-to-foliage shader parameters, climate calculation wiring, chunk resource spawning, chunk-owned vegetation/rock batching, procedural PCM audio setup, and chunk wildlife/audio links were checked by repository inspection.
- **Still required:** open the project in the Godot 4.8 editor, run a headless scene smoke test, and validate touch controls and frame time on a physical Android device. Creature behavior, discovery, chunk lifecycle, and Android performance also still require runtime validation. No runtime pass is claimed yet.

## Development principles

1. Build one playable vertical slice at a time.
2. Profile on a real Android device before increasing world density or visual effects.
3. Prefer procedural instancing and chunk streaming over thousands of separate nodes.
4. Keep gameplay deterministic where possible and keep random seeds reproducible.
5. Add Rust/C++ native extensions only when profiling proves GDScript is a bottleneck.
6. Use Kotlin only for Android platform integration where Godot APIs are insufficient. C# is an optional future gameplay/tooling route, not a second parallel gameplay stack. Avoid adding languages without a measured reason.
7. Do not add paid APIs, remote asset dependencies, or mandatory online services to the offline single-player foundation.

## Status

**Prototype stage — Phase 05 started / one observable, roaming herbivore species added to the living world.**

See [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/TECHNICAL_ARCHITECTURE.md](docs/TECHNICAL_ARCHITECTURE.md) for the full direction.