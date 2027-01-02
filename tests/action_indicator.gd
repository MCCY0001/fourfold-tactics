extends SceneTree

var m
var g
var hud
var checks = 0
var failures = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func opponent(hand, energy):
	m.start(67, 0)
	m.command("end")
	g.talents = false
	g.players[1].hand = hand
	g.players[1].energy = energy
	g.heroes[1].ap = 0


func check_trajectory():
	var guide = hud.indicator
	var origin = Vector2(800,46)
	var dst = guide.FACE.get_center()
	for t in [0.,.1,.4,.7]:
		var still = guide.card_pose(t,true)
		check(still*dst==dst and still.get_scale()==Vector2.ONE,"reduced reveal is always docked")
	var last = origin
	var scale0 = .16
	var step = INF
	for i in range(1,22):
		var pose = guide.card_pose(.7*i/21.)
		var point = pose*dst
		var scale1 = pose.get_scale().x
		check(point.x>last.x and point.y>last.y and scale1>scale0,"continuous fly and grow")
		check(absf((point-origin).cross((dst-origin).normalized()))<.001,"straight from hand to dock")
		check(point.distance_to(last)<step,"easing toward dock")
		step = point.distance_to(last)
		last = point
		scale0 = scale1
	check(last.is_equal_approx(dst) and guide.card_pose(1.6).is_equal_approx(Transform2D.IDENTITY),"steady during reading")


func check_card_arrow():
	opponent([15],4)
	var guide=hud.indicator
	for zoom in [.76,1.,1.84]:
		m.zoom = zoom
		m.position_view()
		for z in [g.heroes[0].z,40]:
			var first = guide.card_arrow(m,z,0.)
			var middle = guide.card_arrow(m,z,.3)
			var last = guide.card_arrow(m,z,.6)
			check(guide.FACE.grow(.01).has_point(first[0]) and not guide.FACE.grow(-.01).has_point(first[0]),"edge anchor")
			check(first[0]==first[1] and first[0]==last[0] and middle[1].is_equal_approx(last[0].lerp(last[1],.5)),"growing arrow")
			check(last==guide.card_arrow(m,z,.99),"holds full aim")
			if z==40:
				check(last[1].is_equal_approx(m.board_c[z]),"cell projection")
			else:
				var model=m.bodies[g.units[z].id]
				var point=m.cam.unproject_position(model.position+Vector3(0.,.42*m.board_scale(),-.19))
				check(last[1].is_equal_approx(point),"unit projection")


func check_cards(fast):
	var face = 1.6 * (.7 if fast else 1.)
	var aim = .35 if fast else .5
	opponent([15], 3)
	var target = g.spawn(4, 0, 41)
	var hp = target.hp
	m.sync()
	var foe = g.players[1]
	m._process(m.wait)
	check(m.revealed_card == 15 and m.pending_ai == ["card", 0, 41], "bomb chosen")
	check(is_equal_approx(m.wait, face), "card duration")
	await process_frame
	m._process(face - .01)
	m.battle_settings = true
	m._process(3.)
	m.battle_settings = false
	check(m.revealed_card == 15 and foe.hand == [15] and foe.energy == 3, "pause during reveal")
	m._process(.011)
	check(m.revealed_card == -1 and is_equal_approx(m.wait, aim), "arrow after reveal")
	await process_frame
	m._process(aim - .01)
	check(m.n_ai == 1 and foe.hand == [15] and target.hp == hp and foe.energy == 3, "no early cast")
	m._process(.011)
	check(m.pending_ai.is_empty() and foe.hand.is_empty() and foe.energy == 0, "commit once")
	check(m.n_ai == 1 and not g.pending_magic.is_empty(), "original spell animation follows preview")
	m._process(m.wait + .01)
	check(target.hp == hp - 3, "damage on impact")

	opponent([m.DB.CRYSTAL, 4], 1)
	m._process(m.wait)
	check(m.revealed_card == m.DB.CRYSTAL and g.players[1].energy == 1, "crystal visible")
	m._process(face)
	check(is_equal_approx(m.wait, aim) and m.revealed_card == -1, "crystal remains docked")
	m._process(aim - .01)
	check(not m.pending_ai.is_empty() and g.players[1].energy == 1, "read crystal before grant")
	m._process(.011)
	check(m.pending_ai.is_empty() and g.players[1].energy == 2, "crystal skips targeting")
	m._process(m.wait)
	check(m.revealed_card == 4 and m.n_ai == 2, "next card has its own reveal")
	var dest = m.pending_ai[2]
	m._process(face)
	check(dest not in g.units and is_equal_approx(m.wait, aim), "summon points before spawning")
	m._process(aim)
	check(g.units[dest].k == 4 and g.players[1].hand.is_empty(), "summoned on indicated cell")

	opponent([0], 4)
	m._process(m.wait)
	check(m.revealed_card == 0, "weapon reveal")
	m._process(face)
	m._process(aim - .01)
	check(g.heroes[1].w < 0 and g.players[1].hand == [0], "read before equip")
	m._process(.011)
	check(g.heroes[1].w == 0 and g.players[1].hand.is_empty(), "equip after hold")


func check_units(fast):
	var aim = .35 if fast else .5
	opponent([], 0)
	var actor = g.spawn(4, 1, 39)
	actor.ap = 2
	m.sync()
	m._process(m.wait)
	check(m.pending_ai == ["walk", 39, 38] and actor.z == 39, "walk preview")
	check(is_equal_approx(m.wait, aim), "move duration")
	m._process(aim)
	check(actor.z == 38 and m.pending_ai.is_empty(), "move first")
	m._process(m.wait)
	check(m.pending_ai == ["hit", 38, 37] and g.heroes[0].hp == 30, "attack preview after arrival")
	m._process(aim)
	check(g.heroes[0].hp < 30 and m.n_ai == 2, "attack once")

	opponent([], 3)
	g.talents = true
	g.heroes[1].race = 0
	g.heroes[1].hp = 20
	m._process(m.wait)
	check(m.pending_ai == ["skill", -1, 43] and g.heroes[1].hp == 20, "heal preview")
	m._process(aim)
	check(g.heroes[1].hp == 24 and m.pending_ai.is_empty(), "heal after preview")
	m._process(m.wait)
	check(g.side == 0 and m.pending_ai.is_empty(), "end turn without an arrow")


func check_player():
	opponent([m.DB.CRYSTAL, 4], 1)
	m._process(m.wait)
	m.start(67, 0)
	check(m.pending_ai.is_empty() and m.revealed_card < 0, "restart discards pending card")
	m._process(2.)
	g.heroes[0].ap = 3
	g.spawn(4, 1, 40)
	m.sync()
	m.select_unit(37)
	var guide = hud.indicator
	hud.mouse = m.board_c[40]
	check(guide.preview(hud) == [[37, 39, guide.MOVE], [39, hud.mouse, guide.ATTACK]], "approach and strike")
	hud.mouse = m.board_c[39]
	check(guide.preview(hud) == [[37, hud.mouse, guide.MOVE]] and m.focus_path[39] == [38, 39], "one arrow, two steps")
	hud.mouse += Vector2(13,4)
	check(guide.preview(hud)[0][1]==hud.mouse, "walk follows subcell position")
	hud.mouse = m.board_c[34]
	check(guide.preview(hud)==[[37,hud.mouse,null]], "invalid destination gets a cross instead of a route")
	m.guide.last_pointer = hud.mouse
	check(guide.preview(hud).is_empty(),"no error under a stationary previous pick")
	m.guide.last_pointer = m.guide.CLOSED
	g.spawn(4,0,30)
	m.sync()
	m.select_unit(37)
	hud.mouse = m.board_c[30]
	check(guide.preview(hud).is_empty(), "switching allies is a valid input")
	m.touch.unit_drag = {"origin":37}
	check(guide.preview(hud)==[[37,hud.mouse,null]], "cannot drag a unit onto an ally")
	m.touch.reset()
	g.players[0].hand = [4, m.DB.CRYSTAL]
	g.players[0].energy = 4
	m.pick_card(1)
	check(guide.preview(hud).is_empty(), "no crystal arrow")
	m.pick_card(0)
	hud.mouse = m.board_c[38]
	var arrows = guide.preview(hud)
	check(arrows == [[37,hud.mouse,guide.TARGET]], "legal deployment keeps its target arrow")
	hud.mouse = m.board_c[40]
	check(guide.preview(hud)==[[37,hud.mouse,null]], "cannot deploy on top of a unit")
	m.dragging = true
	hud.mouse = hud.card_rect(0).get_center()
	check(guide.preview(hud).is_empty(),"dragging outside the board is cancellation")
	m.dragging = false
	m.cancel()
	check(guide.preview(hud).is_empty(), "cancel clears preview")
	m.pick_card(0)
	m.play_card(38)
	check(g.units.has(38) and guide.released == [[37,38,guide.TARGET]], "committed arrow follows board")
	m.lobby()
	check(guide.released.is_empty(), "no arrows in lobby")


func check_forecasts():
	m.profile.hero=2
	m.deck=m.DB.ROUTES[2][0]
	m.start(67,0)
	m._process(2.)
	g.obstacles=[]
	g.grass=[]
	var player=g.players[0]
	player.hand=[57]
	player.energy=4
	var target=g.spawn(4,1,40)
	target.hp=2
	var row=m.feedback.forecasts(g.simulate("card",0,40))[target.id]
	check(row.lethal and row.delta==-2,"exact lethal spell")
	target.armor=1
	row=m.feedback.forecasts(g.simulate("card",0,40))[target.id]
	check(not row.lethal and row.delta==-1,"armor prevents lethal")
	g.give_mark(target,2)
	row=m.feedback.forecasts(g.simulate("card",0,40))[target.id]
	check(row.lethal and row.delta==-3,"mark enables lethal")
	target.shield=true
	check(not m.feedback.forecasts(g.simulate("card",0,40)).has(target.id),"ward prevents lethal")
	check(target.hp==2 and target.armor==1 and target.shield and g.mark_bonus(target)==2,"no live status consumed")
	var guard=g.spawn(169,1,39)
	guard.hp=2
	g.units.erase(40)
	row=m.feedback.forecasts(g.simulate("card",0,39))[guard.id]
	check(not row.lethal and row.delta==-1,"lone guard reduction")
	var blade=g.spawn(4,0,38)
	blade.ap=1
	guard.hp=1
	guard.guard=true
	row=m.feedback.forecasts(g.simulate("hit",38,39))[guard.id]
	check(row.lethal,"direct attack")
	var probe=g.preview_copy()
	probe.hit(38,1)
	probe.hit(39,1)
	probe.hit(38,1)
	var rows=m.feedback.forecasts(probe.events)
	check(rows[guard.id].lethal and not rows[blade.id].lethal and rows[blade.id].delta==-2,"separate targets and multiple hits")


func check_aim():
	m.profile.hero = 5
	m.deck = 14
	m.start(67,0)
	m.wait = 0.
	g.obstacles = []
	g.players[0].energy = 2
	g.grass = [40]
	var foe = g.spawn(4,1,40)
	m.sync()
	m.prepare_skill()
	var guide = hud.indicator
	hud.mouse = m.board_c[41]
	check(guide.preview(hud)==[[37,hud.mouse,null]],"skill out of range")
	hud.mouse = m.board_c[39]
	check(guide.preview(hud)==[[37,hud.mouse,guide.TARGET]],"legal blink")
	hud.mouse = m.board_c[40]
	var hidden = guide.preview(hud)
	guide.draw_rejection(hud,hud.mouse)
	var covered = hud.ground_targets[40]
	hud.ground_targets.clear()
	check(g.hidden_at(foe.z,0) and hidden==[[37,hud.mouse,null]],"unscouted clearing")
	g.units.erase(foe.z)
	m.sync()
	m.prepare_skill()
	check(guide.preview(hud)==hidden,"same marker whether occupied or not")
	guide.draw_rejection(hud,hud.mouse)
	check(hud.ground_targets[40]==covered,"ground symbol cannot reveal a hidden soldier")
	hud.ground_targets.clear()
	m.cancel()
	g.steps = {38:[37,"移动"], 30:[29,"移动"]}
	g.spawn(4,0,29)
	m.bonus_actor = 37
	hud.mouse = m.board_c[29]
	check(guide.preview(hud).is_empty(),"may switch bonus actor")
	hud.mouse = m.board_c[30]
	check(guide.preview(hud)==[[37,hud.mouse,null]],"other actor's bonus destination")
	hud.mouse = m.board_c[38]
	check(guide.preview(hud)==[[37,hud.mouse,guide.MOVE]],"legal bonus destination")
	m.deck = 0
	m.profile.hero = 0


func check_shift():
	m.start(67, 0)
	m.wait = 0.
	g.obstacles = []
	var p = g.players[0]
	p.hand = [96]
	p.energy = 5
	var ally = g.spawn(50,0,39)
	m.sync()
	m.pick_card(0)
	hud.mouse = m.board_c[38] + Vector2(15.,-6.)
	check(hud.indicator.preview(hud)[0].slice(0,2)==[37,hud.mouse],"continuous first aim")
	m.play_card(38,hud.mouse)
	check(hud.indicator.preview(hud).is_empty(),"resting over the accepted drop")
	hud.mouse = m.board_c[39]
	check(m.aim == [39] and m.deployment.ghost != null and 38 not in g.units,"preview and eligibility")
	check(hud.indicator.preview(hud)==[[38,hud.mouse,hud.indicator.TARGET]],"aim from courier")
	m.play_card(39,hud.mouse)
	check(hud.indicator.preview(hud).is_empty(),"accepted pick does not become a rejection")
	hud.mouse = m.board_c[40]
	check(38 not in m.aim and 40 in m.aim and ally.z==39 and p.energy==5,"select before paying")
	check(hud.indicator.preview(hud)==[[39,hud.mouse,hud.indicator.MOVE]],"aim from ally")
	m.cancel()
	check(m.aim==[39] and m.card_picks.is_empty(),"undo unit")
	m.cancel()
	check(m.anchor==-1 and 38 in m.aim and not m.deployment.ghost,"undo cell")
	m.cancel()
	check(m.chosen==-1 and p.hand==[96] and p.energy==5,"cancel before spending")
	m.pick_card(0)
	m.play_card(38)
	m.play_card(39)
	m.play_card(40)
	check(p.hand.is_empty() and p.energy==3 and m.queued_step==[39,40],"one charge and landing")
	m.cancel()
	m._process(1.)
	m._process(1.)
	check(ally.z==40 and g.steps.is_empty() and ally.acted_turn==-1 and m.queued_step.is_empty(),"step once after landing")
	p.hand = [96]
	m.pick_card(0)
	m.play_card(39)
	m.accept_picks()
	check(p.energy==1 and ally.z==40 and g.steps.is_empty(),"skip preserves position")


func check_stages():
	opponent([96],4)
	g.obstacles = []
	var hero = g.heroes[1].z
	var src = hero-2
	var cell = hero-1
	g.spawn(4,1,src)
	m.sync()
	m.pending_ai = ["card",0,cell,false,[src]]
	m.revealed_card = 96
	m.wait = 0.
	m.advance_ai()
	check(m.ai_stage==0 and m.revealed_card==-1,"AI aim deployment")
	m._process(m.wait+.01)
	check(m.ai_stage==1 and m.deployment.ghost and g.players[1].energy==4,"AI preview ability")
	m._process(m.wait+.01)
	check(cell in g.units and g.players[1].energy==2 and not m.deployment.ghost,"AI deploy once")
	m._process(m.wait+.01)
	check(m.pending_ai.size()>0 and m.pending_ai[0]=="step","AI displays move")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.layout = 1
	g = m.g
	hud = m.hud
	check_trajectory()
	check_card_arrow()
	for fast in [false, true]:
		m.haste = fast
		await check_cards(fast)
		check_units(fast)
	check_player()
	check_forecasts()
	check_aim()
	check_shift()
	check_stages()
	print("INDICATOR_OK ", checks, " ERRORS ", failures)
	quit(int(failures > 0))
