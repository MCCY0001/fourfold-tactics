extends SceneTree
## One playable position per card, through the actual pointer/keyboard handler.
## The rules suites exercise numeric effects and the alternative branches.

const D = preload("res://data/cards.gd")
var m
var g
var checked = 0
var bad = 0
var route = []
var commands = []
var probe = -1


func _initialize():
	call_deferred("run")


func click(pos):
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.position = pos
		e.global_position = pos
		e.button_index = 1
		e.pressed = down
		root.push_input(e, true)


func check(ok, reason):
	if not ok:
		bad += 1
		print("FAILED ", probe, " ", reason, " at ", route, " ", m.chosen, " ", m.aim)


func spawn(k, s, z):
	var u = g.spawn(k, s, z)
	u.ap = g.action_cap(u)
	return u


func prepare(k):
	m.profile.hero = maxi(0, D.crest(k))
	m.deck = 4 + 2 * m.profile.hero
	m.start(11, 0)
	g = m.g
	m.hud.g = g
	m.hud.buttons.clear()
	m.feedback.settle()
	g.players[0].cap = 10
	g.players[0].round = 5
	g.players[0].energy = 10
	g.heroes[0].ap = 3
	g.players[0].hand = [k]
	var z = 38
	if k==170:
		g.spawn(4,0,38)
		g.spawn(5,0,39)
	elif k in [172,198]:g.spawn(4,0,38).hp-=2
	elif k==176:
		z=39
		g.spawn(4,0,39)
	elif k in [182,207]:g.spawn(4,1,38)
	elif k==186:
		g.spawn(4,0,38).shield=true
		g.spawn(5,0,39)
	elif k==189:g.spawn(10,0,38).exhaust=true
	elif k==191:
		g.spawn(4,1,38).mark=g.turn
		g.spawn(5,1,39)
	elif k==194:g.spawn(60,0,39)
	elif k==196:g.spawn(60,0,38)
	elif k==202:
		g.heroes[0].used=2
		g.spawn(73,0,38)
	elif k==204:
		z=39
		g.spawn(4,1,39)
		g.spawn(78,0,38)
	elif k==208:g.summon_phantom(38)
	elif k==175:pass
	elif k in D.WEAPONS:
		z = 37
	elif k in [15, 16, 53, 57, 59, 79, 85, 88, 100, 101, 103, 154, 156]:
		spawn(4, 1, 38)
		if k == 154:
			g.heroes[0].shadow = 39
			g.heroes[0].shade_end = g.turn + 2
	elif k in [24, 48, 52]:
		spawn(10, int(k == 24), 38).hp -= 2
	elif k in [21, 23, 41, 43, 64, 65, 70, 71, 75, 131, 144]:
		var u = spawn(4, 0, 38)
		u.hp -= 1
		u.spent = 1
		u.ap = 1
		if k == 144:
			spawn(4, 0, 39)
			spawn(4, 0, 28)
	elif k in [47, 105, 129]:
		spawn(10, int(k == 129), 39).hp -= 1
	elif k in [96, 141, 139]:
		spawn(4, 0, 39).hp -= 1
	elif k in [115, 146, 168]:
		spawn(4, 1, 39)
	elif k in [127, 128]:
		spawn(60, 0, 39)
		spawn(4, 1, 29)
	elif k == 120:
		for n in [29, 39]:
			g.summon_phantom(n)
			g.units[n].expires = g.turn
	elif k == 136:
		spawn(66, 0, 40)
		spawn(66, 0, 41)
	elif k == 152:
		spawn(149, 0, 39)
		spawn(149, 0, 29)
	elif k == 160:
		g.heroes[0].used = 2
		g.heroes[0].hp = 21
	m.sync()
	m._process(.6)
	m.hud.turn_hints.dirty = true
	commands.clear()
	route = []
	return z


func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.executed.connect(func(c): commands.append(c))
	for k in D.LIST:
		probe = k
		var z = prepare(k)
		var p = g.players[0]
		var start = g.heroes[0].hp
		check(m.hud.turn_hints.card_issue(g, k) == "", "card has a valid target")
		check(z in g.targets(k, 0), "no primary " + str(z))
		click(m.hud.card_rect(0).get_center())
		check(m.chosen == 0 and z in m.aim, "select")
		route.append(z)
		click(m.board_c[z])
		var depth = 0
		var plus = m.choice_target >= 0
		if plus:
			check(p.hand == [k] and p.energy == 10, "payment reserved")
			var e = InputEventKey.new()
			e.keycode = KEY_E
			e.pressed = true
			root.push_input(e, true)
		while m.anchor >= 0 and depth < 4:
			check(p.energy == 10 and p.hand == [k] and commands.is_empty(), "reserved")
			var aim = m.aim.duplicate()
			check(m.guide.prompt(g, k, m.anchor, m.card_picks) != "", "missing target prompt")
			if k not in [71, 75]:
				check(m.guide.accept_label(k, m.card_picks) != "", "missing optional action")
			if aim.is_empty():
				break
			var at = aim[0]
			route.append(at)
			click(m.board_c[at])
			depth += 1
		for f in 35:
			m._process(.08)
			if m.wait <= 0 and m.queued_step.is_empty() and g.pending_magic.is_empty():
				break
		var cost = 10 - p.energy
		check(p.hand.is_empty() and cost == D.CARDS[k].c, "cost " + str(cost))
		check(commands.size() == (2 if k in [96, 141] else 1), "count " + str(commands))
		check(not plus or g.heroes[0].hp == start - g.blood_price(k), "blood")
		check(m.chosen < 0 and m.anchor < 0 and m.choice_target < 0 and m.queued_step.is_empty(), "cleared")
		checked += 1
		if k % 5 == 0:
			await process_frame
	for race in 8:
		probe = 200 + race
		m.profile.hero = race
		m.deck = 4 + 2 * race
		m.start(12, 0)
		g = m.g
		m.hud.g = g
		m.hud.buttons.clear()
		m.feedback.settle()
		g.players[0].energy = 6
		var hero = g.heroes[0]
		hero.hp = 20
		if race in [2, 3, 6, 7]:
			spawn(4, 1, 38)
		if race == 6:
			spawn(4, 1, 39)
		m.sync()
		route = []
		var z = 37 if race in [0, 4] else 38
		var aim = g.skill_targets(0)
		check(m.hud.turn_hints.skill_issue(g) == "", "ability allowed")
		check(z in aim, "skill target")
		m.prepare_skill()
		click(m.board_c[z])
		for f in 36:
			m._process(.05)
		check(g.players[0].energy == 4 and hero.ready == 3, "cost and cooldown")
		check(hero.hp == [24, 20, 20, 18, 20, 20, 20, 20][race], "life")
		if race == 1:
			check(g.units[z].k == 11 and g.units[z].hp == 8, "wall")
		if race == 4:
			check(hero.bonus == 3, "buff")
		if race == 5:
			check(hero.z == 38 and hero.ap == 1, "blink")
		if race in [2, 3, 6, 7]:
			check(g.units[z].hp == [0, 0, 5, 3, 0, 0, 5, 6][race], "hit")
		if race == 6:
			check(g.units[39].hp == 5, "splash")
		if race == 7:
			check(g.units[z].slow == 2, "slow")
		checked += 1
	check(checked == D.LIST.size() + D.H.ALL.size(), "roster")
	if bad:
		quit(1)
	else:
		print("CARD_INPUTS_OK ", checked, " ERRORS 0")
		m.finish()
