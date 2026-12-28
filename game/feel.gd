extends RefCounted
## How every vegetable answers the knife. The finger must be able to tell them apart with closed eyes.
## `skin`: share of the way that the skin only bends before it gives in. `hard`: 1 sinks evenly, more resists first.
## `tick`: a small crackle every such share of the way. `buzz`: length in ms and strength of the final hit.
## `push`, `spin`: how a slice leaves the knife. `bits`, `drops`: what flies off. `stain`: what stays on the board.

const HARD := {"skin": 0.0, "hard": 1.9, "tick": 0.14, "tick_buzz": 0.35, "buzz": [24, 1.0], "voice": "hard", "pitch": 1.0,
	"push": 1.9, "spin": 5.5, "bits": 7, "drops": 0, "seeds": 0, "bit": Color("e8731c"), "stain": Color(0.62, 0.25, 0.03, 0.20), "wide": 0.42}
const CRISP := {"skin": 0.0, "hard": 1.15, "tick": 0.20, "tick_buzz": 0.22, "buzz": [12, 0.55], "voice": "crisp", "pitch": 1.0,
	"push": 1.5, "spin": 4.6, "bits": 2, "drops": 3, "seeds": 1, "bit": Color("cfe0a0"), "stain": Color(0.42, 0.52, 0.24, 0.24), "wide": 0.50}
const SOFT := {"skin": 0.34, "hard": 1.0, "tick": 0.0, "tick_buzz": 0.0, "buzz": [10, 0.40], "voice": "soft", "pitch": 1.0,
	"push": 1.0, "spin": 3.2, "bits": 0, "drops": 8, "seeds": 4, "bit": Color("d8301a"), "stain": Color(0.34, 0.012, 0.004, 0.62), "wide": 0.62}

const KINDS := {
	"carrot": [HARD, {}],
	"beet": [HARD, {"pitch": 0.86, "drops": 3, "bits": 3, "bit": Color("7a1034"), "stain": Color(0.34, 0.01, 0.08, 0.55)}],
	"potato": [HARD, {"pitch": 0.80, "hard": 1.6, "bits": 2, "bit": Color("e8d49a"), "stain": Color(0.75, 0.66, 0.42, 0.18)}],
	"onion": [CRISP, {"pitch": 0.94, "seeds": 0, "bit": Color("eceac8"), "stain": Color(0.70, 0.70, 0.48, 0.18)}],
	"tomato": [SOFT, {}],
	"cucumber": [CRISP, {}],
	"cabbage": [CRISP, {"pitch": 0.82, "hard": 1.4, "tick": 0.10, "tick_buzz": 0.30, "bits": 7, "drops": 0, "seeds": 0, "stain": Color(0.45, 0.52, 0.24, 0.12)}],
	"dough": [SOFT, {"skin": 0.0, "buzz": [8, 0.25], "voice": "dough", "bits": 0, "drops": 0, "seeds": 0, "stain": Color(0, 0, 0, 0)}],
	"scallion": [CRISP, {"pitch": 1.22, "tick": 0.34, "tick_buzz": 0.16, "seeds": 0, "bits": 1, "drops": 1, "bit": Color("a9cf6a"), "stain": Color(0.45, 0.60, 0.24, 0.14), "wide": 0.30}],
	"strawberry": [SOFT, {"pitch": 1.12, "skin": 0.14, "drops": 5, "seeds": 2, "bit": Color("e02a3c"), "stain": Color(0.42, 0.015, 0.035, 0.50), "wide": 0.50}],
	"banana": [SOFT, {"pitch": 0.92, "skin": 0.0, "hard": 0.8, "buzz": [8, 0.25], "voice": "dough", "drops": 0, "seeds": 0, "stain": Color(0.80, 0.70, 0.44, 0.16)}],
	"naruto": [SOFT, {"pitch": 1.10, "skin": 0.20, "buzz": [9, 0.35], "voice": "dough", "drops": 0, "seeds": 0, "stain": Color(0, 0, 0, 0)}],
	"boiled": [SOFT, {"pitch": 1.20, "skin": 0.10, "buzz": [8, 0.30], "voice": "dough", "drops": 0, "seeds": 0, "bit": Color("f0a030"), "stain": Color(0.75, 0.36, 0.03, 0.34), "wide": 0.40}],
	"omelet": [SOFT, {"skin": 0.0, "voice": "dough", "bits": 0, "drops": 0, "seeds": 0, "stain": Color(0, 0, 0, 0)}],
}


static func of(kind: String, knife := 1) -> Dictionary:
	var feel: Dictionary = KINDS[kind][0].duplicate()
	feel.merge(KINDS[kind][1], true)
	var edge: Dictionary = EDGES[knife]
	feel.skin *= edge.skin
	feel.bend = edge.bend
	feel.hard = 1.0 + (feel.hard - 1.0) * edge.hard
	feel.drops = roundi(feel.drops * edge.mess)
	feel.seeds = roundi(feel.seeds * edge.mess)
	feel.wide *= lerpf(1.0, edge.mess, 0.4)
	feel.pitch *= edge.pitch
	return feel


## What the edge changes: plain, the cook's, Japanese. A blunt one bends the skin deeper and squeezes out more juice.
const EDGES := [
	{"skin": 1.6, "bend": 0.24, "hard": 1.35, "mess": 1.7, "pitch": 0.93},
	{"skin": 1.0, "bend": 0.15, "hard": 1.0, "mess": 1.0, "pitch": 1.0},
	{"skin": 0.35, "bend": 0.05, "hard": 0.55, "mess": 0.45, "pitch": 1.08},
]
## The thinnest slice each of them can take off: six, three and one millimetre.
const THIN := [0.085, 0.043, 0.014]


## How deep the edge is, 0 on top to 1 on the board, when the finger is this far across.
static func depth(feel: Dictionary, way: float) -> float:
	if way < feel.skin:
		return 0.0
	return pow((way - feel.skin) / (1.0 - feel.skin), feel.hard)


## How far the skin is bent in under the knife. Once it gives in, it jumps back.
static func dent(feel: Dictionary, way: float) -> float:
	return feel.bend * sin(way / feel.skin * PI / 2.0) if way < feel.skin else 0.0
