# The village slice (2026-12-25, D-73)

The game starts in a small Telugu village: a lane, the player's little house with its arugu, a neighbour in a round
thatched house, a well, a tulasi, a paddy and a lotus pond. The Meadow is a walk down the lane and is unchanged.
This is a playable first version for the founder's review. Names, look and customs are still open to correction.

## How it is put together

- `scenes/village/MainVillage.tscn` is the start scene. Its script `scripts/village/village_shell.gd` extends `scripts/main.gd`.
  `scenes/Main.tscn` still starts the Meadow alone (set `run/main_scene` back to it to return to the earlier game).
- The village is an ordinary area (`data/areas/village.tres`), reached through AreaRouter. The player's house is part of it.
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
- **People**: the woman has jasmine, bangles and maroon trousers.

## The hero (2026-12-26, for the founder's review)

- **The man is now the hero of the founder's character sheet** (`scenes/village/people/HeroModel.tscn`, built by
  `tools/art/village/hero/`): ivory kurta, cream dhoti with red borders, terracotta shoulder cloth, sandals; 33,486
  triangles, two 2048 paintings, lighter versions chosen by the engine. The first man's files are gone (they are in git).
- **Walk, run and idle were made again** (`gaits.gd`), because the first ones looked like marching: shorter, lower steps,
  hips and shoulders turning against each other, arms that lag, four strides to a loop with no two alike. The paces are
  1.40 m/s and 3.60 m/s (they were 1.60 and 3.95).
- **The shoulder cloth has six bones** (`cloth_f1..3`, `cloth_b1..3`). `gaits.drape()` works out how it falls and swings
  when the clips are made, so the phone only plays it back.
- **The pond seat turns the camera** to look over the sitter's shoulder (`over_the_shoulder` on VillageSeat); before,
  the camera ended up inside the goshala.

## Into the house without a break (2026-12-26, the founder's request)

- The room (`scenes/village/VillageRoom.tscn`, `village_room.gd`) stands inside the house itself: real openings for the
  door and four barred windows, rafters under the tiles. It replaced the separate `village_home` area, its black
  surroundings and the "Go in" and "Go out" words. The double door opens for whoever comes near and shuts behind them.
- Everything indoors follows one number, `VillageRoom.depth` (0 in the yard, 1 past the threshold). `VillageCamera` comes in
  close with it (2.7 m, a wider lens), never leaves through a wall, and comes round when a wall is close behind;
  while the view turns by itself, the thumb's direction keeps its meaning until it lets go. The sky's light, the outdoor
  sounds and the rain follow the same number.
- The solid opening of the door is a hand wider than it looks, so that the walkable mesh passes through it.

## The square under the banyan (2026-12-26, the founder's request)

- **One walk, no loading.** The village's own ground goes on north (`layout.py`: NORTH, OPENING). The old hedge stands open past
  the well, and a lane of about twenty-five metres leads to the square. The road beyond it is barred for now.
- **The banyan** (`square.py`, `banyan()`): fifteen stems grown into one, roots let down from the boughs and taken hold, a wide
  crown, on a round stone platform with steps, two benches and a muggu. Threads round the trunk and marigold strings;
  no shrine. The founder's picture of the great tree was the guide.
- **Tatayya, the old man under it** (`VillageSage.tscn`, `village_sage.gd`, `data/npcs/sage.tres`): sits, breathes, looks at whoever
  comes, lifts a hand to them once, speaks with his hands. Seven small conversations by the time of day. No task, no reward, no
  claim about health. **Provisional**: he is not one of the Five Rishis (R-01 to R-07 are undecided); his name, look and words
  are the founder's to change.
- **Four different houses**: the tiled house of the founder's own sheet (`sheet_house/`); a white and indigo terrace house whose
  outside stair can be climbed, with chillies drying on the roof; a potter's oval mud house under straw, with his wheel, kiln and
  pots; a weaver's sky-blue tiled house with a loom and dyed yarn. They cannot be entered yet. A bullock cart stands behind the tree.
- **They give way like the first houses** (`village_area.gd`, TURNED). On the stair and terrace the white house stays whole.
- **During a talk with him the camera comes round** (`VillageCamera.look_past_to`), so he is not hidden behind the player.
- **For the phone**: near trees, cows and small things are drawn light, or not at all, past a distance where nobody can tell.
- Put right at the same time: Peddamma never heard a talk end, so she repeated her welcome all day.

## The block-built village, its days and its story (2026-12-29, the founder's request)

- **Where it starts**: `scenes/village/blockout/BlockoutMain.tscn` (`blockout_shell.gd`): a title over the lotus pond, a tale told
  with shadow puppets (`village_shadow_tale.gd`), then Part One, "The Night of Lamps": nineteen missions in four chapters.
- **One mission at a time** (`village_story.gd`, the table `MISSIONS`; `village_chapter_*.gd`, one file a chapter). The story moves the
  clock, opens each thing to do when its mission comes, and is saved in VillageNotes; nothing is timed and nothing can be failed.
  Talks are played like film (`village_film.gd`), with answers to choose. The "i" shows the mission now and the journey so far.
- **Afterwards, and in tests** (`VillageStory.free_life = true` before the scene is made): the village's own days, with a festival,
  small moments, tasks of the day (`village_tasks.gd`) and Lamp Night by the calendar (`village_calendar.gd`).
- **The way is shown by moving air** (`village_way.gd`, `village_air.gdshader`); the grass bends with it (`wg_gust`).
- **Made here from code**: music and sounds (`make_story_music.py`, `make_festival_sounds.py`, `make_gust.py`, `make_notes.py`), the puppets
  (`tale/draw_puppets.py`), the level (`blockout/`). Spoken lines are Kokoro-82M (Apache 2.0): `voices/from_story.py` collects
  them from the chapters, `voices/make_voices.py` records them; the file's name comes from the exact words.
- Checked by a program that plays the whole story, and by some 560 single checks, on a computer only. Not checked: a phone.

## Rebuilding the art

`tools/art/village/`: `build_village.py` and `build_people.py` (Python, numpy and Blender's `bpy`) write plain data;
`generate_village_assets.gd`, then `generate_people.gd`, turn it into Godot resources, and `bake_navigation.gd` bakes the
walkable meshes. `build_cow.py` and `generate_cow.gd` do the same for the cow. The generators need a real renderer (not `--headless`), because MultiMesh data is lost without one.

## Origin of the assets

Everything in `assets/village/` was made for this project by the scripts above: models, textures, people and sounds. No
downloaded or third-party model, picture or recording is in it, with one exception: the hero's bare body starts from the
MakeHuman base mesh, shape targets, bone places and weights, released as CC0 (public domain) by the MakeHuman community
(`makehumancommunity/mpfb2`, 30c159e; none of its program code is used). The sage's body starts from the same data (`sage/`). The people move with the KinemIQ animation clips and
skeleton that were already in the repository (`assets/organic/character/`, supplied by the founder); the clips in
`assets/village/people/*_animations.res` are adapted from them and carry whatever terms KinemIQ has.
The older well and bench (`SM_VillageWell`, `SM_VillageBench`) are not used here; their origin is still unknown.

## Checked, and not checked

- `tools/fixtures/run_village_check.sh` plays the slice in Godot; `tools/check_project.py` holds its contract.
- Not checked: frame rate, heat and touch feel on a phone, and how the sounds are to listen to.
