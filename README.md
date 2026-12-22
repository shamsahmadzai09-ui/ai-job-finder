# Fantasy Kingdoms

A large-scale fantasy real-time strategy game prototype, built with **Godot 4**.

## Current milestone: natural terrain first

This first prototype focuses only on the land:
- Large 4096 × 4096 world area.
- Procedurally generated plains, hills, ridges, and mountain regions.
- Simple natural terrain colors and directional sunlight.
- Elevated, angled strategy-game camera.

There are deliberately **no buildings, castles, soldiers, trees, roads, or gameplay systems** in this milestone. The terrain comes first, as planned.

## Open the project

1. Install Godot 4.x.
2. Download or clone this repository.
3. In Godot, choose **Import** and select this folder's `project.godot`.
4. Open the project and press **F6/F5** (or the Play button).

## Project layout

- `project.godot` — Godot project settings.
- `scenes/main.tscn` — starting scene.
- `scripts/terrain_generator.gd` — procedural terrain generation.

## Planned development order

1. Terrain and world scale.
2. Terrain polish, rivers, and map navigation.
3. Resource locations and environment details.
4. Buildings and castle systems.
5. Units and RTS controls.
6. Online multiplayer foundations and synchronization.

The multiplayer architecture will be introduced before core gameplay systems become large, while the current milestone remains focused on terrain.
