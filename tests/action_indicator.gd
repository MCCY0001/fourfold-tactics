extends SceneTree

var m
var g
var hud
var checks = 0
var failures = 0


func _initialize():
	OS.set_environment("FJ_TEST", "1")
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


func check_cards(fast):
	var face = .7 if fast else 1.
	var aim = .3 if fast else .4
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
	check(m.pending_ai.is_empty() and g.players[1].energy == 2, "crystal skips targeting")
	m._process(m.wait)
	check(m.revealed_card == 4 and m.n_ai == 2, "next card has its own reveal")
	var dest = m.pending_ai[2]
	m._process(face)
	check(dest not in g.units and is_equal_approx(m.wait, aim), "summon points before spawning")
	m._process(aim)
	check(g.units[dest].k == 4 and g.players[1].hand.is_empty(), "summoned on indicated cell")


func check_units(fast):
	var aim = .3 if fast else .4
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
	check(guide.preview(hud) == [[37, 39, guide.MOVE], [39, 40, guide.ATTACK]], "approach and strike")
	hud.mouse = m.board_c[39]
	check(guide.preview(hud) == [[37, 39, guide.MOVE]] and m.focus_path[39] == [38, 39], "one arrow, two steps")
	g.players[0].hand = [4, m.DB.CRYSTAL]
	g.players[0].energy = 4
	m.pick_card(1)
	check(guide.preview(hud).is_empty(), "no crystal arrow")
	m.pick_card(0)
	hud.mouse = m.board_c[38]
	var arrows = guide.preview(hud)
	check(arrows.size() == 1 and arrows[0][1] == 38, "hand to destination")
	m.cancel()
	check(guide.preview(hud).is_empty(), "cancel clears preview")
	m.pick_card(0)
	m.play_card(38)
	check(g.units.has(38) and guide.released == arrows, "instant play retains original hand position")
	m.lobby()
	check(guide.released.is_empty(), "no arrows in lobby")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.layout = 1
	g = m.g
	hud = m.hud
	for fast in [false, true]:
		m.haste = fast
		await check_cards(fast)
		check_units(fast)
	check_player()
	print("INDICATOR_OK ", checks, " ERRORS ", failures)
	quit(int(failures > 0))
