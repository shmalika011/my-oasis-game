## Game concept
**Title:** My Oasis  
**Genre:** 3D Relaxing Idle / Clicker Prototype (Godot 4)  
The player clicks on the screen to collect hearts and spends them to spawn trees on a floating low-poly island, gradually bringing a peaceful oasis to life. The goal is to build up heart generation, fill the island with nature, and rotate the camera to enjoy the scenery.

## Current progress
- [x] Basic project setup, floating island (`BaseMesh` and `GrassTop`), and pastel sky environment (`WorldEnvironment`) in Godot 4
- [x] Core clicker loop, camera rotation, and tree spawning on `Marker3D` points (partially working: core spawning works, tree models and visuals are still being refined)
- [ ] Pop-up floating heart animations on click
- [ ] Day/night cycle and dynamic weather changes
- [ ] Wandering low-poly animals, ambient audio, and final UI polish

## Prototype screenshots
![Island View](./screenshot1.png)  
*View of the floating 3D island prototype and pastel sky environment.*

![Gameplay / Scene View](./screenshot2.png)  
*Second view of the current prototype scene in Godot.*

## How one feature works
- **Feature:** Floating island animation
- **File & Function/Node:** `island.gd` -> `_process(delta)`
- **Trigger & Execution:** Triggered every frame while the scene is active; increases `time` by `delta * float_speed` and updates `position.y` using `initial_y + sin(time) * float_amplitude`.
- **What the player sees:** The entire floating island (along with its trees and spawn points) smoothly bobs up and down in the sky.
- **Predicted change effect:** If `float_amplitude` is increased from its current value to `1.5`, the island will move up and down much farther, making the floating motion far more noticeable and dramatic.

## Semester 2 roadmap
| Feature | Description | Priority |
| --- | --- | --- |
| Floating heart pop-ups | Spawn animated `+1 ♥` labels at the cursor position whenever the player clicks the screen | High |
| Click & upgrade filtering | Separate UI button clicks from world clicks so pressing the upgrade button does not grant an extra click reward | High |
| Day/night cycle | Gradually rotate `DirectionalLight3D` and transition `ProceduralSkyMaterial` colors between day, sunset, and night | Medium |
| Low-poly animals | Add simple wandering animals (e.g., deer or sheep) that unlock as upgrade milestones and walk around the island | Medium |
| Audio & Visual Polish | Add relaxing background music, chime SFX on tree spawn, and refined UI menus | Low |
