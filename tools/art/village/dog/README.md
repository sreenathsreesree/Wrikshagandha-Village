# The village's dog

An original sculpt after the old country dog of India, made the way the cow is (`build_cow.py`), to be replaced by a finer one later.

    python build_dog.py DIR                              the shape, its painting and relief, its joints
    python make_dog_sounds.py assets/village/sounds      bark_1, bark_2, whine, pant (made from arithmetic)
    copy DIR/dog_*.png to assets/village/animals, import, then
    godot --headless --path . -s res://tools/art/village/dog/generate_dog.gd -- in=DIR

5,220 triangles near, lighter shapes inside down to 290. He lives in `scripts/village/village_dog.gd` (legs worked out from where the feet stand);
stroking him is `village_dog_care.gd` and the clip "pet" of both newcomers (`tools/art/village/pet/generate_pet.gd`).
