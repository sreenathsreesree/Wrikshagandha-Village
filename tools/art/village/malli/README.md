# Malli, for now

The body, relief and rig of the village's older woman (`build_people.py`, "neighbour"), dressed in Malli's colours, until the founder's sheet of
Malli herself comes. Nothing of the older woman's own files is changed.

    python paint.py <people>/neighbour_paint.png <people>/malli_paint.png      then import
    godot --headless --path . -s res://tools/art/village/malli/generate_malli.gd

Makes `malli_mesh.res` (13,205 triangles near, four lighter shapes inside it, down to 745), `malli.tres`, `malli_animations.res` (tying, greeting, talking, all
seated on a 0.36 m stool) and `scenes/village/people/MalliModel.tscn`. She is alive in `scripts/village/blockout_host.gd`.
