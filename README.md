## Game concept
**Title:** My Oasis  
**Genre:** 3D Relaxing Idle / Clicker Prototype (Godot 4)  
The player clicks on the screen to collect hearts and spends them to spawn and arrange different objects on a floating low-poly island, gradually bringing a peaceful oasis to life. The goal is to progress through levels, build up heart generation, fill the island with nature, and enjoy the scenery.

## Current progress
- [x] Basic project setup, floating island (`BaseMesh` and `GrassTop`), and pastel sky environment (`WorldEnvironment`) in Godot 4
- [x] Core clicker loop, camera rotation, levels, and object spawning with multiple object types
- [x] Ability to move and rearrange placed objects around the island
- [x] Floating `+1 ♥` heart label pop-ups on click
- [x] Day/night cycle with smooth color transitions between day, sunset, and night
- [x] Relaxing background music
- [ ] Click & upgrade filtering (separating UI clicks from world clicks)
- [ ] Wandering low-poly animals
- [ ] Sound effects (SFX) and final UI polish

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
| Click & upgrade filtering | Separate UI button clicks from world clicks so pressing the upgrade button does not grant an extra click reward | High |
| Low-poly animals | Add simple wandering animals (e.g., deer or sheep) that unlock as upgrade milestones and walk around the island | Medium |
| SFX & Visual Polish | Add chime SFX on object spawn, particle effects, and refined UI menus | Low |
| Dynamic Weather | Add optional weather effects such as gentle rain or drifting clouds to match the day/night cycle | Low |
