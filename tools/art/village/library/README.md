# The village library

Building modules, furniture and props that are made once and used everywhere (founder's request, 26 December 2026: modular, like
prefabs in a large game; as few triangles and as little texture as a phone needs for the best picture).

**Before making anything new, look here first.** If a part fits, use it again; if not, add it here, not inside one building.

| What | Where |
| --- | --- |
| Textures, painted by code | `textures.py` -> `assets/village/library/library.png` |
| Parts and whole buildings, as code | `parts.py` |
| Prefabs | `generate_library.gd` -> `scenes/village/library/*.tscn`, meshes in `assets/village/library/` |

## Rules
1. **One material.** `library.tres`: a stack of 512 x 512 layers (about 4 MB on the phone for all of them, however many houses use it).
   A layer repeats (roof, plaster, stone, paving, wood) or holds many small things. A new layer costs about 0.35 MB.
2. **Three levels of detail inside one mesh file.** The engine changes between them by itself (on a phone screen about 14 m and 40 m for a building, 7 and 17 m for a prop; worked out, not yet measured there).
3. **A roof slope is one flat face.** Tiles, carving, planks, weaving and flowers are painted, not modelled.
4. **Props are separate prefabs.** A building is a list of parts with places (`BUILDINGS` in `parts.py`). It is saved twice:
   `FlowerShop.tscn`, joined into one mesh so the phone draws it in one go, and `FlowerShopParts.tscn`, the same thing as separate prefabs.
   Change the list and build again; never edit the joined one by hand.
5. **Collision is boxes**, and one slope for steps that begins just outside the platform (a lip of 2 cm stops the player).
6. **Seats are 0.435 m above the floor** for the feet of both newcomers to meet it (within 2 cm; tested sitting).
7. Budget for a small building with everything in it: 4,500 / 1,700 / 450 triangles.

## Build
    python textures.py OUT; python parts.py OUT      (numpy, scipy, pillow)
    copy OUT/library.png to assets/village/library/, import, then
    godot --headless --path . -s res://tools/art/village/library/generate_library.gd -- in=OUT
