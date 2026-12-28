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
var unit_bank = preload("res://src/app/unit_audio.gd").new()
const BANKS = {
	"cast": Cards.SPELLS,
	"hurt": [0, 1, 2, 3, 4, 5, 6, 7], "end": [0, 1, 2, 3, 4, 5, 6, 7]
}
const Art = preload("res://src/world/expansion_art.gd")
const SPELL_CUES = {100:57,101:15,103:24,119:88,131:64,144:41,154:75,156:79}
var pitch_shift = {}
var clips = {}
const Catalog = preload("res://src/app/audio/catalog.gd")
const Pool = preload("res://src/app/audio/pool.gd")
const CENTER = Vector2(800,450)
var catalog = Catalog.new()
var pool = Pool.new()
var director = preload("res://src/app/audio/music.gd").new()
var ambience = preload("res://src/app/audio/ambience.gd").new()
var voices = preload("res://src/app/audio/voices.gd").new()
var channels = []
var speech
var troop_speech
var last_fx = {}
var duck = 1.
var accent = 0.
var focused = true
var background = false
var suspended = false
var released = false
var resolved = false
var in_forest = false
var before = {}
var last_mix = {}


# Fixed slots are independent of deck order and shared animation skeletons.
const RACK = [0,1,2,3,17,18,19,20,33,34,35,36,37,38,39,40,99,104,116,122,147,159,162,164]
const STAGES = ["equip", "wind", "release", "contact"]
const GAINS = {"equip": -5., "wind": -9., "release": -4., "contact": -2.}
const SLOT_BYTES = 22050  # 0.5 s, 22050 Hz, mono PCM16
var weapon_clips = {}


func prepare_weapons():
	var bank = Catalog.stream(ROOT + "weapon_phases.wav") as AudioStreamWAV
	if not bank or bank.format != AudioStreamWAV.FORMAT_16_BITS or bank.stereo or bank.mix_rate != 22050:
		push_warning("Invalid weapon bank import")
		return
	var data = bank.data
	if data.size() != RACK.size() * STAGES.size() * SLOT_BYTES:
		push_warning("Incomplete weapon bank")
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


func weapon(id, phase, rate, cell = -1):
	if muted() or not GAINS.has(phase):
		return
	if not weapon_clips.has(id):
		if phase=="contact":
			fx("hit",-4.,1.,cell)
		return
	var key = "weapon_%d_%s" % [id, phase]
	var clip = replacement("w%d_%s" % [id,phase],weapon_clips[id][phase])
	play_clip(key,clip,GAINS[phase]-1.5,1. if rate>=1. else 1.19,"Weapons",phase,cell)


func player(spatial=false):
	var channel = AudioStreamPlayer2D.new() if spatial else AudioStreamPlayer.new()
	if spatial:
		channel.position = CENTER
		channel.max_distance = 4600.
		channel.attenuation = .6
		channel.panning_strength = .69
	add_child(channel)
	return channel


func _ready():
	Catalog.install()
	Catalog.apply_levels(get_parent().profile.mix)
	prepare_weapons()
	for key in EFFECTS:
		clips[key] = Catalog.stream(ROOT + key + ".ogg")
	for prefix in BANKS:
		for id in BANKS[prefix]:
			var cue = prefix + str(id)
			var source = SPELL_CUES.get(id, Art.gear(Art.body(id)))
			if id != source:
				pitch_shift[cue] = .87 + .025 * (id % 12)
			clips[cue] = Catalog.stream(ROOT + "combat/" + prefix + str(source) + ".ogg")
	for race in 8:
		for prefix in ["intro", "skill", "empty", "fullHand"]:
			var key = prefix + str(race)
			clips[key] = Catalog.stream(ROOT + key + ".ogg")
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	enable_output()


func enable_output():
	if not channels.is_empty() or released:
		return
	if not catalog.attach(Catalog.stream(Catalog.SAMPLE+"gestures.wav")):
		push_warning("Forest detail bank unavailable. Using the original action banks.")
	speech = player()
	troop_speech = player()
	speech.bus = "Voice"
	troop_speech.bus = "Voice"
	for i in Pool.SIZE:
		channels.append(player(i>=Pool.FIXED))
	music("hall")
	configure()


func muted():
	if released or channels.is_empty() or suspended:
		return true
	var game = get_parent()
	return game.quiet or game.profile.volume<=0


func modal():
	var m = get_parent()
	return m.screen == "battle" and (m.book or m.confirm or m.battle_settings or m.story_view.panel=="goal")


func configure():
	if not is_inside_tree() or released:
		return
	var m = get_parent()
	Catalog.apply_levels(m.profile.mix)
	if m.profile.mix.Voice<=0:
		stop_voice()
	if m.quiet or m.profile.volume<=0:
		pool.clear(channels)
		stop_voice()
	# Silence a disabled group immediately; unmuting cannot resurrect an old cue.
	for i in pool.active.keys():
		var bus = pool.active[i].bus
		var group = Catalog.BUSES.get(bus,"Master")
		if group=="Master":
			group = "Music" if bus=="Stinger" else bus
		if m.profile.mix.get(group,100)==0:
			channels[i].stop()
			pool.active.erase(i)
	last_mix=m.profile.mix.duplicate()
	suspend_if_needed()


func suspend_if_needed():
	if released or not is_inside_tree():
		return
	var game = get_parent()
	var stop = background or (not focused and (game.handheld or game.profile.mute_unfocused)) or game.quiet or game.profile.volume<=0
	if suspended == stop:
		return
	suspended = stop
	director.set_paused(stop)
	ambience.set_paused(stop)
	if stop and not ambience.active:
		ambience.clear()
	elif not stop and ambience.active and not ambience.air and speech:
		ambience.start(self)
	if stop:
		stop_voice()
		pool.clear(channels)


func _notification(what):
	if what == NOTIFICATION_APPLICATION_PAUSED:
		background = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		background = false
	elif what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		focused = false
	elif what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_IN]:
		focused = true
	else:
		return
	suspend_if_needed()


func music(key):
	if released:
		return
	var m = get_parent()
	if key == "duel":
		in_forest = m.scenery == m.g.Realm.GROVE
		key = "forest" if in_forest else "duel"
		if director.current == key:
			director.reset_battle()
		ambience.active = in_forest
		if in_forest and speech and not suspended:
			ambience.start(self)
	else:
		ambience.active = false
		if key == "hall":
			in_forest = false
		else:
			stop_voice()
			voices.closed = true
	if suspended and not ambience.active:
		ambience.clear()
	if speech:
		director.to(self,key)


func result(won):
	if resolved:
		return
	resolved = true
	music("")
	fx("victory" if won else "defeat")


func _process(delta):
	if released or not speech:
		return
	var m = get_parent()
	if m.quiet or m.profile.volume<=0 or suspended or last_mix!=m.profile.mix:
		suspend_if_needed()
		if last_mix!=m.profile.mix:
			configure()
	if suspended:
		return
	var paused = modal()
	voices.update(self,paused)
	for i in pool.active:
		var p=channels[i]
		var freeze = paused and pool.active[i].bus not in ["UI","Stinger","Ambience"]
		if p.stream_paused != freeze:
			p.stream_paused = freeze
	if not voices.busy(self) and voices.queue.is_empty():
		var id = unit_bank.idle(m,delta)
		if id>=0:
			unit(id,"idle",-18.,unit_bank.idle_cell)
	accent = maxf(0.,accent-delta)
	var lower = .36 if voices.busy(self) and not paused else (.62 if accent>0. else 1.)
	duck = move_toward(duck,lower,delta*(5.6 if lower<duck else .88))
	director.update(self,delta,duck,paused)
	ambience.update(self,delta,duck,paused)


func troop_line(k, fallen, id=-1):
	voices.soldier(self,k,fallen,id)


func say(key, race):
	voices.hero(self,key,race)


func announce(key, side, delay = 0., size_needed = -1):
	voices.notice(self,key,side,delay,size_needed)


func stop_voice():
	voices.clear(self)


func screen_point(world_position):
	var m = get_parent()
	if not m.cam.is_inside_tree() or m.cam.is_position_behind(world_position):
		return CENTER
	var view = m.cam.unproject_position(world_position)
	return Vector2(clampf(view.x,240.,1360.),clampf(view.y,170.,730.))


func replacement(take, fallback):
	if not in_forest and get_parent().screen!="menu":
		return fallback
	var overlay = catalog.take(take)
	return overlay if overlay else fallback


func unit(id, action, gain = -4., cell=-1):
	if muted():
		return
	var key = action + str(id)
	var clip = replacement("u%d_%s"%[id,action],unit_bank.resolve(id,action))
	var bus = "Combat" if action=="realm" else "Units"
	play_clip(key,clip,gain-2.,1.,bus,action,cell)


func fx(key, gain = 0., pitch = 1., cell = -1):
	if muted():
		return
	var m=get_parent()
	var clip = clips.get(key)
	var bus = Catalog.bus_for(key)
	var family = key
	var choice = ""
	var take = ""
	if key.begins_with("cast"):
		family = "cast"
	elif key.begins_with("hurt") or key.begins_with("end"):
		family = "hurt" if key.begins_with("hurt") else "end"
	elif key=="spring":
		family="heal"
	if in_forest or m.screen=="menu":
		take = key
		match key:
			"victory","defeat":
				var path = "return" if key=="victory" else "farewell"
				var track = Catalog.stream(Catalog.SAMPLE+path+".ogg")
				if track:
					clip = track
				take = ""
				family = "stinger"
			"card": take = "play"
			"charge": pitch = 1.
			"deal": take = "draw"
			"turn": take = "turn"+str(m.g.side) if m.screen=="battle" else "turn0"
			"hit": take = "impact"
			"spring": take = "heal"
			"final": take = "finale"
			"cast53": take = "mark"
			"cast57": take = "pierce"
		if not take.is_empty():
			choice = pool.variant(take)
			clip = replacement(choice,clip)
			if take in ["play","draw","impact"]:
				family=take
	if bus=="UI":
		gain-=3.
	elif bus in ["Combat","Spells"]:
		gain-=1.
	if play_clip(key,clip,gain,pitch*pitch_shift.get(key,1.),bus,family,cell):
		pool.remember(take,choice)


func play_clip(key, clip, gain, pitch, bus="Combat", family="", cell=-1):
	if muted() or not clip:
		return false
	if family.is_empty():
		family=key
	var group = Catalog.BUSES.get(bus,"Master")
	if group=="Master":
		group="Music" if bus=="Stinger" else bus
	if get_parent().profile.mix.get(group,100)<=0:
		return false
	var pos = CENTER
	if in_forest and cell>=0 and cell<81:
		pos = screen_point(get_parent().point(cell))
	if pool.play(channels,key,clip,bus,family,gain,pitch,pos):
		last_fx[key]=Time.get_ticks_msec()
		if family in ["shatter","heavy","overgrow","stinger","final","face","fatigue"]:
			accent=.38
		return true
	return false


func spot(key, at, gain):
	if muted() or not in_forest or key not in Catalog.LOCAL:
		return
	if pool.play(channels,key,catalog.take(key),"Ambience","detail",gain,1.,screen_point(at)):
		last_fx[key]=Time.get_ticks_msec()


func release(k, ranged, cell=-1):
	if k in Cards.ARMY or k in Cards.BUILDINGS:
		unit(k,"attack",-3.,cell)
	else:
		fx("arrow" if ranged else "swing", -3.,1.,cell)


# The rule engine consumes a ward without emitting a damage event. Only compare
# visible actors around a committed action, never around a rank/preview call.
func snapshot():
	before.clear()
	if not in_forest or muted():
		return
	var m=get_parent()
	for u in m.g.units.values():
		if u.s==0 or not m.g.concealed(u):
			var magic=m.g.pending_magic
			var gust=magic.get("k",-1)==79 and magic.get("z",-1)==u.z
			before[u.id]={"unit":u,"z":u.z,"shield":u.shield,"gust":gust}


func bind_defences(m, first):
	if not in_forest or muted():
		before.clear()
		return
	var impacts={}
	var absorbed={}
	var wounded={}
	var latest=m.tick
	var deployed={}
	for i in range(first,m.cues.size()):
		var task=m.cues[i]
		var e=task.event
		if e.t=="impact":
			latest=maxf(latest,task.time)
			if e.has("landing"):
				deployed[e.z]=e.landing
			if e.has("strike"):
				impacts[e.z]=task
		elif e.t=="armour" and e.amount>0:
			absorbed[e.z]=true
		elif e.t=="hit":
			wounded[e.z]=true
	for z in impacts:
		if z not in wounded:
			impacts[z].event.defended = true
			if z not in absorbed:
				impacts[z].event.guard = true
	for item in before.values():
		var u=item.unit
		if not item.shield or u.shield or (u.s==1 and m.g.concealed(u)):
			continue
		# Knockback resolves the strike at the pre-move square. A walking
		# target instead loses its shield upon reaching the trap.
		var pos = u.z
		var at = latest
		if item.z in impacts:
			pos = item.z
			impacts[pos].event.guard=false
			at=impacts[pos].time
		elif item.gust:
			pos=item.z
			at=m.tick
		else:
			for i in range(first,m.cues.size()):
				var cue = m.cues[i]
				if cue.event.z==pos and cue.event.t in ["trigger","impact","armour"]:
					at=cue.time
		m.queue_cue({"t":"defence_audio","z":pos,"key":"shatter"},maxf(0.,at-m.tick))
	for u in m.g.units.values():
		# New visibility alone cannot make an old shield sound like a new cast.
		if not before.has(u.id) and deployed.get(u.z,-1)!=u.k:
			continue
		if u.shield and not before.get(u.id,{}).get("shield",false) and (u.s==0 or not m.g.concealed(u)):
			m.queue_cue({"t":"defence_audio","key":"ward","z":u.z},latest-m.tick)
	before.clear()


func public_work(game, u):
	# A flag may buff a hidden walker without a visible event, or a soul lamp
	# can absorb all damage. Base the policy on public grass, never its occupants.
	if u.s==0 or game.grass.is_empty():
		return true
	for e in game.events:
		if e.get("provider_id",-1)==u.id and not game.private_event(e,0):
			return true
	return false


func reset():
	unit_bank.cooldown = 5.
	unit_bank.previous = -1
	voices.closed = false
	resolved = false
	before.clear()
	ambience.active=false
	stop_voice()
	pool.clear(channels)
	last_fx.clear()
	accent=0.


func _exit_tree():
	release_audio()


func release_audio():
	if released:
		return
	released=true
	set_process(false)
	stop_voice()
	ambience.clear()
	director.clear()
	pool.clear(channels)
	channels.clear()
	catalog.clear()
	clips.clear()
	unit_bank.cache.clear()
	weapon_clips.clear()
