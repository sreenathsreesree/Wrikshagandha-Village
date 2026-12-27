# The screen's pictures

All drawn here, by code; nothing is taken from elsewhere.

- `draw_widgets.py` : the round buttons, plates and signs (`assets/village/ui/widgets.png`, places in `village_skin.gd`)
- `draw_pages.py` : the book, the carved board, the cloth, the small signs, the brass bowl
- `draw_things.py` : the things in the bag (`things.png`; names and words in `assets/village/ui/goods.tres`)
- `make_taps.py` : three small sounds (tap, page, pick)
- `assets/village/ui/journal/*.jpg` : photographs taken in the level itself, 800 x 500; take them again when a house or a place is rebuilt

Pages: `village_page.gd` is the shared page; settings, journal and bag extend it. Words of the journal: `village_pages.gd`.
What the player chooses, sees and gathers is kept in `user://village_screen.cfg` and `user://village_notes.cfg`, never in the game's save.
