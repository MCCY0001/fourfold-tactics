extends Node

# Separate voices and music so a cluster of impacts cannot steal either channel.
const ROOT = "res://assets/audio/"
const EFFECTS = [
	"tap", "card", "deal", "clasp", "rush", "smash", "swing", "arrow", "hit", "place", "magic", "spring", "turn", "heal",
	"fatigue", "final", "fall", "victory", "defeat", "chop", "slash", "fracture",
	"brass", "leaves", "flame", "quake", "fox", "ice", "mist"
]
const Cards = preload("res://data/cards.gd")
# Independent attack, arrival and death mixes. Use the card id, not the
# fallback weapon shown by the animation rig (a guard is not a longsword).
const BANKS = {
	"deploy": Cards.ARMY + Cards.BUILDINGS, "attack": Cards.ARMY, "loss": Cards.ARMY,
	"weapon": Cards.WEAPONS, "cast": Cards.SPELLS,
	"hurt": [0, 1, 2, 3, 4, 5, 6, 7], "end": [0, 1, 2, 3, 4, 5, 6, 7]
}
const Art = preload("res://src/world/expansion_art.gd")
const SPELL_CUES = {100:57,101:15,103:24,119:88,131:64,144:41,154:75,156:79}
var pitch_shift = {}
var clips = {}
var scores = {}
var channels = []
var speech
var announcements = []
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
	for prefix in BANKS:
		for id in BANKS[prefix]:
			var cue = prefix + str(id)
			var source = SPELL_CUES.get(id, Art.gear(Art.body(id)))
			if id != source:
				pitch_shift[cue] = .87 + .025 * (id % 12)
			clips[cue] = load(ROOT + "combat/" + prefix + str(source) + ".ogg")
	for race in 8:
		for prefix in ["intro", "skill", "empty", "fullHand", "emptyHand"]:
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
	for i in 14:
		channels.append(player())
	for key in ["hall", "duel"]:
		scores[key] = player()
		scores[key].stream = clips[key]
		scores[key].volume_linear = 0.
	music("hall")


func music(key):
	scene = key


func _process(delta):
	var game = get_parent()
	if game.quiet or game.screen != "battle" or game.g.winner >= 0:
		announcements.clear()
	elif not announcements.is_empty() and not speech.playing:
		var line = announcements.front()
		if game.tick >= line.at:
			announcements.pop_front()
			var size_now = game.g.players[line.side].hand.size()
			if line.size < 0 or line.size == size_now:
				say(line.key, game.g.heroes[line.side].race)
	var level = .255 if speech.playing else .61
	for key in scores:
		var track = scores[key]
		var target = level if scene == key and not get_parent().quiet else 0.
		if target > 0. and not track.playing:
			track.play()
		var ramp = (3.8 if speech.playing else 1.34) if target < track.volume_linear else .61
		track.volume_linear = move_toward(track.volume_linear, target, delta * ramp)
		if target == 0. and track.volume_linear <= .0001 and track.playing:
			track.stop()


func say(key, race):
	if not speech or get_parent().quiet:
		return
	speech.stream = clips[key + str(race)]
	speech.play()


# Do not interrupt an entrance, skill or the last draw of an empty deck.
func announce(key, side, delay = 0., size_needed = -1):
	var game = get_parent()
	if game.quiet or not speech or game.g.winner >= 0:
		return
	announcements.append({"key": key, "side": side, "at": game.tick + delay, "size": size_needed})


func stop_voice():
	announcements.clear()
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
	channel.pitch_scale = pitch * pitch_shift.get(key, 1.)
	channel.play()


func release(k, weapon, ranged, style):
	if k in Cards.ARMY:
		fx("attack" + str(k), -2.)
	elif k == 12 and weapon in Cards.WEAPONS:
		# Heavy melee samples start at contact. The air rush precedes them.
		if style in ["hammer", "axe"]:
			fx("rush", -2. if style == "hammer" else -4., 1.13 if style == "hammer" else 1.43)
		else:
			fx("weapon" + str(weapon), -2.)
	else:
		fx("arrow" if ranged else "swing", -3.)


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
