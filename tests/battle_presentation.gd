extends SceneTree
const R = preload("res://src/core/realm_event.gd")
var m
var g
var count = 0
var failures = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func check(ok, label):
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)


func reset(theme):
	m.layout = 1
	m.start(391,theme)
	g.obstacles = []
	m._process(.02)
	if theme==R.GROVE:
		g.grass = [29,51]
	else:
		g.realm.cells = [29,51]
	var hero = g.heroes[0]
	hero.ap = 4
	m._process(.02)
	m._process(.51)
	return hero


func place(u,z):
	g.units.erase(u.z)
	u.z = z
	g.units[z] = u
	m.bodies[u.id].position = m.point(z)


func arrived():
	for item in m.cues:
		if item.event.t=="arrival" and item.event.has("move"):
			return item.time-m.tick
	return -1.


func has_fx(kind):
	return m.rim.props.pulses.any(func(p): return p.kind==kind)


func terrain():
	for scene in 8:
		var u = reset(scene)
		var props = m.rim.props
		check(props.tiles.size()==2 and props.tiles[29].base.mesh.get_surface_count()>0,"model %d"%scene)
		place(u,28)
		u.hp-=1
		m.command("walk",28,29)
		var delay = arrived()
		check(delay>0 and not props.occupant(m,29), "no premature claim %d"%scene)
		m._process(delay*.66)
		check(props.pulses.is_empty() and props.tiles[29].key==0 and not m.visible_cover(u),"approach %d"%scene)
		m._process(delay*.34+.002)
		check(props.occupant(m,29)==u,"occupancy on landing %d"%scene)
		match scene:
			R.GROVE:
				check(m.visible_cover(u) and has_fx("grass") and m.bodies[u.id].get_child(0).get_meta("veiled",false),"conceal on landing")
				m._process(m.wait+.01)
				m.command("walk",29,28)
				m._process(.01)
				check(m.visible_cover(u),"cover held while leaving")
				m._process(m.wait+.01)
				check(not m.visible_cover(u) and props.tiles.has(29),"grass persists after exit")
				g.grass=[31,49]
				m._process(.03)
				check(props.fading.size()==2 and not props.tiles.has(29),"old grass wilts")
				m._process(.6)
				check(props.fading.is_empty(),"wilt releases mesh")
			R.ICE:
				check(has_fx("ice") and u.id in g.realm.halted,"cracked ice")
				reset(scene)
				var flyer = g.spawn(7,0,28)
				flyer.ap=2
				m.sync()
				m.command("walk",28,29)
				m._process(m.wait+.01)
				check(not has_fx("ice") and flyer.id not in g.realm.halted,"flying over ice")
			R.FIRE:
				u.armor=1
				m._process(m.wait+.01)
				m.command("end")
				check(has_fx("fire") and not u.armor,"blocked fire")
				u=reset(scene)
				place(u,29)
				u.shield=true
				m.command("end")
				check(has_fx("fire") and not u.shield and u.hp==g.health_cap,"fire consumes ward without health loss")
			R.SOUL:
				check(has_fx("soul") and props.tiles[29].key==2 and u.hp==g.health_cap,"pickup")
				m._process(.6)
				check(not props.tiles[29].base.visible,"collected soul gone")
				u = reset(scene)
				place(u,28)
				m.command("walk",28,29)
				m._process(m.wait+.01)
				check(not has_fx("soul") and not g.realm.used.has(29),"full HP keeps soul")
			R.FLAG:
				u.shield = true
				g.events.clear()
				g.hit(29,2)
				check(g.protection.is_empty() and g.realm.used.is_empty(),"ward before flag")
				g.hit(29,1)
				m.play_events("arrival",{},1.)
				m._process(.01)
				check(has_fx("flag") and g.realm.used.has(u.id),"actual reduction")
			R.RAIL,R.MIRROR:
				m._process(m.wait+.01)
				var dst = g.realm.destination(g,u)
				var wall = g.spawn(11,0,dst)
				check(g.realm.destination(g,u)<0 and not has_fx("mirror") and not has_fx("rail"),"blocked exit")
				g.units.erase(wall.z)
				m.command("travel",29,dst)
				m._process(m.wait+.01)
				check(u.z==dst and has_fx("rail" if scene==R.RAIL else "mirror"),"travel effects")
				if scene==R.MIRROR: check(props.pulses.size()==2,"both gates")
			R.DRUM:
				m._process(m.wait+.01)
				var target = g.spawn(4,1,30)
				target.plate=6
				m.sync()
				m.command("hit",29,30)
				check(not has_fx("drum") and m.hud.visible_armor(target)==6,"before drum contact")
				m._process(.01)
				check(props.tiles[29].key==0,"drum not spent during windup")
				m._process(m.wait+.01)
				check(has_fx("drum") and props.tiles[29].key==2 and m.hud.visible_armor(target)<6,"contact and armour")
				g.realm.used.clear()
				m._process(.03)
				check(props.tiles[29].key==0,"drum reset")


func hints():
	var u = reset(R.MIRROR)
	var ui = m.hud.turn_hints
	var p = g.players[0]
	p.energy=0
	p.hand=[]
	u.ap=0
	ui.update(g)
	check(ui.drained and ui.actors.is_empty(),"no actions")
	p.hand=[g.DB.CRYSTAL]
	ui.update(g)
	check(not ui.drained,"crystal")
	p.energy=10
	g.skill_access[0]=false
	ui.update(g)
	check(ui.drained,"unusable crystal")
	p.hand=[21]
	ui.update(g)
	check(ui.drained,"no target for heal")
	u.hp-=1
	m.sync()
	ui.update(g)
	check(not ui.drained and ui.actors.is_empty(),"playable heal")
	p.hand=[]
	g.skill_access[0]=true
	u.race=0
	ui.update(g)
	check(not ui.drained and ui.actors.is_empty(),"hero skill")
	p.energy=0
	place(u,29)
	m.sync()
	ui.update(g)
	check(ui.actors==[29] and not ui.drained,"free movement without AP")
	g.realm.used[0]=true
	m.sync()
	ui.update(g)
	check(ui.drained,"spent gate")
	var tower = g.spawn(10,0,31)
	tower.ap=1
	g.spawn(5,1,32)
	m.sync()
	ui.update(g)
	check(31 in ui.actors and g.routes(tower).is_empty(),"tower may attack")
	tower.ap=0
	g.steps[30]=[29,"移动"]
	ui.update(g)
	check(not ui.drained and ui.actors.is_empty(),"pending step")
	g.steps.clear()
	m.sync()
	ui.update(g)
	check(ui.drained,"step exhausted")
	check(m.history.fatigue_text({"delta":-3})=="受到 3 点疲劳伤害","fatigue wording")


func wheel():
	for side in 2:
		m.start(91,0,true,side)
		m.intro.finish(m)
		var deal = m.opening_hand
		var state = g.rng.state
		check(is_equal_approx(deal.offset_at(0.),deal.offset_at(deal.SPIN)),"dial gathers light before spinning")
		check(deal.offset_at(deal.SPIN)-deal.offset_at(deal.BRAKE)>4.*TAU,"more than four rotations before settling")
		var first_rebound = deal.offset_at(lerpf(deal.BRAKE,deal.REVEAL,.4))
		check(first_rebound>0 and first_rebound<absf(deal.offset_at(deal.BRAKE)),"counter-swing loses energy")
		var before = g.players[0].hand.duplicate()
		for dt in [.2,deal.REVEAL-.2,deal.LOT_TIME-deal.REVEAL-.01]:
			m._process(dt)
			for key in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE,KEY_1]:
				var ev = InputEventKey.new()
				ev.keycode=key
				ev.pressed=true
				m._input(ev)
			for down in [true,false]:
				var tap = InputEventScreenTouch.new()
				tap.position = deal.ACCEPT.get_center()
				tap.pressed = down
				m._input(tap)
				var click = InputEventMouseButton.new()
				click.button_index=MOUSE_BUTTON_LEFT
				click.pressed=down
				m._input(click)
			m.system_back()
			check(deal.phase==deal.LOTS and deal.marked.is_empty() and m.touch.active<0,"draw cannot be skipped")
		check(g.first_side==side and g.rng.state==state and g.players[0].hand==before,"draw unchanged")
		check(is_equal_approx(cos(deal.angle_at(side,deal.REVEAL)),1. if side else -1.),"correct landing")
		check(deal.offset_at(deal.BRAKE)<0 and is_zero_approx(deal.offset_at(deal.REVEAL)),"damped settle")
		m._process(.02)
		check(deal.phase==deal.SELECT and deal.marked.is_empty(),"no click through")


func hidden_feedback():
	var me=reset(R.GROVE)
	m.sync()
	m._process(.01)
	var blank = m.hud.inspect_at(m.board_c[29])
	var words = m.hud.RealmMarks.description(m.player_view(),blank)
	check(blank.get("tile")==29 and words.size()==3,"public grass tooltip before ambush")
	var ambush=g.spawn(4,1,29)
	m.sync()
	m.clear_focus()
	m._process(.01)
	check(not m.bodies[ambush.id].visible and 29 not in m.player_view().units,"model, shadow and bar hidden")
	check(m.hud.subject_at(m.board_c[29]).is_empty(),"no inspection")
	var covered = m.hud.inspect_at(m.board_c[29])
	check(covered==blank and not covered.has("id") and not covered.has("k"),"empty grass and ambush have identical hit data")
	check(words==m.hud.RealmMarks.description(m.player_view(),covered),"identical public text, including activation round")
	m.select_unit(29)
	check(m.focused==-1 and m.marks.is_empty(),"no direct selection")
	var hp=ambush.hp
	g.events.clear()
	var n=m.history.entries.size()
	g.hit(29,1)
	m.history.record(g,"card",{},null)
	m.play_events("arrival",{},1.)
	m._process(.05)
	check(ambush.hp==hp-1 and g.concealed(ambush) and m.cues.is_empty(),"blind damage absorbed privately")
	check(m.history.entries.size()==n and m.floats.is_empty() and not m.hud.vitals.has(ambush.id),"no private log, number or hit flash")
	m.command("walk",me.z,29)
	check(29 not in m.player_view().units and not m.bodies[ambush.id].visible,"scout still moving")
	m._process(m.wait+.01)
	check(m.focused==me.z and g.dist(me.z,29)==1 and m.bodies[ambush.id].visible,"arrival reveals enemy without selecting it")
	reset(R.GROVE)
	var foe=g.heroes[1]
	g.side=1
	foe.ap=3
	place(foe,50)
	m._process(.01)
	check(m.command_hidden(["walk",50,51]),"no private aim")
	m.wait=0.
	m.command("walk",50,51)
	var delay = arrived()
	m._process(delay*.5)
	check(m.bodies[foe.id].visible and 50 in m.player_view().units and 51 not in m.player_view().units,"last public location until arrival")
	m._process(delay*.5+.01)
	check(not m.bodies[foe.id].visible and 51 not in m.player_view().units and not has_fx("grass"),"no rustle, footprint, or movement trail")
	check(m.history.entries.is_empty(),"hidden path omitted")
	reset(R.GROVE)
	var soldier=g.spawn(4,1,29)
	soldier.hp=1
	m.sync()
	g.events.clear()
	g.hit(29,1)
	m.play_events("arrival",{},1.)
	check(soldier.id not in m.bodies and m.cues.is_empty(),"private death fully cleaned up")


func deployment_in_cover():
	reset(R.GROVE)
	g.side=1
	var foe=g.heroes[1]
	place(foe,28)
	var p=g.players[1]
	p.energy=10
	p.hand=[4,22,71,75,117,119,158,160,103]
	check(29 in g.targets(4,1) and not g.hidden_at(29,0),"deployment possible for opponent")
	for i in [0,1,5]:
		check(m.command_hidden(["card",i,29]),"concealed primary landing")
	for i in range(2,8):
		check(m.command_hidden(["card",i,28,false,[29]]),"concealed second landing")
	foe.race=5
	check(m.command_hidden(["skill",-1,29]),"concealed skill")
	check(not m.command_hidden(["card",8,29]),"public area spell still points")
	m.pending_ai=["card",0,29]
	m.revealed_card=4
	check(not m.hud.indicator.can_present(m),"concealed deployment has no reading face")
	m.revealed_card=-1
	check(not m.hud.indicator.can_present(m),"concealed deployment has no aiming face")
	m.pending_ai=["card",8,29]
	check(m.hud.indicator.can_present(m),"public area spell is still shown")
	m.pending_ai=["card",6,27,false,[29]]
	m.advance_ai()
	check(m.ai_stage==1 and not m.deployment.ghost,"unseen extra landing suppresses pin")
	m.pending_ai=[]
	m.wait=0.
	m.command("card",0,29)
	check(g.hidden_at(29,0) and not m.bodies[g.units[29].id].visible and m.cues.is_empty(),"no deployment leak")
	check(not has_fx("grass") and m.history.entries.is_empty(),"silent concealment")
	reset(R.GROVE)
	g.side=1
	place(g.heroes[1],28)
	g.heroes[1].race=7
	g.players[1].energy=10
	g.players[1].hand=[119]
	m.command("card",0,29)
	check(not g.pending_magic.is_empty() and m.cues.size()==1 and m.cues[0].event.t=="silent_cast","hidden summon windup")
	m._process(m.wait+.01)
	check(g.pending_magic.is_empty() and g.hidden_at(29,0) and g.units[29].phantom,"hidden summon resolves")
	check(not has_fx("grass") and not m.bodies[g.units[29].id].visible,"no apparition in unseen grass")
	check(m.history.entries.is_empty(),"a concealed phantom has no card or target in the public log")


func sound_routing():
	var hero=reset(R.DRUM)
	var ally=g.spawn(143,0,39)
	g.spawn(4,1,40)
	ally.ap=2
	m.sync()
	m.command("hit",39,40)
	var swings=m.films.filter(func(f): return f.kind=="swing")
	check(swings.size()==1 and swings[0].card_id==143,"true identity survives shared animation rig")
	m._process(m.wait+.1)
	m.clear_focus()
	var rng=g.rng.state
	m.sound.unit_bank.cooldown=0.
	check(m.sound.unit_bank.idle(m,1.)<0,"muted idle")
	m.quiet=false
	m.battle_settings=true
	check(m.sound.unit_bank.idle(m,1.)<0,"paused idle")
	m.battle_settings=false
	check(m.sound.unit_bank.idle(m,1.) in [4,143] and m.sound.unit_bank.idle(m,.1)<0,"idle interval")
	check(g.rng.state==rng and hero==g.heroes[0],"idle leaves gameplay RNG untouched")
	m.quiet=true


func entrances():
	for theme in 8:
		m.profile.hero=theme
		m.deck=m.DB.ROUTES[theme][0]
		m.start(129,theme,true,theme%2)
		var intro=m.intro
		check(intro.orbs.size()==2 and g.heroes[0].race==theme,"both crests %d"%theme)
		intro.advance(m,(intro.SWEEP+3.75)/(1.5 if m.haste else 1.))
		for u in g.heroes:
			var orb=intro.orbs[u.s]
			check(orb.visible and orb.get_child_count()==3,"layered jewel")
			var a=Vector2(500,666) if u.s==0 else Vector2(1100,234)
			var p=intro.path(a,m.board_c[u.z]+Vector2.UP*26.,u.s,smoothstep(3.09,intro.ARRIVAL,intro.age))
			check(p.distance_to(m.cam.unproject_position(orb.global_position))<.1,"crest follows its trail")
			for i in 3:
				check(orb.get_child(i).mesh==intro.Arrival.ORBS.get_item_mesh(3*u.race+i),"correct crest")
		intro.finish(m)
		check(intro.orbs.is_empty() and m.bodies[g.heroes[0].id].visible,"crest retirement")


func run():
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet=true
	g=m.g
	terrain()
	hidden_feedback()
	deployment_in_cover()
	hints()
	sound_routing()
	wheel()
	entrances()
	print("PRESENTATION_OK ",count," ERRORS ",failures)
	m.finish()
