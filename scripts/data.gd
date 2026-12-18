extends RefCounted
## Static content for Hidden Ones: The Salt Mosaic.
## Story, cast, six chapters, twenty-four mosaic panels and two endings.

const LevelData = preload("res://scripts/level_data.gd")

const LEVELS_PER_CHAPTER := 4
const TOTAL_LEVELS := 24
const OPEN_NEEDED := 4
const GRID := 8
const CELLS := 64

const STORE_COPY := {
	"tagline": "Every shard remembers.",
	"line": "A story-rich mosaic mystery",
}

const TILE_COLORS := [
	Color(0.18, 0.55, 0.80), # sea glass blue
	Color(0.90, 0.84, 0.68), # salt ivory
	Color(0.15, 0.63, 0.56), # verdigris
	Color(0.93, 0.62, 0.20), # amber lamp
	Color(0.82, 0.30, 0.28), # coral
	Color(0.54, 0.36, 0.76), # violet
	Color(0.82, 0.70, 0.30), # old gold
]

const TILE_NAMES := [
	"sea glass", "salt ivory", "verdigris", "amber", "coral", "violet", "old gold",
]

const CHARACTERS := {
	"iris": {
		"name": "IRIS CALLOWAY",
		"role": "Mosaic conservator · Elias's daughter",
		"bio": "Twenty-nine, steady-handed and short of sleep. She reads broken floors the way other people read letters. Her father Elias was the abbey mason — and the man who cut the sluice chain.",
		"coat": Color(0.10, 0.31, 0.35),
		"skin": Color(0.94, 0.79, 0.67),
		"hair": Color(0.46, 0.20, 0.12),
		"hat": Color(0.66, 0.48, 0.22),
		"color": Color(0.94, 0.80, 0.54),
	},
	"bram": {
		"name": "BRAM CORROW",
		"role": "Ferryman · Jory's brother",
		"bio": "Forty-four. He has rowed the causeway through every storm since he was twelve, and kept the list of everyone the tide took. His brother Jory died at fourteen, ringing the church bell.",
		"coat": Color(0.15, 0.23, 0.27),
		"skin": Color(0.82, 0.64, 0.52),
		"hair": Color(0.66, 0.65, 0.60),
		"hat": Color(0.19, 0.15, 0.11),
		"color": Color(0.60, 0.80, 0.88),
	},
	"sabine": {
		"name": "SABINE HARROW",
		"role": "Warden of St. Meren's",
		"bio": "Aldous Harrow's daughter. She was twelve when her father had the false plaque cut. She has kept the abbey — and its forty dependent families — afloat by never asking what the floor remembers.",
		"coat": Color(0.31, 0.16, 0.24),
		"skin": Color(0.93, 0.81, 0.70),
		"hair": Color(0.25, 0.25, 0.29),
		"hat": Color(0.12, 0.12, 0.16),
		"color": Color(0.90, 0.63, 0.72),
	},
	"orin": {
		"name": "ORIN VALE",
		"role": "Pavement master · Iris's mentor",
		"bio": "Iris's teacher, already old when she was a student. He vanished into the undercroft three nights ago — not to expose Sabine, but to finish a record he believed only Iris could read.",
		"coat": Color(0.19, 0.26, 0.37),
		"skin": Color(0.88, 0.74, 0.63),
		"hair": Color(0.82, 0.82, 0.78),
		"hat": Color(0.14, 0.17, 0.22),
		"color": Color(0.96, 0.82, 0.48),
	},
}

const ENDINGS := {
	"open": {
		"title": "READ THE TIDE",
		"sub": "The tide takes the seal. The names stay.",
		"body": "At 4:10 a.m. Iris lifts the last band and reads the nineteen names from the north transept step. Sabine does not stop her. When the first name — Jory Corrow — reaches the causeway, Bram rings the tide bell three times. The diocese suspends the sale before noon; the abbey becomes a shelter for the drowned village's descendants while a full inquiry opens. Orin steps down from the bell loft, thin and alive, the missing ledger in his coat. Iris does not restore the pavement to what it was; she sets a new band of plain white salt glass carrying every name in readable letters. The mosaic no longer hides anyone, and the sea wind moves across it like a hand turning a page.",
	},
	"seal": {
		"title": "KEEP THE SEAL",
		"sub": "The floor holds. The letters wait.",
		"body": "At 4:10 a.m. Iris lifts the last loose band, then sets it back with fresh mortar and closes her tool roll. The abbey keeps its roof, its stipend and the forty families who depend on the diocesan grant. Orin remains hidden; Sabine signs the sale deferral with a steady hand and no triumph. Bram stands at the west door and does not thank her. Before dawn Iris leaves a copy of the names inside the hollow stone behind the sacristy candlestick, where a careful conservator will find it. She boards the causeway as the tide returns. The Salt Mosaic is whole again — beautiful, silent, and only half read.",
	},
}

const CHAPTERS := [
	{
		"num": "I",
		"title": "The Causeway",
		"room": "Carrow Strand · 9:40 p.m.",
		"tint": Color(0.14, 0.27, 0.37),
		"accent": Color(0.94, 0.78, 0.48),
		"intro": [
			["narrator", "November 1906. The causeway to Carrow Strand goes under at ten. Iris Calloway arrives with two hours of tide and a telegram from the only teacher who ever mattered: The undercroft is open. Bring your trowel. Do not trust the abbey's version of 1876."],
			["iris", "Orin Vale's hand, shaky at the ends. He taught me to read a pavement the way other people read a letter. He would not send for me over a loose floor."],
			["bram", "You're the London conservator. Bram Corrow — ferry, lamps, and the list of everyone the tide took. Orin went down into the undercroft three nights ago. I have not seen him since."],
			["sabine", "Miss Calloway. Sabine Harrow, warden. The undercroft is closed for repair and the diocesan surveyor arrives at dawn to condemn it. Whatever Orin told you was unfinished work, not a summons."],
		],
		"choice": {
			"prompt": "Sabine holds out the undercroft key. The floor is lifting, the sea is in the passage, and the surveyor will seal the site at first light.",
			"left": {
				"label": "READ THE FLOOR",
				"desc": "Take the key tonight. Whatever Orin woke in the pavement, you will read it before the tide or the surveyor buries it.",
			},
			"right": {
				"label": "LOCK THE GATE",
				"desc": "Let the surveyor condemn the undercroft. A floor that has slept thirty years can sleep until morning — and perhaps longer.",
			},
		},
		"outro": {
			"open": [
				["sabine", "The key is yours until dawn. If you open what my father sealed, you will not be thanked by everyone on this island."],
				["iris", "I did not come for thanks, Warden. I came because Orin thinks a floor is worth a lie."],
			],
			"seal": [
				["sabine", "Then the gate stays locked, and I will answer the surveyor at dawn."],
				["iris", "And I will answer Orin. I did not sail through a rising tide to leave his work under a sheet."],
			],
		},
	},
	{
		"num": "II",
		"title": "The Salt Undercroft",
		"room": "Below the nave · 10:20 p.m.",
		"tint": Color(0.10, 0.30, 0.33),
		"accent": Color(0.88, 0.80, 0.54),
		"intro": [
			["narrator", "The undercroft passage runs with six inches of black water. Iris works from the raised ledge while the tide taps the outer door like a patient hand."],
			["iris", "The salt has lifted the mortar in clean sheets. Orin cut back only enough to read the glass. Look — nineteen narrow sockets, each one sized for a name."],
			["sabine", "Seven drowned, the plaque says. My father had it cut the winter after the flood. I was twelve. I remember the masons working all night."],
			["bram", "I was nine. I remember my mother counting the empty chairs in the lower street. She counted nineteen."],
		],
		"choice": {
			"prompt": "The old plaque lists seven drowned. Beneath the loose tesserae Iris has already counted nineteen empty name sockets.",
			"left": {
				"label": "LIFT THE PLAQUE",
				"desc": "Prise the false plaque from the wall and compare it with the floor. The missing twelve names should be allowed back into the light.",
			},
			"right": {
				"label": "LEAVE IT SUNK",
				"desc": "Let the plaque stand for now. A wall inscription is a dangerous thing to pull down before you know who will pay for the roof.",
			},
		},
		"outro": {
			"open": [
				["iris", "Seven names on the plaque. Nineteen sockets in the floor. Someone cut twelve people out of the record and left their places waiting."],
				["sabine", "Then someone will have to explain the difference. I do not yet know whether that someone should be me."],
			],
			"seal": [
				["bram", "Leave it, then. The wall has lied for thirty years; I suppose it can lie through breakfast."],
				["iris", "The floor does not lie, Bram. It only waits to be read."],
			],
		},
	},
	{
		"num": "III",
		"title": "The Abbot's Parlour",
		"room": "The sealed cupboard · 11:05 p.m.",
		"tint": Color(0.25, 0.20, 0.35),
		"accent": Color(0.92, 0.74, 0.52),
		"intro": [
			["narrator", "The abbot's parlour smells of cold wax and older smoke. Sabine takes a ring of keys from her pocket and chooses one she has never used."],
			["sabine", "My father's tide table, his letter book, and the order he would not let me read while he lived. I have kept this room closed because I did not want to know which of us was the coward."],
			["iris", "Then read it with me. Not as his daughter. As the warden who has to sign what happens next."],
			["sabine", "The sluice gate was closed at 9:42. The storm surge did not reach the lower street until 10:21. Thirty-nine minutes. He had thirty-nine minutes to open the gate again."],
		],
		"choice": {
			"prompt": "Sabine holds the signed order over the lamp. Aldous Harrow closed the sluice forty minutes before the surge and never reopened it.",
			"left": {
				"label": "COPY THE ORDER",
				"desc": "Copy every line into Iris's field book and have Sabine witness it. A record that exists in two hands cannot be lost in one fire.",
			},
			"right": {
				"label": "SEAL THE BOOK",
				"desc": "Return the order to the cupboard. Sabine is not her father, and a dead man's confession may cost the living the roof over their heads.",
			},
		},
		"outro": {
			"open": [
				["iris", "Signed, sealed, witnessed. Whatever I find under the altar, this page will outlive every one of us."],
				["sabine", "Then write my name clearly. I will not hide behind the dead."],
			],
			"seal": [
				["sabine", "Thank you. I know what it costs you to close a book you have already read."],
				["iris", "Keep the key, Warden. If the floor gives me a better reason, I will ask for it again."],
			],
		},
	},
	{
		"num": "IV",
		"title": "The Drowned Choir",
		"room": "North transept · 12:00 a.m.",
		"tint": Color(0.30, 0.18, 0.24),
		"accent": Color(0.94, 0.70, 0.48),
		"intro": [
			["narrator", "In the north choir the mosaic changes key: bell ropes, small boats, a boy's cap set in amber glass. Bram stops so suddenly that his lantern swings."],
			["bram", "That's Jory's cap. Our mother sewed the patch on the left side. He went back for the church bell, not for money. He said the village would need a voice in the morning."],
			["iris", "Nineteen names. Nineteen chairs. Your brother is not a footnote in a warden's ledger, Bram. He is set in the floor where everyone walks."],
			["bram", "Thirty years I have waited for a stone to say his name. Now it does, and I cannot decide whether to kneel or break it."],
		],
		"choice": {
			"prompt": "Bram has found Jory's name set in gold in the north choir. The tide-bell rope hangs within reach.",
			"left": {
				"label": "RING THE NAMES",
				"desc": "Strike the tide bell once for each of the nineteen. Let Carrow Strand hear what the abbey has kept under its floor.",
			},
			"right": {
				"label": "STILL THE BELL",
				"desc": "Put a hand over the rope. The names are safe in the glass; wake the village only when there is something solid to give them.",
			},
		},
		"outro": {
			"open": [
				["bram", "Nineteen strokes. The whole causeway will have heard that. By morning there will be no quiet way to put this back."],
				["iris", "Good. A bell that only rings for the dead is just furniture. This one woke the living."],
			],
			"seal": [
				["bram", "Not yet, then. But I will not pretend the floor is silent. I can hear him from here."],
				["iris", "Then help me finish the last panels. When the names can be read from the door, we will decide together how loud this bell should be."],
			],
		},
	},
	{
		"num": "V",
		"title": "The Sluice Gate",
		"room": "The stone wheel-room · 12:45 a.m.",
		"tint": Color(0.16, 0.24, 0.30),
		"accent": Color(0.90, 0.76, 0.46),
		"intro": [
			["narrator", "The sluice wheel sits in a stone throat below the abbey. Its chain is looped around the axle, cut clean and padlocked from the inside."],
			["iris", "Orin's lantern is still warm. His trowel is laid beside a half-written letter — and there is a bedroll behind the bell loft."],
			["orin", "I knew you would come. I also knew Sabine would follow. I did not send for you to expose her, Iris. I sent for you because your father cut that chain."],
			["iris", "Elias Calloway was the abbey mason. He built half the sea wall, and he never once spoke of the flood."],
		],
		"choice": {
			"prompt": "Orin's notebook says the sluice wheel was chained from the abbey side with a signed witness: your father, Elias Calloway.",
			"left": {
				"label": "READ ORIN'S NOTE",
				"desc": "Sit on the wet step and read every page. If your father helped close the gate, you will know exactly what kind of apology the glass demands.",
			},
			"right": {
				"label": "CARRY IT SEALED",
				"desc": "Carry the notebook upstairs without opening it further. You have enough to finish the floor; the rest can wait until the tide has left.",
			},
		},
		"outro": {
			"open": [
				["orin", "He thought closing the gate would save the abbey and the salt pans. Then he heard the village go under, and he spent eighteen years setting a record of it into the floor."],
				["iris", "He hid the names where I would learn to read them. That is not innocence. It is at least a confession."],
			],
			"seal": [
				["iris", "I will finish the pavement first. What my father did can wait until I can look at it without shaking."],
				["orin", "That is fair. The dead are patient. You are allowed to be as well."],
			],
		},
	},
	{
		"num": "VI",
		"title": "The Salt Mosaic",
		"room": "The great pavement · 1:35 a.m.",
		"tint": Color(0.12, 0.28, 0.40),
		"accent": Color(0.98, 0.82, 0.50),
		"intro": [
			["narrator", "The last bed waits behind the altar, its tesserae still sealed under dust. Somewhere above, the tide bell is beginning to move."],
			["sabine", "If you read all nineteen, the diocese will close this place. The low families will have no roof except the one I cannot keep from them."],
			["bram", "And if you keep it sealed, they will have a roof over a lie. I have paid that rent for thirty years, Warden. I am tired of it."],
			["orin", "You cannot restore a lie and call it conservation. Whatever you choose, choose it with your eyes open, and leave something true in the glass."],
		],
		"choice": {
			"prompt": "First light is coming across the causeway. The twenty-fourth panel is whole beneath Iris's hands. A single white band waits to be set.",
			"left": {
				"label": "SET THE NAMES",
				"desc": "Set the final white band and read the nineteen names aloud at dawn. Whatever comes next, no one on Carrow Strand can say they did not know.",
			},
			"right": {
				"label": "SET THE SEAL",
				"desc": "Set the final band with the abbey's seal and close the record. Save the roof, the grant and the forty families who depend on them.",
			},
		},
		"outro": {
			"open": [
				["sabine", "Then I will open the doors myself. If my father's name falls with the seal, let it fall in daylight."],
				["bram", "Nineteen names, Warden. Say them slowly. The tide can wait for every one."],
			],
			"seal": [
				["sabine", "Thank you. I do not expect you to forgive me, Miss Calloway."],
				["iris", "I did not set the seal to forgive anyone. I set it to keep a roof standing until the truth can afford to be heard."],
			],
		},
	},
]

const LEVEL_AFTER := [
	"Under the salt crust, a single glass eye opens in the centre of the bed. It is looking toward the north wall.",
	"Low water reveals a line of tiny boats cut into the border — twelve more than the plaque upstairs admits to.",
	"The warden's lantern steadies. Sabine says nothing, but she moves the light closer to the glass.",
	"The undercroft key turns twice. Above, the causeway disappears under black water; there is no way off the island until dawn.",
	"Black water slips over the threshold. The first arch has drowned its own reflection.",
	"Seven names glitter in the bronze plaque. Under them, in the floor, a row of nineteen empty sockets waits to be read.",
	"A page torn from the measuring book fits the abbey ledger to the half-inch. Someone removed a record from both books at once.",
	"9:42. The hour is set in amber glass beside a closed sluice gate. The mortar around it is younger than the rest.",
	"The cupboard door sighs open on cold wax and older smoke. Sabine's key ring shakes once in her hand.",
	"Aldous Harrow's signature runs across the order in brown ink. Sabine traces her father's name without touching the paper.",
	"The tide table is impossible to argue with: Low Carrow under six feet of water by ten o'clock. The order was signed at 9:42.",
	"Forty families fed by the abbey. Nineteen drowned below. The seal covers both numbers, and neither will stay still.",
	"In the north choir, a boy's cap is set in amber glass. Bram sets his lantern down so carefully it makes no sound.",
	"Jory Corrow, aged fourteen. The name is cut in gold tesserae small enough to fit a thumbnail. Bram's thumb covers it exactly.",
	"Nineteen names. Nineteen chairs. The choir behind the north transept is suddenly very full.",
	"Bram kneels. His lantern trembles, then holds. He does not break the floor; he wipes the salt from his brother's name.",
	"The wheel-room smells of wet iron. The chain around the axle is cut clean — and padlocked from the abbey side.",
	"A warm lantern. A half-written letter. Orin's trowel rests where he left it, blade polished bright by thirty years of work.",
	"Orin has been sleeping behind the bell loft, recopying nineteen names so the record exists in two hands, not one.",
	"Your father cut the chain, Iris. Elias built the sea wall; he knew which stone the abbey could live without.",
	"The last bed is whole beneath a finger of dust. One white band remains — the line of names, waiting for first light.",
	"The diocese, the roof, the forty families. Sabine sets the ledger down and does not look away from you.",
	"Orin's note is still warm in your pocket. The tide bell moves once above the altar, as if someone has risen to ring it.",
	"The pavement glows from porch to altar. Nineteen names in sea glass. One white band left for the tide to turn.",
]

const LEVEL_STORY := [
	{"name": "The First Shard", "cast": ["iris", "bram"], "line": ["narrator", "The gate swings in. Under Bram's lantern the first eight-by-eight bed of the mosaic lies open like a wound in the stone."]},
	{"name": "Low Water Mark", "cast": ["iris", "bram"], "line": ["bram", "Tide's at nine forty. When the causeway drowns, nobody comes or goes until morning. Make the floor tell you something before then."]},
	{"name": "The Warden's Lantern", "cast": ["iris", "sabine"], "line": ["sabine", "You work quickly. Orin chose his student well. I will keep the lantern steady, though I will not pretend to like what you are waking."]},
	{"name": "Salt on the Step", "cast": ["iris", "bram"], "line": ["iris", "Three bands set already. Under the salt crust there is a second design — nineteen narrow sockets, not seven. The plaque upstairs is lying."]},
	{"name": "The Drowned Arch", "cast": ["iris", "sabine"], "line": ["narrator", "The undercroft passage runs with six inches of black water. Iris works from the raised ledge while the tide taps the outer door."]},
	{"name": "Seven Names", "cast": ["iris", "sabine"], "line": ["sabine", "Seven drowned, the plaque says. My father had it cut the winter after the flood. I was twelve. I remember the masons working all night."]},
	{"name": "The Missing Ledger", "cast": ["iris", "bram"], "line": ["bram", "Orin kept his measuring book behind the arch stone. Half its pages are gone, but the torn edge matches a page in the abbey ledger."]},
	{"name": "A Line of Brine", "cast": ["iris", "bram"], "line": ["iris", "Look at this band, Bram. A sluice wheel, a closed gate, and the hour 9:42 cut into glass. Someone wanted the truth to survive the storm."]},
	{"name": "The Sealed Cupboard", "cast": ["iris", "sabine"], "line": ["narrator", "The abbot's parlour smells of cold wax and older smoke. Sabine takes a ring of keys from her pocket and chooses one she has never used."]},
	{"name": "A Father's Hand", "cast": ["iris", "sabine"], "line": ["sabine", "That is Aldous Harrow's signature. The gate was closed forty minutes before the surge reached the lower street. He called it a precaution against flooding the abbey."]},
	{"name": "The Tide Table", "cast": ["iris", "sabine"], "line": ["iris", "Your father's tide table shows Low Carrow under six feet of water within a quarter hour. He knew what closing the gate would do to the village."]},
	{"name": "What the Seal Covers", "cast": ["iris", "sabine"], "line": ["sabine", "He wrote that the abbey fed forty families and the village was already lost. I have repeated that sentence to myself for thirty years."]},
	{"name": "Jory's Bell", "cast": ["iris", "bram"], "line": ["narrator", "In the north choir the mosaic changes key: bell ropes, small boats, a boy's cap set in amber glass. Bram stops so suddenly that his lantern swings."]},
	{"name": "Nineteen Chairs", "cast": ["iris", "bram"], "line": ["bram", "Jory was fourteen. He went back for the church bell, not for money or anything. He said the village would need a voice in the morning."]},
	{"name": "The Choir Stairs", "cast": ["iris", "bram"], "line": ["iris", "Nineteen names. Nineteen chairs. Your brother is not a footnote in a warden's ledger, Bram. He is set in the floor where everyone walks."]},
	{"name": "Salt in the Throat", "cast": ["iris", "bram"], "line": ["bram", "I have waited thirty years for a stone to say his name. Now that it does, I find I cannot decide whether to kneel or break it."]},
	{"name": "The Wheel Room", "cast": ["iris", "bram"], "line": ["narrator", "The sluice wheel sits in a stone throat below the abbey. Its chain is still looped around the axle, cut clean and padlocked from the inside."]},
	{"name": "Orin's Trowel", "cast": ["iris", "orin"], "line": ["narrator", "A warm lantern burns on a bench. Orin Vale's trowel lies beside a half-written letter, its blade polished with use."]},
	{"name": "The Cut Chain", "cast": ["iris", "orin"], "line": ["iris", "He did not run. Orin has been living behind the bell loft, reading and recopying the names so the record exists in two hands, not one."]},
	{"name": "The Sluice Ledger", "cast": ["iris", "orin"], "line": ["orin", "Your father cut that chain, Iris. He was the mason, and he believed he was saving the abbey. He spent the rest of his life setting the truth into glass."]},
	{"name": "The Twenty-Fourth Panel", "cast": ["iris", "orin"], "line": ["narrator", "The last eight-by-eight bed waits behind the altar, its tesserae still sealed under dust. Somewhere above, the tide bell is beginning to move."]},
	{"name": "The Names in Glass", "cast": ["iris", "sabine"], "line": ["sabine", "If you read all nineteen, the diocese will close this place and the low families will have no roof except the one I cannot keep from them."]},
	{"name": "The Last Mortar", "cast": ["iris", "orin"], "line": ["orin", "You cannot restore a lie and call it conservation. Whatever you choose, choose it with your eyes open, and leave something true in the glass."]},
	{"name": "The Salt Mosaic", "cast": ["iris", "sabine"], "line": ["narrator", "The full pavement glows from the porch to the altar: nineteen names in sea glass, a drowned bell in the west, and a single line of white tesserae waiting for morning."]},
]


static func chapter(index: int) -> Dictionary:
	return CHAPTERS[clampi(index, 0, CHAPTERS.size() - 1)]


static func level(ci: int, li: int) -> Dictionary:
	var g := clampi(ci * LEVELS_PER_CHAPTER + li, 0, TOTAL_LEVELS - 1)
	var story: Dictionary = LEVEL_STORY[g]
	var queue: Dictionary = LevelData.QUEUES[g]
	return {
		"seed": g + 1,
		"index": g,
		"name": str(story["name"]),
		"cast": story["cast"],
		"line": story["line"],
		"after": LEVEL_AFTER[g],
		"target": int(queue["target"]),
		"pieces": queue["pieces"],
		"sol": queue["sol"],
	}


static func scene(ci: int, li: int) -> Dictionary:
	return level(ci, li)


static func shape_cells(shape_id: String) -> Array:
	if LevelData.SHAPES.has(shape_id):
		return LevelData.SHAPES[shape_id]
	return []


static func speaker_name(sid: String) -> String:
	if sid == "narrator":
		return "THE SALT MOSAIC"
	if CHARACTERS.has(sid):
		return str(CHARACTERS[sid]["name"])
	return sid.to_upper()


static func speaker_color(sid: String) -> Color:
	if CHARACTERS.has(sid):
		return CHARACTERS[sid]["color"]
	return Color(0.94, 0.78, 0.48)
