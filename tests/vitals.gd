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


func run_cases():
	OS.set_environment("FJ_TEST", "1")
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
	expect(guard.z not in g.units and h.vitals[guard.id].after == 0, "death tail")
	m.start(83, 3)
	expect(h.vitals.is_empty() and h.bursts.is_empty(), "restart")
	print("VITALS_OK ", n)
	quit()
