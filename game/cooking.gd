extends Node3D
## What the cook does: cut, drop into the pot, boil, serve. The room itself is built in kitchen.gd.

signal cut_made
## Every ordered portion is on its plate: [{node, opinion, reasons}], see _set_aside().
signal plated(plates: Array)

const Shapes := preload("res://game/shapes.gd")
const Solid := preload("res://game/solid.gd")
const Produce := preload("res://game/produce.gd")
const Piece := preload("res://game/piece.gd")
const Hands := preload("res://game/hands.gd")
const Ribbon := preload("res://game/ribbon.gd")
const Interface := preload("res://game/interface.gd")
const Kitchen := preload("res://game/kitchen.gd")
const Taste := preload("res://game/taste.gd")
const Recipes := preload("res://game/recipes.gd")
const Guests := preload("res://game/guests.gd")
const Book := preload("res://game/book.gd")
const Sound := preload("res://game/sound.gd")
const Egg := preload("res://game/egg.gd")
const Stove := preload("res://game/stove.gd")
const Pancake := preload("res://game/pancake.gd")
const Noodles := preload("res://game/noodles.gd")
const Feel := preload("res://game/feel.gd")
const Mess := preload("res://game/mess.gd")
const Story := preload("res://game/story.gd")
const Progress := preload("res://game/progress.gd")
const Regulars := preload("res://game/regulars.gd")
const Shelf := preload("res://game/shelf.gd")
const Moves := preload("res://game/moves.gd")
const Lessons := preload("res://game/lessons.gd")

enum Phase { LOOK, CUT, DROP, BOIL, SERVE, PRAISE, AWAY }

const BOARD_TOP := 0.22
## How pieces lie in what stands on the stove: height, inner radius, a hard floor or not,
## and for sloping walls the foot's height and radius and the rim's height.
const WARES := {
	"pot": {"level": Kitchen.SOUP_LEVEL, "radius": Kitchen.POT_RADIUS - 0.03, "firm": false, "basin": Vector3.ZERO, "view": "pot"},
	"kazan": {"level": Kitchen.SOUP_LEVEL, "radius": Kitchen.POT_RADIUS - 0.03, "firm": false, "basin": Vector3.ZERO, "view": "pot"},
	"wooden": {"level": 0.98, "radius": 1.2, "firm": false, "basin": Vector3(0.76, 0.6, 1.33), "view": "pot"},
	"pan": {"level": Kitchen.PAN_FLOOR, "radius": 1.12, "firm": true, "basin": Vector3.ZERO, "view": "pan"},
}
## The steel bowl beside the board: what is cut for the top of a dish waits there and is not cooked.
const ASIDE := {"level": 0.50, "radius": 0.90, "firm": false, "basin": Vector3(0.10, 0.62, 0.78), "view": "aside"}
const ASIDE_AT := Vector3(-3.45, 0.50, -0.95)
## The same for what it is served in; heights are over the board.
const DISHES := {
	"bowl": {"level": 0.34, "radius": 0.985, "firm": false, "basin": Vector3(0.08, 0.66, 0.60), "spread": 0.62},
	"plate": {"level": 0.075, "radius": 0.90, "firm": true, "basin": Vector3.ZERO, "spread": 0.75},
	"nest": {"level": 0.40, "radius": 0.60, "firm": true, "basin": Vector3.ZERO, "spread": 0.40},
	"rice": {"level": 0.50, "radius": 0.74, "firm": true, "basin": Vector3.ZERO, "spread": 0.45},
	"stack": {"level": 0.09, "radius": 0.62, "firm": true, "basin": Vector3.ZERO, "spread": 0.34},
}
const BROTH_LEVEL := 0.47
## Pancakes and noodles are so much smaller on the dish than on the stove.
const PLATED := 0.86
const MOST_EGGS := 3
## Where the camera stands and what it looks at, and how wide it sees.
const VIEWS := {
	"room": [Vector3(0.45, 3.95, 5.05), Vector3(0.45, 0.30, -0.70), 46.0],
	"board": [Vector3(0.30, 3.75, 3.35), Vector3(0.30, 0.25, 0.30), 41.0],
	"pot": [Vector3(0.75, 3.95, 0.55), Vector3(0.75, 1.0, -1.85), 42.0],
	"pan": [Vector3(0.80, 3.55, 0.35), Vector3(0.80, 0.42, -1.90), 41.0],
	"aside": [Vector3(-1.75, 3.55, 2.05), Vector3(-2.75, 0.30, -0.70), 42.0],
	"bowl": [Vector3(0.45, 3.0, 2.75), Vector3(0.45, 0.35, 0.50), 40.0],
	# From beside, where the cook never stands: somebody else is at work.
	"watch": [Vector3(2.75, 3.55, 3.30), Vector3(0.05, 0.42, 0.12), 41.0],
}
## How far in front of the hand the finger holds the blade: near its tip, so that the hand hides less.
const REACH := 1.38
## The height over the board at which strokes are kept.
## How hard the phone is rocked, as a share of the earth's pull, before the soup notices.
const ROCK_FROM := 0.12
const HAND_OVER := BOARD_TOP + 0.3
const POT_SIZE := 0.66
const BOWL_SIZE := 0.46
const MOST_PIECES := 70
## A piece of this volume (a cube of a centimetre and a half) is small enough: the knife leaves it as it is.
const SMALL := 0.012
## A swipe along a sliced carrot meets thirty pieces at once. So many are cut in one frame, the rest in the next ones.
const CUTS_A_FRAME := 3

var phase := Phase.LOOK
var recipe: Dictionary = Recipes.find("borscht")
var guest := {"guest": "", "wish": "any"}
var step := 0
var pieces: Array[Piece] = []
var held: Piece
var in_pot: Array[Piece] = []
var in_bowl: Array[Piece] = []
## Whatever cooks beside the pieces: fried eggs, pancakes, noodles. Each has a kind and says how far it is done.
var eggs: Array[Node3D] = []
var cuts := 0

var camera := Camera3D.new()
var hands := Hands.new()
var ui: Interface
var lessons: Lessons
var sound := Sound.new()
var _orders := {}
var world := Node3D.new()
var soup: MeshInstance3D
var soup_paint: ShaderMaterial
var bowl: Node3D
## Oil in the pan, and the sauce that vegetables turn into.
var film: MeshInstance3D
var gravy: MeshInstance3D

## Boiling.
var fire := 0.6
var heat := 0.0
var foam := 0.0
var spills := 0
var stirred := 0.0
## What the sensor feels while the phone is held still.
var _pull := Vector3.ZERO
var spoon: AnimatableBody3D

var stove := Stove.new()

var _guide: Ribbon
var _guide_line := PackedVector3Array()
var _trace: Ribbon
var _greens: Node3D
var _steam: Array[ShaderMaterial] = []
var _puffs: Array[MeshInstance3D] = []
var _drops := PackedVector3Array()
var _next_drop := 0
var _finger := -1
var _last := Vector2.ZERO
var _started := {}
var _fresh := {}
## Cuts that the finger has finished and the knife has not: [piece, from, to].
var _waiting := []
var _made_now := 0
## The finger has met something that is too small to cut, or wants a slice that this knife cannot make.
var _too_small := false
var _too_thin := false
var _recount := false
## piece -> how far the knife is through it, how many crackles were heard, and whether its skin gave in.
var _bites := {}
## Height of the edge of the knife while it is in something, or -1.
var _edge := -1.0
var mess := Mess.new()
## Cutting for pleasure: no order, no pot, no stars.
var free := false
## How many plates the guest has asked for, and those that are ready.
var portions := 1
## What the cook has added to this plate on his own, see regulars.gd.
var spice := ""
var plates := []
## The dish goes to the counter and not into the hands of an ordinary guest.
var to_counter := false
## What this dish is made with: the knife, the produce, and whether the pot or pan is a heavy one. See progress.gd.
var knife := 1
var fresh := 0
var heavy := true
var _trail := PackedVector3Array()
var _camera_tween: Tween
var _sour := 0
var _pressed := Vector2.ZERO
var _tapped := false
var _flour: MeshInstance3D
var _waited := 0.0
## The strokes of the finger over the vegetable that is being cut, see moves.gd: the points of this one, when it began and when the last one ended.
var _strokes := []
var _stroke := PackedVector2Array()
var _stroke_from := 0.0
var _stroke_end := 0.0
var _clock := 0.0
## The guests cook and the cook looks on: the player's finger does nothing here.
var watching := false
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_random.randomize()
	add_child(camera)
	_see("room", 0.0)
	camera.make_current()
	add_child(hands)
	world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(world)
	mess.top = BOARD_TOP
	add_child(mess)
	_guide = Ribbon.new(Color(1.0, 0.98, 0.92, 0.85), 0.0)
	add_child(_guide)
	_trace = Ribbon.new(Color(1.0, 0.93, 0.70, 0.85))
	add_child(_trace)
	_fence_board()
	soup = _fill(Vector3(Kitchen.POT_AT.x, Kitchen.SOUP_LEVEL, Kitchen.POT_AT.z), Kitchen.POT_RADIUS)
	soup_paint = soup.material_override
	film = _fill(Vector3(Kitchen.POT_AT.x, Kitchen.PAN_FLOOR + 0.012, Kitchen.POT_AT.z), 1.13)
	film.material_override = Shapes.shaded(preload("res://game/shaders/oil.gdshader"), {"radius": 1.13})
	gravy = _fill(Vector3(Kitchen.POT_AT.x, Kitchen.PAN_FLOOR, Kitchen.POT_AT.z), 1.16)
	gravy.material_override.set_shader_parameter("sauce", 1.0)
	_flour = Shapes.blob(Vector2(3.3, 2.1), 1.0, 0.55)
	_flour.material_override.set_shader_parameter("tone", Color(0.93, 0.90, 0.85, 0.42))
	_flour.position = Vector3(0.05, BOARD_TOP + 0.006, 0.45)
	add_child(_flour)
	_make_steam()
	_make_spoon()
	stove.cooking = self
	add_child(stove)
	for i in 8:
		_drops.append(Vector3(0, 0, -1))
	add_child(sound)
	ui = Interface.new()
	ui.sound = sound
	add_child(ui)
	lessons = Lessons.new()
	lessons.cooking = self
	lessons.ui = ui
	ui.lessons = lessons
	ui.add_child(lessons)
	ui.into_pot.connect(send_to_pot)
	ui.leave_out.connect(leave_out)
	ui.done_boiling.connect(serve)
	ui.give.connect(praise)
	ui.add.connect(add_spice)
	ui.again.connect(restart)
	ui.chosen.connect(start)
	ui.play.connect(start_free)
	ui.fire_changed.connect(func(value: float) -> void: fire = value)
	restart()


## Clears the kitchen and asks what to cook. A carrot lies ready so that the board is not empty.
func restart() -> void:
	_clear()
	free = false
	portions = 1
	to_counter = false
	watching = false
	sound.music("evening")
	hands.dress({})
	recipe = Recipes.find("borscht")
	knife = Progress.knife()
	hands.take(knife)
	phase = Phase.LOOK
	hands.visible = true
	heavy = true
	_set_vessel()
	_see("room", 0.8)
	_freshen(1)
	get_parent().feast.visible = true
	soup_paint.set_shader_parameter("beet", _redness())
	_lay("carrot")
	# Higher than usual, so that the cards below do not hide the hand.
	hands.right_goal = Vector3(1.85, 1.05, 1.12)
	hands.right_turn = Vector3(0.10, 0.12, 0)
	_orders.clear()
	var made := Book.dishes().size()
	for i in Recipes.ALL.size():
		var id: String = Recipes.ALL[i].id
		_orders[id] = Guests.order(id, Progress.met(id), made + i)
	ui.ask(Recipes.ALL.map(func(one: Dictionary) -> Dictionary: return Recipes.find(one.id)), _orders)


## Starts a dish. The vegetable comes closer by itself: it is time to cut.
func start(id: String, grade := 0) -> void:
	if phase != Phase.LOOK:
		return
	fresh = grade if Progress.pay(grade) else 0
	_take(id, _orders[id])


## Nobody cooks: the scene is at the counter.
func leave_kitchen() -> void:
	if _camera_tween:
		_camera_tween.kill()
	phase = Phase.AWAY
	ui.leave()


## An order from the counter: the same dish on several plates. Ends with the signal `plated`.
func start_order(id: String, from: Dictionary, count: int) -> void:
	_see("room", 0.0)
	portions = count
	to_counter = true
	fresh = 0
	plates.clear()
	ui.visible = true
	_take(id, from)


## The guests cook for the cook: the player looks on, see feast.gd. Ends with the signal `plated` too.
func start_feast() -> void:
	_see("room", 0.0)
	portions = 1
	to_counter = true
	watching = true
	fresh = 2
	plates.clear()
	_clear()
	_take("feast", {"guest": "", "wish": "any", "slip": ""})
	ui.visible = false


func _take(id: String, from: Dictionary) -> void:
	recipe = Recipes.find(id)
	if from.has("on"):
		recipe.dish = from.on
	heavy = Progress.heavy(recipe.ware)
	_set_vessel()
	_freshen(fresh)
	if recipe.order[0] != "carrot" or pieces.is_empty():
		_clear()
		_lay(recipe.order[0])
	guest = from
	get_parent().feast.visible = false
	soup_paint.set_shader_parameter("beet", 0.0)
	sound.music("kitchen", 0.6)
	sound.play(Sound.ORDER, -4.0)
	ui.start(recipe, guest, portions)
	_begin_cutting()


## Cutting for pleasure. Every call puts a new whole vegetable on a clean board.
func start_free(kind: String) -> void:
	if phase != Phase.LOOK and not free:
		return
	_clear()
	_lay(kind)
	sound.play(Sound.THUD, -6.0)
	if not free:
		free = true
		sound.music("kitchen", 0.6)
		ui.start_free(Produce.KINDS.filter(func(one: String) -> bool: return not one in Produce.MADE))
		phase = Phase.CUT
		_see("board", 1.1)
	ui.free_board(kind, 1, 0.0)
	_suggest()


func _freshen(grade: int) -> void:
	for kind in Produce.KINDS:
		Produce.freshen(kind, grade)


func _set_vessel() -> void:
	get_parent().use(recipe, heavy)
	var ware: String = recipe.ware
	soup.visible = ware == "pot" or ware == "kazan"
	soup_paint.set_shader_parameter("fat", 1.0 if ware == "kazan" else 0.0)
	soup_paint.set_shader_parameter("soy", float(recipe.soy))
	film.visible = ware == "pan"
	gravy.visible = false
	_flour.visible = recipe.order[0] == "dough"
	for i in _puffs.size():
		_puffs[i].visible = recipe.heat
		_puffs[i].position.y = _level() + 1.05


func _clear() -> void:
	for piece in pieces + in_pot + in_bowl:
		piece.queue_free()
	pieces.clear()
	in_pot.clear()
	in_bowl.clear()
	for egg in eggs:
		egg.queue_free()
	eggs.clear()
	stove.clear()
	held = null
	_greens = null
	_bites.clear()
	_waiting.clear()
	mess.wipe()
	if bowl:
		bowl.queue_free()
		bowl = null
	step = 0
	cuts = 0
	heat = 0.0
	foam = 0.0
	spills = 0
	stirred = 0.0
	_sour = 0
	for kind in Produce.KINDS:
		for paint in Produce.paints(kind):
			paint.set_shader_parameter("cooked", 0.0)


func _begin_cutting() -> void:
	phase = Phase.CUT
	_see("watch" if watching else "board", 1.1)
	var kind: String = recipe.order[step]
	ui.show_cutting(step, cuts == 0, Taste.advice(recipe, kind, Interface.NAMES[kind]))
	_suggest()


## Puts a whole vegetable on the board, under the left hand.
func _lay(kind: String) -> void:
	var length: float = Produce.LENGTH[kind]
	var left := -1.22 if length > 2.0 else 0.05 - length / 2.0
	var place := Transform3D(Basis.IDENTITY, Vector3(left, BOARD_TOP + Produce.widest(kind) - 0.005, 0.42))
	held = _piece(kind, Produce.whole(kind), place, true)
	_strokes.clear()
	_stroke_end = _clock
	if kind == "carrot" or kind == "strawberry":
		_greens = Kitchen.greens(4) if kind == "carrot" else Kitchen.crown()
		_greens.position = -held.centre
		held.add_child(_greens)
	_suggest()
	_rest_knife()


func _piece(kind: String, solid: Solid, place: Transform3D, is_held := false) -> Piece:
	var piece := Piece.new()
	piece.shape(kind, solid, place)
	piece.held = is_held
	piece.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	piece.freeze = is_held
	world.add_child(piece)
	piece.reset_physics_interpolation()
	pieces.append(piece)
	return piece


# --- Camera -------------------------------------------------------------------------------------

func _see(view: String, seconds: float) -> void:
	var to: Array = VIEWS[view]
	var target := Transform3D(Basis.IDENTITY, to[0]).looking_at(to[1])
	if _camera_tween:
		_camera_tween.kill()
	if seconds <= 0.0:
		camera.transform = target
		camera.fov = to[2]
		return
	_camera_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "position", target.origin, seconds)
	_camera_tween.tween_property(camera, "quaternion", target.basis.get_rotation_quaternion(), seconds)
	_camera_tween.tween_property(camera, "fov", to[2], seconds)


## The point under the finger at the given height.
func _under(finger: Vector2, height: float) -> Vector3:
	var from := camera.project_ray_origin(finger)
	var way := camera.project_ray_normal(finger)
	return from + way * ((height - from.y) / minf(way.y, -0.01))


# --- Finger -------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if watching:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger < 0:
			_finger = event.index
			_last = event.position
			_touch(event.position)
		elif not event.pressed and event.index == _finger:
			_finger = -1
			_lift(event.position)
	elif event is InputEventScreenDrag and event.index == _finger:
		_drag(event.position)
		_last = event.position


func _touch(at: Vector2) -> void:
	match phase:
		Phase.CUT:
			_started.clear()
			_bites.clear()
			_fresh.clear()
			_trail.clear()
			_too_small = false
			_too_thin = false
			_scan(at, at)
			_aim(at, Vector3.ZERO)
			_stroke.clear()
			_stroke_from = _clock
			_note_stroke(at)
		Phase.BOIL:
			_pressed = at
			if recipe.adds == "batter":
				stove.touch(at)
				return
			_tapped = recipe.eggs or recipe.adds != "" and stove.added < stove.most()
			if not _tapped:
				_stir(at, at)
		Phase.SERVE:
			_garnish(at)


func _drag(at: Vector2) -> void:
	match phase:
		Phase.CUT:
			_scan(_last, at)
			_note_stroke(at)
			_aim(at, _under(at, BOARD_TOP + 0.3) - _under(_last, BOARD_TOP + 0.3))
		Phase.BOIL:
			if recipe.adds == "batter":
				stove.drag(at)
				return
			# With eggs a touch breaks one, and only a longer way of the finger stirs.
			if _tapped and at.distance_to(_pressed) > 26.0:
				_tapped = false
			if not _tapped:
				_stir(_last, at)


func _lift(at: Vector2) -> void:
	if phase == Phase.CUT:
		if _stroke.size() > 1 and _stroke[0].distance_to(_stroke[-1]) > 0.15:
			_strokes.append(Moves.stroke(_stroke_from - _stroke_end, _clock - _stroke_from, _stroke))
			_stroke_end = _clock
		# The finger stopped inside: the knife goes through anyway, along the line that was drawn.
		for piece: Piece in _started.keys():
			if is_instance_valid(piece) and pieces.has(piece):
				var to := _under(at, piece.global_position.y)
				if to.distance_to(_started[piece]) > 0.16:
					_slice(piece, _started[piece], to)
				if is_instance_valid(piece) and not piece.is_queued_for_deletion():
					piece.shut()
		if _too_small and _fresh.is_empty():
			ui.say("Этот кусочек уже мелкий", 1.6)
		elif _too_thin and _fresh.is_empty():
			ui.say(["Простой нож тоньше не режет", "Тоньше этот нож не режет", "Тоньше уже некуда"][knife], 2.2)
		_started.clear()
		_bites.clear()
		_edge = -1.0
		hands.busy = false
		_trail.clear()
		_trace.through(_trail, 0.02)
		_suggest()
		_rest_knife()
	elif phase == Phase.BOIL and _tapped:
		_tapped = false
		if recipe.adds != "":
			stove.tap(at)
		else:
			_break_egg(at)
	elif phase == Phase.BOIL and recipe.adds == "batter":
		stove.lift()


func _note_stroke(at: Vector2) -> void:
	var spot := _under(at, HAND_OVER)
	if _stroke.is_empty() or _stroke[-1].distance_to(Vector2(spot.x, spot.z)) > 0.03:
		_stroke.append(Vector2(spot.x, spot.z))


## Somebody else's hand goes the same ways over the board. The cuts are as real as any.
func repeat(strokes: Array) -> void:
	for one in Moves.timed(strokes):
		await get_tree().create_timer(maxf(one[0], 0.02)).timeout
		var way: PackedVector2Array = one[2]
		var at := func(t: float) -> Vector2:
			var i := clampf(t, 0.0, 1.0) * (way.size() - 1)
			var spot := way[int(i)].lerp(way[mini(int(i) + 1, way.size() - 1)], fmod(i, 1.0))
			return camera.unproject_position(Vector3(spot.x, HAND_OVER, spot.y))
		if phase != Phase.CUT:
			return
		_last = at.call(0.0)
		_touch(_last)
		var gone := 0.0
		while gone < one[1]:
			await get_tree().process_frame
			gone += get_process_delta_time()
			var now: Vector2 = at.call(gone / one[1])
			_drag(now)
			_last = now
		_lift(_last)


## Follows the finger in small steps, so that a quick swipe does not jump over a piece.
func _scan(from: Vector2, to: Vector2) -> void:
	var outlines := {}
	for piece in pieces:
		if not _fresh.has(piece):
			outlines[piece] = piece.footprint()
	var steps := maxi(1, int(from.distance_to(to) / 5.0))
	for i in range(1, steps + 1):
		var at := from.lerp(to, float(i) / steps)
		for piece: Piece in outlines.keys():
			var spot := _under(at, piece.global_position.y)
			var inside := Geometry2D.is_point_in_polygon(Vector2(spot.x, spot.z), outlines[piece])
			if inside and piece.volume < SMALL:
				_too_small = true
				outlines.erase(piece)
			elif inside and not _started.has(piece):
				_started[piece] = spot
				if piece == held:
					_pull_hand_back(spot.x)
			elif not inside and _started.has(piece):
				var start: Vector3 = _started[piece]
				_started.erase(piece)
				if _went_through(outlines[piece], start, spot) and _slice(piece, start, spot):
					outlines.erase(piece)
				else:
					piece.shut()
				_bites.erase(piece)
	_edge = -1.0
	for piece: Piece in _started:
		if outlines.has(piece):
			_bite(piece, _started[piece], _under(to, piece.global_position.y), outlines[piece])
	hands.busy = _edge >= 0.0
	_trail.append(_under(to, BOARD_TOP + 0.42))
	if _trail.size() > 26:
		_trail.remove_at(0)
	_trace.through(_trail, 0.022)


## The knife is inside: it sinks as far as the finger has come across, and the food answers.
func _bite(piece: Piece, start: Vector3, spot: Vector3, outline: PackedVector2Array) -> void:
	var from := Vector2(start.x, start.z)
	var line := Vector2(spot.x, spot.z) - from
	if line.length() < 0.03:
		return
	var way := line.normalized()
	var across := 0.0
	for i in outline.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(from + way * 0.02, from + way * 4.0, outline[i], outline[(i + 1) % outline.size()])
		if hit != null:
			across = maxf(across, from.distance_to(hit))
	var feel := Feel.of(piece.kind, knife)
	if not _bites.has(piece):
		_bites[piece] = [0.0, 0, false]
	var bite: Array = _bites[piece]
	bite[0] = maxf(bite[0], clampf(line.length() / maxf(across, 0.05), 0.0, 1.0))
	if feel.tick > 0.0 and int(bite[0] / feel.tick) > bite[1]:
		bite[1] = int(bite[0] / feel.tick)
		sound.play(Sound.TICK, -9.0, feel.pitch)
		sound.buzz(6, feel.tick_buzz)
	var top := _top_of(piece, start.lerp(spot, 0.5))
	if feel.skin > 0.0 and bite[0] >= feel.skin and not bite[2]:
		bite[2] = true
		sound.play(Sound.POP, -4.0)
		sound.buzz(9, 0.6)
		mess.splash(feel, start, spot, top - BOARD_TOP, 0.4)
	var dent := Feel.dent(feel, bite[0])
	var edge := lerpf(top - dent, BOARD_TOP + 0.01, Feel.depth(feel, bite[0]))
	piece.open(Plane(Vector3(way.y, 0, -way.x), start), edge, dent)
	_edge = edge if _edge < 0.0 else minf(_edge, edge)


## Height of a piece where the knife goes in.
func _top_of(piece: Piece, spot: Vector3) -> float:
	if piece.held:
		return piece.place().origin.y + Produce.radius(piece.kind, spot.x - piece.place().origin.x)
	var top := BOARD_TOP
	for p in piece.transform * piece.corners:
		top = maxf(top, p.y)
	return top


## Brings the knife over the finger and turns it along the line that the finger draws.
func _aim(at: Vector2, way: Vector3) -> void:
	var top := BOARD_TOP + 0.35
	for piece: Piece in _started:
		if is_instance_valid(piece):
			top = maxf(top, BOARD_TOP + (Produce.widest(piece.kind) * 2.0 if piece.held else 0.5))
	var spot := _under(at, BOARD_TOP + 0.3)
	if way.length() > 0.004:
		if way.z < 0.0:
			way = -way
		var wanted := clampf(atan2(way.x, way.z), -1.15, 1.15)
		hands.right_turn.y = lerp_angle(hands.right_turn.y, wanted, 0.35)
	var back := Vector3(sin(hands.right_turn.y), 0, cos(hands.right_turn.y))
	hands.right_turn.x = 0.05
	hands.right_goal = spot + back * REACH
	hands.right_goal.y = top + 0.44
	if _edge >= 0.0:
		# The tip goes first, on the board the blade lies flat.
		hands.right_turn.x = 0.09 * clampf((_edge - BOARD_TOP) / 0.5, 0.0, 1.0)
		hands.right_goal.y = _edge + 0.014 - Hands.EDGE - REACH * sin(hands.right_turn.x)


## The knife waits on the right, so that it does not hide what has been cut.
func _rest_knife() -> void:
	hands.right_goal = Vector3(1.95, 1.05, 1.60)
	hands.right_turn = Vector3(0.10, 0.22, 0)


## Fingers are never under the knife: the left hand moves away in time.
func _pull_hand_back(x: float) -> void:
	if absf(hands.right_turn.y) > 0.75:
		# A cut from end to end: the hand lets go and waits beside the board.
		hands.left_goal = Vector3(-1.9, 0.7, 1.6)
	elif x - 0.72 < hands.left_goal.x:
		hands.left_goal = hands.resting(x - 0.72)


# --- Cutting ------------------------------------------------------------------------------------

## A real cut, and not a finger that has touched the edge: seven millimetres, or most of a thin slice.
func _went_through(outline: PackedVector2Array, start: Vector3, spot: Vector3) -> bool:
	var line := Vector2(spot.x - start.x, spot.z - start.z)
	var long := line.length()
	if long > 0.10 or long < 0.015:
		return long > 0.10
	var low := INF
	var high := -INF
	for p in outline:
		var reach := p.dot(line / long)
		low = minf(low, reach)
		high = maxf(high, reach)
	return long > (high - low) * 0.6


## Cuts now, or soon if this frame has cut enough already.
func _slice(piece: Piece, from: Vector3, to: Vector3) -> bool:
	if _made_now >= CUTS_A_FRAME:
		_waiting.append([piece, from, to])
		_fresh[piece] = true
		return true
	_made_now += 1
	return cut(piece, from, to)


func _cut_next() -> void:
	var next: Array = _waiting.pop_front()
	if is_instance_valid(next[0]) and pieces.has(next[0]) and not cut(next[0], next[1], next[2]):
		next[0].shut()


## Cuts one piece along the line that the finger drew from `from` to `to`. The knife stands upright.
func cut(piece: Piece, from: Vector3, to: Vector3) -> bool:
	if pieces.size() >= MOST_PIECES:
		ui.say("Доска полная! Возьми новый овощ" if free else "Хватит! Мельче уже не нужно", 2.5)
		return false
	var way := to - from
	way.y = 0.0
	var side := way.cross(Vector3.UP).normalized()
	if side.x < 0.0:
		side = -side
	var plane := Plane(side, from)
	var high := -INF
	var low := INF
	for p in piece.transform * piece.corners:
		var off := plane.distance_to(p)
		high = maxf(high, off)
		low = minf(low, off)
	# Not a word when the knife has only gone past.
	if minf(high, -low) < Feel.THIN[knife]:
		_too_thin = _too_thin or minf(high, -low) > 0.012
		return false
	var place := piece.place()
	var parts: Array = piece.solid.split(place.affine_inverse() * Plane(side, from))
	if parts[0].is_empty() or parts[1].is_empty() or minf(parts[0].volume(), parts[1].volume()) < 0.0007:
		return false
	var was_held := piece.held
	var feel := Feel.of(piece.kind, knife)
	var height := _top_of(piece, from.lerp(to, 0.5)) - BOARD_TOP
	pieces.erase(piece)
	_fresh[piece] = true
	var made: Array[Piece] = []
	for i in 2:
		var stays := was_held and i == (0 if (place.affine_inverse() * Plane(side, from)).distance_to(Vector3(0.02, 0, 0)) > 0.0 else 1)
		var part := _piece(piece.kind, parts[i], place, stays)
		_fresh[part] = true
		made.append(part)
		var out := side * (1.0 if i == 0 else -1.0)
		if stays:
			held = part
			if _greens:
				_greens.reparent(part, true)
		else:
			part.global_position += out * 0.012
			part.linear_velocity = out * (feel.push if was_held else 0.30) + piece.linear_velocity
			part.angular_velocity = Vector3.UP.cross(out) * (feel.spin if was_held else 0.8)
		if feel.voice == "soft":
			part.tremble()
	piece.queue_free()
	cuts += 1
	_knock(from.lerp(to, 0.5))
	# A thin tip snaps lighter than the thick end.
	var much := clampf(from.distance_to(to) / Produce.widest(piece.kind) / 2.0, 0.35, 1.0)
	sound.play(Sound.KNIFE[feel.voice], -3.0 + linear_to_db(lerpf(0.6, 1.0, much)), feel.pitch * lerpf(1.18, 1.0, much))
	sound.buzz(feel.buzz[0], feel.buzz[1] * lerpf(0.6, 1.0, much))
	mess.splash(feel, from, to, height, much)
	mess.stain(feel, from.lerp(to, 0.5), lerpf(0.6, 1.0, much))
	if free:
		_recount = true
	else:
		ui.cut_done(pieces.size())
	cut_made.emit()
	return true


## How many there are and how thin. Measuring takes its time, so only a few new ones are measured in a frame.
func _count_pieces() -> void:
	var thinnest := INF
	var measured := 0
	for one in pieces:
		if not one.known():
			measured += 1
			if measured > 6:
				return
		thinnest = minf(thinnest, one.thick())
	_recount = false
	if free and pieces.size():
		ui.free_board(pieces[0].kind, pieces.size(), thinnest)


## The knife goes down to the board and comes back.
func _knock(at: Vector3) -> void:
	var back := Vector3(sin(hands.right_turn.y), 0, cos(hands.right_turn.y))
	hands.right_goal = Vector3(at.x, hands.right_goal.y, at.z) + back * REACH
	var tween := create_tween()
	tween.tween_property(hands, "chop", 1.0, 0.05)
	tween.tween_property(hands, "chop", 0.0, 0.22).set_ease(Tween.EASE_IN_OUT).set_delay(0.05)


## Draws the thin line where an even slice would come off, and lets the left hand hold the rest.
func _suggest() -> void:
	_guide.visible = false
	if held == null or not is_instance_valid(held):
		return
	var kind := held.kind
	var ends := _reach(held)
	var length: float = Produce.LENGTH[kind]
	var start := held.place().origin.x
	var x := ends.y - (0.34 if length > 2.0 else length / 5.0)
	var hold := clampf(x - 0.74, start - 0.42, 0.4)
	hands.hold(kind, held.place().origin)
	hands.left_goal = hands.resting(hold)
	if phase != Phase.CUT or x < ends.x + 0.12:
		return
	var line := PackedVector3Array()
	var origin := held.place().origin
	var r := Produce.depth(kind, x - start)
	for i in 33:
		var z := lerpf(-r - 0.30, r + 0.30, i / 32.0)
		var y := BOARD_TOP + 0.012
		if absf(z) < r:
			y = maxf(y, origin.y + Produce.top(kind, x - start, z) + 0.012)
		line.append(Vector3(x, y, origin.z + z))
	_guide.through(line, 0.034)
	# Whoever only looks on needs no line.
	_guide.visible = not watching
	_guide_line = line


## Where the thin line lies now, from the cook's side to the far one. Nothing when there is none.
func _guide_points() -> PackedVector3Array:
	if not _guide.visible:
		return PackedVector3Array()
	var line := _guide_line.duplicate()
	line.reverse()
	return line


## Left and right end of a piece in the world.
func _reach(piece: Piece) -> Vector2:
	var ends := Vector2(INF, -INF)
	for p in piece.transform * piece.corners:
		ends.x = minf(ends.x, p.x)
		ends.y = maxf(ends.y, p.x)
	return ends


# --- Into the pot -------------------------------------------------------------------------------

func send_to_pot() -> void:
	if phase != Phase.CUT or free or pieces.is_empty():
		return
	while _waiting.size():
		_cut_next()
	phase = Phase.DROP
	if not watching:
		Moves.keep(recipe.order[step], _strokes)
	_guide.visible = false
	mess.sweep()
	ui.show_dropping()
	if _greens:
		_greens.queue_free()
		_greens = null
	held = null
	hands.hold("")
	hands.left_goal = Vector3(-1.9, 0.7, 1.6)
	hands.right_goal = Vector3(2.7, 1.1, 1.9)
	var home := _home(recipe.order[step])
	_see(home[1].view, 1.0)
	var going := pieces.duplicate()
	pieces.clear()
	going.sort_custom(func(a: Piece, b: Piece) -> bool: return a.position.x > b.position.x)
	var wait := 0.25
	for piece: Piece in going:
		_throw(piece, wait, home[0], 0.8 if home[1] != ASIDE else 0.45, in_pot)
		wait += minf(0.11, 1.6 / going.size())
	await get_tree().create_timer(wait + 2.3).timeout
	if phase != Phase.DROP:
		return
	_next_step()


func _next_step() -> void:
	step += 1
	if step < recipe.order.size():
		_lay(recipe.order[step])
		_begin_cutting()
	else:
		_begin_boiling()


## This vegetable stays out of the dish. Nobody says when that is wise: the guest did, once.
func leave_out() -> void:
	if phase != Phase.CUT or free or not to_counter:
		return
	for piece in pieces:
		piece.queue_free()
	pieces.clear()
	_bites.clear()
	_waiting.clear()
	held = null
	_greens = null
	_guide.visible = false
	mess.sweep()
	ui.left_out(step)
	_next_step()


func _ware() -> Dictionary:
	return WARES[recipe.ware]


## Where the pieces of this vegetable go: into the pot, or aside until the dish is served. [middle of the surface, what it is like there]
func _home(kind: String) -> Array:
	if kind in recipe.aside:
		return [ASIDE_AT, ASIDE]
	return [Vector3(Kitchen.POT_AT.x, _level(), Kitchen.POT_AT.z), _ware()]


## Laid on top of the finished dish, for the eye too.
func aside_top(piece: Piece) -> bool:
	return piece.kind in recipe.aside


## Whether this piece is in the pot and not in the bowl beside the board.
func _cooks(piece: Piece) -> bool:
	return not piece.kind in recipe.aside


## How high the pieces lie in what stands on the stove.
func _level() -> float:
	return _ware().level


## How high they lie on the served dish, over the board.
func _serving_level() -> float:
	if recipe.dish == "stack":
		return DISHES.stack.level + eggs.size() * (Pancake.THICK + 0.004) * PLATED
	# Noodles carry what is laid on them.
	return BROTH_LEVEL + (0.035 if recipe.adds == "noodles" else 0.0) if recipe.broth else DISHES[recipe.dish].level


## One piece flies in an arc and falls into the soup.
func _throw(piece: Piece, wait: float, to: Vector3, spread: float, into: Array[Piece]) -> void:
	piece.flying = true
	piece.freeze = true
	piece.collision_layer = 0
	piece.collision_mask = 0
	into.append(piece)
	var angle := _random.randf() * TAU
	var out := sqrt(_random.randf()) * spread
	if aside_top(piece) and into == in_bowl:
		# What is laid on top is spread round the dish, each kind in its own place.
		var kinds: Array = recipe.aside
		angle = -0.9 + kinds.find(piece.kind) * TAU / kinds.size() + _random.randf_range(-0.75, 0.75)
		out = _random.randf_range(0.30, 1.0) * spread
	var goal := to + Vector3(cos(angle) * out, 0.42, sin(angle) * out)
	var from := piece.position
	var turn := piece.quaternion
	var spin := Vector3(_random.randf_range(-1, 1), _random.randf_range(-1, 1), _random.randf_range(-1, 1)).normalized()
	var lying := turn
	if aside_top(piece) and into == in_bowl and piece.face() != Vector3.ZERO:
		# With its cut side up: that is what one cut it for.
		lying = Quaternion(Vector3.UP, _random.randf() * TAU) * Quaternion(piece.face(), Vector3(_random.randf_range(-0.15, 0.15), 1, _random.randf_range(0.0, 0.25)).normalized())
	var was := piece.size
	var size: float = POT_SIZE if into == in_pot else recipe.get("size", BOWL_SIZE)
	if piece.kind == "omelet":
		size *= 1.2
	var aside := into == in_pot and not _cooks(piece)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(wait)
	tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(piece):
			return
		var at := from.lerp(goal, t)
		at.y += sin(t * PI) * 1.05
		piece.transform = Transform3D(Basis(turn * Quaternion(spin, t * 3.5) if lying == turn else turn.slerp(lying, smoothstep(0.0, 0.8, t))), at)
		piece.body.scale = Vector3.ONE * lerpf(was, size, t)
		piece.body.position = -piece.centre * lerpf(was, size, t), 0.0, 1.0, 0.62)
	tween.tween_callback(func() -> void:
		if not is_instance_valid(piece):
			return
		piece.shrink(size)
		piece.flying = false
		piece.soup_level = to.y
		var place: Dictionary = DISHES[recipe.dish] if into == in_bowl else ASIDE if aside else _ware()
		if aside:
			# It is good as it is.
			piece.done = 1.0
		piece.vessel = Vector3(to.x, to.z, place.radius)
		piece.firm = place.firm or into == in_bowl and recipe.adds == "noodles"
		piece.basin = place.basin
		if into == in_bowl and piece.basin != Vector3.ZERO:
			piece.basin += Vector3(BOARD_TOP, 0, BOARD_TOP)
		piece.collision_layer = 1
		piece.collision_mask = 1
		piece.linear_damp = 1.4
		piece.angular_damp = 3.0
		piece.freeze = false
		piece.linear_velocity = Vector3(0, -2.2, 0)
		piece.angular_velocity = spin * (2.0 if lying == turn else 0.2))
	tween.tween_interval(0.10)
	if not aside and (recipe.broth or recipe.ware == "kazan" and into == in_pot):
		tween.tween_callback(_splash.bind(goal, to))
	else:
		tween.tween_callback(func() -> void: sound.play(Sound.THUD, -8.0))


func _splash(at: Vector3, middle: Vector3) -> void:
	sound.play(Sound.PLOP, -8.0)
	if middle.y == Kitchen.SOUP_LEVEL:
		_drops[_next_drop] = Vector3(at.x - middle.x, at.z - middle.z, 0.0)
		_next_drop = (_next_drop + 1) % 8
	var burst := CPUParticles3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.022
	bead.height = 0.044
	bead.radial_segments = 8
	bead.rings = 4
	burst.mesh = bead
	burst.material_override = Shapes.paint(_broth(), 0.1)
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 7
	burst.lifetime = 0.45
	burst.direction = Vector3.UP
	burst.spread = 38.0
	burst.initial_velocity_min = 1.0
	burst.initial_velocity_max = 2.0
	burst.gravity = Vector3(0, -9.0, 0)
	burst.scale_amount_min = 0.5
	add_child(burst)
	burst.position = Vector3(at.x, middle.y, at.z)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


func _broth() -> Color:
	if recipe.ware == "kazan":
		return Color("e0a02a")
	if recipe.soy:
		return Color("a8692a")
	return Color("d8842a").lerp(Color("a3152a"), _redness())


## The broth takes its colour from the beet that is really in it.
func _redness() -> float:
	if get_parent().feast.visible:
		return 0.62
	var amount := 0.0
	for piece in in_pot + in_bowl:
		if piece.kind == "beet" and not piece.flying:
			amount += piece.volume
	return clampf(amount / 0.55, 0.0, 1.0)


# --- Boiling ------------------------------------------------------------------------------------

func _begin_boiling() -> void:
	phase = Phase.BOIL
	_see(_ware().view, 0.6)
	hands.visible = false
	if recipe.adds != "":
		stove.begin()
	ui.show_cooking(recipe, fire)


func _process(delta: float) -> void:
	_clock += delta
	_made_now = 0
	while _waiting.size() and _made_now < CUTS_A_FRAME:
		_made_now += 1
		_cut_next()
		if _waiting.is_empty() and _finger < 0:
			_suggest()
	if _recount and _made_now == 0:
		_count_pieces()
	for i in 8:
		if _drops[i].z >= 0.0:
			_drops[i].z += delta
			if _drops[i].z > 3.0:
				_drops[i].z = -1.0
	soup_paint.set_shader_parameter("drops", _drops)
	soup_paint.set_shader_parameter("beet", move_toward(_shown("beet"), _redness(), delta * 0.35))
	var burning := 0.0 if not recipe.heat else fire if phase == Phase.BOIL else (0.45 if phase < Phase.SERVE else 0.0)
	heat = move_toward(heat, burning, delta * (0.16 if heavy else 0.24))
	if sound.rock_on:
		rock(Input.get_accelerometer(), delta)
	if phase == Phase.BOIL and recipe.heat:
		_boil(delta)
	soup_paint.set_shader_parameter("boil", smoothstep(0.35, 0.9, heat))
	soup_paint.set_shader_parameter("foam", foam)
	var bubbling := smoothstep(0.35, 0.9, heat)
	var frying: bool = recipe.ware == "kazan" or recipe.ware == "pan"
	film.material_override.set_shader_parameter("boil", bubbling)
	gravy.material_override.set_shader_parameter("boil", bubbling)
	sound.stove(burning, 0.0 if frying else bubbling, bubbling * minf(in_pot.size() / 6.0, 1.0) if frying and phase < Phase.SERVE else 0.0)
	for gas in get_parent().flames:
		gas.set_shader_parameter("power", burning)
	for steam in _steam:
		steam.set_shader_parameter("strength", 0.35 + heat)


func _shown(what: String) -> float:
	var value: Variant = soup_paint.get_shader_parameter(what)
	return 0.0 if value == null else value


func _boil(delta: float) -> void:
	# A strong fire raises foam; stirring lets it sink.
	stirred = move_toward(stirred, 0.0, delta * 0.5)
	var rise := 0.11 if heavy else 0.20
	foam = clampf(foam + delta * (rise * smoothstep(0.62, 1.0, heat) - 0.10 * (1.0 - smoothstep(0.5, 0.7, heat)) - stirred * 0.30), 0.0, 1.0)
	if not recipe.foam:
		foam = 0.0
	if foam >= 1.0:
		spills += 1
		foam = 0.35
		heat *= 0.6
		ui.say("Ой, убежало! Убавь огонь и помешай", 4.0)
		sound.play(Sound.SPILL)
		sound.buzz(120)
	# Cooking is slow, ten looks a second are plenty.
	_waited += delta
	if _waited < 0.1:
		return
	for piece in in_pot:
		if _cooks(piece):
			piece.cook(_waited * Taste.speed(heat, piece.thick(), piece.kind) * _patience(piece.done))
	for egg in eggs:
		egg.cook(_waited * Taste.speed(heat, 0.34, egg.kind) * _patience(egg.done))
		if egg.kind != "egg":
			continue
		# Pieces make room for it.
		for piece in in_pot:
			var away := Vector3(piece.position.x - egg.position.x, 0, piece.position.z - egg.position.z)
			if away.length() < 0.36 and not piece.flying:
				piece.apply_central_impulse(away.normalized() * piece.mass * 0.35)
	if recipe.sauce or recipe.juicy:
		_thicken()
	_waited = 0.0
	for kind in recipe.order:
		if kind in recipe.aside:
			continue
		var sum := 0.0
		var count := 0
		for piece in in_pot:
			if piece.kind == kind:
				sum += piece.done
				count += 1
		if count:
			for paint in Produce.paints(kind):
				paint.set_shader_parameter("cooked", clampf(sum / count, 0.0, 1.0))
	ui.show_pot(in_pot.filter(_cooks) + eggs, foam)


## In a heavy pot or pan what is ready waits for the rest.
func _patience(done: float) -> float:
	return 0.55 if heavy and done > 1.0 else 1.0


func _juice() -> float:
	var juice := 0.0
	for piece in in_pot + in_bowl:
		if piece.kind == "tomato":
			juice += piece.volume * clampf(piece.done, 0.0, 1.2)
	return clampf(juice / 0.5, 0.0, 1.0)


## Tomatoes give their juice as they cook: that is where the sauce comes from.
func _thicken() -> void:
	var much := _juice()
	gravy.visible = much > 0.02
	gravy.position.y = Kitchen.PAN_FLOOR + 0.02 + much * (0.12 if recipe.sauce else 0.045)
	var wide := 0.80 + 0.20 * sqrt(much)
	gravy.scale = Vector3(wide, 1, wide)


## An egg falls where the finger touched, but never on another egg.
func _break_egg(at: Vector2) -> void:
	if eggs.size() >= MOST_EGGS:
		return
	var level := Kitchen.PAN_FLOOR
	var spot := _under(at, level + 0.05) - Vector3(Kitchen.POT_AT.x, 0, Kitchen.POT_AT.z)
	if Vector2(spot.x, spot.z).length() > 1.25:
		return
	var flat := Vector2(spot.x, spot.z).limit_length(0.62)
	for i in 12:
		for egg in eggs:
			var other := Vector2(egg.position.x - Kitchen.POT_AT.x, egg.position.z - Kitchen.POT_AT.z)
			var gap := flat - other
			if gap.length() < 0.84:
				flat = other + (gap.normalized() if gap.length() > 0.01 else Vector2.RIGHT) * 0.84
		flat = flat.limit_length(0.62)
	var egg := Egg.new(_random)
	egg.position = Vector3(Kitchen.POT_AT.x + flat.x, level + 0.03 + eggs.size() * 0.004, Kitchen.POT_AT.z + flat.y)
	egg.scale = Vector3(0.2, 1.6, 0.2)
	add_child(egg)
	eggs.append(egg)
	create_tween().tween_property(egg, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound.play(Sound.EGG, -3.0)
	sound.buzz(15)
	ui.egg_broken(eggs.size(), MOST_EGGS)


func _make_spoon() -> void:
	spoon = AnimatableBody3D.new()
	spoon.sync_to_physics = false
	var wood := Shapes.shaded(preload("res://game/shaders/wood.gdshader"), {"light_tone": Color("d9a566"), "dark_tone": Color("a96c38")})
	var line: Array[Vector3] = [Vector3(0, 0.0, 0), Vector3(0.10, 0.7, 0.18), Vector3(0.28, 1.6, 0.55), Vector3(0.55, 2.7, 1.1)]
	spoon.add_child(Shapes.rope(line, 0.055, wood, 0.07))
	spoon.add_child(Shapes.ball(0.17, wood, Vector3(1.0, 1.2, 0.45)))
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.17
	shape.shape = ball
	spoon.add_child(shape)
	spoon.visible = false
	spoon.position = Vector3(6, 3, 0)
	add_child(spoon)


## The spoon follows the finger, pushes real pieces and drags the soup round with it.
func _stir(from: Vector2, to: Vector2) -> void:
	var middle := Vector3(Kitchen.POT_AT.x, _level(), Kitchen.POT_AT.z)
	var at := _under(to, _level()) - middle
	var before := _under(from, _level()) - middle
	at.y = 0.0
	at = at.limit_length(Kitchen.POT_RADIUS - 0.22)
	spoon.visible = true
	spoon.position = middle + at + Vector3(0, 0.16 if _ware().firm else -0.06, 0)
	var way := at - before
	way.y = 0.0
	way = way.limit_length(0.25)
	if way.length() < 0.002:
		return
	stirred = minf(stirred + way.length() * 0.35, 1.0)
	if recipe.adds == "beaten":
		stove.tear(middle + before, middle + at)
	for egg in eggs:
		if egg.kind == "noodles":
			egg.rotate_y((at.z * way.x - at.x * way.z) * 0.5)
	for piece in in_pot:
		if piece.freeze or not _cooks(piece):
			continue
		var near := 1.0 - clampf((piece.position - spoon.position).length() / 0.9, 0.0, 1.0)
		piece.apply_central_impulse(way * piece.mass * (1.2 + near * 5.0))
	if _random.randf() < way.length() * 2.0:
		_drops[_next_drop] = Vector3(at.x, at.z, 0.0)
		_next_drop = (_next_drop + 1) % 8


## Rocking the phone stirs as well: the pot goes with the hands, and what swims in it stays behind.
## The sensor is read as a share of the earth's own pull, so its units do not matter, and a hand that only trembles does nothing.
func rock(sensed: Vector3, delta: float) -> void:
	if sensed == Vector3.ZERO:
		return
	if _pull == Vector3.ZERO:
		_pull = sensed
	_pull = _pull.lerp(sensed, 1.0 - exp(-delta * 2.0))
	if phase != Phase.BOIL or _finger >= 0 or watching:
		return
	# Up the screen is away from the cook, and so is into the screen.
	var push := (sensed - _pull) / maxf(_pull.length(), 0.001)
	var way := Vector3(-push.x, 0, push.y - push.z)
	var much := way.length()
	if much < ROCK_FROM:
		return
	if recipe.adds == "batter":
		if much > Stove.TOSS:
			stove.toss()
		return
	way *= minf(much - ROCK_FROM, 0.8) / much
	stirred = minf(stirred + way.length() * delta * 4.0, 1.0)
	for piece in in_pot:
		if piece.freeze or not _cooks(piece):
			continue
		# To and fro alone would bring everything back where it was, so it goes round a little too.
		var out := piece.position - Vector3(Kitchen.POT_AT.x, piece.position.y, Kitchen.POT_AT.z)
		piece.apply_central_impulse((way * 34.0 + Vector3(-out.z, 0, out.x) * way.length() * 16.0) * piece.mass * delta)
	if _random.randf() < way.length() * delta * 14.0:
		_drops[_next_drop] = Vector3(-signf(way.x) * 0.9, _random.randf_range(-0.6, 0.6), 0.0)
		_next_drop = (_next_drop + 1) % 8


## Whether this device can feel it is rocked, and may.
func rocks() -> bool:
	return sound.rock_on and Input.get_accelerometer() != Vector3.ZERO


# --- Serving ------------------------------------------------------------------------------------

func serve() -> void:
	if phase != Phase.BOIL:
		return
	phase = Phase.SERVE
	mess.wipe()
	spoon.visible = false
	spoon.position = Vector3(6, 3, 0)
	_see("bowl", 1.1)
	_dish_up()


## One plate. What is left in the pot waits for the next one.
func _dish_up() -> void:
	_sour = 0
	spice = ""
	_make_dish()
	ui.show_serving(recipe, plates.size())
	# A ladle's worth: a fair mix of everything that was cut.
	var pool := in_pot.duplicate()
	pool.shuffle()
	pool.sort_custom(func(a: Piece, b: Piece) -> bool: return a.position.y > b.position.y)
	pool = pool.slice(0, ceili(pool.size() / float(portions - plates.size())))
	var room: float = {"bowl": 0.34 if recipe.broth else 0.62, "plate": 0.5, "nest": 0.30, "rice": 0.36, "stack": 0.17}[recipe.dish]
	if recipe.has("size"):
		room = 1.0
	var wait := 0.7
	_move_eggs()
	for piece: Piece in pool:
		var size := piece.volume * pow(recipe.get("size", BOWL_SIZE), 3)
		if size > room and in_bowl.size() > 0 or in_bowl.size() >= 34:
			continue
		room -= size
		in_pot.erase(piece)
		_throw(piece, wait, Vector3(0.45, BOARD_TOP + _serving_level(), 0.5), DISHES[recipe.dish].spread, in_bowl)
		wait += 0.07


## Fried eggs slide onto the plate in the order they lay in the pan, pancakes make a stack, noodles go into the broth.
func _move_eggs() -> void:
	if recipe.adds == "batter":
		# The widest at the bottom.
		eggs.sort_custom(func(a: Pancake, b: Pancake) -> bool: return a.radius > b.radius)
	for i in eggs.size():
		var egg := eggs[i]
		var from := egg.position
		if egg.kind != "egg":
			var goal := bowl.position + Vector3(0, BROTH_LEVEL - 0.135, 0)
			var size := PLATED
			if egg.kind == "pancake":
				egg.on_plate = true
				goal.y = bowl.position.y + 0.078 + (i * (Pancake.THICK + 0.004) + (Pancake.THICK if egg.turns % 2 else 0.0)) * PLATED
				goal += Vector3(_random.randf_range(-0.05, 0.05), 0, _random.randf_range(-0.05, 0.05))
			var was: float = egg.scale.x
			var fly := create_tween()
			fly.tween_interval(0.25 + i * 0.16)
			fly.tween_method(func(t: float) -> void:
				egg.position = from.lerp(goal, t) + Vector3(0, sin(t * PI) * 0.8, 0)
				egg.scale = Vector3.ONE * lerpf(was, size, t), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			continue
		var to := bowl.position + Vector3((from.x - Kitchen.POT_AT.x) * 0.82, 0.09 + i * 0.004, (from.z - Kitchen.POT_AT.z) * 0.82)
		var tween := create_tween()
		tween.tween_interval(0.5 + i * 0.15)
		tween.tween_method(func(t: float) -> void:
			egg.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.9, 0)
			egg.scale = Vector3.ONE * lerpf(1.0, 0.84, t), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _make_dish() -> void:
	bowl = Node3D.new()
	bowl.position = Vector3(0.45, BOARD_TOP, 0.5)
	add_child(bowl)
	bowl.add_child(Shapes.blob(Vector2(2.6, 2.6), 0.7, 0.35))
	bowl.get_child(0).position = Vector3(0.05, 0.004, 0.05)
	# Pale food is served on dark dishes, or it would get lost.
	var china := Shapes.paint(recipe.china, 0.12)
	var rim := Shapes.paint(recipe.rim, 0.2)
	bowl.set_meta("deep", recipe.dish in ["bowl", "rice"])
	if recipe.dish in ["bowl", "rice"]:
		var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.48, 0), Vector2(0.54, 0.06), Vector2(0.84, 0.24), Vector2(1.03, 0.58), Vector2(1.06, 0.62), Vector2(1.03, 0.645),
			Vector2(0.985, 0.60), Vector2(0.80, 0.27), Vector2(0.4, 0.10), Vector2(0, 0.09)]
		bowl.add_child(Shapes.lathe(Shapes.smooth(outline), china, 80))
		var line: Array[Vector2] = [Vector2(1.048, 0.632), Vector2(1.035, 0.652), Vector2(1.015, 0.645)]
		bowl.add_child(Shapes.lathe(PackedVector2Array(line), rim, 80))
	else:
		var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.66, 0), Vector2(0.72, 0.03), Vector2(0.98, 0.10), Vector2(1.24, 0.19), Vector2(1.26, 0.205), Vector2(1.23, 0.215),
			Vector2(0.98, 0.135), Vector2(0.86, 0.085), Vector2(0.5, 0.07), Vector2(0, 0.07)]
		bowl.add_child(Shapes.lathe(Shapes.smooth(outline), china, 96))
		var line: Array[Vector2] = [Vector2(1.235, 0.222), Vector2(1.215, 0.219), Vector2(1.19, 0.206)]
		bowl.add_child(Shapes.lathe(PackedVector2Array(line), rim, 96))
	if recipe.dish == "nest":
		_spaghetti()
	elif recipe.dish == "rice":
		_rice()
	if not recipe.broth:
		return
	var broth := _fill(bowl.position + Vector3(0, BROTH_LEVEL, 0), 0.945, bowl)
	broth.material_override.set_shader_parameter("beet", _redness())
	broth.material_override.set_shader_parameter("soy", float(recipe.soy))
	bowl.set_meta("broth", broth)


## A nest of spaghetti with sauce on top. Three strands are wound by hand, the rest are their copies.
func _spaghetti() -> void:
	# Wide loops lie at the bottom, small ones climb to the top.
	var strands := Noodles.wind(bowl, _random, Noodles.strand_paint(), [Color("d9ab5e"), Color("e2b86f"), Color("cc9a4c")], 0.036, 24, func(t: float) -> Vector2: return Vector2(lerpf(0.84, 0.20, t), 0.11 + 0.25 * sqrt(t)))
	bowl.set_meta("strands", strands)
	_pour_sauce([Vector2(0.66, 0.27), Vector2(0.60, 0.345), Vector2(0.40, 0.40), Vector2(0.2, 0.415), Vector2(0, 0.42)], 1.0)


## A spoonful of sauce with an uneven edge, over pasta or rice.
func _pour_sauce(heap: Array[Vector2], much: float) -> void:
	var sauce := Shapes.lathe(Shapes.smooth(heap), Shapes.shaded(preload("res://game/shaders/soup.gdshader"), {"radius": 0.9, "sauce": 1.0, "ragged": 1.0, "drops": _no_drops()}), 72)
	bowl.add_child(sauce)
	bowl.set_meta("sauce", sauce)
	sauce.scale = Vector3(0.1, 1, 0.1)
	var tween := create_tween()
	tween.tween_interval(0.6)
	tween.tween_property(sauce, "scale", Vector3(much, 1, much), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A bowl of rice, grain by grain on top of a white mound.
func _rice() -> void:
	var mound: Array[Vector2] = [Vector2(0.865, 0.405), Vector2(0.76, 0.445), Vector2(0.50, 0.475), Vector2(0.2, 0.48), Vector2(0, 0.48)]
	bowl.add_child(Shapes.lathe(Shapes.smooth(mound), Shapes.paint(Color("aba697"), 0.6), 48))
	var grain := SphereMesh.new()
	grain.radius = 0.5
	grain.height = 1.0
	grain.radial_segments = 6
	grain.rings = 4
	var places: Array[Transform3D] = []
	for i in 620:
		var out := sqrt((i + 0.5) / 620.0) * 0.85
		var angle := i * 2.399963
		var high := 0.478 - 0.065 * smoothstep(0.35, 0.86, out)
		var turn := Basis.from_euler(Vector3(_random.randf_range(-0.5, 0.5), _random.randf() * TAU, _random.randf_range(-0.3, 0.3)))
		places.append(Transform3D(turn.scaled_local(Vector3(0.036, 0.034, 0.088)), Vector3(cos(angle) * out, high + _random.randf_range(-0.004, 0.012), sin(angle) * out)))
	var paint := Shapes.paint(Color.WHITE, 0.4)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	bowl.add_child(Shapes.crowd(grain, places, paint, [Color("d2cdbf"), Color("c4beae"), Color("dcd8cc")]))
	var juice := _juice()
	if juice > 0.05:
		_pour_sauce([Vector2(0.62, 0.468), Vector2(0.56, 0.494), Vector2(0.36, 0.505), Vector2(0.2, 0.508), Vector2(0, 0.51)], lerpf(0.55, 1.05, juice))


## Where the finger touches the soup, a spoon of sour cream lands; the next touches add dill.
func _garnish(at: Vector2) -> void:
	var level := BOARD_TOP + _serving_level()
	var spot := _under(at, level)
	var flat := Vector2(spot.x - bowl.position.x, spot.z - bowl.position.z)
	if flat.length() > 0.8:
		return
	_sour += 1
	var topping: String = recipe.garnish[mini(_sour, recipe.garnish.size()) - 1]
	if _sour <= 14:
		sound.play(Sound.CREAM if topping == "cream" else Sound.SPRINKLE, -4.0)
	ui.garnished(recipe, _sour)
	if topping == "sugar":
		for piece in in_bowl:
			piece.dust(minf(_sour * 0.34, 1.0))
	if topping == "cream":
		var cream := Shapes.paint(Color("e6dfd2"), 0.32)
		var dollop := Node3D.new()
		for lump in [[0.0, 0.0, 0.0, 0.20, 0.55], [0.12, 0.0, 0.07, 0.13, 0.6], [-0.11, 0.0, 0.08, 0.14, 0.5], [-0.05, 0.0, -0.13, 0.13, 0.6], [0.09, 0.01, -0.09, 0.12, 0.6], [0.02, 0.09, 0.0, 0.11, 0.8]]:
			var part := Shapes.ball(lump[3], cream, Vector3(1, lump[4], 1))
			part.position = Vector3(lump[0], lump[1], lump[2])
			dollop.add_child(part)
		var curl: Array[Vector3] = [Vector3(0.05, 0.13, 0.03), Vector3(-0.03, 0.17, 0.05), Vector3(-0.05, 0.20, -0.02), Vector3(0.02, 0.235, -0.04)]
		dollop.add_child(Shapes.rope(curl, 0.055, cream, 0.006))
		bowl.set_meta("cream", bowl.get_meta("cream", []) + [dollop])
		dollop.position = Vector3(flat.x, _top_at(flat) + 0.02, flat.y)
		dollop.scale = Vector3.ONE * 0.1
		bowl.add_child(dollop)
		create_tween().tween_property(dollop, "scale", Vector3(1.1, 1, 0.95), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	if topping == "nori":
		# A sheet stands at the side and leans on the rim.
		var sheet := Shapes.rounded_box(Vector3(0.54, 0.60, 0.022), 0.01, Shapes.paint(Color("2c4a2a"), 0.5))
		var turned := Basis(Vector3.UP, 0.62) * Basis(Vector3.RIGHT, -0.16)
		sheet.transform = Transform3D(turned, Vector3(-0.46, 0.70, -0.62))
		bowl.add_child(sheet)
		bowl.set_meta("toppings", bowl.get_meta("toppings", []) + [sheet])
		sheet.position.y += 0.8
		create_tween().tween_property(sheet, "position:y", 0.70, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		return
	if _sour > 14:
		return
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 1.0
	leaf.radial_segments = 6
	leaf.rings = 3
	var places: Array[Transform3D] = []
	var fine := {"dill": Vector2(0.28, 0.14), "cheese": Vector2(0.34, 0.26), "sugar": Vector2(1.0, 0.6), "sesame": Vector2(0.55, 0.36)}
	var shape: Vector2 = fine[topping]
	for i in {"dill": 22, "cheese": 60, "sugar": 40, "sesame": 34}[topping]:
		var around := flat + Vector2.from_angle(_random.randf() * TAU) * sqrt(_random.randf()) * (0.26 if topping == "dill" else 0.42)
		around = around.limit_length(0.86)
		var size := _random.randf_range(0.05, 0.11) if topping != "sugar" else _random.randf_range(0.008, 0.02)
		if topping == "sesame":
			size = _random.randf_range(0.036, 0.048)
		var turn := Basis.from_euler(Vector3(_random.randf_range(-0.4, 0.4), _random.randf() * TAU, 0))
		places.append(Transform3D(turn.scaled_local(Vector3(size * shape.x, size * shape.y, size)), Vector3(around.x, _top_at(around) + 0.012, around.y)))
	var paint := Shapes.paint(Color.WHITE, 0.6)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var tones: Array[Color] = [Color("4f8a2f"), Color("6ea63c"), Color("3d7428")]
	if topping == "cheese":
		tones = [Color("f3dc9a"), Color("ead087"), Color("f8e8b8")]
	elif topping == "sugar":
		tones = [Color("efeae4")]
	elif topping == "sesame":
		tones = [Color("f0dfae"), Color("e4cd92"), Color("2c2522")]
	bowl.add_child(Shapes.crowd(leaf, places, paint, tones))
	bowl.set_meta("toppings", bowl.get_meta("toppings", []) + [bowl.get_child(-1)])


## From the shelf onto the plate: one thing, and it cannot be taken back.
func add_spice(id: String) -> void:
	if phase != Phase.SERVE or spice != "" or Progress.stock(id) == 0:
		return
	spice = id
	Progress.use(id)
	sound.play(Sound.CREAM if id in ["butter", "honey", "lemon"] else Sound.SPRINKLE, -3.0)
	sound.buzz(20)
	var laid: Array = Shelf.add(id, bowl, _top_at, _random)
	bowl.set_meta("toppings", bowl.get_meta("toppings", []) + laid[0])
	bowl.set_meta("cream", bowl.get_meta("cream", []) + laid[1])
	for node: Node3D in laid[0] + laid[1]:
		var rest := node.position
		node.position = rest + Vector3(0, 1.1, 0)
		create_tween().tween_property(node, "position", rest, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ui.added(id)


## Height of whatever lies at this place of the bowl, seen from the bowl's foot.
func _top_at(flat: Vector2) -> float:
	var from := bowl.position + Vector3(flat.x, 1.4, flat.y)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.3)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var ground := 0.475 if recipe.broth else 0.2 if recipe.dish == "bowl" else 0.50 if recipe.dish == "rice" else 0.08
	if recipe.dish == "stack" and eggs.size() and flat.length() < eggs[-1].radius * PLATED:
		ground = _serving_level()
	if recipe.dish == "nest":
		ground = 0.10 + 0.32 * sqrt(maxf(1.0 - pow(flat.length() / 0.92, 2.0), 0.0))
	for egg in eggs:
		if egg.kind != "egg":
			continue
		var away := Vector2(egg.position.x - bowl.position.x, egg.position.z - bowl.position.z).distance_to(flat)
		if away < 0.40:
			ground = maxf(ground, 0.12 + 0.12 * sqrt(maxf(1.0 - pow(away / 0.14, 2.0), 0.0)))
	return maxf(ground, hit.position.y - bowl.position.y if hit else 0.0)


func praise() -> void:
	if phase != Phase.SERVE:
		return
	if to_counter:
		_set_aside()
		return
	phase = Phase.PRAISE
	var opinion := Taste.judge(in_bowl + in_pot, spills, recipe, guest.wish, eggs, Progress.help(recipe, knife, fresh))
	opinion["guest"] = guest.guest
	var lines := _say_by_day(opinion)
	opinion["tips"] = Progress.tips(opinion.stars, recipe, opinion.pleased or opinion.get("grade", 0) > 0)
	Progress.earn(opinion.tips)
	# The story goes on when the dish was a good one.
	# But not while the guest marvels at the very taste they have been looking for.
	opinion["after"] = guest.get("after", "") if opinion.stars > 1 and opinion.get("grade", 0) < 2 else ""
	if opinion.after != "":
		Progress.meet(recipe.id)
	var photo: Image
	# In checks without a screen nothing is ever drawn, and the wait would have no end.
	if DisplayServer.get_name() != "headless":
		if spice != "":
			await get_tree().create_timer(0.35).timeout
		ui.visible = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		photo = get_viewport().get_texture().get_image()
		ui.visible = true
	if photo:
		var side := mini(photo.get_width(), photo.get_height())
		var middle := camera.unproject_position(bowl.position + Vector3(0, 0.4, 0)) / get_viewport().get_visible_rect().size
		var left := clampi(int(middle.x * photo.get_width() - side / 2.0), 0, photo.get_width() - side)
		photo = photo.get_region(Rect2i(left, 0, side, side))
		photo.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	ui.hush()
	var talk: Node = get_parent().night.talk
	for line in lines:
		await talk.say(guest.guest, line)
	sound.play(Sound.PRAISE, -3.0)
	ui.show_praise(opinion, photo, recipe)


## What is said over the plate by day: the food, the last time next to it, and what the cook has added.
func _say_by_day(opinion: Dictionary) -> Array:
	var lines := [opinion.words]
	var who := Regulars.by_name(guest.guest)
	# Somebody else's dish is no ground for comparing, and a stranger has nothing to compare with.
	if who == "" or Regulars.ALL[who].dish != recipe.id:
		if spice != "":
			lines.append("И это ещё %s. Неожиданно, но мне нравится." % Regulars.spice(spice).with)
		return lines
	var known := Regulars.record(who)
	var now := Regulars.plate(opinion.even, (in_bowl + in_pot + eggs).map(func(one: Node) -> float: return one.done) if recipe.heat else [])
	var than := Regulars.compare(who, known.last, now)
	if than != "":
		lines.append(than)
	var words := ""
	if spice != "":
		var secret: bool = spice == Regulars.secret(who)
		words = Regulars.ALL[who].day if secret and not known.found else Regulars.taste(who, spice)[1]
		lines.append(words)
	else:
		var clue := Regulars.clue(who)
		if clue != "":
			lines.append(clue)
	opinion["grade"] = Regulars.tasted(who, now, spice, words if words != "" else opinion.words)
	if spice != "":
		opinion["note"] = "В блокнот: %s — %s." % [Regulars.spice(spice).name.to_lower(), {2: "то самое", 1: "по душе", 0: "не мешает", -1: "больше не надо"}[opinion.grade]]
	return lines


## A finished plate leaves the board just as it is, with the very pieces that lie on it.
func _set_aside() -> void:
	var opinion := Taste.judge(in_bowl, spills, recipe, guest.wish, eggs)
	var still: Array[Node3D] = []
	var reasons := []
	var done := in_bowl.map(func(piece: Piece) -> float: return piece.done)
	for piece in in_bowl:
		var body := piece.body
		var why := Story.refusal(piece.done, piece.thick(), piece.kind, guest.get("hates", []))
		body.reparent(bowl, true)
		body.set_meta("centre", piece.centre)
		body.set_meta("why", why)
		body.set_meta("kind", piece.kind)
		body.set_meta("thick", piece.thick())
		body.set_meta("size", piece.volume)
		if why != "":
			reasons.append(why)
		still.append(body)
		piece.queue_free()
	in_bowl.clear()
	bowl.set_meta("pieces", still)
	for egg in eggs:
		egg.reparent(bowl, true)
	bowl.set_meta("eggs", eggs.duplicate())
	var fried := eggs.map(func(egg: Node3D) -> float: return egg.done)
	done.append_array(fried)
	eggs.clear()
	remove_child(bowl)
	plates.append({"node": bowl, "opinion": opinion, "reasons": reasons, "eggs": fried, "spice": spice, "taste": Regulars.plate(opinion.even, done if recipe.heat else [])})
	bowl = null
	sound.play(Sound.PLATE, -6.0)
	if plates.size() < portions:
		_dish_up()
		return
	phase = Phase.AWAY
	ui.leave()
	plated.emit(plates.duplicate())
	plates.clear()


# --- Things that stand still --------------------------------------------------------------------

func _wall(parent: Node, at: Vector3, size: Vector3, turn := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.y = turn
	parent.add_child(shape)


func _fence_board() -> void:
	var board := StaticBody3D.new()
	var rough := PhysicsMaterial.new()
	rough.friction = 0.9
	board.physics_material_override = rough
	var size := Kitchen.BOARD_SIZE
	_wall(board, Vector3(0, BOARD_TOP - 0.5, 0), Vector3(size.x, 1.0, size.z))
	for side in [-1.0, 1.0]:
		_wall(board, Vector3(side * (size.x / 2 - 0.02), 1.3, 0), Vector3(0.08, 2.4, size.z))
		_wall(board, Vector3(0, 1.3, side * (size.z / 2 - 0.02)), Vector3(size.x, 2.4, 0.08))
	board.position = Vector3(Kitchen.BOARD_AT.x, 0, Kitchen.BOARD_AT.z)
	add_child(board)


## A round surface of broth. What keeps the pieces up and inside is in piece.gd.
func _fill(at: Vector3, radius: float, parent: Node = self) -> MeshInstance3D:
	var surface := Shapes.lathe(PackedVector2Array([Vector2(radius, 0), Vector2(radius * 0.5, 0), Vector2(0, 0)]),
		Shapes.shaded(preload("res://game/shaders/soup.gdshader"), {"radius": radius, "drops": _no_drops()}), 64)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(surface)
	surface.global_position = at
	return surface


static func _no_drops() -> PackedVector3Array:
	var none := PackedVector3Array()
	none.resize(8)
	none.fill(Vector3(0, 0, -1))
	return none


func _make_steam() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 2.2)
	for i in 3:
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		var paint := Shapes.shaded(preload("res://game/shaders/steam.gdshader"), {"seed": i * 3.7})
		puff.material_override = paint
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.position = Vector3(Kitchen.POT_AT.x + (i - 1) * 0.5, _level() + 1.05, Kitchen.POT_AT.z - 0.3 + 0.25 * (i % 2))
		puff.rotation_degrees.x = -28
		add_child(puff)
		_steam.append(paint)
		_puffs.append(puff)
