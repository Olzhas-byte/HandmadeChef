extends RefCounted
## What can be cooked. A dish is a list of vegetables and whether it is boiled.

const ALL := [
	{"id": "borscht", "name": "Борщ", "order": ["carrot", "beet", "potato", "cabbage"], "boil": true},
	{"id": "soup", "name": "Овощной суп", "order": ["tomato", "carrot", "potato", "onion"], "boil": true},
	{"id": "salad", "name": "Салат", "order": ["tomato", "cucumber", "onion"], "boil": false},
]


static func find(id: String) -> Dictionary:
	for dish in ALL:
		if dish.id == id:
			return dish
	return ALL[0]
