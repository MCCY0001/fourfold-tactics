extends "res://tests/grove.gd"
## The grove input harness dispatches real Godot touch and mouse events.
## Each replay uses the realm's actual obstacles and available neighbours.
var theme = 0
var visited = {}
var examined = 0


func board(mode):
	m.strategy = m.Campaign.DUEL
	m.layout = mode
	m.stage = 0
	m.animals = true
	m.start(412, theme)
	m.clear_focus()
	m.feedback.settle()
	m._process(3.)
	m.wait = 0.
	check(g.mode == mode and g.terrain == theme and m.scenery == theme, "requested venue")
	return m.rim.grove if theme == 0 else m.rim.region


func inspect_models(venue):
	check(not venue.find_children("*", "CollisionObject3D", true, false), "no physics")
	check(not venue.find_children("*", "Control", true, false), "no controls")
	check(venue.get_node("Extensions").visible == (g.mode != 2), "short ends")
	var fixture = Vector2i(theme, g.mode)
	check(venue.land.get_shader_parameter("grove_depth").get_width() == 1024, "light map")
	check(venue.water.get_shader_parameter("reflections").get_width() == 512, "reflection field")
	if theme:
		check(
			venue.region_id == theme and venue.sunlight_direction.is_equal_approx(m.Diorama.SUN_AXES[theme]),
			"lighting and geometry agree"
		)
		check(venue.get_child_count() == 9, "editable groups")
		check(is_equal_approx(venue.get_node("Forecourt").position.z, m.rim.depth - 4.5), "front fit")
		check(is_equal_approx(venue.get_node("Gallery").position.z, 4.5 - m.rim.depth), "north fit")
	for part in venue.get_children():
		if not part.visible:
			continue
		check(part is MeshInstance3D and part.mesh != null, "missing mesh " + str(part.name))
		if not part.mesh:
			continue
		check(
			part.mesh.get_surface_count() == 1 and part.material_override in [venue.land, venue.water],
			"single surface"
		)
		var arrays = part.mesh.surface_get_arrays(0)
		var pushed = 0
		var count = 0
		for v in arrays[Mesh.ARRAY_VERTEX]:
			var p = part.transform * v
			count += 1
			if not p.is_finite() or (p.y > .044 and absf(p.x) < 4.49 and absf(p.z) < m.rim.depth - .01):
				pushed += 1
		check(count > 0 and not pushed, "free space " + str(part.name) + " " + str(pushed))
		examined += count
	visited[fixture] = venue.name


func use_view(venue):
	var center = m.board_c[40]
	var rng_before = g.rng.state
	mapped("default")
	for scale0 in [.76, 1.84]:
		m.zoom = scale0
		for z in 81:
			if g.inside(z):
				m.pan_offset = m.bounded_pan(m.point(z) - m.view_target)
				m.position_view()
				check(
					m.drop_cell(m.board_c[z]) == z and Rect2(50, 72, 1500, 528).has_point(m.board_c[z]),
					"reachable " + str(z)
				)
	m.zoom = 1.
	m.pan_offset = Vector3.ZERO
	m.position_view()
	mouse(center, MOUSE_BUTTON_WHEEL_UP)
	m._process(.12)
	check(m.zoom > 1., "wheel zoom")
	mouse(center, MOUSE_BUTTON_MIDDLE, true, true)
	mouse(center, MOUSE_BUTTON_MIDDLE, false)
	m._process(2.)
	finger(center - X2 * 86., true)
	finger(center + X2 * 86., true, 1)
	drag(center + Vector2(146, 32), 1)
	drag(center - Vector2(146, -32))
	finger(center + Vector2(146, 32), false, 1)
	finger(center - Vector2(146, -32), false)
	check(m.zoom > 1.2 and m.pan_offset.length() > .01, "two finger pan")
	mapped("touch")
	mouse(center, MOUSE_BUTTON_MIDDLE, true, true)
	mouse(center, MOUSE_BUTTON_MIDDLE, false)
	m._process(2.)
	tab(true)
	m._process(1.3)
	check(m.scenic and m.panorama == 1., "panorama")
	mapped("tour")
	tab(false)
	m._process(1.2)
	check(not m.scenic and m.panorama == 0. and m.board_c[40].distance_to(center) < .04, "restore")
	for enabled in [false, true]:
		m.animals = enabled
		m.update_ground(.06)
		check(venue.land.get_shader_parameter("animated") == enabled, "weather")
		check(venue.water.get_shader_parameter("wind") == (m.tick if enabled else 0.), "flow clock")
		if theme:
			check(m.rim.motes.visible == enabled, "ambient FX")
	for q in [m.rim.origin, m.rim.gate.global_position]:
		var at = m.cam.unproject_position(q)
		check(m.cell(at) == -1 and m.rim.activate(m.cam, at, m.tick), "landmark reachable")
	m.rim.animate(m.tick + .24, true)
	check(m.rim.cloud.visible and m.rim.gate.awake == m.tick, "gate and chime")
	check(g.rng.state == rng_before, "rendering never advances deck RNG")


const X2 = Vector2.RIGHT


func combat(mode):
	board(mode)
	var hero = g.heroes[0]
	var start = hero.z
	var expected = size_of(hero)
	check(expected[1].is_equal_approx(Vector3.ONE * [.94, 1.13, 1.19][mode]), "preset")
	hero.ap = 3
	g.players[0].hand = [4, 9]
	g.players[0].energy = 10
	m.sync()
	tap(m.board_c[start])
	var next = -1
	for z in [start + 1, start - 9, start + 9]:
		if z in m.focus_path and g.free_cell(z):
			next = z
			break
	check(m.focused == start and next >= 0, "select edge")
	if next < 0:
		return
	tap(m.board_c[next])
	settle()
	check(hero.z == next and same_size(hero, expected), "move")
	m.clear_focus()
	tap(m.hud.card_rect(0).get_center())
	check(m.chosen == 0 and start in m.aim, "deploy range")
	tap(m.board_c[start])
	settle()
	if not g.units.has(start):
		check(false, "soldier")
		return
	var soldier = g.units[start]
	var size_s = size_of(soldier)
	check(soldier.k == 4 and same_size(hero, expected), "edge summon")
	var foe_cell = -1
	for z in g.adj(next):
		if g.free_cell(z):
			foe_cell = z
			break
	var target = -1
	for z in g.targets(9, 0):
		if z != foe_cell and g.free_cell(z):
			target = z
			break
	check(target >= 0 and foe_cell >= 0, "two free cells")
	if target < 0 or foe_cell < 0:
		return
	var card = m.hud.card_rect(0).get_center()
	finger(card, true)
	drag(m.board_c[target])
	finger(m.board_c[target], false)
	settle()
	check(target in g.units and g.units[target].k == 9, "drag building")
	if target not in g.units:
		return
	var tower = g.units[target]
	var size_t = size_of(tower)
	check(same_size(hero, expected) and same_size(soldier, size_s), "deployment scale")
	var foe = g.spawn(4, 1, foe_cell)
	var hp = foe.hp
	m.sync()
	tap(m.board_c[next])
	check(foe_cell in m.marks, "attack preview")
	tap(m.board_c[foe_cell])
	settle()
	check(foe.hp < hp and hero.used > 0, "attack")
	for z in range(10, 72, 2):
		if g.free_cell(z):
			g.spawn(5 if z % 4 == 0 else 10, int(z % 9 > 4), z)
	m.sync()
	check(
		(
			g.units.size() > 10
			and same_size(hero, expected)
			and same_size(soldier, size_s)
			and same_size(tower, size_t)
		),
		"crowd"
	)
	var floor_mesh = m.relief.mesh
	var camera_transform = m.cam.global_transform
	for z in g.units.keys():
		if z != next:
			m.bodies[g.units[z].id].hide()
			g.units.erase(z)
	m.sync()
	check(g.units.size() == 1 and same_size(hero, expected), "solo")
	g.units.clear()
	m.bodies[hero.id].hide()
	m.sync()
	check(
		g.units.is_empty() and m.relief.mesh == floor_mesh and m.cam.global_transform == camera_transform,
		"empty"
	)


func signals(mode):
	board(mode)
	g.players[0].hand.clear()
	g.players[1].hand.clear()
	var forecast = []
	for step in 6:
		m.wait = 0.
		m.command("end")
		if step in [3, 5]:
			m.wait = 0.
			m._process(.1)
			m._process(1.7)
			m.feedback.settle()
			var cells = (
				(g.sprouts if step == 3 else g.grass)
				if theme == 0
				else (g.realm.forecast if step == 3 else g.realm.cells)
			)
			if step == 3:
				forecast = cells.duplicate()
				var expected = 2 * g.GROVES[mode][0].size() if not theme else 2
				check(forecast.size() == expected, "forecast")
			else:
				check(cells == forecast, "promised tiles")
			for enabled in [true, false, true]:
				m.animals = enabled
				m.update_ground(.1)
				for z in cells:
					var tile = m.rim.props.tiles.get(z)
					check(
						tile and tile.base.visible and m.cell(m.board_c[z]) == z,
						"tile readable with weather " + str(enabled)
					)


func campaign():
	m.strategy = m.Campaign.STORY
	for stage in range(8):
		m.stage = stage
		m.start(412)
		var page = m.Campaign.PAGES[stage]
		check(
			(
				m.g.terrain == page.realm
				and m.g.objective.rule == page.rule
				and m.rim.covenant.kind == page.rule
			),
			"chapter " + str(stage)
		)
		for mark in m.g.objective.marks:
			check(g.inside(mark) and m.cell(m.board_c[mark]) == mark, "objective maps to tile")
		await process_frame
	m.strategy = m.Campaign.PUZZLE
	for stage in range(8):
		m.stage = stage
		m.start(412)
		check(
			g.objective.rule == "riddle" and g.terrain == m.Campaign.chapters(m.strategy)[stage].realm,
			"riddle"
		)
		await process_frame
	m.strategy = m.Campaign.FLAGS
	m.stage = 0
	for id in 8:
		m.start(412, id)
		check(g.mode == 2 and g.terrain == id and g.objective.marks == [31, 49], "blitz")
		await process_frame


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
	for id in 8:
		theme = id
		for mode in [1, 2, 0]:
			var venue = board(mode)
			inspect_models(venue)
			use_view(venue)
			combat(mode)
			signals(mode)
			await process_frame
			await process_frame
			check(m.Diorama.landscapes.size() <= 8, "cache bound")
			print("REGION ", id, " layout ", mode, " errors ", failures)
	await campaign()
	modes()
	check(visited.size() == 24, "all layouts")
	print("REGION_SCALE_DELTA %.10f" % max_scale_delta)
	print(
		"REGIONS_OK ",
		checks,
		" checks ",
		examined,
		" vertices ",
		visited.size(),
		" layouts ERRORS ",
		failures
	)
	quit(int(failures > 0))
