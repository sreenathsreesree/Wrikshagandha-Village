# The Banyan Keeper, for now

A temporary body until the founder's own sheet of him comes, made from bodies the village already has: the seated old man's head and beard
(`sage_mesh.res`) on the hero's body, arms, legs and bare feet (`hero_mesh.res`), so that he can use the hero's skeleton. New: long loose silver hair,
undyed and earth-coloured cloth, a small seed pouch, one bent stick, and a painting of his own. No other person's files are changed.

    godot --headless --path . -s res://tools/art/village/keeper/generate_keeper.gd -- dump DIR
    python build_keeper.py assets/village/people DIR                then import
    godot --headless --path . -s res://tools/art/village/keeper/generate_keeper.gd -- build DIR

Makes `keeper_body.res` (30,719 triangles near, lighter shapes inside it down to 1,741), `keeper_staff.res`, `keeper.tres`, `keeper_paint.png`,
`keeper_form.png`, `keeper_animations.res` (stand, walk, stand_greet, stand_talk, sit, sit_greet, sit_talk; the stick is part of each) and
`scenes/village/people/KeeperModel.tscn`. He is alive in `scripts/village/village_elder.gd`; `generate_blockout.gd` places him.
