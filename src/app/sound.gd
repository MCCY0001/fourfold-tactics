extends Node

# Separate voices and music so a cluster of impacts cannot steal either channel.
const ROOT = "res://assets/audio/"
const EFFECTS = [
	"tap", "card", "swing", "arrow", "hit", "place", "magic", "spring", "turn", "heal",
	"fatigue", "final", "fall", "victory", "defeat", "chop", "slash",
	"brass", "leaves", "flame", "quake", "fox", "ice", "mist"
]
var clips = {}
var scores = {}
var channels = []
var speech
var current = 0
var scene = ""
var last_fx = {}


func player():
	var channel = AudioStreamPlayer.new()
	add_child(channel)
	return channel


func _ready():
	for key in EFFECTS:
		clips[key] = load(ROOT + key + ".ogg")
	for race in 8:
		for prefix in ["intro", "skill"]:
			var key = prefix + str(race)
			clips[key] = load(ROOT + key + ".ogg")
	for key in ["hall", "duel"]:
		var stream = load(ROOT + key + ".ogg")
		stream.loop = true
		clips[key] = stream
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	speech = player()
	for i in 7:
		channels.append(player())
	for key in ["hall", "duel"]:
		scores[key] = player()
		scores[key].stream = clips[key]
		scores[key].volume_linear = 0.
	music("hall")


func music(key):
	scene = key


func _process(delta):
	var level = .22 if speech.playing else .58
	for key in scores:
		var track = scores[key]
		var target = level if scene == key and not get_parent().quiet else 0.
		if target > 0. and not track.playing:
			track.play()
		var ramp = 3.9 if target < track.volume_linear else .86
		track.volume_linear = move_toward(track.volume_linear, target, delta * ramp)
		if target == 0. and track.volume_linear <= .0001 and track.playing:
			track.stop()


func say(key, race):
	if not speech or get_parent().quiet:
		return
	speech.stream = clips[key + str(race)]
	speech.play()


func stop_voice():
	if speech:
		speech.stop()


func fx(key, gain = 0., pitch = 1.):
	if channels.is_empty() or get_parent().quiet:
		return
	# Splash damage and multiple simultaneous heals should sound like one hit.
	var now = Time.get_ticks_msec()
	if now - last_fx.get(key, -1000) < 60:
		return
	last_fx[key] = now
	var channel = channels[current]
	current = (current + 1) % channels.size()
	channel.stream = clips[key]
	channel.volume_db = gain
	channel.pitch_scale = pitch
	channel.play()


func reset():
	stop_voice()
	for channel in channels:
		channel.stop()
	last_fx.clear()


func _exit_tree():
	release_audio()


func release_audio():
	set_process(false)
	for channel in get_children():
		channel.stop()
		channel.stream = null
	channels.clear()
	scores.clear()
	clips.clear()
