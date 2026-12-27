# The heart of the village: the great banyan and the gathering circle

Made from the founder's two sheets (28 December 2026). Everything is built and painted here by code; nothing is cut from a picture.

    python paint_banyan.py OUT        textures: stone.png (8 layers of 1024), bumps.png (their normals, 512), leaves.png
    python build_banyan.py OUT        meshes with their lighter shapes, collision, seats: banyan.json, banyan.bin
    copy the three pictures to assets/village/banyan/, import, then
    godot --headless --path . -s res://tools/art/village/banyan/generate_banyan.gd -- in=OUT

| Prefab (`scenes/village/banyan/`) | What it holds |
|---|---|
| `BanyanTree.tscn` | wood, leaves, lighter shapes that throw the shadows, one trunk collider |
| `GatheringCircle.tscn` | floor, rim seat, island seat, Keeper's stone, three flights of steps, plants, colliders, 18 places to sit |
| `HeartOfTheVillage.tscn` | both together |

Measures: circle 30 m, floor 0.60 m high, rim seat 0.45 m high and 0.82 m deep, island 9 m, steps 4.0 / 3.0 / 3.0 m with three rises of 0.20 m, tree 16.7 m
high, crown about 32 m wide so that its shade covers the whole circle and the seat (founder, 28 December 2026; the sheet had 36 m and 22 to 24 m), hanging
roots at least 2.75 m over the floor.

| Triangles | near | then | then | far |
|---|---|---|---|---|
| wood | 30,367 | 9,473 | 1,908 | 232 |
| leaves | 20,432 | 9,860 | 5,510 | 3,544 |
| circle | 9,014 | 3,198 | 1,060 | 694 |
| plants | 1,172 | 454 | 72 | gone at 70 m |

Four draws and two materials; shadows are thrown by separate light shapes (6.6k + 8.2k + 1.1k triangles); the leaves' shadow is thinner than the crown, so patches of sun lie on the stones.

Marks for later: `KeeperPlace` (the broad stone), `DanceRing` (the open ring between the inner and the outer band of pale stones), `Listeners`.
No lamps, brass, stands or garlands belong to it (founder); the one garland a player hangs, and its small lamps, come from `blockout_garland.gd`.
