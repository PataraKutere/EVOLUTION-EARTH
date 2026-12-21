# Evolution Earth — Stone Age 0.1.0
Independent original Godot 4 native Android single-player game. Landscape format, offline.
Explore a handcrafted procedural valley, gather stone, wood, fibre and food, shape stone with a timing mechanic, craft tools and construct a camp. Survival needs, day/night, weather fog changes, simple villagers and wildlife, fishing, hunting, and skill XP are implemented. Save and resume locally.

## Controls
Mobile: left touch drag to walk, right drag to look, action button near resources, bag/craft/skills/save buttons. Desktop: WASD, hold right mouse to orbit, E interact, C craft, B bag, F5 save.

## Art provenance
All meshes, shader materials, props, foliage, terrain and articulated humanoid are original procedural geometry authored for this project; no copyrighted external game assets or unverified third-party assets. Godot is MIT-licensed. Visuals are a stylized development slice, not photorealistic or final-quality. The cave is a shallow rock alcove, weather is a basic fog state, NPCs use simple wander behavior. Knapping and fishing currently use timing interfaces rather than fully physical tools. Future stages include custom rigged characters, world expansion, occupational choice and generational/era progression.

## Test
godot --headless --editor --import --quit
godot --headless --script tests/smoke.gd

CI builds debug ARM64 APK and debug AAB with official Godot templates. Android device FPS, production signing and Play Store submission have not been validated. Debug key is CI-generated, not a production signing identity.
