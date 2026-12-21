# Evolution Earth — Stone Age 0.5.0
Independent original Godot 4 native Android single-player game. Landscape format, offline.
Explore a handcrafted procedural valley, gather stone, wood, fibre and food, shape stone with a timing mechanic, craft tools and construct a camp. Survival needs, day/night, weather fog changes, simple villagers and wildlife, fishing, hunting, and skill XP are implemented. Save and resume locally.

## Controls
Mobile: left touch drag to walk, right drag to look, action button near resources, bag/craft/skills/save buttons. Desktop: WASD, hold right mouse to orbit, E interact, C craft, B bag, F5 save.

## Art provenance
Project-authored procedural geometry is combined with verified CC0 MakeHuman and Poly Haven assets in 0.3.0. See ASSETS.md. Godot is MIT-licensed. Visuals are a stylized development slice, not photorealistic or final-quality. The cave is a shallow rock alcove, weather is a basic fog state, NPCs use simple wander behavior. Knapping has an interactive 3D preview and visible chips, but success and fishing remain timing-based rather than a full physics simulation. Future stages include custom rigged characters, world expansion, occupational choice and generational/era progression.

## Test
python3 tools/prepare_assets.py # requires Blender >= 4.0, curl; downloads pinned CC0 assets
godot --headless --editor --import --quit
godot --headless --script tests/smoke.gd

CI builds debug ARM64 APK and debug AAB with official Godot templates. Android device FPS, production signing and Play Store submission have not been validated. Debug key is CI-generated, not a production signing identity.

## 0.2.0 visual pass
Four original branched tree variants with instanced foliage and animated leaves; smooth shared humanoid meshes, textured procedural materials, clothing details, hair and held tools; revised terrain/water shading and sunlight; shoulder camera with obstruction checks, sprint, settings and FPS display. Graphics options persist locally. The 120 FPS option sets a cap, not a device performance guarantee. No external assets were added. This is an improved procedural art pass, not a scanned or realistic production character.

## 0.3.0
Anatomical 1.78m humanoid, 20-bone reduced MakeHuman skeleton, original four animation clips and clothing material. Photo-scanned decimated rock and fern assets, terrain PBR maps, and rotatable stone workbench. Offline runtime; asset generation only at development/build time. Some procedural vegetation and wildlife remain.

## 0.4.0
CC0 pine and grass models with simplified mesh LOD; textured broadleaf cards; spatial 24m MultiMesh cells, near/far switching and resource culling, indexed tree collisions, reduced NPC meshes and throttled animation. New shoulder camera, compact HUD, river shading, simpler terrain fragment work, actual rigid-body stone fragments and angle-based knapping. FPS improvement must be measured on the phone; 120 FPS remains a selectable cap.

## 0.5.0 — playable Stone Age campaign
Six linked milestones: first tools, food and water; camp and rest; choose one of five professions and reach rank 3; trade twice, recruit three tribe members, build storage and deposit four foods; craft a hoe and field and harvest on the next day; unlock a persistent ending. The Neolithic era is a future installment, not yet playable. Use YAŞAM for profession details and tribe actions, return to camp for trade/settlement. Camera +/- controls and desktop wheel adjust 2.2–8 m. Knapping has three successful strikes, visible aligned marker, accessible alignment button, wider timing window and retryable misses. Other crafting now uses a timed visible player work animation; only stone work has physical chips. No multiplayer, monetization or paid services added. Existing version-1 saves migrate to version 2; Android debug signing may still prevent in-place upgrades. The six-stage campaign is an implementation milestone within the overall 12-stage roadmap, not a claim of a production-length finished game.
