extends RefCounted
## One mono PCM bank per identity, including buildings. Slices are
## measured in samples, not playback timers, so the next cue cannot bleed.
const D = preload("res://data/cards.gd")
const ROOT = "res://assets/audio/units/"
const RATE = 22050
const SLOTS = {"deploy":0, "select":1, "move":2, "work":2, "attack":3, "idle":4, "loss":5}
const FRAMES = [16758,7056,12127,14332,14112,21609]
var cache = {}
var idle_rng = RandomNumberGenerator.new()
var cooldown = 5.0
var previous = -1
var idle_cell = -1


func _init():
	idle_rng.randomize()


func resolve(id, action):
	var key = str(id)+action
	if cache.has(key):
		return cache[key]
	var zone = action == "realm"
	var file = "realms" if zone else str(id)
	if (zone and id not in range(8)) or (not zone and not SLOTS.has(action)):
		return null
	if not zone and id not in D.ARMY and id not in D.BUILDINGS:
		return null
	var idx = id if zone else SLOTS[action]
	var count = 19845 if zone else FRAMES[idx]
	var offset = idx*count if zone else 0
	if not zone:
		for j in idx:
			offset += FRAMES[j]
	if not ResourceLoader.exists(ROOT+file+".wav"):
		return null
	var bank = load(ROOT+file+".wav") as AudioStreamWAV
	if not bank or bank.format!=AudioStreamWAV.FORMAT_16_BITS or bank.stereo or bank.mix_rate!=RATE:
		push_error("Invalid unit audio bank: "+file)
		return null
	var data = bank.data
	if data.size()!=2*(8*count if zone else FRAMES.reduce(func(a,b): return a+b)):
		push_error("Truncated audio bank: "+file)
		return null
	var clip = AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.data = data.slice(2*offset,2*(offset+count))
	# Keep active units hot without retaining a full roster of decoded PCM.
	if cache.size()>=96:
		cache.erase(cache.keys()[0])
	cache[key] = clip
	return clip


func idle(game, delta):
	if not game.can_inspect() or game.quiet or game.wait>0 or game.touch.active>=0 or game.dragging or game.chosen>=0 or game.casting!="" or game.g.side!=0:
		return -1
	cooldown -= delta
	if cooldown>0:
		return -1
	cooldown = idle_rng.randf_range(7.,13.)
	var candidates = []
	for u in game.g.units.values():
		if u.k != 12 and not u.phantom and not game.g.concealed(u) and u.k!=previous:
			candidates.append(u)
	if candidates.is_empty():
		previous = -1
		return -1
	var pick = candidates[idle_rng.randi_range(0,candidates.size()-1)]
	previous = pick.k
	idle_cell = pick.z
	return previous
