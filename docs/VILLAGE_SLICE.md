# The village slice (2026-12-25, D-73)

The game starts in a small Telugu village: a lane, the player's little house with its arugu, a neighbour in a round
thatched house, a well, a tulasi, a paddy and a lotus pond. The Meadow is a walk down the lane and is unchanged.
This is a playable first version for the founder's review. Names, look and customs are still open to correction.

## How it is put together

- `scenes/village/MainVillage.tscn` is the start scene. Its script `scripts/village/village_shell.gd` extends `scripts/main.gd`.
  `scenes/Main.tscn` still starts the Meadow alone (set `run/main_scene` back to it to return to the earlier game).
- The village and the house are ordinary areas (`data/areas/village.tres`, `village_home.tres`), reached through AreaRouter.
- No original scene or script was edited. The Meadow gets its way back to the village at run time (`MeadowGate.tscn`).
- The village never touches points, items, money or the save. `user://village.cfg` keeps two comfort settings
  (which newcomer, frame rate shown).
- In the village the score, daily target and counters are hidden; the journal, bag and options stay. The Meadow keeps its screen.

## The goshala, the two paces and the people (2026-12-26, for the founder's review)

- **Goshala** (`scenes/village/Goshala.tscn`): three cows and a calf after the Ongole breed, beside the lane. Take an armful
  from the grass heap, give it to a cow, or stroke her. `village_cow.gd` moves each joint itself, so they never repeat a loop.
  Nothing is counted, earned or saved; the grass is only held.
- **Walk and run**: one round button (`village_gait_button.gd`); `village_player.gd` extends the Player with the two speeds.
  The walk, run, idle and giving are original clips from `tools/art/village/gaits.gd`: a foot on the ground moves back at
  exactly the body's speed.
- **People**: the man is after the founder's concept pictures (curls, beard, cream kurta, maroon shawl, brass pot) and is
  now the first choice; the woman has jasmine, bangles and maroon trousers.

## Rebuilding the art

`tools/art/village/`: `build_village.py` and `build_people.py` (Python, numpy and Blender's `bpy`) write plain data;
`generate_village_assets.gd`, then `generate_people.gd`, turn it into Godot resources, and `bake_navigation.gd` bakes the
walkable meshes. `build_cow.py` and `generate_cow.gd` do the same for the cow. The generators need a real renderer (not `--headless`), because MultiMesh data is lost without one.

## Origin of the assets

Everything in `assets/village/` was made for this project by the scripts above: models, textures, people and sounds. No
downloaded or third-party model, picture or recording is in it. The people move with the KinemIQ animation clips and
skeleton that were already in the repository (`assets/organic/character/`, supplied by the founder); the clips in
`assets/village/people/*_animations.res` are adapted from them and carry whatever terms KinemIQ has.
The older well and bench (`SM_VillageWell`, `SM_VillageBench`) are not used here; their origin is still unknown.

## Checked, and not checked

- `tools/fixtures/run_village_check.sh` plays the slice in Godot; `tools/check_project.py` holds its contract.
- Not checked: frame rate, heat and touch feel on a phone, and how the sounds are to listen to.
