extends RefCounted
## Never displace a more important event. A scheduled play on a 2D player
## can take one physics tick to begin, so reserve the slot immediately.
const Catalog = preload("res://src/app/audio/catalog.gd")
const SIZE = 14
const FIXED = 3
var rng := RandomNumberGenerator.new()
var previous := {}
var active := {}
var last := {}
var accepted := 0
var refused := 0
var stolen := 0
var peak := 0


func _init():
	rng.randomize()


func variant(key):
	var count = Catalog.VARIANTS.get(key,1)
	if count <= 1:
		return key
	var old = previous.get(key,-1)
	var pick = rng.randi_range(0,count-1 if old == -1 else count-2)
	if old >= 0 and pick >= old:
		pick += 1
	return key + str(pick)


func remember(key, choice):
	if key in Catalog.VARIANTS:
		previous[key] = int(choice.trim_prefix(key))


func choose(channels, bus, family, now):
	var fixed = bus in ["UI","Voice","Stinger"]
	var open = -1
	var limit = Catalog.LIMIT.get(bus,4)
	var used = 0
	var priority = Catalog.PRIORITY.get(family,40)
	var weakest = -1
	var same = -1
	for i in channels.size():
		var p = channels[i]
		var slot = active.get(i)
		if slot != null and (not p.playing and now - slot.at > .05 and not p.stream_paused):
			active.erase(i)
			slot = null
		# Keep UI and speech centered. Test harnesses may supply only fixed players.
		if fixed and p is AudioStreamPlayer2D:
			continue
		if not fixed and channels.size() == SIZE and i < FIXED:
			continue
		if slot == null:
			if open < 0:
				open = i
			continue
		if slot.bus == bus:
			used += 1
			if same < 0 or slot.priority < active[same].priority:
				same = i
		if weakest < 0 or slot.priority < active[weakest].priority:
			weakest = i
	if used < limit and open >= 0:
		return open
	var victim = same if used >= limit else weakest
	if victim < 0 or active[victim].priority >= priority:
		return -1
	stolen += 1
	return victim


func play(channels, key, clip, bus, family, gain, pitch, point):
	if not clip or channels.is_empty():
		return false
	var now = Time.get_ticks_usec() / 1000000.
	if now - last.get(family,-100.) < Catalog.INTERVAL.get(family,.06):
		refused += 1
		return false
	var i = choose(channels,bus,family,now)
	if i < 0:
		refused += 1
		return false
	var p = channels[i]
	var variation = family in ["tap","draw","play","impact","move","work","select","detail"]
	p.stop()
	p.bus = bus
	p.stream = clip
	p.volume_db = gain + (rng.randf_range(-.7,.35) if variation else 0.)
	p.pitch_scale = pitch * (rng.randf_range(.981,1.018) if variation else 1.)
	if p is AudioStreamPlayer2D:
		p.position = point
	p.play()
	active[i] = {"bus":bus,"priority":Catalog.PRIORITY.get(family,40),"at":now,"key":key}
	last[family] = now
	peak = maxi(peak, active.size())
	accepted += 1
	return true


func clear(channels):
	for p in channels:
		p.stop()
		p.stream = null
	active.clear()
	last.clear()
	previous.clear()
