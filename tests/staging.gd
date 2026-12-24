extends SceneTree
const D = preload("res://data/cards.gd")
var m
var g
var total = 0
var failed = 0


func _initialize():
	OS.set_environment("FJ_TEST", "1")
	call_deferred("run")


func check(ok, label):
	total += 1
	if not ok:
		failed += 1
		print("FAIL ", label)


func reset():
	m.start(32, 0)
	g = m.g
	g.players[0].energy = 10


func play(k, z):
	g.players[0].hand = [k]
	g.players[0].energy = 10
	m.command("card", 0, z)


func advance(dt):
	var end = m.tick + dt
	while m.tick < end:
		m._process(minf(.01, end - m.tick))


func hits():
	return m.trace.filter(func(e): return e[0] == "hit").map(func(e): return [e[1], e[2]])


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.quiet = true
	m.set_process(false)
	m.profile.hero = 6
	m.deck = 16
	m.layout = 1
	m.opponent = 10
	check(D.FOLIO.size() == 88, "size")
	var icons = {}
	for k in D.LIST:
		check(D.FOLIO.count(k) == 1, "unique art " + str(k))
		var spec = D.insignia(k)
		icons[str(k)] = spec
		check(
			spec.size() == 5 and (k not in D.SPELLS or (spec[0] == "" and spec[2] == str(D.CARDS[k].r))),
			"stat " + str(k)
		)
	if "--badges" in OS.get_cmdline_user_args():
		print("BADGES ", JSON.stringify(icons))
	check(D.insignia(1)[1] == "∞" and D.insignia(32)[2] == "2–4", "range")
	check(D.insignia(11)[2] == "" and D.insignia(13)[4] == "3" and D.insignia(21)[4] == "5", "edge")
	check(D.CARDS[16].desc.begins_with("3 格") and D.CARDS[23].desc.begins_with("2 格"), "wording")
	var shapes = {}
	for k in D.WEAPONS:
		m.model.held_item(k, .41)
		shapes[hash(m.model.cubes)] = 1
		m.model.cubes.clear()
		m.model.joints = {}
	check(shapes.size() == 16, "weapon variation")
	for k in D.ARMY + D.BUILDINGS:
		for side in 2:
			var o = m.model.actor({"k": k, "s": side, "w": -1})
			check(o.multimesh.instance_count >= 6, "shape " + str(k))
			o.free()
	for race in 8:
		m.profile.hero = race
		m.deck = 4 + 2 * race
		for style in 3:
			m.profile.outfits[race] = style
			reset()
			var h = g.heroes[0]
			for w in [0, 1, 2, 3, 17, 18, 19, 20, 33 + race]:
				play(w, h.z)
				var mesh = m.bodies[h.id].get_child(0).get_child(0)
				check(h.w == w and mesh.get_meta("parts").has("grip"), "equipped " + str([race, style, w]))
				advance(.46)
		await process_frame
	m.profile.hero = 6
	m.deck = 16
	for fast in [false, true]:
		m.haste = fast
		var rate = .46 if fast else 1.
		reset()
		var h = g.heroes[0]
		play(3, h.z)
		advance(.51)
		var wall = g.spawn(11, 1, 38)
		m.sync()
		m.command("hit", h.z, 38)
		check(
			m.bodies[h.id].get_meta("weapon") == 3 and h.w == -1 and hits().is_empty(), "last swing equipped"
		)
		advance(.16 * rate)
		check(hits().size() == 1 and m.bodies[h.id].get_meta("weapon") == 3, "strike")
		advance(.7)
		check(m.bodies[h.id].get_meta("weapon") == -1 and wall.hp == 0 and not m.bodies.has(wall.id), "break")
		reset()
		var cat = g.spawn(32, 0, 38)
		cat.ap = 2
		var close = g.spawn(4, 1, 39)
		var far = g.spawn(4, 1, 41)
		m.sync()
		check(39 not in g.strikes(cat) and 41 in g.strikes(cat), "min range")
		m.command("hit", 38, 41)
		advance(.29 * rate)
		check(
			(
				hits().is_empty()
				and m.hud.visible_life(far) == 7
				and m.films.any(func(f): return f.kind == "shot" and f.body.visible)
			),
			"in flight"
		)
		advance(.9)
		check(hits() == [[41, 3]] and far.hp == 4 and close.hp == 7, "projectile impact")
		check(not m.bodies[cat.id].get_child(0).get_child(0).has_meta("firing"), "catapult ready")
		reset()
		play(13, 38)
		check(m.films.any(func(f): return f.kind == "set_trap"), "spring mechanism deployed")
		advance(.32)
		check(
			m.mechanisms.has(38) and is_equal_approx(m.mechanisms[38].scale.x, m.spacing.x * .92), "trap open"
		)
		reset()
		var foe = g.spawn(4, 1, 38)
		foe.hp = 8
		m.sync()
		play(77, 39)
		advance(.42)
		play(13, 39)
		advance(.42)
		play(79, 38)
		advance(.164 * rate)
		check(hits() == [[38, 2]] and m.hud.visible_life(foe) == 6, "wind hit")
		advance(.8)
		check(
			(
				foe.hp == 3
				and foe.z == 39
				and hits() == [[38, 2], [39, 3]]
				and 39 not in m.mechanisms
				and m.retired.is_empty()
			),
			"trap"
		)
		print("COMBO ", fast, " ", m.trace)
		reset()
		foe = g.spawn(4, 1, 38)
		g.spawn(11, 1, 39)
		m.sync()
		play(79, 38)
		advance(.7)
		check(foe.z == 38 and hits() == [[38, 2]], "blocked")
		reset()
		play(14, 38)
		advance(.5)
		m.command("walk", 37, 38)
		advance(.68)
		check(38 in m.mechanisms and 38 in g.traps and hits().is_empty(), "friendly trap")
		reset()
		foe = g.spawn(4, 1, 38)
		m.sync()
		play(14, 39)
		advance(.4)
		play(79, 38)
		m.haste = not fast
		advance(.9)
		check(foe.ap == 0 and hits() == [[38, 2], [39, 1]] and m.films.is_empty(), "vine and speed")
		reset()
		check(
			m.held.is_empty() and m.cues.is_empty() and m.mechanisms.is_empty() and m.debris.is_empty(),
			"clean"
		)
		await process_frame
	print("STAGING ", total, " ERRORS ", failed)
	quit(int(failed > 0))
