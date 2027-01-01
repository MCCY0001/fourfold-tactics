extends SceneTree

var m
var count = 0
var failures = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	count += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func click(pos, button):
	var event = InputEventMouseButton.new()
	event.position = pos
	event.button_index = button
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func pass_turn():
	m.wait = 0.
	m.command("end")


func check_rounds():
	for first in 2:
		m.start(123,2,true,first)
		m.intro.advance(m,m.intro.SWEEP + m.intro.DURATION + .1)
		m.opening_hand.active = false
		m.g.confirm_opening([])
		m.feedback.start_turn(m,0)
		for i in 8:
			var seat = (first+i)%2
			var number = int(i/2)+1
			var label = "第 %d 轮 · %s" % [number, "我方" if seat==0 else "对方"]
			check(m.g.round_number()==number and m.g.side==seat, "two actions per round")
			check(m.g.action_label()==label and m.feedback.banner_title(m)==label, "handover "+label)
			m.tick += m.wait+.01
			if i==7:
				# The same command triggers fire and healing before handover,
				# then a spring heals the other side at the next action start.
				var g=m.g
				g.spawn(4,seat,g.realm.cells.front())
				var healer=g.spawn(113,seat,40)
				healer.soul=true
				for hero in g.heroes: hero.hp-=3
				g.spawn(25,first,g.heroes[first].z-9)
				m.sync()
			pass_turn()
		var log_rows = m.history.entries
		check(log_rows.size()==3,"two end effects and a start effect")
		if log_rows.size()==3:
			check(log_rows[0].actor.name=="地火" and log_rows[0].delta==-1 and log_rows[0].side==1-first and log_rows[0].round==4,"fire belongs to outgoing side")
			check(log_rows[1].delta==2 and log_rows[1].side==1-first and log_rows[1].round==4,"soul heal before handover")
			check(log_rows[2].delta==2 and log_rows[2].side==first and log_rows[2].round==5,"spring after handover")


func check_forest_notice():
	m.start(123,0)
	var g = m.g
	var fx = m.feedback
	for i in 6:
		pass_turn()
		var turn_span = fx.PLAYER_BANNER if g.side == 0 else fx.OPPONENT_BANNER
		check(is_equal_approx(m.wait,maxf(turn_span*fx.speed,fx.deal_time())), "no extra forest delay")
		if i<3: check(g.sprouts.is_empty() and g.grass.is_empty(),"quiet first two rounds")
		if i in [3,5]:
			check(not (g.sprouts if i==3 else g.grass).is_empty(), "forest phase on the board")
			check(fx.banner_title(m) == "第 %d 轮 · 我方" % (3 if i==3 else 4), "normal handover")
			m.tick += m.wait+.001
			check(fx.banner_title(m).is_empty(), "no second forest banner")
	m.animals = false
	var u = g.spawn(5,0,g.grass[0])
	m.sync()
	m._process(.01)
	var actor = m.bodies[u.id].get_child(0)
	check(actor.get_meta("veiled",false) and m.rim.undergrowth.visible, "concealment visible without weather")
	u.revealed = true
	m._process(.01)
	check(not actor.get_meta("veiled",false), "normal material restored")
	m.start(123,1)
	check(g.grass.is_empty() and g.sprouts.is_empty(), "realm change clears notice and cover")
	m.start(233,0,true,1)
	m.intro.advance(m, m.intro.SWEEP + m.intro.DURATION + .1)
	m.opening_hand.active = false
	g.confirm_opening([])
	pass_turn()
	pass_turn()
	g.players[1].pile.clear()
	pass_turn()
	pass_turn()
	m._process(fx.FATIGUE_DURATION + .03)
	check(g.pending_fatigue == 0 and g.winner < 0 and m.wait < 1., "fatigue has no additional realm delay")
	check(not g.sprouts.is_empty() and fx.banner_title(m) != "嫩芽初现", "forecast survives fatigue")


func check_controls():
	m.start(67, 0)
	m._process(2.)
	var g = m.g
	var h = m.hud
	var p = g.players[0]
	var u = g.heroes[0]
	u.ap = 3
	var target = g.spawn(4, 1, 40)
	m.sync()
	m.select_unit(u.z)
	check(m.approaches.get(40) == 39 and 40 in m.marks, "two steps then strike")
	var preview = g.simulate("hit", 37, 40, false, -1, 39)
	check(preview.size() >= 3 and preview[0].path == [38,39] and u.z == 37 and u.ap == 3, "pure approach preview")
	g.ice[39] = {"s": 1, "until": 99}
	m.select_unit(u.z)
	check(40 not in m.marks, "frost leaves no AP for the attack")
	g.ice.clear()
	g.traps[39] = {"s": 1, "k": 14}
	m.select_unit(u.z)
	check(40 not in m.marks and g.traps.has(39), "snare excludes approach")
	g.traps[39].k = 13
	u.hp = 1
	m.select_unit(u.z)
	check(40 not in m.marks and u.hp == 1, "lethal trap excluded")
	g.traps.clear()
	u.hp = 25
	u.used = 1
	m.select_unit(u.z)
	check(40 not in m.marks, "already attacked")
	u.used = 0
	u.w = 1
	m.select_unit(u.z)
	check(40 in m.marks and 40 not in m.approaches, "ranged attack stays put")
	u.w = -1
	u.ap = 2
	m.select_unit(u.z)
	click(m.board_c[40], MOUSE_BUTTON_LEFT)
	check(u.z == 37 and u.ap == 2 and target.hp == 7, "unreachable target costs nothing")
	u.ap = 3
	m.select_unit(u.z)
	var e = InputEventMouseButton.new()
	e.position = m.board_c[40]
	e.button_index = MOUSE_BUTTON_MIDDLE
	e.pressed = true
	root.push_input(e, true)
	var drag = InputEventMouseMotion.new()
	drag.position = e.position + Vector2(3, 1)
	root.push_input(drag, true)
	check(m.dragging_view and m.pan_offset == Vector3.ZERO, "middle slop")
	drag.position = e.position + Vector2(74, 46)
	root.push_input(drag, true)
	click(m.board_c[40], MOUSE_BUTTON_LEFT)
	e.pressed = false
	root.push_input(e, true)
	check(not m.dragging_view and m.board_c[40].distance_to(drag.position) < 1., "pan follows cursor")
	check(m.focused == 37 and u.ap == 3 and u.z == 37, "pan suppresses command")
	for z in 81:
		if g.inside(z):
			check(m.cell(m.board_c[z]) == z, "panned picking")
	click(m.board_c[40], MOUSE_BUTTON_LEFT)
	check(u.z == 39 and u.ap == 1 and target.hp == 7 and not m.queued_hit.is_empty(), "walk first")
	m._process(1.)
	check(u.ap == 0 and u.used == 1 and target.hp == 6 and m.queued_hit.is_empty(), "automatic attack")
	m._process(1.)
	check(target.hp == 6, "no repeat")
	var pivot = m.bodies[u.id].get_child(0)
	var original = pivot.scale
	for k in [5, 10]:
		var neighbor = g.spawn(k, 0, u.z - 9)
		m.sync()
		m._process(.2)
		check(pivot.scale.is_equal_approx(original), "adjacent deployment keeps hero size")
		g.units.erase(neighbor.z)
		m.bodies[neighbor.id].queue_free()
		m.bodies.erase(neighbor.id)
		m._process(.2)
		check(pivot.scale.is_equal_approx(original), "vacating space keeps hero size")
	for k in h.D.ARMY:
		check(h.D.FIGURE_SCALE[k] < h.D.FIGURE_SCALE[12], "smaller troops")
	for k in h.D.BUILDINGS:
		check(h.D.FIGURE_SCALE.has(k), "building preset")
	for race in 8:
		check(Rect2(Vector2.ZERO, h.HERO_ART.get_size()).encloses(h.hero_region(race)), "hero illustration")
	p.pile.clear()
	m._process(.1)
	var said = m.feedback.empty_at
	m._process(3.)
	check(m.feedback.empty_turn == g.turn and said == m.feedback.empty_at, "one warning per turn")
	check(h.card_rect(0).size.y > h.card_rect(0).size.x and h.card_rect(0).position.y > m.feedback.STRIP.end.y + 13, "portrait hand")


func check_history():
	m.start(67, 0)
	m._process(2.)
	var g = m.g
	var record = m.history
	check(record.entries.is_empty(), "clear old battle history")
	var enemy = g.spawn(4, 1, 38)
	m.sync()
	m.command("hit", 37, 70)
	check(record.entries.is_empty(), "ignore invalid attacks")
	m.wait = 0.
	m.command("hit", 37, 38)
	var row = record.entries.back()
	check(row.actor.side == 0 and row.target.name == "盾兵" and row.delta == -1, "attacker and target")
	pass_turn()
	m.wait = 0.
	m.command("hit", 38, 37)
	row = record.entries.back()
	check(row.side == 1 and row.actor.name == "盾兵" and row.target.side == 0 and row.delta == -2, "enemy attack")
	enemy.shield = true
	g.players[0].pile = [4]
	pass_turn()
	check(m.feedback.fatigue == 0 and m.feedback.empty_turn == g.turn, "last draw does not hurt")
	check(not m.feedback.fatigue_active(m) and not m.has_method("tell"), "no routine popups on last draw")
	m.wait = 0.
	m.command("hit", 37, 38)
	check(record.entries.back().delta == 0 and record.entries.back().verb == "攻击", "blocked hit")
	check(record.entries.back().get("blocked")=="圣盾", "shield loss explains zero damage")
	record.toggle()
	check(record.expanded and record.offset == 0, "expand recent history")
	record.offset = 1
	record.add(g, record.unit_label(enemy), "攻击", record.unit_label(g.heroes[0]))
	check(record.offset == 0, "new events return to the top")
	record.offset = 1
	record.toggle()
	check(not record.expanded and record.offset == 0, "collapse returns to latest")
	for amount in [1, 2]:
		pass_turn()
		check(not m.feedback.fatigue_active(m), "no warning with cards")
		pass_turn()
		check(m.feedback.fatigue == amount and m.feedback.empty_turn == g.turn, "fatigue sum per turn")
		var before = g.heroes[0].hp
		var rows = record.entries.size()
		check(m.feedback.fatigue_active(m), "fatigue takes center")
		m.battle_settings = true
		m._process(2.)
		m.battle_settings = false
		check(m.feedback.fatigue_active(m) and g.heroes[0].hp == before, "modal preserves warning")
		m._process(1.)
		check(m.hud.preview_at(m.hud.card_rect(0).get_center()).is_empty(), "hover cannot hide fatigue")
		check(before == g.heroes[0].hp and rows == record.entries.size() and not g.act("end"), "read before loss")
		m._process(1.6)
		check(record.entries.back().delta == -amount and record.entries.back().side == 0, "one fatigue row")
		check(g.heroes[0].hp == before - amount, "actual fatigue hit")
		check(not m.feedback.fatigue_active(m), "fatigue pops once then fades")
	pass_turn()
	g.heroes[0].hp = 2
	pass_turn()
	check(g.winner == -1 and g.heroes[0].hp == 2 and m.feedback.fatigue == 3, "full lethal forecast")
	check(m.feedback.fatigue_active(m) and m.wait > 2., "lethal draw shows actual total before finale")
	m._process(m.feedback.FATIGUE_DURATION+.01)
	check(g.winner == 1 and g.heroes[0].hp == -1 and g.fatigue_loss() == 3 and record.entries.back().delta == -3, "lethal fatigue retains full value")
	check(not m.feedback.fatigue_active(m) and m.wait > 0. and m.retired.size() == 1, "no result during fall")
	m._process(m.wait + .01)
	check(m.wait == 0. and m.retired.is_empty(), "lethal fatigue reaches result")
	m.start(67, 0)
	for k in m.DB.WEAPONS:
		var preview = m.deployment.miniature(m, k)
		check(preview.joints.has("grip") and preview.transform.is_finite() and preview.basis.x.length() < .01, "3D drag preview")
		preview.free()


func check_guard_rows():
	for ward in [false,true]:
		m.start(89,0)
		m.feedback.settle()
		var foe=m.g.spawn(4,1,38)
		foe.shield=ward
		foe.armor=0 if ward else 5
		m.g.players[0].hand=[16]
		m.g.players[0].energy=5
		m.sync()
		var before=foe.hp
		m.command("card",0,38)
		check(m.history.entries.is_empty(),"spell record waits for contact")
		var started=m.tick
		m.battle_settings=true
		m._process(2.)
		check(m.tick==started and not m.g.pending_magic.is_empty(),"settings freeze pending spell")
		m.battle_settings=false
		for i in 30:
			m._process(.05)
		var rows=m.history.entries
		check(m.g.pending_magic.is_empty() and before==foe.hp,"contact absorbed")
		check(rows.size()==2 and rows[0].verb=="施放" and rows[1].actor.name=="盾兵","one cast and one block")
		if rows.size()==2:
			check(rows[1].verb==("圣盾" if ward else "护甲抵挡"),"block type")
			check(rows[1].target.name==("破碎" if ward else "2"),"actual amount")


func check_auto_attacks():
	m.start(67, 0)
	m._process(2.)
	var g = m.g
	for k in m.DB.ARMY:
		var u = g.spawn(k, 0, 38)
		u.ap = m.DB.CARDS[k].ap
		var z = 39 + g.weapon(u).r
		if z != 43:
			g.spawn(4, 1, z)
		m.select_unit(38)
		if k==137:
			check(z in m.marks and not m.approaches.has(z) and g.formed(u), "squire formation already in range")
			g.units.erase(37)
			m.select_unit(38)
			check(m.approaches.get(z)==39 and z in m.marks, "squire after leaving formation")
			g.units[37]=g.heroes[0]
		elif u.ap >= 2:
			check(m.approaches.get(z) == 39 and z in m.marks, "army step into range " + str(k))
			var preview = g.simulate("hit", 38, z, false, -1, 39)
			check(preview.size() >= 2 and preview[0].t == "walk" and u.used == 0, "army preview " + str(k))
		else:
			check(z not in m.marks, "reserve attack point " + str(k))
		g.units.erase(38)
		if z != 43:
			g.units.erase(z)
	for k in m.DB.BUILDINGS:
		var structure = g.spawn(k, 0, 40)
		structure.ap = m.DB.CARDS[k].ap
		m.select_unit(40)
		check(m.approaches.is_empty() and m.marks == g.strikes(structure), "fixed defense " + str(k))
		g.units.erase(40)
	var cat = g.spawn(32, 0, 38)
	cat.ap = 2
	var target = g.spawn(4, 1, 39)
	m.select_unit(38)
	check(39 in m.approaches and g.dist(m.approaches[39], 39) == 2, "catapult backs out of minimum range")
	g.units.erase(38)
	g.units.erase(39)
	var archer = g.spawn(5, 0, 39)
	archer.ap = 2
	archer.hp = 1
	g.traps[40] = {"s": 1, "k": 13}
	m.select_unit(39)
	check(43 not in m.marks and 40 in g.traps, "soldier survives preview of lethal mine")
	g.traps.clear()
	m.sync()
	m.select_unit(39)
	click(m.board_c[43], MOUSE_BUTTON_LEFT)
	check(archer.z == 40 and archer.ap == 1 and m.queued_hit.get("actor") == archer.id, "click moves archer")
	m._process(.8)
	check(archer.used == 1 and g.heroes[1].hp == 28 and m.queued_hit.is_empty(), "automatic arrow")
	m._process(1.)
	check(g.heroes[1].hp == 28 and g.heroes[0].ap == 1, "archer acts once, hero untouched")
	var tower = g.spawn(10, 0, 42)
	tower.ap = 1
	m.sync()
	m.select_unit(42)
	click(m.board_c[43], MOUSE_BUTTON_LEFT)
	check(tower.z == 42 and tower.used == 1 and g.heroes[1].hp == 26, "one click tower shot")
	m.start(67, 0)
	var soldier = g.spawn(4, 0, 38)
	soldier.ap = 2
	target = g.spawn(4, 1, 40)
	m.sync()
	m.select_unit(38)
	m.attack_target(40)
	var replacement = g.spawn(4, 1, 40)
	m.sync()
	m._process(.9)
	check(soldier.z == 39 and not soldier.used and replacement.hp == 7, "no retargeting")


func check_handover():
	var saved_speed=m.haste
	var fx=m.feedback
	for energy in range(1,11):
		var radius=fx.ResourceArt.meter_radius(energy,3)
		var gem=fx.ResourceArt.ACTION_SPAN*radius/16.
		check(gem.x<gem.y and is_equal_approx(gem.y,36.*radius/16.),"AP diamond matches crystal height")
	for theme in 8:
		for case_id in 4:
			var first=case_id%2
			m.start(123,theme,true,first)
			m.intro.advance(m,m.intro.SWEEP + m.intro.DURATION + .1)
			m.opening_hand.active=false
			m.g.confirm_opening([])
			m.haste=case_id>=2
			fx.start_turn(m,0)
			for half in 16:
				var g=m.g
				var active = half in [6,10,14]
				var label = ""
				if active:
					label = g.Realm.TITLES[theme] if half==6 else fx.MOVED[theme]
				check(fx.realm_cue==label,[theme,first,half,label,fx.realm_cue])
				check(fx.banner_title(m)==g.action_label(),"one shared ribbon")
				m.tick+=.4*fx.speed
				fx.advance(m)
				check(fx.realm_sounded==active,"cue only on activation")
				var chime=m.last_chime
				m.tick+=.36*fx.speed
				fx.advance(m)
				check(m.last_chime==chime,"no repeat")
				m.tick+=m.wait+.1
				pass_turn()
			fx.settle()
			check(fx.realm_cue.is_empty(),"clear old change")
	m.haste=saved_speed


func check_realm_notices():
	for theme in range(1,8):
		m.start(123,theme)
		for half in 6:
			pass_turn()
			var fx = m.feedback
			var span = fx.PLAYER_BANNER if m.g.side==0 else fx.OPPONENT_BANNER
			check(is_equal_approx(m.wait,maxf(span*fx.speed,fx.deal_time())), "no extra delay %d"%theme)
			if half<3: check(m.g.realm.cells.is_empty() and m.g.realm.forecast.is_empty(),"no early realm")
			if half not in [3,5]: continue
			check(not (m.g.realm.forecast if half==3 else m.g.realm.cells).is_empty(),"realm state preserved")
			m.tick += m.wait+.01
			check(fx.banner_title(m).is_empty(),"no text after turn handover")
		if theme not in [m.g.Realm.MIRROR,m.g.Realm.RAIL]:
			continue
		var g=m.g
		var a=g.realm.cells[0]
		var u=g.spawn(5,0,a)
		var dst=g.realm.destination(g,u)
		g.traps[dst]={"k":14,"s":1}
		m.sync()
		var trap=m.mechanisms[dst]
		m.wait=0.
		m.command("travel",a,dst)
		check(u.z==dst and trap in m.retired and dst not in m.mechanisms and dst not in g.traps,"travel retires trap")
		m._process(m.wait+1.)


func boundary_feedback():
	m.start(123,0)
	var g=m.g
	var logbook=m.history
	g.obstacles=[]
	g.summon_phantom(39)
	g.units[39].expires=g.turn
	m.sync()
	pass_turn()
	var expired=logbook.entries.filter(func(e):return e.actor.name=="幻魂")
	check(expired.size()==1 and expired[0].verb=="到期" and expired[0].target.name=="消散" and expired[0].delta==0,"expiry is not a player kill")
	m.start(123,0)
	var u=g.spawn(125,0,38)
	g.events.clear()
	g.hit(u.z,u.hp,true,"献祭")
	logbook.record(g,"card",{},null)
	check(logbook.entries.size()==1 and logbook.entries[0].verb=="献祭","sacrifice credited once")
	m.start(123,0)
	g.grass=[29]
	var foe=g.spawn(4,1,29)
	foe.mark=g.turn
	var ally=g.spawn(4,0,39)
	ally.curse=g.turn
	ally.curse_damage=2
	m.sync()
	pass_turn()
	check(logbook.entries.size()==1 and logbook.entries[0].verb=="怨咒" and logbook.entries[0].target.name=="到期","public expiration, hidden status omitted")
	pass_turn()
	check(logbook.entries.size()==1,"expiry not repeated")
	m.start(123,0)
	var expected=[]
	for reduced in [false,true]:
		m.profile.reduced_motion=reduced
		m.start(123,0)
		m.wait=0.
		g.players[0].hand=[4]
		g.players[0].energy=2
		m.command("card",0,38)
		var outcome=[g.players[0].energy,g.players[0].hand.size(),g.units[38].hp,g.heroes[0].ap,logbook.entries.duplicate(true)]
		if reduced:
			check(expected==outcome,"motion preference does not affect command or log")
		expected=outcome
	m.profile.reduced_motion=false


func check_lines():
	var lines = preload("res://data/troop_voices.gd").LINES
	var recorded = 0
	for k in m.DB.ARMY:
		check(k in lines and lines[k].size() == 2 and lines[k][0] != lines[k][1], ["line pair",k])
		var takes = 0
		var expected_pair = k not in [137,139,149]
		for tag in ["in","out"]:
			var path = "res://assets/audio/troops/%d_%s.ogg" % [k,tag]
			check(ResourceLoader.exists(path)==expected_pair,["voice placement",k,tag])
			if ResourceLoader.exists(path):
				var sample = load(path)
				check(sample.get_length() > .2 and not sample.loop, ["voice",k,tag])
				takes += 1
		check(takes == (2 if expected_pair else 0), ["voice coverage",k])
		recorded += takes
	check(recorded==192,"152 original and 40 new Mandarin lines")
	print("VOICE_COVERAGE ",recorded,"/",m.DB.ARMY.size()*2)


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	check_lines()
	m.handheld = false
	m.layout = 1
	m.profile.hero = 0
	m.deck = 4
	m.start(123, 0)
	var h = m.hud
	var fx = m.feedback
	var g = m.g
	var p = g.players[0]
	var hero = g.heroes[0]
	check(fx.banner_title(m) == "第 1 轮 · 我方", "opening banner")
	check(fx.first == 0 and fx.count == 3, "initial deal")
	check(fx.progress(.3, 0) > fx.progress(.3, 1) and fx.progress(1.1, 2) < 1. and fx.progress(.74, 1) < 0. and fx.progress(3.2, 2) == 1., "sequential flight")
	check(fx.brightness(0, 0, 1, .1) > fx.brightness(0, 1, 1, .1), "first energy lights alone")
	m._process(1.5)
	var enemy = g.spawn(4, 1, 38)
	m.sync()
	m.select_unit(37)
	var pos = m.board_c[38]
	check(h.preview_at(pos).is_empty(), "short hover")
	m.tick += .29
	check(h.preview_at(m.board_c[37]).is_empty(), "move to another unit")
	m.tick += .3
	check(h.preview_at(m.board_c[37]).is_empty(), "hover timer reset")
	m.tick += .21
	check(h.preview_at(m.board_c[37]).get("id") == hero.id, "delayed hover")
	check(h.subject_at(pos - Vector2(0, m.tile.y * .65)).get("id") == enemy.id, "above unit feet")
	check(h.preview_at(Vector2.ZERO).is_empty(), "exit hover")
	check(h.preview_at(h.card_rect(1).get_center()).get("i") == 1, "instant hand preview")
	p.energy = 3
	p.hand = [15, 4, 9]
	h.update_hand_lifts(-1)
	m.tick += .05
	check(h.update_hand_lifts(0) == 1 and h.hand_lifts[0] > 0. and h.hand_lifts[0] < .625, "hover rises gradually")
	var lift = h.hand_lifts[0]
	m.tick += .02
	check(h.update_hand_lifts(1) == 3 and h.hand_lifts[0] < lift, "switch reverses mid-lift")
	m.pick_card(0)
	for i in 5:
		m.tick += .05
		h.update_hand_lifts(-1)
	check(h.hand_lifts[0] == 1. and h.hand_lifts[1] == 0., "selection settles")
	m.profile.reduced_motion = true
	check(h.update_hand_lifts(1) == 3 and h.hand_lifts[1] == .625, "reduced motion snaps")
	m.profile.reduced_motion = false
	click(pos, MOUSE_BUTTON_RIGHT)
	check(h.preview_at(Vector2.ZERO).get("id") == enemy.id and m.chosen == 0, "pin preserves targeting")
	click(pos, MOUSE_BUTTON_LEFT)
	check(h.pinned.is_empty() and enemy.hp == 7 and p.energy == 3 and m.chosen == 0, "no click through")
	click(Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	check(m.chosen == -1, "empty right click still cancels")
	m.command("hit", hero.z, enemy.z)
	var half = fx.brightness(hero.id, 0, 0, m.tick + .09)
	check(half > 0. and half < 1. and fx.brightness(hero.id, 0, 0, m.tick + .3) == 0., "AP dims")
	m._process(1.)
	m.command("card", 1, 28)
	check(fx.brightness(0, 1, 1, m.tick + .4) == 0. and p.energy == 1, "energy spent")
	pass_turn()
	check(g.side == 1 and fx.count == 0, "opponent already has opening cards")
	check(fx.banner_title(m) == "第 1 轮 · 对方", "opponent banner without a draw")
	check(h.preview_at(h.card_rect(0).get_center()).is_empty(), "hover does not cover handover")
	m.tick += m.wait + .001
	check(fx.banner_title(m).is_empty(), "banner gone before AI plays")
	var old_size = p.hand.size()
	pass_turn()
	check(fx.banner_title(m) == "第 2 轮 · 我方", "player handover")
	check(g.side == 0 and fx.first == old_size and fx.count == 1, "only new cards dealt")
	check(fx.brightness(hero.id, 1, hero.ap, m.tick + .6) == 1., "AP restored")
	m.haste = true
	pass_turn()
	check(fx.banner_title(m) == "第 2 轮 · 对方" and is_equal_approx(m.wait, fx.OPPONENT_BANNER * .46), "fast opponent banner")
	check(fx.count == 1 and fx.progress(m.tick + .75, fx.first) == 1., "opponent fast deal")
	p.hand = [4, 4, 4, 4, 4, 4, 4]
	pass_turn()
	check(p.hand.size() == 8 and fx.count == 1 and fx.overflow.is_empty(), "last slot filled")
	pass_turn()
	p.pile = [16]
	pass_turn()
	check(fx.count == 0 and fx.overflow == [16] and fx.deal_time() <= m.wait, "burn one")
	check(not fx.fatigue_active(m), "last card burns without damage")
	m._process(fx.deal_time() + .01)
	check(fx.announced and fx.burned == 0 and p.fatigue == 0, "empty voice after burn")
	pass_turn()
	pass_turn()
	check(fx.fatigue_active(m) and p.fatigue == 0 and g.pending_fatigue == 1, "damage staged")
	m._process(fx.FATIGUE_DURATION + .02)
	check(fx.count == 0 and p.fatigue == 1, "single fatigue")
	g.winner = 1
	check(fx.banner_title(m).is_empty(), "victory takes priority")
	for k in h.D.LIST:
		var d = h.C[k]
		check(not d.desc.is_empty() and not d.story.is_empty(), d.n)
		for layout in [[384, 19], [304, 15], [378, 18]]:
			var size = layout[1] - 1
			var lines = h.card_lines(d.story, layout[0], size)
			var fits = lines.size() <= 2 and "".join(lines) == d.story
			for line in lines:
				fits = fits and h.bold.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= layout[0]
			check(fits, d.n + " " + str(layout))
	# Real turn order: banner, healing spring, fatigue draws. One visible
	# life transition per event, including when the same hero is affected.
	m.start(67, 0)
	m.animals = false
	g.side = 1
	hero = g.heroes[0]
	hero.hp -= 3
	var banner = g.spawn(45, 0, hero.z - 9)
	var pool = g.spawn(25, 0, hero.z + 9)
	g.players[0].pile.clear()
	m.sync()
	m.wait = 0.
	m.command("end")
	check(g.events[0].provider_id == banner.id and g.events[1].provider_id == pool.id, "healing source order")
	check(g.events[0].dmg == 1 and g.events[1].dmg == 2, "actual healing")
	check(m.trace.size() == 2 and hero.hp == g.health_cap, "heal before warning")
	check(
		m.films.filter(func(f): return f.kind == "pour").size() == 1,
		"essential healing without ambient effects"
	)
	m._process(fx.FATIGUE_DURATION + .01)
	check(m.trace.size() == 3 and m.trace[2][0] == "hit" and hero.hp == g.health_cap - 1, "fatigue after healing")
	m._process(1.)
	check(h.visible_life(hero) == hero.hp, "fatigue final life")
	check(m.history.entries.size() == 3 and m.history.entries[1].delta == 2, "two heals and fatigue")
	check_history()
	check_guard_rows()
	check_handover()
	check_realm_notices()
	check_rounds()
	check_forest_notice()
	check_controls()
	check_auto_attacks()
	boundary_feedback()
	print("FEEDBACK_OK " if failures == 0 else "FAIL feedback ", count, " ERRORS ", failures)
	# Finish the last mixer callback before disposing the test scene.
	await m.finish()
	if failures: quit(1)
