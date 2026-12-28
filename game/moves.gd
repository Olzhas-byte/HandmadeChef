extends RefCounted
## The cook's own hand. Every stroke of the finger is kept for each vegetable: how it was cut the very first time,
## and how it was cut the last time. The guests repeat them at the feast, see feast.gd. Kept only on this device.

const FILE := "user://moves.json"
const MOST := 18
const POINTS := 20
## Seconds between two strokes: longer waits are only thinking.
const PAUSE := 0.40


## A stroke is [the pause before it, how long it took, x, z, x, z, ...] over the board.
static func stroke(pause: float, long: float, points: PackedVector2Array) -> Array:
	var one := [snappedf(clampf(pause, 0.0, 9.0), 0.01), snappedf(clampf(long, 0.05, 3.0), 0.01)]
	var step := maxf((points.size() - 1) / float(POINTS - 1), 1.0)
	var i := 0.0
	while i < points.size() - 1:
		one.append_array([snappedf(points[int(i)].x, 0.01), snappedf(points[int(i)].y, 0.01)])
		i += step
	one.append_array([snappedf(points[-1].x, 0.01), snappedf(points[-1].y, 0.01)])
	return one


static func read() -> Dictionary:
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	return {"first": {}, "last": {}}.merged(read if read is Dictionary else {}, true)


## The first time stays for ever, the last one is always the newest.
static func keep(kind: String, strokes: Array) -> void:
	if strokes.is_empty():
		return
	var all := read()
	var some := strokes.slice(0, MOST)
	if not all.first.has(kind):
		all.first[kind] = some
	all.last[kind] = some
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(all))


## How this vegetable was cut. Whoever has never cut it gets a calm even row of slices.
static func of(kind: String, first: bool, left: float, right: float) -> Array:
	var kept: Array = read()["first" if first else "last"].get(kind, [])
	if kept.size():
		return kept
	var some := []
	var many := 7 if right - left > 2.0 else 5
	for i in many:
		var x := lerpf(right, left, (i + 1.0) / (many + 1.0))
		some.append([0.25, 0.30, x, 1.30, x + 0.02, 0.8, x + 0.01, 0.0, x, -0.40])
	some.append([0.35, 0.45, lerpf(right, left, 0.55), 0.44, right + 0.9, 0.40])
	return some


## The same strokes in a time that is pleasant to watch: [[seconds before, seconds long, points], ...].
static func timed(strokes: Array, most := 7.0) -> Array:
	var all := []
	var sum := 0.0
	for one: Array in strokes:
		var points := PackedVector2Array()
		for i in range(2, one.size() - 1, 2):
			points.append(Vector2(one[i], one[i + 1]))
		all.append([minf(one[0], PAUSE), clampf(one[1], 0.16, 0.60), points])
		sum += all[-1][0] + all[-1][1]
	var faster := minf(most / maxf(sum, 0.01), 1.0)
	for one in all:
		one[0] *= faster
		one[1] = maxf(one[1] * faster, 0.12)
	return all
