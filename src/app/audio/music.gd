extends RefCounted
## A single synchronized playback owns both forest stems. Changing intensity
## never starts, seeks or delays a turn. The hall retains its place off screen.
const Catalog = preload("res://src/app/audio/catalog.gd")
# Bar 1 starts at frame 0. Both parts carry the same 42-bar tempo map.
const FOREST_TEMPO = 72.
const FOREST_BARS = 42
const BAR = 4.*60./FOREST_TEMPO
const HOLD = 10.
const CROSSFADE = 1.38
const LOW = 9
const RECOVER = 14
var decks := {}
var bookmarks := {}
var current = ""
var phase = ""
var layer = 0.
var level = .5
var age = 0.
var duck = 1.
var paused = false


func build(key):
	if key == "hall":
		var hall = Catalog.looped(Catalog.SAMPLE+"covenant.ogg")
		return hall if hall else Catalog.looped(Catalog.ROOT+"hall.ogg")
	if key == "forest":
		var base = Catalog.looped(Catalog.SAMPLE+"old_road.ogg")
		var pulse = Catalog.looped(Catalog.SAMPLE+"undertow.ogg")
		if base and pulse and absf(base.get_length()-pulse.get_length()) < .0001 and absf(base.get_length()-FOREST_BARS*BAR)<.0001:
			var pair = AudioStreamSynchronized.new()
			pair.stream_count = 2
			pair.set_sync_stream(0,base)
			pair.set_sync_stream(1,pulse)
			pair.set_sync_stream_volume(1,-80.)
			return pair
		if base:
			return base
	# Canyon keeps the original project cue exclusively. Any damaged or
	# missing regional resource also falls back to the local release track.
	elif key in Catalog.MAPS and key!="canyon":
		var score=Catalog.looped(Catalog.REGIONS+key+"_score.ogg")
		if score:
			return score
	return Catalog.looped(Catalog.ROOT+"duel.ogg")


func to(s, key):
	if current == key:
		return
	current = key
	if paused:
		# No audio callback will advance a crossfade while suspended.
		for old in decks.keys():
			if old != key:
				retire(old)
	if key == "":
		phase = "finale"
		return
	if key == "hall":
		phase = "hall"
	else:
		phase = "sweep"
		layer = 0.
		age = 0.
	if decks.has(key):
		return
	# Only the outgoing layer and the new deck can be alive, even on a
	# sequence of faster-than-crossfade scene transitions.
	if decks.size()>1:
		var loudest=decks.keys()[0]
		for old in decks:
			if decks[old].fade>decks[loudest].fade:
				loudest=old
		for old in decks.keys():
			if old!=loudest:
				retire(old)
	var track = build(key)
	if not track:
		return
	var p = s.player()
	p.bus = "Music"
	p.volume_linear = 0.
	p.stream = track
	decks[key] = {"p":p, "fade":0.}
	p.play(bookmarks.get(key,0.))
	p.stream_paused = paused


func reset_battle():
	# A same-realm rematch must not inherit a dying cue, beat or playback head.
	for key in decks.keys():
		if key != "hall":
			retire(key)
	if current != "hall":
		current = ""
	layer = 0.
	age = 0.


func retire(key):
	var p = decks[key].p
	if key == "hall" and p.playing:
		bookmarks[key] = fmod(p.get_playback_position(),maxf(.01,p.stream.get_length()))
	p.stop()
	p.stream = null
	p.queue_free()
	decks.erase(key)


func set_paused(value):
	paused = value
	for key in decks.keys():
		if value and key != current:
			retire(key)
		else:
			decks[key].p.stream_paused = value


func evaluate(round_no, visible_hp, dt):
	age += dt
	var next = "middle" if round_no >= 4 else "opening"
	if visible_hp<=LOW or (phase=="tension" and visible_hp<RECOVER):
		next = "tension"
	if phase not in ["opening","middle","tension"] or (next!=phase and age>=HOLD):
		phase = next
		age = 0.


func update(s, dt, duck_gain, modal):
	if paused:
		return
	var game = s.get_parent()
	var target = .51
	var beat = 0.
	if current == "hall":
		if game.book or game.hud.section in ["decks","editor","cards","library","archive"] or game.story_view.panel!="":
			target = .34
		elif game.hud.section == "heroes":
			target = .56
		elif game.hud.section=="setup":
			target = .55 if game.strategy==game.Campaign.FESTIVAL else .39
	elif current in Catalog.MAPS:
		if game.intro.active and game.intro.age<0.:
			phase = "sweep"
		elif game.intro.active or not game.story_view.panel.is_empty():
			if phase == "sweep":
				s.fx("face")
			if game.story_view.panel!="goal":
				phase = "versus"
		elif not modal:
			# visible_life accounts for outstanding projectile and wound cues.
			# Do not read the opponent, occupancy, commands, RNG or a future winner.
			evaluate(game.g.round_number(),game.hud.visible_life(game.g.heroes[0]),dt)
		target = {"sweep":.21,"versus":.35,"opening":.41,"middle":.45,"tension":.49}.get(phase,.4)
		# Pizzicato and harp already carry the meter in the base.
		# Ride the written accents into the mix over approximately one bar.
		if current=="forest":
			beat = {"opening":.23,"middle":.56,"tension":.92}.get(phase,0.)
		if current=="canyon":
			target*=1.14
		if game.strategy==game.Campaign.PUZZLE:
			target*=.86
		elif game.strategy==game.Campaign.STORY:
			target*=.89 if game.story_view.panel!="" else 1.
		elif game.strategy==game.Campaign.FESTIVAL and phase=="versus":
			target*=1.09
	if modal:
		target *= .68
	level = move_toward(level,target,dt*.29)
	layer = move_toward(layer,beat,dt/BAR)
	duck = duck_gain
	for key in decks.keys():
		var d = decks[key]
		var out = key!=current
		var duration = .64 if current=="" else CROSSFADE
		d.fade = move_toward(d.fade,0. if out else 1.,dt/duration)
		var stream = d.p.stream
		if stream is AudioStreamSynchronized:
			stream.set_sync_stream_volume(1,linear_to_db(maxf(.0001,layer)))
		d.p.volume_linear = sin(d.fade*PI*.5) * level * duck
		if out and d.fade <= 0.:
			retire(key)


func clear():
	for key in decks.keys():
		retire(key)
	bookmarks.clear()
	current = ""
