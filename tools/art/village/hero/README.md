# The hero (the founder's character sheet)

Builds the player's man from nothing but code, for `assets/village/people/hero_*`
and `scenes/village/people/HeroModel.tscn`: 33,486 triangles, two 2048 paintings
(skin, cloth), lighter versions made by the engine.

Run in an empty work folder holding these files, with Blender's Python module
(bpy 4.5), numpy, scipy, scikit-image and Pillow:

    export MPFB=<checkout of github.com/makehumancommunity/mpfb2, 30c159e>
    python clothes.py                      # body, kurta (cloth simulation), dhoti, shoulder cloth, sandals
    python hair.py                         # one sculpted piece
    python final.py && python paint.py     # game mesh, baked relief and shade, painting
    python export.py OUT SKELETON.json     # SKELETON.json: ../read_skeleton.py

Copy `OUT/hero_skin.png`, `hero_cloth.png` to `assets/village/people/hero_*_paint.png`,
the `_form.png` beside them, import, then run `../generate_people.gd` with `in=OUT`.

**Origin.** The bare body starts from the MakeHuman base mesh, its shape targets,
bone positions and skin weights, which the MakeHuman community releases as CC0
(public domain). No MakeHuman/MPFB program code (GPL) is used or copied. The face
and body shaping, all clothes, hair, painting and movement are original.
