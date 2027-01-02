extends SceneTree
var m
var n = 0


func _initialize():
	call_deferred("run_cases")


func expect(ok, tag):
	if not ok:
		printerr("FAIL ", tag)
		quit(1)
		assert(ok, tag)
	n += 1


func advance(dt):
	m.tick += dt
	m.advance_visuals()


func badge_contacts():
	m.start(921,6)
	var g=m.g
	var h=m.hud
	var foe=g.spawn(4,1,g.heroes[0].z+1)
	foe.armor=2
	m.sync()
	m.command("hit",g.heroes[0].z,foe.z)
	var pending=m.cues.filter(func(task): return task.event.t=="armour")
	expect(pending.size()==1 and h.armour_hits.is_empty() and h.visible_armor(foe)==2,"no early shield pulse")
	var before=h.inspect_effects(foe)[1]
	expect(before.size()==1 and before[0][0]=="护甲" and before[0][1].contains("2 点"),"permanent armour remains permanent until contact")
	advance(pending[0].time-m.tick+.001)
	expect(h.armour_hits.has(foe.id) and not h.vitals.has(foe.id) and h.visible_armor(foe)==1,"shield only")
	m.queue_cue({"t":"hit","id":foe.id,"before":foe.hp,"z":foe.z},.16)
	var interval=h.inspect_effects(foe)[1]
	expect(interval.size()==1 and interval[0][0]=="护甲" and interval[0][1].contains("1 点"),"second contact cannot restore spent armour")
	m.cues.pop_back()
	g.events.clear()
	g.hit(foe.z,3)
	m.play_events("arrival",{},1.)
	advance(.01)
	var state=h.vitals[foe.id]
	expect(h.armour_hits[foe.id].born==state.born and state.before-state.after==2 and foe.armor==0,"armour breaks before health")
	var hit=h.badge_pose(state,false,state.born)
	var red=h.badge_pose(state,false,state.born+.14*state.speed)
	expect(hit.scale>1. and hit.tint.g>red.tint.g and red.tint.r>red.tint.g,"bright then deep red")
	var friendly=state.duplicate()
	friendly.unit=g.heroes[0]
	var blue=h.badge_pose(friendly,false,state.born+.14*state.speed)
	expect(blue.tint.b>blue.tint.g and blue.tint.g>blue.tint.r,"damage preserves ally blue")
	friendly.healing=true
	var healing=h.badge_pose(friendly,false,state.born+.14*state.speed)
	expect(healing.tint.g>healing.tint.b,"healing flashes green")
	expect(h.badge_pose(state,false,state.born-.01).is_empty() and h.badge_pose(state,false,state.born+.46).is_empty(),"pose returns to rest")
	advance(.035)
	g.events.clear()
	g.hit(foe.z,1)
	m.play_events("arrival",{},1.)
	advance(.01)
	var second=h.vitals[foe.id]
	expect(second.born>state.born and h.badge_pose(second,false,m.tick).offset.is_zero_approx(),"second contact resets displacement")
	for i in 42:
		var pose=h.badge_pose(second,false,m.tick+i*.01*second.speed)
		expect(pose.offset.length()<3.3 and pose.scale<=1.2,"bounded spring")
	m.profile.shake=0
	m.profile.flash=0
	var calm=h.badge_pose(second,false,m.tick+.02)
	expect(calm.offset.is_zero_approx() and calm.flash==0.,"reduced feedback settings")
	m.start(922,0)
	expect(h.armour_hits.is_empty() and h.vitals.is_empty(),"badge state reset")
	g.grass=[29,51]
	var hidden=g.spawn(4,1,29)
	hidden.plate=1
	m.sync()
	g.hit(29,2)
	m.play_events("arrival",{},1.)
	advance(.01)
	expect(h.armour_hits.is_empty() and h.vitals.is_empty() and not m.bodies[hidden.id].visible,"no hidden feedback")


func hidden_finale():
	m.start(982,0)
	var g=m.g
	var foe=g.heroes[1]
	var body=m.bodies[foe.id]
	g.grass=[foe.z]
	m.status_fx.update(m)
	foe.hp=3
	g.events.clear()
	g.hit(foe.z,2,true,"疲劳")
	m.play_events("arrival",{},1.)
	advance(.01)
	expect(not body.visible and not m.hud.vitals.has(foe.id),"fatigue leaves survivor in cover")
	g.events.clear()
	g.hit(foe.z,2,true,"疲劳")
	m.play_events("arrival",{},1.)
	expect(not body.visible and m.hud.visible_life(foe)==1,"no reveal before lethal contact")
	advance(.01)
	expect(body.visible and body in m.retired and foe.id not in m.bodies,"show only the defeated hero")
	expect(m.hud.vitals[foe.id].after==-1 and m.impact.final_at>=0. and g.winner==0,"lethal fatigue in cover")


func life_numbers():
	m.start(491,0)
	var h=m.hud
	var g=m.g
	var hero=g.heroes[0]
	g.health_cap=32
	expect(h.life_color(hero)==h.WOUNDED and h.life_text(hero)=="生命 30 / 32","live hero maximum")
	g.health_cap=30
	expect(h.life_color(hero)==h.FULL_HEALTH and h.life_text(hero)=="生命 30 / 30","cap restored")
	for k in [4,11]:
		var u=g.spawn(k,0,29)
		m.sync()
		var cap=g.maxhp(u)
		g.events.clear()
		g.hit(29,2)
		m.queue_cue(g.events.back(),.14)
		expect(h.life_color(u)==h.FULL_HEALTH and h.life_text(u)=="生命 %d / %d"%[cap,cap],"before contact")
		advance(.15)
		expect(h.life_color(u)==h.WOUNDED and h.life_text(u)=="生命 %d / %d"%[cap-2,cap],"red on contact")
		g.heal(u,1)
		h.life_change(g.events.back(),0.)
		advance(.6)
		expect(h.life_color(u)==h.WOUNDED,"partial heal remains red")
		g.heal(u,1)
		h.life_change(g.events.back(),0.)
		expect(h.life_color(u)==h.FULL_HEALTH,"full heal immediate")
		g.units.erase(29)
	var ghost=g.spawn(4,0,30)
	ghost.phantom=true
	ghost.hp=1
	m.sync()
	expect(h.life_text(ghost)=="生命 1 / 2" and h.life_color(ghost)==h.WOUNDED,"phantom maximum")


func check_expiry():
	var effects=m.hud.UnitEffects
	for first in 2:
		m.start(491,0,true,first)
		m.intro.advance(m,m.intro.SWEEP + m.intro.DURATION + .1)
		m.opening_hand.active=false
		var g=m.g
		g.confirm_opening([])
		var own="我方" if first==0 else "对方"
		var other="对方" if first==0 else "我方"
		var u=g.spawn(102,first,40)
		u.rest=true
		u.plate=2
		var groups=effects.collect(g,u,2)
		expect(effects.until(g,g.turn)==own+"行动结束","current seat")
		expect(effects.until(g,g.turn+1)=="下次"+other+"行动结束","alternate seat")
		expect(effects.until(g,g.turn+2)=="下次"+own+"行动结束","next own")
		expect(effects.until(g,g.turn+3)=="第 2 轮"+other+"行动结束","long expiry")
		expect("下次"+own+"行动开始" in str(groups[0]) and "下次"+own+"行动时不能攻击" in str(groups[1]),"rest and plate")
		g.act("end")
		expect(u.plate==2 and u.rest,"survives opposing action")
		g.act("end")
		expect(u.plate==0 and not u.rest and u.exhaust and "持续到"+own+"行动结束" in str(effects.collect(g,u,0)[1]),"rest in effect")
		g.act("end")
		expect(effects.collect(g,u,0)[1].is_empty(),"rest expired")


func visible_squares():
	var h=m.hud
	var realm=h.RealmMarks
	for theme in range(1,8):
		m.start(491,theme)
		var g=m.g
		var cell=29
		g.obstacles=[]
		g.realm.forecast=[cell,80-cell]
		var upcoming=realm.tile(g,cell)
		var label=realm.description(g,upcoming)
		expect(upcoming.upcoming and label[0]==g.Realm.FORECAST[theme] and "生效" in label[1],"forecast timing")
		g.realm.forecast=[]
		g.realm.cells=[cell,80-cell]
		expect(realm.description(g,upcoming).is_empty(),"stale forecast closed")
		var live=realm.tile(g,cell)
		expect(not live.upcoming and realm.description(g,live)[0]==g.Realm.TITLES[theme],"actual terrain name")
		if theme==g.Realm.MIRROR:
			g.realm.used[0]=true
			expect("已传送" in realm.description(g,live)[1],"team charge shown")
		if theme in [g.Realm.SOUL,g.Realm.DRUM]:
			g.realm.used[cell]=true
			expect("已" in realm.description(g,live)[1],"tile charge shown")
		g.realm.cells=[]
		expect(realm.tile(g,cell).is_empty(),"removed tile has no tooltip")


func statuses():
	m.start(491,0)
	var g=m.g
	var h=m.hud
	var effects=h.UnitEffects
	var hero=g.heroes[0]
	var ally=g.spawn(4,0,39)
	m.sync()
	var where = m.board_c[39]
	m.handheld=false
	m.feedback.settle()
	m.tick+=3.
	h.dismiss_preview()
	hero.plate=3
	hero.armor=2
	hero.mark=g.turn+2
	hero.shield=true
	hero.rage=2
	g.apply_curse(hero,3)
	g.apply_curse(hero,1)
	hero.slow=2
	var start = effects.collect(g,hero,h.visible_armor(hero))
	expect(start[0].size()==4 and start[1].size()==3,"grouped on current state")
	expect(start[0][1][1].contains("3 点") and start[0][2][1].contains("2 点"),"temporary and permanent separated")
	expect(start[1][2][0]=="怨咒 4" and start[1][2][2].contains("下次对方行动结束"),"combined curse shown")
	expect(start[1][1][2].contains("下次我方行动结束"),"mark includes current turn")
	expect(start[1][1][0]=="标记 2" and effects.phrase(start[1][1])=="攻击或英雄技能直击 +2，耗尽标记，至下次我方行动结束","short mark")
	expect(effects.phrase(start[1][2])=="下次攻击后受伤 4 并解咒，至下次对方行动结束","short curse")
	var test=g.preview_copy()
	test.players[0].hand=[16]
	test.players[0].energy=10
	var target=test.spawn(4,1,38)
	var before_ice=target.hp
	target.mark=test.turn+2
	expect(test.act("card",0,38) and target.hp==before_ice-test.C[16].atk and target.mark>=test.turn,"ordinary frost spell leaves mark")
	expect(h.preview_at(where).is_empty(),"hover delay")
	advance(h.HOVER_DELAY+.01)
	expect(h.preview_at(where).get("id")==ally.id and h.life_text(ally)=="生命 7 / 7","hover identifies live unit")
	g.hit(hero.z,1)
	var after=effects.collect(g,hero,5)
	expect(after[0].size()==3 and after[0][0][0]=="临时护甲","shield consumed before defence")
	g.act("end")
	var second=effects.collect(g,hero,5)
	expect(second[1][1][2].contains("下次我方行动结束") and second[1][2][2].contains("对方行动结束") and not second[1][2][2].contains("下次"),"turn countdown")
	g.apply_curse(hero,4)
	g.act("end")
	var third=effects.collect(g,hero,h.visible_armor(hero))
	expect(hero.plate==0 and hero.slow==0 and third[0].size()==2,"temporary mitigation and slow expire")
	expect(third[1].size()==2 and third[1][1][0]=="怨咒 8","curse duration refreshed")
	g.act("end")
	expect(effects.collect(g,hero,hero.armor)[1].is_empty(),"expired effects omitted")
	var victim=g.spawn(4,0,42)
	victim.mark=g.turn+2
	g.heroes[1].ap=1
	g.apply_curse(g.heroes[1],2)
	expect(g.act("hit",43,42) and victim.mark<0 and g.heroes[1].curse<0,"consumption on hit")
	expect(effects.collect(g,victim,0)[1].is_empty() and effects.collect(g,g.heroes[1],0)[1].is_empty(),"removed effects disappear")
	var foe=g.spawn(5,1,29)
	m.sync()
	h.pinned={"z":29,"k":5,"id":foe.id}
	g.grass=[29,51]
	expect(h.preview_at(m.board_c[29]).is_empty() and effects.collect(g,foe,0)==[[],[]],"concealment invalidates inspection")
	g.grass=[]
	for attr in ["shield","bonus","brand","boost","rage","plate","flank","charge","steal","salvo","shatter","slow","rest"]:
		ally[attr]=1
	ally.shield=true
	ally.mark=g.turn+2
	g.apply_curse(ally,3)
	var many=effects.collect(g,ally,1)
	var panels=effects.layout(h.inspect_effects(ally))
	expect(many[0].size()+many[1].size()>12 and panels.size()==2 and effects.height(panels)<=850.,"dense statuses fit")
	expect(panels[0].kind==effects.BENEFIT and panels[1].kind==effects.HARM,"no equipment header on soldier")
	g.freeze_ground(ally.z,1)
	expect(effects.collect(g,ally,1)[1].any(func(row):return row[0]=="对方霜地"),"frost under a unit")
	g.freeze_ground(41,g.side)
	var frost = h.RealmMarks.tile(g,41)
	var info = h.RealmMarks.description(g,frost)
	var team = effects.team(g.side)
	expect(info==[team+"霜地","至下次"+team+"行动结束",g.DB.meaning("霜地")],"frost expiry and glossary")
	g.realm.forecast.append(41)
	expect(h.RealmMarks.description(g,frost).is_empty(),"stale frost preview")
	expect(h.RealmMarks.description(g,h.RealmMarks.tile(g,41)).slice(3)==info,"terrain and frost coexist")
	for group in many:
		for row in group:
			var width=h.bold.get_string_size(row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
			width+=h.bold.get_string_size(effects.phrase(row),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
			expect(width<=effects.WIDTH-51 and not row[1].is_empty() and "回合" not in effects.phrase(row),"full effect and duration fit")


func run_cases():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.start(320, 0)
	var g = m.g
	var h = m.hud
	var p = g.players[0]
	var victim = g.heroes[1]
	g.units.erase(victim.z)
	victim.z = 39
	g.units[victim.z] = victim
	m.bodies[victim.id].position = m.point(victim.z)
	var guard = g.spawn(4, 1, 30)
	# Put the guard one square above the target.
	m.sync()
	p.hand = [15, 15, 21]
	p.energy = 10
	m.command("card", 0, 39)
	expect(victim.hp == 30 and guard.hp == 7 and p.hand == [15, 21], "reserve cost only")
	# Rules settle on input, bars and damage flashes at the impact frame.
	var flight = m.SpellFX.duration(15, 2)
	advance(flight - .05)
	expect(h.visible_life(victim) == 30 and h.visible_life(guard) == 7, "before release")
	expect(victim.hp == 30 and guard.hp == 7 and h.vitals.is_empty(), "no premature damage")
	expect(m.history.entries.is_empty() and not g.act("end"), "flight locks turn and hides future damage")
	advance(.05)
	expect(victim.hp == 27 and guard.hp == 6 and m.history.entries.size() == 3, "one damage batch")
	expect(h.visible_life(victim) == 27 and h.visible_life(guard) == 6, "simultaneous splash")
	for u in [victim, guard]:
		var state = h.vitals[u.id]
		var v = h.life_sample(state, state.born + .13)
		expect(is_equal_approx(v.x, u.hp) and v.y > v.x, "delayed loss")
		var end = h.life_sample(state, state.born + .81)
		expect(end.x == u.hp and end.y == u.hp, "trail completed")
	m.wait = 0.
	advance(.25)
	var at_hit = h.life_sample(h.vitals[victim.id], m.tick + flight)
	m.command("card", 0, 39)
	advance(flight)
	var after = h.life_sample(h.vitals[victim.id], m.tick)
	expect(is_equal_approx(at_hit.y, after.y) and victim.hp == 24, "follow-up")
	var own = g.heroes[0]
	own.hp = 28
	m.wait = 0.
	m.command("card", 0, own.z)
	expect(h.visible_life(own) == 28, "healing wind-up")
	advance(m.SpellFX.duration(21))
	var healing = h.vitals[own.id]
	expect(own.hp == 30 and healing.after - healing.before == 2, "healing cap")
	var now = h.life_sample(healing, m.tick + .31)
	expect(now.x > 28 and now.x < 30 and now.y < now.x, "rising heal")
	p.hand = [15]
	p.energy = 4
	m.wait = 0.
	guard.hp = 1
	m.command("card", 0, guard.z)
	advance(m.SpellFX.duration(15, 3))
	expect(guard.z not in g.units and h.vitals[guard.id].after == -2, "death tail")
	expect(m.floats.any(func(f):return f.get("text")=="−3" and f.z==guard.z),"full overkill float")
	expect(m.history.entries.any(func(e):return e.verb=="击败" and e.delta==-3),"full overkill log")
	m.start(83, 3)
	expect(h.vitals.is_empty() and h.bursts.is_empty(), "restart")
	badge_contacts()
	hidden_finale()
	life_numbers()
	check_expiry()
	visible_squares()
	statuses()
	print("VITALS_OK ", n)
	quit()
