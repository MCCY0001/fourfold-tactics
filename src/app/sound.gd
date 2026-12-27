extends Node

# Separate voices and music so a cluster of impacts cannot steal either channel.
const ROOT = "res://assets/audio/"
const EFFECTS = [
	"tap", "card", "deal", "clasp", "rush", "smash", "swing", "arrow", "hit", "place", "magic", "spring", "turn", "heal",
	"fatigue", "final", "fall", "victory", "defeat", "chop", "slash", "fracture",
	"brass", "leaves", "flame", "quake", "fox", "ice", "mist"
]
const Voices = preload("res://data/troop_voices.gd")
const Cards = preload("res://data/cards.gd")
# Independent attack, arrival and death mixes. Use the card id, not the
# fallback weapon shown by the animation rig (a guard is not a longsword).
var unit_bank = preload("res://src/app/unit_audio.gd").new()
const BANKS = {
	"cast": Cards.SPELLS,
	"hurt": [0, 1, 2, 3, 4, 5, 6, 7], "end": [0, 1, 2, 3, 4, 5, 6, 7]
}
const Art = preload("res://src/world/expansion_art.gd")
const SPELL_CUES = {100:57,101:15,103:24,119:88,131:64,144:41,154:75,156:79}
var pitch_shift = {}
var clips = {}
var scores = {}
var channels = []
var speech
var troop_speech
var pending_line = {}
var last_loss = -10.
var announcements = []
var current = 0
var scene = ""
var last_fx = {}


# Fixed slots are independent of deck order and shared animation skeletons.
const RACK = [0,1,2,3,17,18,19,20,33,34,35,36,37,38,39,40,99,104,116,122,147,159,162,164]
const STAGES = ["equip", "wind", "release", "contact"]
const GAINS = {"equip": -5., "wind": -9., "release": -4., "contact": -2.}
const SLOT_BYTES = 22050  # 0.5 s, 22050 Hz, mono PCM16
var weapon_clips = {}


func prepare_weapons():
	var bank = load(ROOT + "weapon_phases.wav") as AudioStreamWAV
	if not bank or bank.format != AudioStreamWAV.FORMAT_16_BITS or bank.stereo or bank.mix_rate != 22050:
		push_error("Invalid weapon bank import")
		return
	var data = bank.data
	if data.size() != RACK.size() * STAGES.size() * SLOT_BYTES:
		push_error("Incomplete weapon bank")
		return
	var start = 0
	for id in RACK:
		var phases = {}
		for phase in STAGES:
			var clip = AudioStreamWAV.new()
			clip.format = bank.format
			clip.mix_rate = bank.mix_rate
			clip.data = data.slice(start, start + SLOT_BYTES)
			phases[phase] = clip
			start += SLOT_BYTES
		weapon_clips[id] = phases


func weapon(id, phase, rate):
	if channels.is_empty() or get_parent().quiet or not weapon_clips.has(id):
		return
	var speed = 1. if rate >= 1. else 1.24
	play_clip("weapon_%d_%s" % [id, phase], weapon_clips[id][phase], GAINS[phase], speed)


func player():
	var channel = AudioStreamPlayer.new()
	add_child(channel)
	return channel


func _ready():
	prepare_weapons()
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
	troop_speech = player()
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
	elif not announcements.is_empty() and not speech.playing and not troop_speech.playing:
		var line = announcements.front()
		if game.tick >= line.at:
			announcements.pop_front()
			var size_now = game.g.players[line.side].hand.size()
			if line.size < 0 or line.size == size_now:
				say(line.key, game.g.heroes[line.side].race)
	update_troops(game)
	if not troop_speech.playing and not speech.playing and announcements.is_empty():
		var id = unit_bank.idle(game,delta)
		if id>=0:
			unit(id,"idle",-18.)
	var level = .255 if speech.playing or troop_speech.playing else .61
	for key in scores:
		var track = scores[key]
		var target = level if scene == key and not get_parent().quiet else 0.
		if target > 0. and not track.playing:
			track.play()
		var ramp = (3.8 if speech.playing else 1.34) if target < track.volume_linear else .61
		track.volume_linear = move_toward(track.volume_linear, target, delta * ramp)
		if target == 0. and track.volume_linear <= .0001 and track.playing:
			track.stop()


# A short-lived, single-slot queue keeps a board wipe from talking over the next turn.
func troop_line(k, fallen):
	var game = get_parent()
	if not troop_speech or game.quiet or k not in Voices.LINES or game.g.winner >= 0:
		return
	if fallen and game.tick - last_loss < .32:
		return
	var path = ROOT + "troops/%d_%s.ogg" % [k,"out" if fallen else "in"]
	if not ResourceLoader.exists(path):
		return
	if fallen:
		last_loss = game.tick
	pending_line = {"path":path, "expires":game.tick + .82}
	update_troops(game)


func update_troops(game):
	if game.quiet or game.screen != "battle" or game.g.winner >= 0:
		troop_speech.stop()
		pending_line.clear()
		return
	troop_speech.stream_paused = game.battle_settings or game.confirm or game.book
	if pending_line.is_empty() or troop_speech.stream_paused:
		return
	if game.tick > pending_line.expires:
		pending_line.clear()
	elif not speech.playing and not troop_speech.playing and announcements.is_empty():
		troop_speech.stream = load(pending_line.path)
		troop_speech.play()
		pending_line.clear()


func say(key, race):
	if not speech or get_parent().quiet:
		return
	troop_speech.stop()
	speech.stream = clips[key + str(race)]
	speech.play()


# Do not interrupt an entrance, skill or the last draw of an empty deck.
func announce(key, side, delay = 0., size_needed = -1):
	var game = get_parent()
	if game.quiet or not speech or game.g.winner >= 0:
		return
	announcements.append({"key": key, "side": side, "at": game.tick + delay, "size": size_needed})


func stop_voice():
	pending_line.clear()
	last_loss = -10.
	if troop_speech:
		troop_speech.stop()
	announcements.clear()
	if speech:
		speech.stop()


func unit(id, action, gain = -4.):
	if channels.is_empty() or get_parent().quiet:
		return
	var key = action + str(id)
	var now = Time.get_ticks_msec()
	if now-last_fx.get(key,-1000)<90:
		return
	if action in ["work","loss"] and now-last_fx.get(action,-1000)<95:
		return
	var clip = unit_bank.resolve(id,action)
	if clip:
		last_fx[action] = now
		play_clip(key,clip,gain,1.)


func fx(key, gain = 0., pitch = 1.):
	if channels.is_empty() or get_parent().quiet:
		return
	play_clip(key,clips[key],gain,pitch*pitch_shift.get(key,1.))


func play_clip(key,clip,gain,pitch):
	if channels.is_empty() or get_parent().quiet:
		return
	# Splash damage and multiple simultaneous heals should sound like one hit.
	var now = Time.get_ticks_msec()
	if now - last_fx.get(key, -1000) < 60:
		return
	last_fx[key] = now
	var channel = channels[current]
	current = (current + 1) % channels.size()
	channel.stream = clip
	channel.volume_db = gain
	channel.pitch_scale = pitch
	channel.play()


func release(k, ranged):
	if k in Cards.ARMY or k in Cards.BUILDINGS:
		unit(k,"attack",-3.)
	else:
		fx("arrow" if ranged else "swing", -3.)


func reset():
	unit_bank.cooldown = 5.
	unit_bank.previous = -1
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
	weapon_clips.clear()
