extends SceneTree

const W = preload("res://data/wardrobe.gd")
const Profile = preload("res://src/app/profile.gd")
const D = preload("res://data/cards.gd")
var m
var count = 0
var failures = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func tap(pos):
	for down in [true, false]:
		var e = InputEventScreenTouch.new()
		e.position = pos
		e.pressed = down
		root.push_input(e, true)


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.handheld = true
	m.quiet = true
	var h = m.hud
	var q = h.gallery_filter
	var curve = [18, 40, 43, 30, 22, 10, 3, 2]
	check(q.cards(0).size() == 168, "all cards")
	for i in range(1,D.MAX_COST+1):
		q.handle("cost_" + str(i))
		check(q.cards(0).size() == curve[i-1], "cost " + str(i))
		q.handle("cost_" + str(i))
	q.handle("cost_2")
	q.handle("cost_3")
	check(q.cards(0).size() == curve[1]+curve[2], "two prices")
	q.search("击退")
	check(q.cards(2) == [79], "intersection")
	q.search("帐篷钉了")
	check(q.cards(0).is_empty(), "no story matches")
	q.reset()
	for k in D.LIST:
		var card = D.CARDS[k]
		q.search(card.n)
		check(k in q.cards(D.category(k)), "search " + card.n)
	q.reset()
	check(h.FOLIOS.size() * 8 == D.LIST.size(), "sheet size")
	for tex in h.FOLIOS:
		check(tex.get_width() * 2 == tex.get_height() * 3, "sheet geometry")
	var old = ConfigFile.new()
	var tmp = "user://wardrobe-%d.cfg" % Time.get_ticks_usec()
	old.set_value("heroes", "outfits", [0, 1, 2, [0, 1, 2], -1, 0, 2, 1])
	old.save(tmp)
	var p = Profile.new()
	p.path = tmp
	p.read_data(m)
	check(p.outfits[3] == 0 and p.outfits[4] == 0, "invalid customization isolated")
	var mix0 = W.expand(p.outfits[6])
	mix0[2] = 1
	check(p.outfits[6] == 2, "preview isolated")
	p.outfits[6] = W.compact(mix0)
	check(p.save(m), "persist mixed outfit")
	var restored = Profile.new()
	restored.path = tmp
	restored.read_data(m)
	check(restored.outfits == p.outfits and restored.outfits[6] == [2, 2, 1, 2, 2, 2], "reload")
	DirAccess.remove_absolute(tmp)
	for race in 8:
		check(h.deck_filter.cards(0, race).size() == (63 if D.ROUTES[race].size()==3 else 55), "class limits")
		for slot in 6:
			var signatures = []
			for j in 3:
				var look = W.expand(0)
				look[slot] = j
				m.model.joints = {}
				m.model.champion({"k": 12, "race": race, "look": look, "s": 0, "w": -1})
				var signature = hash(m.model.cubes)
				check(signature not in signatures, "model part " + str([race, slot, j]))
				signatures.append(signature)
				m.model.cubes.clear()
	m.profile.hero = 6
	m.deck = 16
	m.profile.outfits = restored.outfits.duplicate(true)
	for biome in m.g.THEMES.size():
		for layout in 3:
			m.layout = layout
			m.start(67, biome)
			var u = m.g.heroes[0]
			check(u.look == mix0 and m.g.heroes[1].look == 0, "per side")
			var snapshot = [u.ap, u.hp, m.g.players[0].energy, m.g.turn]
			var pos = m.cam.unproject_position(m.rim.origin)
			check(m.cell(pos) < 0, "outside playable surface")
			tap(pos)
			check(m.rim.fired == m.tick and m.focused == -1, "rim interaction")
			m._process(.31)
			check(
				m.rim.cloud.visible and [u.ap, u.hp, m.g.players[0].energy, m.g.turn] == snapshot,
				"no battle effects"
			)
			var gate = m.rim.gate
			var button = m.cam.unproject_position(gate.global_position)
			check(m.cell(button) < 0, "gate outside board")
			tap(button)
			m._process(1.4)
			check(gate.visitor.visible and gate.seals[biome].visible, "gate visitor")
			check(m.star_bits == (1 << (biome + 1))-1 and gate.halo.visible == (biome >= 3), "linked seals")
			m._process(gate.DURATION)
			check(not gate.visitor.visible and [u.ap, u.hp, m.g.players[0].energy, m.g.turn] == snapshot, "harmless")
			await process_frame
	m.layout = 1
	m.start(67, 0)
	var hero = m.g.heroes[0]
	var unit = m.bodies[hero.id]
	m.command("walk", hero.z, 38)
	var step = m.films.filter(func(f): return f.kind == "move").front()
	check(is_equal_approx(step.travel_time, .47), "normal pilot step duration")
	# The pelvis dips on push-off. Check actual support and swing boots
	# against the shadow's ground plane at successive contacts.
	var sculpt = unit.get_child(0).get_child(0).get_meta("sculpt")
	var elapsed = 0.
	for support in [1, -1]:
		var sample_time = step.wind_time + step.travel_time * (.35 if support == 1 else .65)
		m._process(sample_time - elapsed)
		elapsed = sample_time
		check(is_equal_approx(unit.position.y, .02), "shadow stays on the board")
		for side in [-1, 1]:
			var boot = sculpt.joints["leg" + str(side)]
			var sole = Vector3(-side * sculpt.ankle_socket(), 0, 0)
			var height = unit.to_local(boot.to_global(sole)).y
			check(is_zero_approx(height) if support == side else height > .01, "alternate foot contact")
	m._process(step.len - elapsed + .001)
	check(
		unit.position.is_equal_approx(m.point(38)) and unit.get_child(0).position.is_zero_approx(), "grounded"
	)
	print("ATELIER_OK " if not failures else "FAIL atelier ", count, " ERRORS ", failures)
	quit(int(failures > 0))
