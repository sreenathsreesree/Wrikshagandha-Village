extends RefCounted
class_name VillagePages

## What the journal can hold: every page's part, name, photograph (taken in
## the village itself), words, and the place it belongs to (x, z in the
## level; NAN where it belongs to none). `near` is how close one comes before
## it is written; 0 is written by something that happens (BlockoutKeeper).
## Only pages already written are ever shown, and nothing says how many more
## there are.

const PHOTO := "res://assets/village/ui/journal/%s.jpg"
const PARTS := [["moment", "star", "Moments"], ["place", "pin", "Places"], ["person", "person", "People"], ["story", "scent", "Stories"], ["plant", "leaf", "Plants"], ["animal", "paw", "Animals"], ["keepsake", "lotus", "Keepsakes"], ["meadow", "sprout", "The Meadow"]]
## What is under a part's name while it is still empty.
const EMPTY := {"moment": "Nothing yet. Sit down somewhere; it will come.", "place": "Nothing yet. The road will take you.", "person": "You have not met anyone yet. Someone is tying flowers by the red road.",
	"story": "No stories yet. Sit down beside Malli, or under the great tree, and stay a little.", "plant": "Nothing yet. Stop beside something green.", "animal": "Nothing yet. Listen for the bells.",
	"keepsake": "Nothing yet. People here like to give; it will be something small."}

## id: [part, name, words, photo, x, z, near]
const ALL := {
	"first_morning": ["moment", "The first morning", "The light came low over the water, and the road was red and cool. Somebody was awake before me; I could smell flowers.", "sunrise", 14.6, 56.0, 0.0],
	"water": ["moment", "A cup of water", "Cold, from a clay pot, in a brass cup. She did not ask where I had come from. She asked if I was thirsty.", "shop", 16.35, 26.35, 0.0],
	"sitting": ["moment", "Sitting still", "I sat down and the village went on around me. After a while the birds forgot I was there.", "boat", NAN, NAN, 0.0],
	"fed_cow": ["moment", "Grass for the cow", "She took it slowly, as if there were all the time in the world. Her breath was warm.", "cows", 26.8, -14.4, 0.0],
	"first_flower": ["moment", "The first flower", "I picked only one. The bush did not seem to mind.", "rose", NAN, NAN, 0.0],
	"last_garland": ["moment", "The last garland", "Five flowers, tied by Malli, carried in both hands. When it lay at the roots of the great tree the lamps were lit, one by one, and nobody said anything for a while.", "garland", 0.0, -5.0, 0.0],
	"evening_tree": ["moment", "Evening under the great tree", "The sky turned the colour of ripe fruit, and lamps were lit one after another below the branches.", "evening_tree", 0.0, -8.6, 0.0],
	"stillness": ["moment", "Stillness", "I sat on the ground with my face to the great tree. First I heard my own thoughts, then the leaves, and after that I stopped counting.", "stillness", 0.0, -8.6, 0.0],
	"on_swing": ["moment", "On the swing", "Higher than I meant to go. The whole village went up and down, and somebody small was laughing at me.", "on_swing", -11.6, -37.6, 0.0],
	"boat_ride": ["moment", "Round the lake", "The paddle went in, and out, and the drops fell in a line. From the middle of the water you can hold the whole village in one hand.", "boat_ride", 26.0, 22.0, 0.0],
	"first_pot": ["moment", "A pot of my own", "It leaned to one side, and I leaned with it. Kumar's wheel forgave us both. It stands before my house now.", "first_pot", 24.0, 8.2, 0.0],
	"sprout": ["moment", "Something green", "The Keeper gave me a seed no bigger than a grain of rice. This morning the earth had a crack in it, and in the crack there was somebody.", "sprout", -30.2, 19.5, 0.0],
	"young_tree": ["moment", "The young tree", "Seven times I brought it water. It did the rest by itself, when nobody was looking. Today it is in flower.", "young_tree", -30.2, 19.5, 0.0],
	"gathering": ["moment", "Everyone under the tree", "They came one by one, as if somebody had called. The children sat in front. The old man had not said a word yet, and already nobody was in a hurry.", "gathering", 0.0, -8.6, 0.0],
	"morning_pattern": ["moment", "The pattern at Meera's door", "White powder, one finger, and a quiet that belongs to early mornings. She said it always comes out right. It did.", "morning_pattern", -1.6, -30.0, 0.0],
	"rice_row": ["moment", "A row of my own", "Mud to the ankles, water like a warm hand. Ravi hummed, one here, one there, and after a while my hands knew the song better than I did.", "rice_row", 4.0, 14.6, 0.0],
	"one_long_row": ["moment", "One long row", "We sat on the ground and ate from leaves. Whoever had been given to got up and gave to the next, and nobody had to say whose turn it was.", "one_long_row", 0.0, 0.3, 0.0],
	"hide_and_seek": ["moment", "Three who cannot keep quiet", "I counted to ten, and the village was empty. Then a hay heap laughed.", "hide_and_seek", -8.0, -28.0, 0.0],
	"a_kite": ["moment", "The wind on a string", "From up there the whole village is as large as one hand. It pulled a little, all the time, like somebody who wants to show you something.", "a_kite", -9.0, -51.0, 0.0],
	"first_flame": ["moment", "One, and then all of them", "They gave me the first lamp because I came last. The next one took its light from mine, and the next from that one, and soon nobody could have said which was the first.", "first_flame", 0.0, 4.2, 0.0],
	"the_ring": ["moment", "The ring", "There was a gap in the ring, as wide as one person. I had thought that somebody was missing.", "the_ring", 0.0, 0.2, 0.0],
	"light_home": ["moment", "A light at my door", "Everybody carried one light home. From the path I saw all the doors, each with its own, and one of them was mine.", "light_home", -30.0, 14.0, 0.0],
	"lake_of_lamps": ["moment", "The lake of lamps", "Each of us set one lamp on the water and stood up again without a word. They went out together, slowly, as if they knew the way.", "lake_of_lamps", 23.0, 22.0, 0.0],
	"other_light": ["moment", "The other light", "All our lamps were on the water. Then one more was lit, far on the other side, where nobody lives.", "other_light", 23.0, 22.0, 0.0],
	"night_lake": ["moment", "The lake after dark", "The water kept a little of the light when everything else had let it go.", "night_lake", 16.0, 36.0, 0.0],

	"red_road": ["place", "The red road", "It comes in between two waters, with palms on both sides. Everyone who arrives, arrives here.", "rain_road", 14.4, 47.0, 7.0],
	"shop": ["place", "Malli's flower shop", "Carved pillars, stone steps, garlands hung up to stay cool. There is always water in the clay pots for whoever passes.", "shop", 16.35, 26.35, 6.5],
	"lake": ["place", "The lake", "Wide enough to hold the whole sky. It waters every field in the village.", "lake", 17.6, 36.0, 5.0],
	"backwater": ["place", "The backwater", "Still, green water behind the palms. Lotus grows where nobody rows.", "backwater", 8.0, 40.0, 5.6],
	"washing": ["place", "The washing steps", "Stone steps worn smooth in the middle. A small boat is tied beside them.", "washing", 21.4, 21.2, 4.6],
	"winding": ["place", "The winding path", "It could have gone straight. It goes round every field instead, and nobody is in a hurry.", "winding", -10.6, 15.2, 5.5],
	"fields": ["place", "The rice fields", "Fifteen fields, some green, some only water and sky. You walk on the mud banks between them.", "fields", -21.0, 27.0, 10.0],
	"home": ["place", "The house among the fields", "A home like an island in the rice, with its own trees and garden. The door is closed for now.", "home", -30.0, 13.0, 8.5],
	"banyan": ["place", "The great banyan", "Every path in the village ends here, at a wide stone circle with a seat all round it. Nobody knows who planted the tree, or if anybody did.", "banyan", 0.0, -8.6, 16.0],
	"cow_shed": ["place", "The cow shed", "Thatch above, swept earth below, and a white pattern drawn fresh in front of it each morning.", "cow_shed", 25.8, -11.6, 6.6],
	"well": ["place", "The village well", "A few steps from every home, so that nobody carries water far and everybody meets.", "well", 19.0, -25.2, 4.8],
	"potter": ["place", "The potter's yard", "A wheel, a low clay dome, and rows of pots drying. The clay comes from the lake shore.", "potter", 26.4, 5.0, 7.0],
	"threshing": ["place", "The threshing floor", "Beaten earth, hard as stone. By day it is for the rice, and in the evening for games.", "threshing", -31.4, -25.2, 7.5],
	"cart_road": ["place", "The cart road", "Two wheel tracks between tall palmyra palms. It goes on to the next village.", "cart_road", -43.0, -14.4, 9.0],
	"bridge": ["place", "The little bridge", "A gentle arch over the stream. On the other side the forest begins.", "bridge", 38.0, -20.0, 5.0],
	"waterfall": ["place", "The waterfall", "Down from the hills in steps, loud and cold. You feel it on your face before you see it.", "waterfall", 47.6, -49.0, 9.0],
	"clearing": ["place", "The open ground", "Grass at the edge of the forest, and nothing built on it. It feels as if it is waiting.", "clearing", -9.0, -51.0, 8.5],
	"hill": ["place", "The hilltop", "The whole village in one look: the tree, the roofs, the water. It is smaller than it feels, and larger than it looks.", "hill", 34.0, -50.0, 6.0],
	"swing": ["place", "The swing", "Hung for the children under a wide tree. The ground below it is worn bare.", "swing", -11.6, -37.0, 4.6],

	"malli": ["person", "Malli", "She sells flowers and gives away water. Her hands never stop tying jasmine, even while she talks. She was here before the road was.", "malli", 16.35, 26.35, 0.0],

	"keeper": ["person", "The Banyan Keeper", "Everyone calls him that, because nobody knows another name. He walks slowly, he looks up often, and he answers most questions with something about a tree.", "keeper", 0.0, -4.5, 0.0],

	"jasmine": ["plant", "Jasmine", "It climbs the first pillar of the flower shop. White, small, and stronger than it looks.", "jasmine", 15.2, 28.6, 3.0],
	"marigold": ["plant", "Marigold", "Gold heads on green bushes, all through the village. They go into every garland.", "marigold", NAN, NAN, 0.0],
	"rose": ["plant", "Village rose", "Pink bushes along the red road. They bend toward whoever walks past.", "rose", NAN, NAN, 0.0],
	"hibiscus": ["plant", "Hibiscus", "Red and wide open by the middle of the morning, closed for good by night.", "hibiscus", NAN, NAN, 0.0],
	"lotus": ["plant", "Lotus", "Its roots are in the mud, its leaves lie on the water, and its flower touches neither.", "lotus", 22.4, 24.4, 4.4],
	"coconut": ["plant", "Coconut palm", "Leaf for the roof, fibre for the rope, water for the thirsty. They lean out over the lake to look at themselves.", "coconut", 12.4, 47.4, 4.0],
	"rice": ["plant", "Rice", "Green like nothing else is green. When the wind crosses it, the whole field breathes.", "rice", -12.0, 16.4, 5.0],
	"roots": ["plant", "Roots of the banyan", "They grow down from the branches until they find the ground, and then they are trees too.", "roots", 0.0, -8.6, 7.6],
	"palmyra": ["plant", "Palmyra palm", "Straight and tall with a round head of leaves. You can find your way home by them.", "palmyra", -42.0, -15.0, 7.0],

	"cows": ["animal", "The cows", "Four of them, each with a garland and a bell. They look at you as if they had been expecting you.", "cows", 26.8, -13.0, 5.4],
	"dog": ["animal", "The village dog", "Nobody owns him, so everybody does. Somebody always ties a new red thread round his neck when the old one wears out.", "dog", 12.3, 30.6, 0.0],
	"hens": ["animal", "The hens", "Always busy, never finished. They own the yard and let the people live in it.", "hens", -28.0, 15.0, 5.4],

	"k_thread": ["keepsake", "Malli's thread", "What was left when the last garland was tied. It still smells of jasmine if you do not try too hard.", "k_thread", 16.35, 26.35, 0.0],
	"k_shell": ["keepsake", "A shell of white powder", "From Meera, for a door of my own, some day. She did not ask which door.", "k_shell", -1.6, -30.0, 0.0],
	"k_rice": ["keepsake", "An ear of last year's rice", "Ravi has kept one from every harvest. This one he gave away, as if it were nothing.", "k_rice", 4.0, 14.6, 0.0],
	"k_lamp": ["keepsake", "Kumar's small lamp", "It would not hold enough oil for one evening of reading. It holds exactly enough for one evening.", "k_lamp", 24.0, 8.2, 0.0],
	"k_leaf": ["keepsake", "A leaf of the great tree", "It came down into my lap while the old man was talking. He looked at it, and then at me, and went on with his story.", "k_leaf", 0.0, -8.6, 0.0],
	"k_stone": ["keepsake", "A smooth stone", "It lay in the boat when I stepped out, still wet. The lake took a very long time over it.", "k_stone", 26.0, 22.0, 0.0],
	"k_red_thread": ["keepsake", "The old red thread", "He has a new one round his neck now. The old one is mine. I do not think he gives it to everybody.", "k_red_thread", NAN, NAN, 0.0],
	"k_feather": ["keepsake", "A peacock's feather", "On the grass at the top of the hill, and nobody near. Whoever lost it was in no hurry to come back for it.", "k_feather", 34.0, -50.0, 0.0],
	"k_their_lamp": ["keepsake", "Not one of ours", "It lay beside my cot in the morning, still wet. Our lamps are folded from green leaves. This leaf is red, and the flower in it is blue, and nobody here can tell me its name.", "k_their_lamp", -27.2, 16.5, 0.0],
}

## Malli's stories and the Keeper's talks, once heard, are pages too: their words are in their books.
const BOOKS := ["res://data/stories/malli_stories.tres", "res://data/stories/keeper_talks.tres"]

static func book_of(id: String) -> VillageStoryBook:
	for path: String in BOOKS:
		var book := load(path) as VillageStoryBook
		if not book.find(id).is_empty():
			return book
	return null

static func part_of(id: String) -> String:
	return ALL[id][0] if ALL.has(id) else "story"

static func name_of(id: String) -> String:
	return ALL[id][1] if ALL.has(id) else str(book_of(id).find(id).get("title", "")) if book_of(id) != null else ""
