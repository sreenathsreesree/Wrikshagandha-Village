# The old man under the banyan

22,000 triangles, one 2048 painting, eleven bones, three movements (`idle`, `talk`, `greet`).

Run in an empty work folder that also holds `../hero/base.py`, `wear.py` and `rig.py`, with Blender's Python module
(bpy 4.5), numpy, scipy, scikit-image and Pillow:

    export MPFB=<checkout of github.com/makehumancommunity/mpfb2, 30c159e>  PYTHONPATH=.
    python robe.py              # the seated body (sit.py), dhoti, saffron cloth, hair, beard, beads
    python finish.py OUT        # light model, baked relief and shade, bones, movements
    python paint.py OUT         # the painting

Copy `OUT/sage_paint.png` and `sage_form.png` to `assets/village/people/`, import, then run `generate_sage.gd` with `in=OUT`.

**Origin.** As for the hero: the bare body starts from MakeHuman's CC0 data; no MakeHuman program code is used. Cloth,
hair, beard, beads, painting and movement are original.
