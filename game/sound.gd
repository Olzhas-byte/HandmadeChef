extends Node
## Sounds and the small buzz in the hand. The cook's choice to switch them off is kept on the device.

const SETTINGS := "user://settings.cfg"
const CHOP := [preload("res://game/sounds/chop_1.wav"), preload("res://game/sounds/chop_2.wav"), preload("res://game/sounds/chop_3.wav")]
const PLOP := [preload("res://game/sounds/plop_1.wav"), preload("res://game/sounds/plop_2.wav"), preload("res://game/sounds/plop_3.wav")]
const THUD := [preload("res://game/sounds/thud.wav")]
const TAP := [preload("res://game/sounds/tap.wav")]
const CREAM := [preload("res://game/sounds/cream.wav")]
const SPRINKLE := [preload("res://game/sounds/sprinkle.wav")]
const SPILL := [preload("res://game/sounds/spill.wav")]
const PRAISE := [preload("res://game/sounds/praise.wav")]
const EGG := [preload("res://game/sounds/egg.wav")]
const ORDER := [preload("res://game/sounds/order.wav")]

var sound_on := true
var buzz_on := true

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _boil: AudioStreamPlayer
var _gas: AudioStreamPlayer
var _sizzle: AudioStreamPlayer


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SETTINGS) == OK:
		sound_on = file.get_value("cook", "sound", true)
		buzz_on = file.get_value("cook", "buzz", true)
	for i in 8:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_boil = _endless(preload("res://game/sounds/boil.wav"))
	_gas = _endless(preload("res://game/sounds/gas.wav"))
	_sizzle = _endless(preload("res://game/sounds/sizzle.wav"))
	_apply()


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
func play(variants: Array, volume := 0.0) -> void:
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = variants[randi() % variants.size()]
	voice.pitch_scale = randf_range(0.93, 1.08) if variants != PRAISE and variants != ORDER else 1.0
	voice.volume_db = volume
	voice.play()


func buzz(milliseconds: int) -> void:
	if buzz_on:
		Input.vibrate_handheld(milliseconds)


## The stove is heard as loud as it burns, the soup as hard as it boils, the fat as hot as it is.
func stove(fire: float, boiling: float, frying: float) -> void:
	_level(_sizzle, frying * 0.45)
	_level(_gas, fire * 0.22)
	_level(_boil, boiling * 0.6)


func _level(voice: AudioStreamPlayer, share: float) -> void:
	if share < 0.01:
		if voice.playing:
			voice.stop()
		return
	voice.volume_db = linear_to_db(share)
	if not voice.playing:
		voice.play()


func choose(sound: bool, buzzing: bool) -> void:
	sound_on = sound
	buzz_on = buzzing
	_apply()
	var file := ConfigFile.new()
	file.set_value("cook", "sound", sound_on)
	file.set_value("cook", "buzz", buzz_on)
	file.save(SETTINGS)


func _apply() -> void:
	AudioServer.set_bus_mute(0, not sound_on)
