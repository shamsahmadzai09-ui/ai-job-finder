# Fantasy Kingdoms

A browser-based fantasy real-time strategy (RTS) prototype built with **Three.js, JavaScript, and WebGL** — without Godot, Unity, or Unreal Engine.

## Current milestone: natural terrain first

The first web prototype focuses on the world itself:
- **World dimensions:** 2,048 × 2,048 metres.
- **Chunk layout:** 8 × 8 = 64 terrain chunks.
- **Chunk dimensions:** 256 × 256 metres.
- **Mesh resolution:** 32 × 32 cells per chunk (256 × 256 cells across the world).
- Procedurally generated plains, hills, ridges, and mountain regions.
- Terrain vertex colours, atmospheric fog, directional sunlight, and shadows.
- RTS-style camera controls: pan, zoom, and rotate.

There are deliberately no buildings, castles, soldiers, trees, roads, or gameplay systems in this milestone. The terrain comes first.

## Technology

- **Three.js** — 3D scene, terrain meshes, lighting, camera, and rendering setup.
- **JavaScript** — procedural terrain generation and game logic.
- **WebGL** — GPU-powered graphics rendering through Three.js.
- **Vite** — local development server and production build tooling.

## Run locally

1. Install Node.js (LTS).
2. Open a terminal in the repository folder.
3. Run `npm install`.
4. Run `npm run dev`.
5. Open the local URL printed by Vite.

For a production build, run `npm run build`. The output is written to `dist/`.

## Planned development order

1. Natural terrain and world scale.
2. Terrain polish, rivers, forests, and map navigation.
3. Resource locations and environment details.
4. Buildings and castle systems.
5. Units and RTS controls.
6. Economy, population, and combat.
7. Online multiplayer foundations and synchronization.

The multiplayer architecture will be planned before core gameplay systems become large, while this milestone remains focused on terrain.
