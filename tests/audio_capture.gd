extends SceneTree
## Desktop only. Run the game normally in an isolated profile and tap its output.
## AudioEffectCapture observes the mix before the master fader. Apply that fixed gain
## once to the recorded stream, then attenuate the monitoring feed for quiet QA.
var m
var output: FileAccess
var tap := AudioEffectCapture.new()
var fader := AudioEffectAmplify.new()
var mode: String
var stem: String
var next_log := 0.0
var start_ms: int
var frames := 0
var started := false
var finished_at := -1.0
var previous_label := ""
var action_after := 0.0
var music_state = ""
var last_gain = -1
var cue_count = 0
var meter = {}
var focus_state = ""
var ending := false
var loop_begin := -1.
var loop_report := 0
var failed := false

func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	stem = OS.get_environment("FOURFOLD_TACTICS_TAKE")
	mode = OS.get_environment("FOURFOLD_TACTICS_MODE")
	call_deferred("run")

func run():
	if stem.is_empty() or DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":
		printerr("Real desktop display, sound device and FOURFOLD_TACTICS_TAKE required.")
		quit(2)
		return
	print("HARDWARE ",DisplayServer.get_name()," ",AudioServer.get_driver_name()," ",AudioServer.get_mix_rate()," ", Engine.get_version_info().string)
	output = FileAccess.open(stem+".f32",FileAccess.WRITE)
	var initial = Time.get_ticks_usec()
	m = load("res://main.tscn").instantiate()
	# Desktop capture uses the normal background-listening option. It never
	# activates a window; the game still pauses audio on actual OS suspension.
	if "mute_unfocused" in m.profile:
		m.profile.mute_unfocused=false
	# This isolated test injects only the prescribed controls. Desktop input
	# and clicks destined for other applications must never drive a take.
	root.gui_disable_input = true
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	root.add_child(m)
	m.set_process_input(false)
	root.mode=Window.MODE_MINIMIZED
	print("READY_MS ",(Time.get_ticks_usec()-initial)/1000.)
	assert(m.profile.volatile_mode and not m.quiet and m.profile.volume == 80)
	fader.volume_db = AudioServer.get_bus_volume_db(0)
	tap.buffer_length = 5.
	var monitor := AudioEffectAmplify.new()
	monitor.volume_db = -80.
	AudioServer.add_bus_effect(0, fader)
	AudioServer.add_bus_effect(0, tap)
	AudioServer.add_bus_effect(0, monitor)
	print("MASTER ",fader.volume_db," dB, effects=",AudioServer.get_bus_effect_count(0))
	start_ms = Time.get_ticks_msec()
	m.executed.connect(command)
	process_frame.connect(step)
	if mode=="stress":
		stress()
	elif mode=="victory":
		victory()
	elif mode in ["locations","landmarks"]:
		fields(mode=="locations")
	elif mode=="states":
		states()
	elif mode=="sentry":
		sentry()

func command(c):
	print("MOVE ",snap()," ",m.g.turn," ",c," ",m.g.heroes[0].hp," ",m.g.heroes[1].hp," ",m.g.events.map(func(e):return [e.t,e.get("k",-1),e.get("dmg",0)]))

func snap():
	return snappedf((frames+tap.get_frames_available())/float(AudioServer.get_mix_rate()),.001)

func drain():
	var n := tap.get_frames_available()
	if n>0:
		output.store_buffer(tap.get_buffer(n).to_byte_array())
		frames += n

func step():
	if ending: return
	var now = snap()
	if tap.get_frames_available()>=4096: drain()
	if "director" in m.sound:
		var state = str([m.sound.focused,m.sound.background,m.sound.suspended])
		if state!=focus_state:
			print("FOCUS ",now," foreground/background/suspended ",state)
			focus_state=state
		var music=m.sound.director
		if music.phase!=music_state:
			music_state=music.phase
			print("SCORE ",now," ",music.phase)
		var reduced = int(m.sound.duck < .85)
		if reduced!=last_gain:
			last_gain=reduced
			print("DUCK ",now," ",reduced)
		if cue_count!=m.sound.pool.accepted:
			cue_count=m.sound.pool.accepted
			var active=m.sound.pool.active
			for i in active:
				if active[i].at>meter.get(i,0.):
					meter[i]=active[i].at
					print("SFX ",now," ",active[i].bus," ",active[i].key)
	if now>=next_log:
		print("COST ",now," ",Performance.get_monitor(Performance.TIME_FPS)," ",Performance.get_monitor(Performance.TIME_PROCESS)," ",Performance.get_monitor(Performance.AUDIO_OUTPUT_LATENCY)," ",OS.get_static_memory_usage()," ",tap.get_discarded_frames())
		next_log = now+2.
	if now>600. or Time.get_ticks_msec()-start_ms>720000:
		printerr("TIMEOUT")
		finish(1)
		return
	if mode in ["stress","victory","locations","landmarks","states","sentry"]:
		return
	if mode=="forest_loop" or mode.begins_with("region") or mode=="hall_loop":
		forest_loop(now)
		return
	if mode=="probe":
		if Time.get_ticks_msec()-start_ms>5000:
			finish()
		return
	if not started and now>=15.:
		started=true
		m.profile.hero=2
		m.deck=9
		m.opponent=5
		m.layout=1
		m.haste=false
		var stamp=Time.get_ticks_usec()
		m.start(2407,0,true,0)
		print("START ",now," ",(Time.get_ticks_usec()-stamp)/1000.," ms ",m.g.heroes[0].race," ",m.g.heroes[1].race)
	if not started: return
	var label = "play"
	if m.intro.active: label="sweep" if m.intro.age<0 else "duel"
	elif m.opening_hand.active: label="hand%d"%m.opening_hand.phase
	elif m.g.winner>=0: label="result" if m.wait<=0 else "finale"
	else: label="round%d.%d"%[m.g.round_number(),m.g.side]
	if label != previous_label:
		previous_label=label
		print("SCENE ",now," ",label)
	if m.opening_hand.active and m.opening_hand.phase==m.opening_hand.SELECT and m.opening_hand.elapsed>=1.2:
		var e=InputEventKey.new()
		e.keycode=KEY_ENTER
		e.pressed=true
		m.opening_hand.input(m,e)
	elif label=="result":
		if finished_at<0: finished_at=now
		if now-finished_at>10.:
			print("GAME_OVER ",m.g.winner," rounds=",m.g.round_number()," AI failures=",m.ai_failures)
			finish()
	elif label.begins_with("round") and m.g.side==0 and m.wait<=0 and m.queued_step.is_empty() and m.queued_hit.is_empty():
		if now < action_after: return
		var choice=m.g.choose()
		if choice[0]=="card": m.pick_card(choice[1])
		elif choice[0]=="hit" or choice[0]=="walk": m.select_unit(choice[1])
		m.command.callv(choice)
		action_after = now + .92

# Enter a normal battle and leave the player thinking on the first
# turn. The running game alone owns the playback clock. No seek or stitching.
func forest_loop(now):
	var director=m.sound.director
	var hall=mode=="hall_loop"
	var index=mode.trim_prefix("region").to_int() if mode.begins_with("region") else 0
	var key="hall" if hall else m.sound.Catalog.MAPS[index]
	if not started:
		if not hall and now<2.: return
		started=true
		if not hall:
			m.profile.hero=2
			m.deck=9
			m.opponent=5
			m.layout=1
			m.start(2407,index)
		loop_begin=snap()
		print("FOREST_BEGIN " if mode=="forest_loop" else "TRACK_BEGIN ",loop_begin," ",key)
		return
	if (not hall and (m.g.winner>=0 or m.g.turn!=1)) or director.current!=key or m.sound.suspended:
		push_error("Interrupted take %s"%str([director.current,m.sound.suspended,m.closing]))
		finish(1)
		return
	var p=director.decks[key].p
	if not p.playing or (key=="forest" and not p.stream is AudioStreamSynchronized):
		push_error("Missing live music")
		finish(1)
		return
	var elapsed=now-loop_begin
	var cycle=p.stream.get_sync_stream(0).get_length() if key=="forest" else p.stream.get_length()
	if elapsed>=loop_report:
		print("FOREST_CLOCK " if mode=="forest_loop" else "TRACK_CLOCK ",now," ",elapsed," ",p.get_playback_position()," ",cycle," ",-1 if hall else m.g.turn," ",director.phase)
		loop_report+=5
	if elapsed>=(2. if mode in ["forest_loop","region6"] else 1.)*cycle+13.:
		print("FOREST_END " if mode=="forest_loop" else "TRACK_END ",now," cycle=",cycle," key=",key)
		finish()


func finish(code=0):
	ending=true
	process_frame.disconnect(step)
	drain()
	print("TAP ",frames," frames, lost=",tap.get_discarded_frames()," wall_ms=",Time.get_ticks_msec()-start_ms)
	if "pool" in m.sound:
		print("POOL ",m.sound.pool.accepted," dropped=",m.sound.pool.refused," stolen=",m.sound.pool.stolen," peak=",m.sound.pool.peak)
	if tap.get_discarded_frames()>0 or frames==0 or output.get_error()!=OK:
		failed=true
	output.close()
	m.finish(1 if failed else code)


func wait_input():
	while m.wait>0. or not m.g.pending_magic.is_empty() or m.opening_hand.active or m.intro.active:
		await process_frame


func beat(seconds):
	await create_timer(seconds).timeout
	await wait_input()


func fixture(race=2):
	m.profile.hero=race
	m.deck=9 if race==2 else 5
	m.opponent=5 if race==2 else 9
	m.layout=1
	m.start(2407,0)
	m.g.obstacles=[]
	m.g.players[0].energy=10
	m.g.players[0].cap=10


# Use real scenic mode for an Ambience-only listening test. The second
# run keeps the usual mix and executes one public move per arranged board.
func fields(scenic):
	if scenic:
		for bus in ["Music","Combat","Voice","UI"]:
			m.profile.mix[bus]=0
		m.set_volume()
	await create_timer(1.).timeout
	m.profile.hero=2
	m.deck=9
	m.opponent=5
	m.layout=1
	var g=m.g
	for i in [0,1,3,4,5,6,7,2]:
		m.start(2407,i)
		m.scenic=scenic
		print("FIELD ",snap()," ",i," ",m.sound.director.current)
		if scenic:
			await create_timer(20.5).timeout
			if m.sound.ambience.previous<0 or m.sound.ambience.region!=i or m.sound.suspended:
				failed=true
				push_error("Missing ambience on field "+str(i))
			continue
		g.obstacles=[]
		g.heroes[0].ap=3
		var move=["walk",37,38]
		if i==g.Realm.GROVE:
			g.grass=[38]
		else:
			g.realm.cells=[38,42]
		match i:
			g.Realm.SOUL:
				g.heroes[0].hp-=3
			g.Realm.FIRE:
				g.realm.cells=[37,43]
				g.heroes[0].hp=1
				move=["end"]
			g.Realm.FLAG,g.Realm.DRUM:
				if i==g.Realm.DRUM: g.realm.cells=[37,43]
				g.spawn(4,1,38)
				g.heroes[0].w=0
				g.heroes[0].dur=3
				move=["hit",37,38]
			g.Realm.RAIL,g.Realm.MIRROR:
				var unit=g.spawn(5,0,38)
				move=["travel",38,g.realm.destination(g,unit)]
		m.sync()
		await beat(2.3)
		m.command.callv(move)
		await beat(2.4)
		var effect="grass" if i==0 else "effect"+str(i)
		if effect not in m.sound.last_fx or m.sound.suspended:
			failed=true
			push_error("Missing public sound "+effect)
		if i==g.Realm.MIRROR and ("cast71" in m.sound.last_fx or "arrival7" not in m.sound.last_fx):
			failed=true
			push_error("Mirror arrival must have its own sound")
		if i==g.Realm.FIRE:
			if g.winner!=1 or "final" not in m.sound.last_fx or "defeat" not in m.sound.last_fx:
				failed=true
				push_error("Final fire damage or result missing")
			await create_timer(8.).timeout
	print("FIELDS_END ",snap()," ",mode," failed=",failed)
	finish()


# A controlled board. Both lines must come from real deployment and
# combat commands. Only the opposing sentry falls to the drum-enhanced attack.
func sentry():
	await create_timer(1.).timeout
	m.profile.hero=2
	m.deck=9
	m.opponent=5
	m.layout=1
	m.start(2407,6)
	var g=m.g
	g.obstacles=[]
	g.realm.cells=[37,43]
	g.players[0].energy=10
	g.players[0].cap=10
	g.players[0].hand=[89]
	g.spawn(89,1,46).hp=1
	g.heroes[0].w=2
	g.heroes[0].dur=3
	m.sync()
	await beat(6.)
	m.pick_card(0)
	await beat(.35)
	m.command("card",0,38)
	await sentry_cue("in")
	await beat(3.2)
	m.command("hit",37,46)
	await sentry_cue("out")
	await beat(3.)
	if 38 not in g.units or g.units[38].k!=89 or 46 in g.units or not g.realm.used.has(37):
		failed=true
		push_error("Sentry fixture did not resolve")
	print("SENTRY_END ",snap()," failed=",failed)
	finish()


func sentry_cue(tag):
	var player=m.sound.troop_speech
	var deadline=snap()+2.5
	while snap()<deadline:
		if player.playing and player.stream.resource_path.ends_with("/89_"+tag+".ogg"):
			print("SENTRY ",snap()," ",player.stream.resource_path)
			return
		await process_frame
	failed=true
	push_error("Missing sentry cue "+tag)


func states():
	await create_timer(1.).timeout
	var g=m.g
	m.opponent=5
	m.layout=1
	for key in ["curse","protection","guard","armour","shatter","cast71"]:
		var card={"curse":115,"protection":112,"cast71":71}.get(key,-1)
		m.profile.hero=m.DB.CARDS[card].race if card>=0 else 2
		m.deck=m.DB.ROUTES[m.profile.hero][1]
		m.start(2407,4)
		g.obstacles=[]
		g.players[0].energy=10
		g.players[0].cap=10
		print("STATE ",snap()," ",key)
		if card>=0:
			g.players[0].hand=[card]
			if card==115: g.spawn(4,1,39)
			if card==71: g.spawn(5,0,38)
		else:
			var target=g.spawn(4,1,38)
			target.armor=4 if key=="armour" else 0
			target.shield=key=="shatter"
			g.heroes[0].w=2
			g.heroes[0].dur=3
			if key=="guard": g.spawn(83,1,39).soul=true
		m.sync()
		await beat(2.1)
		if card>=0:
			m.pick_card(0)
			await beat(.3)
			m.command("card",0,38,false,39 if card in [71,115] else -1)
		else:
			m.command("hit",37,38)
		await beat(2.25)
		for cue in ["curse","protection","guard","armour","shatter","cast71"]:
			if (cue==key)!=(cue in m.sound.last_fx):
				failed=true
				push_error("Expected %s, got %s"%[key,m.sound.last_fx.keys()])
	print("STATES_END ",snap()," failed=",failed)
	finish()


# Three controlled boards exercise real rules, cues and animations. Keep the
# authored stress fixture separate from the untouched 21-round duel.
func stress():
	await create_timer(2.).timeout
	fixture()
	await wait_input()
	print("CHECKPOINT ",snap()," rockfall")
	var tiles = [39,38,40,30,48]
	for i in tiles.size():
		var u=m.g.spawn([55,93,5,96,46][i],1,tiles[i])
		u.hp=3
	m.g.players[0].hand=[103]
	m.sync()
	await beat(.8)
	m.pick_card(0)
	await beat(.5)
	m.command("card",0,39)
	await beat(1.9)
	var fallen = tiles.filter(func(z): return z not in m.g.units).size()
	print("CHECKPOINT ",snap()," fallen=",fallen)
	if fallen!=5:
		failed=true
		push_error("Rockfall fixture did not resolve")
	fixture(0)
	await wait_input()
	print("CHECKPOINT ",snap()," healing")
	m.g.players[0].hand=[46]
	m.g.heroes[0].hp-=4
	for z in [29,39,47]:
		var u=m.g.spawn(4,0,z)
		u.hp-=4
	m.sync()
	await beat(.45)
	m.pick_card(0)
	await beat(.42)
	m.command("card",0,38)
	await beat(2.2)
	var wards=m.g.units.values().filter(func(u):return u.shield).size()
	print("CHECKPOINT ",snap()," wards=",wards)
	if wards!=4:
		failed=true
		push_error("Group heal fixture did not resolve")
	fixture()
	await wait_input()
	var hero=m.g.heroes[0]
	hero.w=3
	hero.dur=1
	var target=m.g.spawn(4,1,38)
	target.hp=6
	m.sync()
	await beat(.55)
	print("CHECKPOINT ",snap()," heavy")
	m.command("hit",37,38)
	await beat(2.5)
	print("CHECKPOINT ",snap()," heavy_hp=",target.hp)
	if target.hp>=0 or hero.w!=-1:
		failed=true
		push_error("Axe fixture did not resolve")
	# A deliberately saturated mixer burst. Only this section calls the
	# presentation API directly. It is excluded from the game comparison.
	print("CHECKPOINT ",snap()," mixer")
	m.profile.volume=100
	m.set_volume()
	fader.volume_db=AudioServer.get_bus_volume_db(0)
	print("FADER ",snap()," ",fader.volume_db)
	for j in 18:
		for k in m.DB.ARMY:
			m.sound.unit(k,"loss",-3.,38)
			m.sound.unit(k,"attack",-3.,41)
		for k in m.DB.BUILDINGS:
			m.sound.unit(k,"work",-7.,40)
		for k in m.DB.WEAPONS:
			for phase in m.sound.STAGES:
				m.sound.weapon(k,phase,1.,42)
		for key in ["tap","draw","play","shatter","heal","armour","heavy","hit","trap","ward"]:
			m.sound.fx(key)
		m.sound.announce("skill",0)
		await create_timer(.115).timeout
	print("CHECKPOINT ",snap()," end_mixer")
	m.profile.volume=80
	m.set_volume()
	fader.volume_db=AudioServer.get_bus_volume_db(0)
	print("FADER ",snap()," ",fader.volume_db)
	m.lobby()
	await beat(1.7)
	await victory()


func victory():
	# Official puzzle 3, unmodified board and hand. Solve it through command().
	m.strategy=m.Campaign.PUZZLE
	m.stage=2
	m.start(2407,0,true,0)
	while m.intro.active:
		await process_frame
	if not m.story_view.panel.is_empty():
		m.story_view.close(m)
	await beat(1.1)
	print("CHECKPOINT ",snap()," puzzle ",m.g.players[0].hand)
	m.pick_card(0)
	await beat(.7)
	m.command("card",0,41)
	await beat(1.25)
	m.prepare_skill()
	await beat(.48)
	m.command("skill",-1,41)
	await wait_input()
	print("CHECKPOINT ",snap()," victory=",m.g.winner)
	if m.g.winner!=0:
		failed=true
		push_error("Puzzle did not win")
	await create_timer(9.18).timeout
	finish()
