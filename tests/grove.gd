extends SceneTree
## Forest integration tests use the real scene, the live input handlers and
## the existing game's placement rules. No player profile or GPU required.
var m
var g
var failures = 0
var checks = 0
var max_scale_delta = 0.


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label, " mode ", g.mode)


func finger(p, pressed, index = 0):
	var e = InputEventScreenTouch.new()
	e.index = index
	e.pressed = pressed
	e.position = p
	root.push_input(e, true)


func drag(p, index = 0):
	var e = InputEventScreenDrag.new()
	e.index = index
	e.position = p
	root.push_input(e, true)


func tap(p):
	finger(p, true)
	finger(p, false)


func mouse(p, button, down = true, double = false):
	var e = InputEventMouseButton.new()
	e.position = p
	e.button_index = button
	e.pressed = down
	e.double_click = double
	root.push_input(e, true)


func tab(down):
	var e = InputEventKey.new()
	e.keycode = KEY_TAB
	e.pressed = down
	root.push_input(e, true)


func settle():
	for frame in 60:
		m._process(.08)
		if m.wait <= 0. and m.cues.is_empty() and g.pending_magic.is_empty():
			break
	check(m.wait <= 0., "action settles")


func reset(mode):
	m.strategy = 0
	m.stage = 0
	m.layout = mode
	m.start(412, 0)
	m.clear_focus()
	m.feedback.settle()
	m._process(3.)
	check(g.mode == mode and g.terrain == 0, "forest loaded")


func mapped(label):
	var count = 0
	for z in 81:
		if g.inside(z):
			count += 1
			var center = Vector3(z % 9 - 4, 0, int(z / 9) - 4) * m.spacing.x
			for delta in [Vector3.ZERO, Vector3(.39, 0, -.39), Vector3(-.39, 0, .39)]:
				var p = center + delta * m.spacing.x
				var screen = m.cam.unproject_position(p)
				check(
					m.cell(screen) == z and p.distance_to(m.ground_at(screen)) < .002,
					label + " cell " + str(z)
				)
		else:
			check(m.cell(m.board_c[z]) == -1, label + " outside")
	check(count == [81, 49, 35][g.mode], label + " dimensions")


func camera(mode):
	reset(mode)
	var grove = m.rim.grove
	check(grove and grove.get_node("Extensions").visible == (mode != 2), "correct sidewall")
	check(grove.find_children("*", "CollisionObject3D", true, false).is_empty(), "no collision objects")
	check(grove.find_children("*", "Control", true, false).is_empty(), "no input overlays")
	var target = m.board_c[40]
	mapped("default")
	for node in grove.get_children():
		if not node.visible or not node.mesh:
			continue
		var vertices = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var inside = false
		for point in vertices:
			var world = node.global_transform * point
			if (
				not world.is_finite()
				or (world.y > .044 and absf(world.x) < 4.49 and absf(world.z) < m.rim.depth - .01)
			):
				inside = true
				break
		check(not inside, "clear board volume: " + node.name)
	# With the full zoom range every last row can still be brought to the
	# playing area. This also checks the HUD exclusions used for card drops.
	for scale0 in [.76, 1.84]:
		m.zoom = scale0
		for z in 81:
			if not g.inside(z):
				continue
			m.pan_offset = m.bounded_pan(m.point(z) - m.view_target)
			m.position_view()
			var center = m.board_c[z]
			check(
				Rect2(50, 72, 1500, 528).has_point(center) and m.drop_cell(center) == z, "reachable " + str(z)
			)
	m.pan_offset = Vector3.ZERO
	m.zoom = 1.
	m.position_view()
	mouse(target, MOUSE_BUTTON_WHEEL_UP)
	m._process(.08)
	check(m.zoom > 1., "wheel")
	mouse(target, MOUSE_BUTTON_MIDDLE)
	var e = InputEventMouseMotion.new()
	e.position = target + Vector2(46, -32)
	e.relative = Vector2(46, -32)
	e.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	root.push_input(e, true)
	mouse(e.position, MOUSE_BUTTON_MIDDLE, false)
	check(m.pan_offset.length() > .1, "middle pan")
	mapped("wheel and pan")
	mouse(target, MOUSE_BUTTON_MIDDLE, true, true)
	mouse(target, MOUSE_BUTTON_MIDDLE, false)
	m._process(1.4)
	check(is_equal_approx(m.zoom, 1.) and m.pan_offset.is_zero_approx(), "double-click reset")
	finger(target - Vector2(86, 0), true)
	finger(target + Vector2(86, 0), true, 1)
	drag(target + Vector2(141, 36), 1)
	drag(target - Vector2(141, -36))
	finger(target + Vector2(141, 36), false, 1)
	finger(target - Vector2(141, -36), false)
	check(m.zoom > 1.2 and m.pan_offset.length() > .01 and m.focused == -1, "pinch and pan")
	mapped("touch")
	mouse(target, MOUSE_BUTTON_MIDDLE, true, true)
	mouse(target, MOUSE_BUTTON_MIDDLE, false)
	m._process(2.)
	tab(true)
	m._process(1.)
	check(m.scenic and m.panorama == 1., "Tab sweep")
	mapped("panorama")
	tab(false)
	m._process(1.)
	check(not m.scenic and m.panorama == 0. and target.distance_to(m.board_c[40]) < .04, "Tab return")
	var rng_before = g.rng.state
	for v in [false, true]:
		m.animals = v
		m.update_ground(.06)
		check(grove.land.get_shader_parameter("animated") == v, "weather switch")
		check(grove.water.get_shader_parameter("wind") == (m.tick if v else 0.), "water follows weather")
	var rim = m.rim
	for q in [rim.origin, rim.gate.global_position]:
		var at = m.cam.unproject_position(q)
		check(m.cell(at) == -1 and rim.activate(m.cam, at, m.tick), "original landmark")
	rim.animate(m.tick + .25, true)
	check(rim.cloud.visible and rim.gate.awake == m.tick, "bell and star response")
	check(g.rng.state == rng_before, "no gameplay randomness")


func size_of(unit):
	var body = m.bodies[unit.id]
	var pivot = body.get_child(0)
	return [
		body.global_basis.get_scale(),
		pivot.global_basis.get_scale(),
		pivot.get_child(0).global_basis.get_scale()
	]


func same_size(unit, expected):
	var actual = size_of(unit)
	for j in expected.size():
		# The pivot can rotate after walking. Use world-axis lengths,
		# allowing only single-precision roundoff from basis decomposition.
		var delta = actual[j].distance_to(expected[j])
		max_scale_delta = maxf(max_scale_delta, delta)
		if delta > .000002:
			return false
	return true


func placement(mode):
	reset(mode)
	var u = g.heroes[0]
	var enemy = g.heroes[1]
	var start = u.z
	var before = size_of(u)
	check(before[1].is_equal_approx(Vector3.ONE * [.94, 1.13, 1.19][mode]), "preset per layout")
	g.players[0].hand = [4, 9]
	g.players[0].energy = 10
	u.ap = 3
	m.sync()
	tap(m.board_c[start])
	check(m.focused == start and start + 1 in m.focus_path, "edge hero selected by touch")
	tap(m.board_c[start + 1])
	settle()
	check(u.z == start + 1 and m.bodies[u.id].position.is_equal_approx(m.point(u.z)), "movement")
	m.clear_focus()
	var soldier_cell = start
	tap(m.hud.card_rect(0).get_center())
	check(m.chosen == 0 and soldier_cell in m.aim, "deployment highlights")
	tap(m.board_c[soldier_cell])
	settle()
	check(soldier_cell in g.units and g.units[soldier_cell].k == 4, "summon on edge")
	if soldier_cell not in g.units:
		return
	var soldier = g.units[soldier_cell]
	var soldier_size = size_of(soldier)
	check(same_size(u, before), "summon preserves hero")
	var building = u.z + 9
	var card = m.hud.card_rect(0).get_center()
	finger(card, true)
	drag(m.board_c[building])
	finger(m.board_c[building], false)
	settle()
	check(g.units.has(building) and g.units[building].k == 9, "drag building")
	check(same_size(soldier, soldier_size) and same_size(u, before), "building preserves others")
	if building not in g.units:
		return
	var tower = g.units[building]
	var tower_size = size_of(tower)
	var foe = g.spawn(4, 1, u.z + 1)
	var hp = foe.hp
	m.sync()
	tap(m.board_c[u.z])
	check(foe.z in m.marks, "attack marker")
	tap(m.board_c[foe.z])
	settle()
	check(foe.hp < hp and u.used > 0, "attack delivered")
	for z in [13, 19, 21, 23, 25, 31, 34, 40, 42, 46, 49, 51, 57, 61, 67]:
		if g.free_cell(z):
			g.spawn(10 if z % 2 else 5, int(z % 9 > 4), z)
	m.sync()
	check(
		same_size(u, before) and same_size(soldier, soldier_size) and same_size(tower, tower_size),
		"crowded field"
	)
	# Exercise single and zero occupancy without changing the camera or the floor.
	var mesh = m.relief.mesh
	var view = m.cam.global_transform
	for z in g.units.keys():
		if z != u.z:
			m.bodies[g.units[z].id].hide()
			g.units.erase(z)
	m.sync()
	check(g.units.size() == 1 and same_size(u, before), "single hero")
	g.units.clear()
	m.bodies[u.id].hide()
	m.sync()
	check(g.units.is_empty() and m.relief.mesh == mesh and m.cam.global_transform == view, "empty board")
	check(enemy.id != u.id, "both heroes have independent models")


func modes():
	m.strategy = m.Campaign.FLAGS
	m.start(412, 0)
	check(g.mode == 2 and g.objective.marks == [31, 49] and g.terrain == 0, "flags")
	m.strategy = m.Campaign.STORY
	m.stage = 2
	m.start(412)
	check(g.terrain == 0 and g.objective.marks == [31] and m.rim.covenant.kind == "escort", "escort")
	check(g.units[38].k == 91 and g.units[38].armor == 4 and g.free_cell(42), "cart and destination")
	m.strategy = m.Campaign.PUZZLE
	m.start(412)
	check(g.terrain == 0 and g.objective.rule == "riddle" and g.heroes[0].z == 37, "riddle")
	m.strategy = m.Campaign.FESTIVAL
	m.stage = 0
	m.profile.hero = 0
	m.deck = g.DB.ROUTES[0][0]
	var run=m.journey.Run
	check(run.open(m.profile.saga,0,0,3,0,16,412),"open pilgrimage")
	var cup=m.profile.saga.run
	check(run.change(m.profile,"take",0),"boon")
	cup.route[0].realm=0
	cup.route[0].rival=2
	check(run.change(m.profile,"fight",0),"legal tournament pool")
	m.begin_run()
	check(g.terrain == 0 and g.mode == 1 and m.rim.grove != null and g.heroes[1].race == 2, "festival venue")
	m.profile.hero = 2
	m.deck = 9
	m.strategy = 0
	for theme in range(1, 8):
		m.start(412, theme)
		check(g.terrain == theme and m.rim.grove == null and m.rim.motes != null, "other realm")
		m._process(.1)
		reset(1)


func revisit():
	reset(1)
	var old_root = weakref(m.rim.grove)
	var oak = m.rim.grove.get_node("WaypostOak").mesh.get_instance_id()
	var clock = m.rim.grove.land.get_instance_id()
	m.start(412, 1)
	await process_frame
	await process_frame
	check(old_root.get_ref() == null, "no retained arena instance")
	reset(1)
	check(m.rim.grove.get_node("WaypostOak").mesh.get_instance_id() == oak, "reused tree mesh")
	check(m.rim.grove.land.get_instance_id() != clock, "independent material and clock")
	check(m.Diorama.landscapes.size() <= 8, "bounded cache")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.profile.volatile_mode = true
	m.handheld = true
	m.profile.hero = 2
	m.deck = 9
	m.opponent = 14
	g = m.g
	for mode in 3:
		camera(mode)
		placement(mode)
		await process_frame
	modes()
	await revisit()
	print("MAX_WORLD_SCALE_DELTA %.10f" % max_scale_delta)
	print("GROVE_OK ", checks, " ERRORS ", failures)
	quit(int(failures > 0))
