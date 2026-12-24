extends SceneTree

var m
var count = 0
var failures = 0


func _initialize():
	OS.set_environment("FJ_TEST", "1")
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


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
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
	check(fx.banner_title(m) == "你的回合", "opening banner")
	check(fx.first == 0 and fx.count == 4, "initial deal")
	check(fx.progress(.3, 0) > fx.progress(.3, 1) and fx.progress(1.1, 3) == 1., "staggered flight")
	check(fx.brightness(0, 0, 3, .1) > fx.brightness(0, 2, 3, .1), "fills in order")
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
	p.hand = [15, 4, 9]
	m.pick_card(0)
	click(pos, MOUSE_BUTTON_RIGHT)
	check(h.preview_at(Vector2.ZERO).get("id") == enemy.id and m.chosen == 0, "pin preserves targeting")
	click(pos, MOUSE_BUTTON_LEFT)
	check(h.pinned.is_empty() and enemy.hp == 7 and p.energy == 3 and m.chosen == 0, "no click through")
	click(Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	check(m.chosen == -1, "empty right click still cancels")
	m.command("hit", hero.z, enemy.z)
	var half = fx.brightness(hero.id, 2, 2, m.tick + .09)
	check(half > 0. and half < 1. and fx.brightness(hero.id, 2, 2, m.tick + .3) == 0., "AP dims")
	m._process(1.)
	m.command("card", 1, 28)
	check(fx.brightness(0, 1, 1, m.tick + .4) == 0. and p.energy == 1, "energy spent")
	pass_turn()
	check(g.side == 1 and fx.count == 0, "opponent already has opening cards")
	check(fx.banner_title(m) == "对方回合", "opponent banner without a draw")
	check(h.preview_at(h.card_rect(0).get_center()).is_empty(), "hover does not cover handover")
	m.tick += m.wait + .001
	check(fx.banner_title(m).is_empty(), "banner gone before AI plays")
	var old_size = p.hand.size()
	pass_turn()
	check(fx.banner_title(m) == "你的回合", "player handover")
	check(g.side == 0 and fx.first == old_size and fx.count == 2, "only new cards dealt")
	check(fx.brightness(hero.id, 2, hero.ap, m.tick + .6) == 1., "AP restored")
	m.haste = true
	pass_turn()
	check(fx.banner_title(m) == "对方回合" and m.wait < .64, "fast opponent banner")
	check(fx.count == 2 and fx.progress(m.tick + .4, fx.first + 1) == 1., "opponent fast deal")
	p.hand = [4, 4, 4, 4, 4, 4, 4]
	pass_turn()
	check(p.hand.size() == 8 and fx.count == 1 and fx.first == 7, "overflow")
	pass_turn()
	pass_turn()
	check(fx.count == 0 and p.hand.size() == 8, "no phantom draw")
	p.hand.clear()
	p.pile.clear()
	pass_turn()
	pass_turn()
	check(fx.count == 0 and p.fatigue == 2, "fatigue")
	g.winner = 1
	check(fx.banner_title(m).is_empty(), "victory takes priority")
	for k in h.D.LIST:
		var d = h.C[k]
		for item in [d.brief, d.story]:
			check(not item.is_empty(), d.n)
			for layout in [[384, 19], [304, 15], [378, 18]]:
				var size = layout[1] if item == d.brief else layout[1] - 1
				var lines = h.card_lines(item, layout[0], size)
				var fits = lines.size() <= 2 and "".join(lines) == item
				for line in lines:
					fits = (
						fits
						and h.bold.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= layout[0]
					)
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
	check(m.trace.size() == 4 and m.trace[2][0] == "hit" and m.trace[3][0] == "hit", "fatigue after healing")
	check(
		m.films.filter(func(f): return f.kind == "pour").size() == 1,
		"essential healing without ambient effects"
	)
	m._process(1.)
	check(h.visible_life(hero) == hero.hp, "fatigue final life")
	print("FEEDBACK_OK " if failures == 0 else "FAIL feedback ", count, " ERRORS ", failures)
	quit(int(failures > 0))
