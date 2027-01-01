extends SceneTree
## Deterministic gameplay fixtures. Real soundcard runs are in audio_capture.gd.
const A = preload("res://src/app/audio/catalog.gd")
const FX = preload("res://src/core/realm_event.gd")
var m
var g
var s
var checks=0
var errors=0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("exercise")


func expect(value,context):
	checks+=1
	if not value:
		errors+=1
		if errors<35: printerr("FAIL ",context)


func scene(index,race=2):
	m.profile.hero=race
	m.deck=m.DB.ROUTES[race][1]
	m.strategy=m.Campaign.DUEL
	m.layout=1
	m.start(8291,index)
	m.wait=0.
	g.obstacles=[]
	g.events.clear()
	m.g.heroes[0].ap=3
	s.pool.clear(s.channels)
	s.last_fx.clear()


func flush():
	m.tick+=m.wait+1.
	m.advance_visuals()
	m.wait=0.


func board_switches():
	var d=s.director
	var paths={}
	for i in 8:
		scene(i)
		s._process(1.64)
		var key=A.MAPS[i]
		var track=d.decks[key].p.stream
		if i==0: track=track.get_sync_stream(0)
		paths[track.resource_path]=true
		expect(track.loop and track.get_length()>120.,[i,"complete track"])
		if i!=FX.GROVE:
			expect(track.resource_path==A.REGIONS+key+"_score.ogg",[i,"dedicated regional recording"])
		expect(s.ambience.air.bus=="Ambience" and s.ambience.weir.bus=="Ambience" and s.ambience.region==i,[i,"two active layers"])
		expect(s.ambience.weir is AudioStreamPlayer2D and s.ambience.air is AudioStreamPlayer,[i,"space"])
		for bed in [s.ambience.air,s.ambience.weir]:
			var path=bed.stream.resource_path
			expect(path not in paths and bed.stream.loop and bed.stream.get_length()>20.,[i,path])
			paths[path]=true
		var previous=-1
		for j in 8:
			s.pool.clear(s.channels)
			s.ambience.countdown=.01
			s._process(.11)
			var pick=s.ambience.previous
			expect(pick>=0 and pick!=previous and s.ambience.countdown>=8.5,[i,"random detail spacing"])
			if pick>=0:
				var name=s.ambience.details[pick]
				expect(name in s.last_fx and A.bus_for(name)=="Ambience",[i,name,"audible"])
			previous=pick
		for name in A.place_details(i):
			expect(s.catalog.take(name)!=null,[i,"detail",name])
		var weir=s.ambience.weir
		m.lobby()
		s._process(2.)
		expect(not s.ambience.air and not weir.stream and d.decks.keys()==["hall"],[i,"release"])
	expect(paths.size()==24,"eight different pieces and 16 location loops")
	var fallback=d.build("unknown")
	expect(fallback.loop and fallback.resource_path==A.ROOT+"duel.ogg","original cue remains a fallback")
	for i in [3,1,0,2,4,6,5,7,7,0]:
		scene(i)
		s._process(.075)
		expect(d.decks.size()<=2 and d.current==A.MAPS[i] and s.ambience.region==i,[i,"fast load"])
	m.lobby()
	s._process(2.)


func announcements():
	for i in 8:
		scene(i)
		var forecast="forecast" if i==0 else "preview"+str(i)
		var banner="overgrow" if i==0 else "rise"+str(i)
		for half in 6:
			m.wait=0.
			s.pool.clear(s.channels)
			s.last_fx.clear()
			m.command("end")
			expect(s.last_fx.has(forecast)==(half==3),[i,half,"preview",s.last_fx.keys()])
			expect(not s.last_fx.has(banner),[i,"no early rise"])
			m.tick+=.35
			m.feedback.advance(m)
			expect(s.last_fx.has(banner)==(half==5),[i,half,"activation",s.last_fx.keys()])
			var n=s.pool.accepted
			m.feedback.advance(m)
			expect(s.pool.accepted==n,[i,"draw does not replay"])
			flush()
		expect(g.round_number()==4,[i,"rule clock"])


func on_board():
	for i in 8:
		scene(i)
		var rule="grass" if i==0 else "effect"+str(i)
		var user=g.heroes[0]
		if i==0:
			g.grass=[38]
		else:
			g.realm.cells=[38,42]
		match i:
			FX.GROVE,FX.ICE,FX.SOUL:
				if i==FX.SOUL:
					user.hp-=3
				m.sync()
				m.command("walk",37,38)
				expect(not s.last_fx.has(rule),[i,"not before arrival"])
				flush()
				expect(user.z==38,[i,"walk"])
				if i==FX.ICE: expect(user.id in g.realm.halted,"ice resolved")
				if i==FX.SOUL: expect(user.hp==28,"spring resolved")
			FX.FIRE:
				g.realm.cells=[37,43]
				m.command("end")
				flush()
				expect(user.hp==29,"fire resolved")
			FX.FLAG,FX.DRUM:
				var u=g.spawn(4,1,38)
				var hp=u.hp
				if i==FX.DRUM: g.realm.cells=[37,43]
				user.w=0
				user.dur=3
				m.sync()
				g.simulate("hit",37,38)
				expect(not s.last_fx.has(rule),[i,"preview is silent"])
				m.command("hit",37,38)
				expect(not s.last_fx.has(rule),[i,"before hit"])
				flush()
				expect(u.hp<hp and not g.realm.used.is_empty(),[i,"protection or drum resolved"])
			FX.MIRROR,FX.RAIL:
				var u=g.spawn(5,0,38)
				var dst=g.realm.destination(g,u)
				m.sync()
				m.command("travel",38,dst)
				expect(not s.last_fx.has("arrival"+str(i)),[i,"travel start"])
				flush()
				expect(u.z==dst and s.last_fx.has("arrival"+str(i)),[i,"destination",s.last_fx.keys()])
				expect(not s.last_fx.has("cast71"),[i,"travel borrows a visual, not a spell"])
		expect(s.last_fx.has(rule),[i,"actual event",s.last_fx.keys()])
		var n=s.pool.accepted
		m.advance_visuals()
		expect(n==s.pool.accepted,[i,"ordinary redraw"])
		s.pool.clear(s.channels)
		s.last_fx.clear()
		s.region_cue(A.RULES[(i+1)%8],38)
		expect(s.last_fx.is_empty(),[i,"reject other map"])


func last_impact():
	# The public fire damage has resolved in the rules before its visual lands.
	scene(FX.FIRE)
	g.heroes[0].hp=1
	g.realm.cells=[37,43]
	m.sync()
	m.command("end")
	flush()
	expect(g.winner==1 and "final" in s.last_fx,"lethal ground fire")
	expect("effect2" in s.last_fx,"ground fire is heard on the last hit")
	s.pool.clear(s.channels)
	s.last_fx.clear()
	s.region_cue("preview")
	s.region_cue("rise")
	expect(s.last_fx.is_empty(),"no future forecast when defeated")
	s.result(false)
	s.region_cue("fire",37)
	expect("effect2" not in s.last_fx and "defeat" in s.last_fx,"no old map sounds on result screen")


func banks():
	scene(3)
	var seen={}
	for k in m.DB.WEAPONS:
		for phase in s.STAGES:
			var key="w%d_%s"%[k,phase]
			var clip=s.catalog.take(key)
			expect(clip and hash(clip.data) not in seen and not clip.loop_mode,key)
			seen[hash(clip.data)]=true
			s.pool.clear(s.channels)
			s.weapon(k,phase,1.,39)
			var slot=s.pool.active.keys()[0]
			expect(s.channels[slot].stream==clip and s.channels[slot].bus=="Weapons",[key,"routed"])
	expect(seen.size()==4*m.DB.WEAPONS.size(),"all four actions for every weapon")
	seen.clear()
	for k in m.DB.SPELLS:
		var id="cast"+str(k)
		var key={53:"mark",57:"pierce"}.get(k,id)
		var clip=s.catalog.take(key)
		expect(clip and hash(clip.data) not in seen,key)
		seen[hash(clip.data)]=true
		s.pool.clear(s.channels)
		s.fx(id,-1.,1.,38)
		var slot=s.pool.active.keys()[0]
		var p=s.channels[slot]
		expect(p.stream==clip and p.bus=="Spells" and is_equal_approx(p.pitch_scale,1.),[key,"identity mix"])
	expect(seen.size()==m.DB.SPELLS.size(),"all spell layers")
	for k in m.DB.ARMY+m.DB.BUILDINGS:
		expect(k in A.Profiles.PROFILES and A.Profiles.PROFILES[k][0] in A.Profiles.MATERIALS,[k,"profile"])
		for family in ["step","hurt"]:
			var base=family+"_"+A.Profiles.PROFILES[k][0]
			for j in 3: expect(s.catalog.take(base+str(j))!=null,[k,base,j])
		s.pool.clear(s.channels)
		s.unit(k,"work" if k in m.DB.BUILDINGS else "move",-4.,38)
		expect(s.pool.active.size()==2,[k,"identity + material"])
	for group in A.Profiles.MATERIALS:
		var k=A.Profiles.PROFILES.keys().filter(func(id):return A.Profiles.PROFILES[id][0]==group)[0]
		for phase in ["step","hurt"]:
			s.pool.clear(s.channels)
			var prev=""
			for j in 5:
				s.pool.last.clear()
				for channel in s.channels:
					channel.stop()
				s.pool.active.clear()
				expect(s.material(k,phase,39),[k,phase,"play"])
				var key=s.pool.active.values()[0].key
				expect(key!=prev,[k,phase,"alternate"])
				prev=key
	expect(s.catalog.slices.size()<=32,"slice memory bound")


func event_table():
	# Verify the published short-sound index against the actual dispatch paths.
	# The CSV stays outside the runtime catalog and can be opened in the editor.
	scene(0)
	var table=FileAccess.open("res://docs/audio/events.csv",FileAccess.READ)
	expect(table!=null,"event table")
	if not table: return
	table.get_csv_line()
	var seen={}
	while not table.eof_reached():
		var row=table.get_csv_line()
		if row.size()==1 and row[0]=="": continue
		if row.size()!=7:
			expect(false,row)
			continue
		var event=row[0]
		var take=row[2]
		var bus=row[3]
		var family=row[4]
		expect(take not in seen and take in A.Takes.INDEX,[take,"unique"])
		seen[take]=true
		if bus=="Units" or bus=="Ambience" or event.begins_with("weapon_"):
			# Covered separately by board_switches and banks.
			continue
		if row[1] in A.MAPS:
			var area=A.MAPS.find(row[1])
			expect(bus=="Combat" and family in ["forecast","overgrow","arrival","grass" if area==0 else "realm"],row)
			continue
		if take=="turn1": g.side=1
		if take=="turn0": g.side=0
		s.pool.clear(s.channels)
		s.fx(event)
		var slots=s.pool.active.keys()
		expect(slots.size()==1 and family in s.pool.last,[event,"scheduled",s.pool.last])
		if slots.size()!=1: continue
		var out=s.channels[slots[0]]
		expect(out.bus==bus,[event,take,"bus",out.bus])
		if family not in A.VARIANTS:
			expect(out.stream==s.catalog.take(take),[event,"mapped",take])
	g.side=0
	expect(seen.size()==A.Takes.INDEX.size(),"every short sample documented")


func status():
	for key in ["chill","curse","protection"]:
		scene(4)
		var v=g.spawn(4,1,38)
		m.sync()
		s.snapshot()
		match key:
			"chill": v.slow=2
			"curse": g.apply_curse(v,2)
			"protection": v.plate=2
		m.queue_cue({"t":"impact","z":38,"landing":16},.46)
		s.bind_defences(m,0)
		expect(not s.last_fx.has(key),key+" premature")
		m.tick+=.47
		m.advance_visuals()
		expect(s.last_fx.has(key),key+" at visible impact")
	scene(0)
	g.grass=[40]
	var v=g.spawn(4,1,40)
	m.sync()
	s.snapshot()
	v.slow=2
	v.shield=true
	v.plate=2
	g.apply_curse(v,2)
	s.bind_defences(m,0)
	flush()
	expect(s.last_fx.is_empty(),"no hidden statuses")
	scene(2)
	g.heroes[0].w=164
	g.heroes[0].dur=3
	var other=g.spawn(4,1,38)
	other.hp=18
	m.sync()
	m.command("hit",37,38,true)
	expect(not s.last_fx.has("land"),"no early knockback landing")
	flush()
	expect(s.last_fx.has("repel") and s.last_fx.has("land") and other.z==39,"push, then landing")


func public_entries():
	# Exercise the true card and deployment code: the source and the unit
	# receiving its status may be in different cells.
	for k in [115,111,112,109]:
		scene(FX.FLAG,m.DB.CARDS[k].race)
		g.players[0].energy=10
		g.players[0].hand=[k]
		var choice=-1
		if k==115:
			g.spawn(4,1,39)
			choice=39
		elif k==109:
			g.spawn(111,0,39)
			choice=39
		m.sync()
		var cue="curse" if k==115 else "protection"
		m.command("card",0,38,false,choice)
		var target=choice if choice!=-1 else 38
		expect(38 in g.units and target in g.units,[k,"valid deployment"])
		if 38 not in g.units: continue
		var u=g.units[target]
		expect(u.curse>=g.turn if k==115 else u.armor>0,[k,"status committed"])
		var landing=m.cues.filter(func(t):return t.event.get("landing",-1)==k)
		var status_cue=m.cues.filter(func(t):return t.event.t=="status_audio" and t.event.z==target)
		expect(landing.size()==1 and status_cue.size()==1 and is_equal_approx(status_cue[0].time,landing[0].time),
			[k,"same time as visible source"])
		expect(not s.last_fx.has(cue),[k,"not on confirmation"])
		flush()
		expect(s.last_fx.has(cue),[k,"heard",s.last_fx.keys()])
	scene(FX.MIRROR,5)
	g.players[0].energy=10
	g.players[0].hand=[71]
	var unit=g.spawn(5,0,38)
	m.sync()
	m.command("card",0,38,false,39)
	flush()
	expect(unit.z==39 and "cast71" in s.last_fx and "arrival7" not in s.last_fx,"real blink remains audible")
	scene(FX.GROVE,7)
	g.players[0].energy=10
	g.players[0].hand=[115]
	g.grass=[40]
	var hidden=g.spawn(4,1,40)
	m.sync()
	m.command("card",0,38,false,40)
	flush()
	expect(g.concealed(hidden) and "curse" not in s.last_fx,"no concealed target or invalid cast")
	scene(FX.GROVE)
	g.grass=[40]
	var scout=g.spawn(4,1,40)
	scout.armor=3
	scout.shield=true
	m.sync()
	m.command("walk",37,39)
	flush()
	expect(not g.concealed(scout) and "protection" not in s.last_fx and "ward" not in s.last_fx,
		"exposing a unit cannot retrigger its existing protection")


func voice_and_mask():
	for i in 8:
		scene(i)
		var u=g.spawn(55,0,39)
		s.troop_line(55,false,u.id)
		expect(s.voices.speaker==u.id and s.troop_speech.stream!=null,[i,"approved voice"])
		s.stop_voice()
		for missing in [137,139,149]:
			for fallen in [false,true]:
				s.troop_line(missing,fallen)
				expect(s.voices.reserve.is_empty() and not s.voices.busy(s),[missing,fallen,"no borrowed voice"])
		var sentry=g.spawn(89,0,38)
		s.troop_line(89,false,sentry.id)
		expect(s.voices.speaker==sentry.id and s.troop_speech.stream.resource_path.ends_with("/89_in.ogg"),[i,"sentry enters"])
		s.stop_voice()
		s.troop_line(89,true)
		expect(s.troop_speech.playing and s.troop_speech.stream.resource_path.ends_with("/89_out.ogg"),[i,"sentry falls"])
		m.lobby()
		expect(not s.voices.busy(s) and s.milestone=="","nothing crosses scenes")


func sentry_battle():
	scene(FX.DRUM)
	var target=g.spawn(89,1,38)
	target.hp=1
	g.heroes[0].w=2
	g.heroes[0].dur=3
	g.realm.cells=[37,43]
	m.sync()
	s.stop_voice()
	g.simulate("hit",37,38)
	expect(not s.voices.busy(s),"sentry preview stays silent")
	m.command("hit",37,38)
	expect(not s.voices.busy(s),"no speech before impact")
	flush()
	expect(38 not in g.units and "effect6" in s.last_fx,"lethal drum strike")
	expect(s.troop_speech.playing and s.troop_speech.stream.resource_path.ends_with("/89_out.ogg"),"fallen sentry speaks on impact")
	s.stop_voice()
	m.advance_visuals()
	expect(not s.voices.busy(s),"redraw cannot repeat the last count")
	m.lobby()


func exercise():
	m=load("res://main.tscn").instantiate()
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
	board_switches()
	announcements()
	on_board()
	last_impact()
	banks()
	event_table()
	status()
	public_entries()
	voice_and_mask()
	sentry_battle()
	s.release_audio()
	print("AUDIO_REALMS_OK ",checks," ERRORS ",errors)
	var until=Time.get_ticks_msec()+260
	while Time.get_ticks_msec()<until:
		await process_frame
	m.finish(1 if errors else 0)
