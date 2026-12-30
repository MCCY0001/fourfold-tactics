extends SceneTree
## Exercise the real scene and mixer APIs even with the CI dummy driver.
## These are behavioral checks. For rendered audio see audio_capture.gd.
const Catalog = preload("res://src/app/audio/catalog.gd")
const Store = preload("res://src/app/profile.gd")
var m
var s
var g
var checks = 0
var errors = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func check(ok, message):
	checks += 1
	if not ok:
		errors += 1
		if errors < 20:
			printerr("FAIL ",message)


func scene():
	m.start(2407,0)
	m.wait = 0.
	s.reset()
	g.obstacles=[]
	g.events.clear()
	g.heroes[0].ap = 3


func assets():
	for key in Catalog.BUSES:
		var i = AudioServer.get_bus_index(key)
		check(i>0 and AudioServer.get_bus_send(i)==Catalog.BUSES[key] and AudioServer.get_bus_index(Catalog.BUSES[key])<i,key)
	var old = AudioServer.bus_count
	var effects = AudioServer.get_bus_effect_count(0)
	Catalog.install()
	check(AudioServer.bus_count==old and effects==AudioServer.get_bus_effect_count(0),"no duplicate buses or limiter")
	var offset = 0
	var seen = {}
	for key in Catalog.Takes.INDEX:
		var pair = Catalog.Takes.INDEX[key]
		var clip = s.catalog.take(key)
		check(pair[0]==offset and pair[1]>0,["contiguous frames",key])
		check(clip and clip.mix_rate==32000 and not clip.stereo and clip.format==AudioStreamWAV.FORMAT_16_BITS,key)
		if not clip:
			continue
		check(clip.data.size()==2*pair[1] and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,["slice size",key])
		check(clip.data.decode_s16(0)==0 and clip.data.decode_s16(clip.data.size()-2)==0,["slot edges",key])
		check(not seen.has(hash(clip.data)) and clip.data.count(0)<clip.data.size()*.99,["unique",key])
		seen[hash(clip.data)]=true
		offset+=pair[1]
	check(offset*2==s.catalog.pcm.size() and s.catalog.slices.size()<=32,"bounded cache")
	var broken=Catalog.new()
	check(not broken.attach(null) and not broken.attach(AudioStreamWAV.new()) and broken.take("tap0")==null,"truncated bank refused")
	check(not s.unit_bank.resolve(-1,"realm") and not s.unit_bank.resolve(88,"realm") and not s.unit_bank.resolve(4,"missing"),"invalid bank lookup")
	check(not Catalog.stream("res://assets/audio/grove/absent.ogg"),"missing resource")
	check(s.replacement("missing",s.clips.tap)==s.clips.tap,"overlay fallback")
	check(s.weapon_clips.size()==24 and s.channels.size()==14,"original capacity and rack")
	for key in Catalog.SCORE.values()+["canopy","weir"]:
		var track = Catalog.stream(Catalog.SAMPLE+key+".ogg")
		check(track and track.get_length()>3.,key)
	for key in Catalog.VARIANTS:
		var last = ""
		for i in 24:
			var choice=s.pool.variant(key)
			check(last!=choice and s.catalog.take(choice),[key,"no repeats"])
			s.pool.remember(key,choice)
			last=choice
	for key in Catalog.LOCAL:
		check(Catalog.bus_for(key)=="Ambience" and s.catalog.take(key),key)
	for k in [55,93,44,56]:
		check(s.catalog.take("u%d_deploy"%k),["identity",k])
	for k in [147,35]:
		for stage in s.STAGES:
			check(s.catalog.take("w%d_%s"%[k,stage]),[k,stage])


func settings():
	var tmp = "user://audio-test-%s.cfg"%Time.get_ticks_usec()
	var cfg=ConfigFile.new()
	cfg.set_value("settings","volume",53)
	cfg.set_value("settings","quiet",true)
	cfg.set_value("audio","Combat",201)
	cfg.set_value("audio","UI",-7)
	cfg.set_value("audio","Voice","x")
	cfg.save(tmp)
	var profile=Store.new()
	profile.path=tmp
	profile.read_data(m)
	check(m.quiet and profile.volume==53 and profile.mix=={"Music":100,"Combat":100,"UI":0,"Voice":100,"Ambience":100},"v2 storage and bad values")
	check(profile.guide_done and not profile.guide_enabled,"old saves do not reopen the tutorial")
	profile.guide_done=false
	profile.guide_enabled=true
	profile.mix.Music=40
	profile.mix.Ambience=10
	profile.mute_unfocused=false
	check(profile.save(m),"save independent mix")
	var copy=Store.new()
	copy.path=tmp
	copy.read_data(m)
	check(copy.mix==profile.mix and copy.volume==53 and m.quiet and not copy.mute_unfocused,"settings roundtrip")
	check(copy.guide_enabled and not copy.guide_done,"mix and first-battle preferences survive one save")
	DirAccess.remove_absolute(tmp)
	m.quiet=false
	m.set_volume()
	m.settings_action("mixer")
	check(m.hud.mix_open,"open panel")
	for i in range(1,6):
		var bus=m.hud.MIX_GROUPS[i]
		m.mix_action("mix_%d_5"%i)
		var index = AudioServer.get_bus_index(bus)
		check(m.profile.mix[bus]==50 and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(index)),.5),bus+" gain")
		if i==1:
			check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Stinger"))),.5),"stingers respect music volume")
		for j in 5:
			m.mix_action("mix_%d_down"%i)
		check(AudioServer.is_bus_mute(index),bus+" mute")
		m.mix_action("mix_%d_up"%i)
		check(not AudioServer.is_bus_mute(index),bus+" unmute")
	m.mix_action("mix_defaults")
	m.mix_action("mix_mute")
	check(m.quiet and s.suspended and AudioServer.is_bus_mute(0),"master mute")
	m.mix_action("mix_mute")
	m.mix_action("mix_back")
	check(not m.hud.mix_open and not s.suspended and m.profile.volume==80,"back to play")
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(s.suspended and s.director.paused,"focus loss")
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(s.suspended,"focus cannot override OS pause")
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not s.suspended,"resume")
	var device=m.handheld
	m.handheld=false
	m.mix_action("mix_focus")
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not s.suspended,"desktop listening")
	m.handheld=true
	s.suspend_if_needed()
	check(s.suspended,"handheld focus always wins")
	m.handheld=device
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	m.mix_action("mix_defaults")


func tracks():
	var d=s.director
	s._process(1.5)
	var original=d.decks.hall.p
	m.hud.go("settings")
	s._process(.1)
	check(d.decks.hall.p==original and d.current=="hall","same hall voice")
	m.hud.go("home")
	m.start(2407,0,true,0)
	s._process(.35)
	check(d.decks.size()==2 and d.decks.hall.p.volume_linear>0. and d.decks.forest.p.volume_linear>0.,"overlap")
	check(d.phase=="sweep" and s.ambience.active,"ambience on sweep")
	original=d.decks.forest.p
	var stream=original.stream
	check(stream is AudioStreamSynchronized and stream.stream_count==2,"one playback clock")
	check(d.FOREST_BARS==42 and d.FOREST_TEMPO==72., "forest meter")
	for i in 2:
		var part = stream.get_sync_stream(i)
		check(absf(part.get_length()-140.)<.0001,["42 common-time bars",i])
		check(part.loop and part.loop_offset==0.,["wrap at the start of the bar",i])
	check(stream.get_sync_stream(0).loop and stream.get_sync_stream(1).loop and absf(stream.get_sync_stream(0).get_length()-stream.get_sync_stream(1).get_length())<.0001,"matching stem lengths")
	m.intro.age=.1
	s._process(1.6)
	check(d.phase=="versus" and d.decks.size()==1 and s.last_fx.has("face"),"retire after crossfade")
	m.intro.clear()
	s._process(.25)
	check(d.phase=="opening","opening")
	s._process(1.)
	check(is_equal_approx(d.layer,.23) and d.decks.forest.p==original,"opening pulse, unchanged player")
	d.evaluate(4,8,1.)
	check(d.phase=="opening","hold")
	d.evaluate(4,8,10.)
	check(d.phase=="tension","public hp")
	d.evaluate(5,12,11.)
	check(d.phase=="tension","hysteresis")
	d.evaluate(5,14,.2)
	check(d.phase=="middle","recover")
	m.g.heroes[0].hp=5
	d.age=12.
	m.queue_cue({"t":"hit","z":37,"id":m.g.heroes[0].id,"before":20},1.)
	s._process(.1)
	check(d.phase=="opening","do not anticipate in-flight damage")
	m.cues.clear()
	d.age=12.
	s._process(3.1)
	check(d.phase=="tension" and d.layer>.8 and stream.get_sync_stream_volume(1)>-2,"pulse")
	check(d.decks.forest.p==original and original.stream==stream,"phase changes never restart the score")
	m.lobby()
	s._process(2.)
	check(not s.ambience.air and d.decks.size()==1 and d.current=="hall","return to bookmarked hall")
	for i in [0,0,4,0]:
		m.start(44,i)
		s._process(1.8)
		check(d.decks.size()==1 and s.ambience.active and s.ambience.region==i and d.current==Catalog.MAPS[i],["map change",i])
	m.lobby()
	s._process(2.)


func muted_transitions():
	for inactive in [true,false]:
		m.profile.mute_unfocused=true
		m.start(2407,0)
		s._process(2.)
		if inactive:
			s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		else:
			m.quiet=true
			m.set_volume()
		m.lobby()
		check(s.director.decks.keys()==["hall"] and not s.ambience.air,"retire paused forest")
		m.start(2407,0)
		check(s.director.decks.keys()==["forest"] and s.ambience.active and not s.ambience.air,"retire paused hall")
		m.start(2407,1)
		check(s.director.decks.keys()==["fjord"] and not s.ambience.air,"clear weir in paused change")
		m.quiet=false
		s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		m.set_volume()
		s._process(.05)
		check(not s.suspended and s.director.decks.size()==1,"unmute only current")
		m.lobby()
		s._process(2.)


func turn_cues():
	scene()
	for side in [1,0]:
		s.reset()
		m.wait = 0.
		if side == 0:
			g.players[0].pile.clear()
			m.haste = true
		for key in ["lift","card","tap"]:
			s.fx(key)
		m.command("end")
		check(g.side==side and (side==1 or g.pending_fatigue>0),"normal and fatigue turns")
		var cues = s.pool.active.keys().filter(func(i): return s.pool.active[i].key=="turn")
		check(cues.size()==1 and s.pool.active.size()==3,"one cue in a full UI pool")
		for i in cues:
			var channel = s.channels[i]
			var pair = channel.stream
			check(channel.bus=="UI" and (channel.pitch_scale>1.)==(side==0),"distinct side and bus")
			check(pair is AudioStreamSynchronized and pair.stream_count==2 and pair.get_sync_stream(0)==s.clips.turn and pair.get_sync_stream(1)==s.catalog.take("turn"+str(side)),"bell and stone")
		var accepted = s.pool.accepted
		m.command("end")
		check(s.pool.accepted==accepted,"blocked command does not replay")
	m.haste = false
	s.reset()
	m.profile.mix.UI = 0
	s.turn_start()
	check(s.pool.active.is_empty(),"turn respects UI mute")
	m.profile.mix.UI = 100


func concurrency():
	scene()
	var state=g.rng.state
	var rng_before=122
	seed(rng_before)
	var first=randi()
	seed(rng_before)
	var clip=s.clips.hit
	for i in 11:
		var group=["Combat","Units","Weapons"][i%3]
		s.play_clip("low%d"%i,clip,-20.,1.,group,"low%d"%i)
	check(s.pool.active.size()==11,"eleven spatial slots")
	for key in ["card","lift","tap"]:
		s.fx(key)
	check(s.pool.active.size()==14,"fixed pool")
	s.fx("heavy")
	check(s.pool.stolen>=1 and s.last_fx.has("heavy"),"priority preemption")
	var previous=s.pool.accepted
	for i in 50:
		s.fx("tap")
		s.fx("heavy")
		s.unit(55,"idle")
	check(s.pool.accepted==previous and s.pool.peak<=14,"burst is bounded")
	check(s.pool.active.values().any(func(t):return t.key=="heavy"),"low priority cannot steal heavy")
	check(g.rng.state==state and first==randi(),"presentation streams are independent")
	s.reset()
	for i in 15:
		s.unit([55,93,4][i%3],"loss")
	check(s.pool.active.size()==1,"group deaths")
	s.reset()
	s.fx("heal")
	s.fx("spring")
	check(s.pool.active.size()==1,"healing coalesces")
	s.reset()
	s.fx("tap")
	var played = s.pool.previous.tap
	for i in 6:
		s.fx("tap")
	check(s.pool.previous.tap==played,"cooldown cannot consume a variant")
	s.pool.last.erase("tap")
	s.fx("tap")
	check(s.pool.previous.tap!=played,"next audible click is different")
	s.reset()
	s.fx("missing")
	s.weapon(-1,"no",1.)
	check(s.last_fx.is_empty(),"unknown ids are silent")
	s.unit(55,"move",-7,37)
	var p=s.channels[s.pool.active.keys()[0]]
	check(p is AudioStreamPlayer2D and p.position.x<800 and p.bus=="Units","left pan")
	s.fx("tap")
	check(s.channels[0].bus=="UI" and s.channels[0] is AudioStreamPlayer,"stable UI")
	m.profile.mix.Combat=0
	m.set_volume()
	check(not p.playing and AudioServer.is_bus_mute(AudioServer.get_bus_index("Combat")),"combat clears its children")
	m.profile.mix.Combat=100
	m.set_volume()


func voice():
	scene()
	var u=g.spawn(55,0,38)
	m.sync()
	s.say("intro",2)
	s.troop_line(55,false,u.id)
	check(s.speech.playing and not s.troop_speech.playing and not s.voices.reserve.is_empty(),"hero owns the floor")
	s._process(.2)
	check(s.duck<.5,"smooth duck")
	s.announce("fullHand",0,1.,8)
	s.announce("fullHand",0,1.,8)
	check(s.voices.queue.size()==1,"one announcement")
	m.battle_settings=true
	s._process(.05)
	check(s.speech.stream_paused,"modal pause")
	m.battle_settings=false
	m.tick+=3.
	s.speech.stop()
	s._process(1.1)
	check(s.duck==1. and s.voices.queue.is_empty() and s.voices.reserve.is_empty(),"empty after expiry")
	s.troop_line(55,false,u.id)
	check(s.troop_speech.playing,"soldier heard")
	s.announce("skill",0)
	s._process(.04)
	check(s.speech.playing and not s.troop_speech.playing,"skill pre-empts soldier")
	s.announce("empty",0,.8)
	g.turn+=1
	s._process(.1)
	check(s.voices.queue.is_empty(),"stale turn")
	s.stop_voice()
	s.troop_line(93,true)
	s.result(false)
	check(not s.voices.busy(s) and s.voices.reserve.is_empty() and s.voices.closed,"battle result recycles voice")
	var count=s.pool.accepted
	s.result(false)
	check(count==s.pool.accepted,"no duplicate end")
	m.lobby()
	check(s.pool.active.is_empty() and s.voices.queue.is_empty(),"lobby clears fx")
	scene()
	s.announce("empty",0)
	m.quiet=true
	m.set_volume()
	s.fx("hit")
	s.say("intro",2)
	check(s.voices.queue.is_empty() and not s.voices.busy(s) and s.last_fx.is_empty(),"mute")
	m.quiet=false
	m.set_volume()


func privacy():
	scene()
	g.grass=[41,42]
	var u=g.spawn(55,1,41)
	u.ap=3
	m.sync()
	check(g.concealed(u),"hidden fixture")
	s.unit_bank.cooldown=0.
	check(s.unit_bank.idle(m,1.)==-1,"no hidden idle")
	s.troop_line(55,false,u.id)
	check(not s.troop_speech.playing and s.voices.reserve.is_empty(),"no hidden voice")
	g.side=1
	var rng_state=g.rng.state
	m.command("walk",41,42)
	check(u.z==42 and m.cues.any(func(t):return t.event.t=="arrival"),"hidden walk really happened")
	m.tick+=1.
	m.advance_visuals()
	check(s.last_fx.is_empty() and s.pool.active.is_empty() and g.rng.state==rng_state,"no step, no rustle, no random draw")
	g.events.clear()
	u.shield=true
	s.snapshot()
	g.hit(u.z,3)
	m.play_events("arrival",{},1.)
	m.advance_visuals()
	check(not u.shield and s.last_fx.is_empty(),"concealed shield")
	g.hit(u.z,1)
	m.play_events("arrival",{},1.)
	m.advance_visuals()
	check(s.last_fx.is_empty(),"concealed wound")
	g.hit(u.z,50)
	m.play_events("arrival",{},1.)
	m.advance_visuals()
	check(not g.units.has(42) and s.last_fx.is_empty() and not s.voices.busy(s),"concealed death")


func hidden_support():
	scene()
	g.grass=[41,42]
	g.side=1
	var u=g.spawn(4,1,41)
	u.ap=3
	var flag=g.spawn(142,1,32)
	m.sync()
	m.command("walk",41,42)
	check(u.z==42 and g.active_structures.has(flag.id),"concealed flag actually fired")
	m.tick+=1.
	m.advance_visuals()
	check(s.last_fx.is_empty(),"hidden walk cannot sound via flag")
	scene()
	g.grass=[41,42]
	var hidden=g.spawn(4,1,41)
	var lamp=g.spawn(83,1,32)
	lamp.soul=true
	m.sync()
	for amount in [1,10]:
		g.events.clear()
		g.active_structures.clear()
		s.snapshot()
		g.hit(hidden.z,amount)
		m.play_events("arrival",{},1.)
		m.tick+=1.
		m.advance_visuals()
		check(lamp.id in g.active_structures and lamp.soul==(amount==10),"lamp blocks then collects")
		check(s.last_fx.is_empty(),"no sound from a concealed target's lamp")


func contacts():
	for kind in ["ward","armour","flesh","heavy","guard"]:
		scene()
		var u=g.spawn(4,1,38)
		u.hp=18
		u.shield=kind=="ward"
		u.armor=6 if kind=="armour" else 0
		if kind=="guard":
			g.spawn(83,1,39).soul=true
		var h=g.heroes[0]
		h.w=37 if kind=="heavy" else 2 if kind=="guard" else 0
		h.dur=3
		m.sync()
		g.simulate("hit",37,38)
		check(s.last_fx.is_empty() and u.hp==18,"preview has no voice")
		m.command("hit",37,65)
		check(not s.last_fx.has("hit") and not s.last_fx.has("heavy") and h.dur==3,"invalid attack")
		m.command("hit",37,38)
		var at=m.cues.filter(func(t):return t.event.has("strike"))[0].time
		m.tick=at-.005
		m.advance_visuals()
		var key="weapon_%d_contact"%h.w
		check(not s.last_fx.has(key) and not s.last_fx.has("armour") and not s.last_fx.has("shatter"),"no early contact")
		m.tick=at+.005
		m.advance_visuals()
		var tags=s.last_fx
		check(tags.has("guard")==(kind=="guard"),[kind,"one unarmoured guard",tags.keys()])
		check(tags.has("shatter")==(kind=="ward") and tags.has("armour")==(kind=="armour"),[kind,"distinguish defence",tags.keys()])
		check(tags.has(key)==(kind in ["flesh","heavy"]) and tags.has("heavy")==(kind=="heavy"),[kind,"actual damage",tags.keys()])
		var number=s.pool.accepted
		m.advance_visuals()
		check(s.pool.accepted==number,"redraw is silent")


func knockback():
	scene()
	var hero=g.heroes[0]
	hero.w=164
	hero.dur=3
	var target=g.spawn(4,1,38)
	target.shield=true
	g.traps[39]={"s":0,"k":13}
	m.sync()
	m.command("hit",37,38,true)
	var strikes=m.cues.filter(func(t):return t.event.has("strike"))
	var breaks=m.cues.filter(func(t):return t.event.t=="defence_audio")
	var traps=m.cues.filter(func(t):return t.event.t=="trigger")
	check(strikes.size()==1 and breaks.size()==1 and traps.size()==1 and target.z==39,"ward, push and trap")
	if strikes and breaks and traps:
		check(breaks[0].event.z==38 and is_equal_approx(breaks[0].time,strikes[0].time) and breaks[0].time<traps[0].time,"ward on initial strike")
		m.tick=strikes[0].time+.001
		m.advance_visuals()
		check(s.last_fx.has("shatter") and not s.last_fx.has("armour") and not s.last_fx.has("trap"),"no false armour")
	scene()
	g.heroes[0].shield=true
	g.traps[38]={"s":1,"k":13}
	m.sync()
	m.command("walk",37,38)
	breaks=m.cues.filter(func(t):return t.event.t=="defence_audio")
	traps=m.cues.filter(func(t):return t.event.t=="trigger")
	check(breaks.size()==1 and traps.size()==1 and breaks[0].event.z==38 and is_equal_approx(traps[0].time,breaks[0].time),"walking into a trap")


func integrated_controls():
	scene()
	m.battle_settings=true
	var initial=m.guide.active(m)
	m.settings_action("mixer")
	m.mix_action("mix_3_4")
	m.system_back()
	check(not m.hud.mix_open and m.battle_settings and m.profile.mix.Ambience==40,"back to battle settings")
	check(m.guide.active(m)==initial,"audio panel cannot change the tutorial")
	m.settings_action("guide_notes")
	m.settings_action("mixer")
	check(m.guide.notes_open and not m.hud.mix_open,"notes own their input")
	m.system_back()
	check(m.battle_settings and not m.guide.notes_open,"notes close independently")
	m.settings_action("resume")
	m.mix_action("mix_defaults")
	var p=g.players[0]
	p.hand=[4]
	p.energy=0
	s.pool.clear(s.channels)
	s.last_fx.clear()
	check(not m.pick_card(0) and "refuse" in s.last_fx and "lift" not in s.last_fx,"guide refusal only")
	p.energy=10
	check(m.pick_card(0) and "lift" in s.last_fx and "card" not in s.last_fx,"pick up without playing")
	m.cancel()
	check("cancel" in s.last_fx and p.hand==[4] and "card" not in s.last_fx,"cancel leaves hand intact")
	m.battle_settings=true
	m.settings_action("mixer")
	m.lobby()
	check(not m.hud.mix_open and not m.battle_settings,"no mixer over the next lobby")
	m.profile.hero=5
	m.deck=m.DB.ROUTES[5][0]
	scene()
	p=g.players[0]
	p.energy=5
	p.hand=[71]
	g.spawn(4,0,38)
	m.sync()
	check(m.pick_card(0),"start a two-stage blink")
	m.play_card(38)
	m.cancel()
	check("cancel" in s.last_fx and m.anchor<0 and m.chosen==0,"back one target with audio")
	m.play_card(38)
	s.pool.clear(s.channels)
	s.last_fx.clear()
	m.hud.buttons={"abort":Rect2(70,600,180,66)}
	var input=InputEventMouseButton.new()
	input.button_index=MOUSE_BUTTON_LEFT
	input.pressed=true
	input.position=m.hud.buttons.abort.get_center()
	m._input(input)
	check("cancel" in s.last_fx and m.chosen<0 and m.anchor<0,"abort all targets with audio")
	check("cast71" not in s.last_fx and "card" not in s.last_fx and p.hand==[71] and p.energy==5,"no spell or payment")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	g=m.g
	s=m.sound
	m.set_process(false)
	s.set_process(false)
	s.enable_output()
	m.profile.hero=2
	m.deck=9
	m.opponent=5
	m.layout=1
	assets()
	settings()
	tracks()
	muted_transitions()
	turn_cues()
	concurrency()
	voice()
	privacy()
	hidden_support()
	contacts()
	knockback()
	integrated_controls()
	s.release_audio()
	s.release_audio()
	check(s.channels.is_empty() and s.director.decks.is_empty() and s.catalog.pcm.is_empty(),"idempotent close")
	print("AUDIO_MIX_OK ",checks," ERRORS ",errors)
	# This suite explicitly opened the dummy mixer. Allow its next callback
	# to release playback references, just like the desktop close path.
	var drain_until = Time.get_ticks_msec()+260
	while Time.get_ticks_msec()<drain_until:
		await process_frame
	m.finish(1 if errors else 0)
