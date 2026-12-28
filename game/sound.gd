extends Node
## Sounds and the small buzz in the hand. The cook's choice to switch them off is kept on the device.

const SETTINGS := "user://settings.cfg"
## What the knife sounds like in every sort of food, see feel.gd.
const KNIFE := {
	"hard": [preload("res://game/sounds/hard_1.wav"), preload("res://game/sounds/hard_2.wav"), preload("res://game/sounds/hard_3.wav"), preload("res://game/sounds/hard_4.wav")],
	"crisp": [preload("res://game/sounds/crisp_1.wav"), preload("res://game/sounds/crisp_2.wav"), preload("res://game/sounds/crisp_3.wav"), preload("res://game/sounds/crisp_4.wav")],
	"soft": [preload("res://game/sounds/soft_1.wav"), preload("res://game/sounds/soft_2.wav"), preload("res://game/sounds/soft_3.wav"), preload("res://game/sounds/soft_4.wav")],
	"dough": [preload("res://game/sounds/dough.wav")],
}
const TICK := [preload("res://game/sounds/tick_1.wav"), preload("res://game/sounds/tick_2.wav"), preload("res://game/sounds/tick_3.wav")]
const POP := [preload("res://game/sounds/pop_1.wav"), preload("res://game/sounds/pop_2.wav"), preload("res://game/sounds/pop_3.wav")]
const PLOP := [preload("res://game/sounds/plop_1.wav"), preload("res://game/sounds/plop_2.wav"), preload("res://game/sounds/plop_3.wav")]
const THUD := [preload("res://game/sounds/thud.wav")]
const TAP := [preload("res://game/sounds/tap.wav")]
const CREAM := [preload("res://game/sounds/cream.wav")]
const SPRINKLE := [preload("res://game/sounds/sprinkle.wav")]
const SPILL := [preload("res://game/sounds/spill.wav")]
const PRAISE := [preload("res://game/sounds/praise.wav")]
const EGG := [preload("res://game/sounds/egg.wav")]
const ORDER := [preload("res://game/sounds/order.wav")]
const BELL := [preload("res://game/sounds/bell.wav")]
const PLATE := [preload("res://game/sounds/plate.wav")]
const FORK := [preload("res://game/sounds/fork.wav")]
const GUITAR := [preload("res://game/sounds/guitar.wav")]
const PHONE := [preload("res://game/sounds/phone.wav")]
## One tune in four moods, see tools/make_music.py: the menu, work, the counter at night, the last supper.
const MUSIC := {
	"evening": preload("res://game/music/evening.ogg"),
	"kitchen": preload("res://game/music/kitchen.ogg"),
	"midnight": preload("res://game/music/midnight.ogg"),
	"supper": preload("res://game/music/supper.ogg"),
}
## Music stays behind the knife and the soup.
const BEHIND := 0.55
## So many seconds it takes to come in or to go.
const FADE := 1.8
## Seconds between two hits in the hand, and after the last one until the phone is told to be still.
const GAP := 0.12
const QUIET := 0.25

var sound_on := true
var buzz_on := true
## Rocking the phone stirs the pot, see rock() in cooking.gd.
var rock_on := true
var music_on := true
## What should be heard now, and how loud. Empty: silence.
var tune := ""
var tune_share := 0.0

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _boil: AudioStreamPlayer
var _gas: AudioStreamPlayer
var _sizzle: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _music := {}
## How far each piece has come in, from 0 to 1.
var _shares := {}
## Every hit that went to the phone, for the checks: [milliseconds, strength].
var felt := []
## How often a volume was changed, for the checks.
var turns := 0
var _hit := [0, 0.0]
var _still := 1.0
var _shaking := false


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SETTINGS) == OK:
		sound_on = file.get_value("cook", "sound", true)
		buzz_on = file.get_value("cook", "buzz", true)
		rock_on = file.get_value("cook", "rock", true)
		music_on = file.get_value("cook", "music", true)
	for i in 8:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_boil = _endless(preload("res://game/sounds/boil.wav"))
	_gas = _endless(preload("res://game/sounds/gas.wav"))
	_sizzle = _endless(preload("res://game/sounds/sizzle.wav"))
	_rain = _endless(preload("res://game/sounds/rain.wav"))
	for name: String in MUSIC:
		MUSIC[name].loop = true
		var voice := AudioStreamPlayer.new()
		voice.stream = MUSIC[name]
		voice.volume_db = -80.0
		add_child(voice)
		_music[name] = voice
	_apply()


## One piece goes while the other comes. A piece that has gone out starts anew the next time.
func _process(delta: float) -> void:
	_shake(delta)
	for name: String in _music:
		var voice: AudioStreamPlayer = _music[name]
		var goal := tune_share * BEHIND if name == tune and music_on and sound_on else 0.0
		if goal == 0.0 and not voice.playing:
			continue
		var now := move_toward(_shares.get(name, 0.0), goal, delta * BEHIND / FADE)
		_shares[name] = now
		if now < 0.001 and goal == 0.0:
			voice.stop()
			voice.volume_db = -80.0
			continue
		_turn(voice, now)
		if not voice.playing:
			voice.play()


## From now on this piece is heard, so loud from 0 to 1. Without a name the music fades out.
func music(name: String, share := 1.0) -> void:
	tune = name
	tune_share = share


func _endless(sound: AudioStreamWAV) -> AudioStreamPlayer:
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_begin = 0
	sound.loop_end = int(sound.get_length() * sound.mix_rate)
	var voice := AudioStreamPlayer.new()
	voice.stream = sound
	voice.volume_db = -80.0
	add_child(voice)
	return voice


## One of the variants, never at quite the same pitch: a hundred cuts must not sound like a machine.
func play(variants: Array, volume := 0.0, pitch := 1.0) -> void:
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = variants[randi() % variants.size()]
	voice.pitch_scale = pitch * randf_range(0.93, 1.08) if not variants in [PRAISE, ORDER, GUITAR] else 1.0
	voice.volume_db = volume
	voice.play()


## `strength` is 0 to 1: a cucumber only tickles, a carrot hits.
## One stroke may cut thirty slices at once. The hand feels one hit, the strongest: thirty on top of each other never seem to end.
func buzz(milliseconds: int, strength := 1.0) -> void:
	if buzz_on and strength > _hit[1]:
		_hit = [milliseconds, strength]


func _shake(delta: float) -> void:
	_still += delta
	if _hit[0] > 0 and _still >= GAP:
		Input.vibrate_handheld(_hit[0], _hit[1])
		felt.append(_hit)
		_still = -_hit[0] / 1000.0
		_shaking = true
	# What comes too soon after the last one is not kept for later.
	_hit = [0, 0.0]
	if _shaking and _still > QUIET:
		calm()


## The phone is told to be still. By itself it should be by now, but nobody else would stop it.
func calm() -> void:
	_shaking = false
	if Engine.has_singleton("AppleEmbedded"):
		Engine.get_singleton("AppleEmbedded").call("stop_haptic_engine")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		calm()


## The stove is heard as loud as it burns, the soup as hard as it boils, the fat as hot as it is.
func stove(fire: float, boiling: float, frying: float) -> void:
	_level(_sizzle, frying * 0.45)
	_level(_gas, fire * 0.22)
	_level(_boil, boiling * 0.6)


## Rain on the window: loud at the counter, far away in the kitchen.
func rain(share: float) -> void:
	_level(_rain, share * 0.35)


## Turns the knob only when it is heard. Godot 4.8 may crash when a volume is set at the very moment the sound is mixed, so not in every frame.
func _turn(voice: AudioStreamPlayer, share: float) -> void:
	var loud := linear_to_db(maxf(share, 0.0001))
	if absf(loud - voice.volume_db) > 0.2:
		voice.volume_db = loud
		turns += 1


func _level(voice: AudioStreamPlayer, share: float) -> void:
	if share < 0.01:
		if voice.playing:
			voice.stop()
		return
	_turn(voice, share)
	if not voice.playing:
		voice.play()


func choose(sound: bool, buzzing: bool, rocking := rock_on, playing := music_on) -> void:
	music_on = playing
	rock_on = rocking
	sound_on = sound
	buzz_on = buzzing
	if not buzz_on:
		calm()
	_apply()
	var file := ConfigFile.new()
	file.set_value("cook", "sound", sound_on)
	file.set_value("cook", "buzz", buzz_on)
	file.set_value("cook", "rock", rock_on)
	file.set_value("cook", "music", music_on)
	file.save(SETTINGS)


func _apply() -> void:
	AudioServer.set_bus_mute(0, not sound_on)
