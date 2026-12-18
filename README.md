# Rally Car Zair

## 1. Game concept
**Rally Car Zair** is a 3D arcade rally racing game built in Godot 4. The player drives a rally car on a race track, competes against AI racers, and tries to finish the course as fast as possible while controlling speed and drift on turns.

## 2. Current progress
- [x] 3D rally car physics using `VehicleBody3D` and four `VehicleWheel3D` nodes (`RallyCar.gd`)
- [x] Main menu UI (`MainMenu.gd`) and in-game HUD (`RaceHUD.gd`)
- [x] Track layout and procedural materials (`TrackController.gd`, `ProceduralMaterials.gd`)
- [x] AI opponent racing logic (partially working: `AI_Racer.gd` exists and spawns, but pathfinding and cornering speed still need tuning)
- [ ] Sound effects (dynamic engine pitch audio and tire drift screech)

## 3. Prototype screenshots
![Main gameplay view](screen1.png)
*Figure 1: Starting view of the rally car and track environment in the prototype.*

![Driving and racing view](screen2.png)
*Figure 2: Testing vehicle steering, speed, and camera follow on the track.*

## 4. How one feature works
- **File path:** `scripts/car/RallyCar.gd`
- **Function / Component:** `VehicleBody3D` movement logic (`_physics_process(delta)` applying `engine_force`, `brake`, and `steering` to `VehicleWheel3D` nodes)
- **Trigger:** Runs automatically every physics frame when the player presses throttle, brake, or steering keys (`W`, `A`, `S`, `D` or arrow keys).
- **How it works:** The script reads player inputs (`input_throttle`, `input_brake`, `input_steer`), calculates current speed and engine RPM, applies `acceleration` (default `30.0`) up to `max_speed` (`200.0` km/h), and rotates the front wheels (`front_left`, `front_right`) up to `steering_angle` (`0.6` radians). It also checks `drift_threshold` (`0.2`) to handle sliding.
- **Visual result:** The player sees the 3D car accelerate forward, turn its front wheels smoothly around corners, drift on sharp turns, and display real-time speed/gear data on the `RaceHUD`.
- **Parameter change prediction:** If I increase `max_speed` from `200.0` to `800.0` and `acceleration` from `30.0` to `150.0`, the car will accelerate uncontrollably fast, lose tire grip immediately on turns, and fly off the track or clip through barriers.

## 5. Semester 2 roadmap

| Feature | Description | Priority |
| :--- | :--- | :--- |
| AI Racer Navigation | Improve `AI_Racer.gd` waypoint following and braking before sharp corners | High |
| Engine & Drift Audio | Connect `engine_sound_pitch_multiplier` to real engine audio and add skid sounds | High |
| Lap Timer & Checkpoints | Add start/finish checkpoint triggers and best lap time tracking in `GameManager.gd` | Medium |
| Drift & Suspension Tuning | Refine wheel friction and `drift_threshold` for smoother arcade drifting | Medium |
| New Rally Stages | Add a second track environment (snow or gravel) selectable from `MainMenu` | Low |
