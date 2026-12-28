extends SceneTree
## Use as an external script with the two releases. No CLI game changes.
## -- /output/directory [all|quick|probe] [realm numbers ...]
var m
var g
var output
var theme = 0
var errors = 0
var probes = 0
var occluded = 0
var occluded_cells = {}
var realms = []
var quick = false
var measure = false


func _initialize():
	OS.set_environment("FJ_TEST", "1")
	var args = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		printerr("A real graphics device and an output directory are required")
		quit(1)
		return
	if args.size() > 1:
		quick = args[1] == "quick"
		measure = args[1] == "probe"
	for j in range(2, args.size()):
		if not args[j].is_valid_int() or int(args[j]) not in range(8):
			printerr("Unknown arena id ", args[j])
			quit(1)
			return
		realms.append(int(args[j]))
	if realms.is_empty():
		realms = range(8)
	call_deferred("run", args[0])


func check(ok, label):
	if not ok:
		printerr("FAIL ", label)
		errors += 1


func frame(label = ""):
	await process_frame
	m.hud.queue_redraw()
	RenderingServer.force_draw(false, .016)
	await process_frame
	RenderingServer.force_draw(false, .016)
	var im = root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	if label:
		check(im.save_png(output.path_join(label + ".png")) == OK, label)
		print("FRAME ", label, " ", im.get_size(), " ", g.SIZES[g.mode], " actors=", g.units.size())
	return im


func pose(amount, pan = Vector3.ZERO, look = false, orbit = Vector2.ZERO):
	m.zoom = amount
	m.zoom_goal = amount
	m.pan_offset = m.bounded_pan(pan)
	m.orbit = orbit
	m.current_pan = orbit
	m.scenic = look
	m.panorama = 1. if look else 0.
	m.position_view()
	m.update_ground(.01)


func battle(mode, opening = false):
	m.strategy = m.Campaign.DUEL
	m.stage = 0
	m.layout = mode
	m.start(412, theme, opening, 0)
	m.clear_focus()
	if opening:
		return
	m._process(3.)
	m.touch.position = Vector2(-120, -120)
	m.hud.dismiss_preview()
	m.wait = 0.
	m._process(.12)


func bare():
	m.hud.hide()
	m.obstacles.hide()
	for node in m.bodies.values():
		node.hide()
	m.ground_fx.set_shader_parameter("grid_alpha", -1.)


func test_pixels(label):
	# With time stopped these two frames must agree in every visible tile interior.
	# The temporary hidden frame is only used for a numerical difference.
	m.rim.show()
	var first = await frame()
	m.rim.hide()
	var other = await frame()
	m.rim.show()
	var rect = Rect2(2, 2, 1596, 896)
	var misses = {}
	for z in 81:
		if not g.inside(z):
			continue
		var center = Vector3(z % 9 - 4, 0, int(z / 9) - 4) * m.spacing.x
		for i in range(-5, 6):
			for j in range(-5, 6):
				var sample = center + Vector3(i, 0, j) * m.spacing.x * .089
				var pixel = m.cam.unproject_position(sample).round()
				if not rect.has_point(pixel):
					continue
				probes += 1
				var a = first.get_pixelv(pixel)
				var b = other.get_pixelv(pixel)
				if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > .047:
					occluded += 1
					misses[z] = misses.get(z, 0) + 1
	if not misses.is_empty():
		occluded_cells[label] = misses
		print("OCCLUSION ", label, " ", misses)


func coverage(mode):
	bare()
	for step in [1., .76]:
		pose(step)
		bare()
		await test_pixels(str(mode) + "_zoom" + str(step))
	for sx in [-1., 1.]:
		for sz in [-1., 1.]:
			pose(1.84, Vector3(sx * 5., 0, sz * 5.))
			bare()
			await test_pixels(str(mode) + "_edge" + str(sx) + "," + str(sz))
	pose(1.)
	m.hud.show()
	m.obstacles.show()


func activity():
	battle(1)
	g.players[0].hand.clear()
	g.players[1].hand.clear()
	for half in 6:
		m.wait = 0.
		m.command("end")
		if half in [3, 5]:
			m.wait = 0.
			m._process(.1)
			m._process(1.7)
			m.wait = 0.
			m.feedback.settle()
			m._process(.1)
			var selected = (
				(g.sprouts if half == 3 else g.grass)
				if theme == 0
				else (g.realm.forecast if half == 3 else g.realm.cells)
			)
			check(selected.size() == (4 if theme == 0 else 2), "expected event tiles")
			for z in selected:
				check(z in m.rim.props.tiles and m.rim.props.tiles[z].base.visible, "event model " + str(z))
			if half == 3:
				await frame("preview")
			else:
				await frame("event")
				m.animals = false
				m._process(.2)
				await frame("quiet")
				m.animals = true


func historical():
	m.strategy = m.Campaign.STORY
	for index in m.Campaign.PAGES.size():
		if m.Campaign.PAGES[index].realm == theme:
			m.stage = index
			break
	m.start(412)
	m._process(3.)
	m._process(.1)
	check(g.terrain == theme and g.objective.rule == m.Campaign.PAGES[m.stage].rule, "chapter objective")
	await frame("campaign")


func battlefield():
	# Same six figures in symmetric pairs on the nearest clear cells.
	for pair in [
		[4, 6, [30, 29, 21, 20, 31, 19]], [5, 5, [48, 47, 57, 46, 49, 58]], [9, 10, [55, 46, 64, 56, 47, 65]]
	]:
		var placed = false
		for z in pair[2]:
			if g.free_cell(z) and g.free_cell(80 - z):
				for side in 2:
					var u = g.spawn(pair[side], side, z if side == 0 else 80 - z)
					u.ap = 2
				placed = true
				break
		check(placed, "clear cells for army")
	m.sync()
	m._process(.25)
	check(g.units.size() == 8, "army count")
	await frame("battle")
	m.scenic = true
	m._process(1.25)
	await frame("vista")
	m.scenic = false
	m._process(1.)
	m.hud.hide()
	for shot in [["west", -4.36, -4.6], ["east", 4.36, -4.6], ["south", -4.4, 4.61], ["gate", 4.4, 4.61]]:
		pose(1.82, Vector3(shot[1], 0, shot[2]))
		await frame(shot[0])
	pose(1.)
	bare()
	await frame("bare")
	pose(1., Vector3.ZERO, true)
	bare()
	await frame("world")
	if not quick:
		for sign0 in [-1., 1.]:
			pose(1., Vector3.ZERO, true, Vector2(.061 * sign0, .043 * sign0))
			bare()
			await frame("orbit-" + str(int(sign0)))
	pose(1.)
	m.hud.show()
	m.obstacles.show()


# Measure the dial and gem, not the supporting pier that sits inside the bank.
# Count only pixels belonging to the existing clickable landmark. A matching
# image with the coast hidden is the reference for how much projects in view.
func contrast(a, b, x, y):
	var c = a.get_pixel(x, y)
	var d = b.get_pixel(x, y)
	return absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b) > .057


func landmark_probe(venue, label):
	m.rim.cloud.hide()
	var dial = m.rim.gate.dial
	var marker = m.rim.prop
	var normal = await frame()
	dial.hide()
	marker.hide()
	var absent = await frame()
	venue.hide()
	var empty = await frame()
	dial.show()
	marker.show()
	var isolated = await frame()
	venue.show()
	for is_dial in [false, true]:
		var anchor = dial.global_position if is_dial else m.rim.origin
		var at = m.cam.unproject_position(anchor)
		var radius = at.distance_to(
			m.cam.unproject_position(anchor + Vector3.RIGHT * (.654 if is_dial else .328))
		)
		var visible = 0
		var total = 0
		for y in range(maxi(0, floori(at.y - radius)), mini(normal.get_height(), ceili(at.y + radius))):
			for x in range(maxi(0, floori(at.x - radius)), mini(normal.get_width(), ceili(at.x + radius))):
				if Vector2(x, y).distance_to(at) > radius:
					continue
				if contrast(isolated, empty, x, y):
					total += 1
					if contrast(normal, absent, x, y):
						visible += 1
		var ratio = float(visible) / maxi(1, total)
		print(
			"LANDMARK ",
			theme,
			" ",
			label,
			" ",
			"gate" if is_dial else "bell",
			" ",
			visible,
			"/",
			total,
			" ",
			ratio
		)
		check(total > 45, "missing landmark " + label)
		if label.begins_with("normal"):
			check(ratio > .86, "occluded landmark " + str([theme, label, is_dial, ratio]))


func landmarks(layout):
	var venue = m.rim.grove if theme == 0 else m.rim.region
	bare()
	pose(1.)
	await landmark_probe(venue, "normal" + str(layout))
	if layout == 1:
		for side in [-1., 0., 1.]:
			pose(1., Vector3.ZERO, true, Vector2(.061 * side, .043 * side))
			bare()
			await landmark_probe(venue, "orbit" + str(int(side)))
	pose(1.)
	m.hud.show()
	m.obstacles.show()


# Compare the cached skill against live painting at a stopped clock.
# The costs, cooldown and label change independently of the click target.
func skill_cache(id):
	m.profile.hero = id
	m.deck = 4 + id * 2
	m.handheld = true
	battle(1)
	m.feedback.settle()
	var h = m.hud
	h.mobile_panels(true)
	var area = h.PANELS.skill
	var hero = g.heroes[0]
	check(hero.race == id and g.terrain == id, "skill fixture")
	g.players[0].energy = 10
	g.players[0].cap = 10
	var worst = 0.
	for state in ["ready", "selected", "cooldown", "used", "restored"]:
		g.skill_access[0] = state != "used"
		m.casting = "skill" if state == "selected" else ""
		hero.ready = g.players[0].round + (2 if state == "cooldown" else 0)
		if state == "restored":
			h.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		var panels = h.panels
		h.panels = {}
		var direct = await frame()
		var buttons = h.buttons.duplicate()
		h.panels = panels
		var cached = await frame()
		check(buttons == h.buttons and buttons.has("skill") == g.skill_access[0], "skill hit " + state)
		var diff = 0.
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var a = direct.get_pixel(x, y)
				var b = cached.get_pixel(x, y)
				diff += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
		worst = maxf(worst, diff / (3. * area.get_area()))
	print("SKILL_PANEL ", id, " race ", hero.race, " states 5 worst_mean_delta ", worst)
	check(worst < .012, "skill panel mismatch " + str(id))
	h.mobile_panels(false)


func run(dest):
	RenderingServer.render_loop_enabled = false
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode = true
	m.quiet = true
	m.haste = false
	m.animals = true
	m.touch.position = Vector2(-120, -120)
	m.profile.hero = 2
	m.deck = 9
	m.opponent = 14
	g = m.g
	for id in realms:
		theme = id
		output = dest.path_join(str(id))
		DirAccess.make_dir_recursive_absolute(output)
		probes = 0
		occluded = 0
		occluded_cells.clear()
		print("ARENA ", id, " ", g.THEMES[id])
		for layout in [1, 2, 0]:
			m.handheld = false
			battle(layout)
			check(g.terrain == id and g.mode == layout, "arena and layout")
			for z in 81:
				if g.inside(z):
					check(m.drop_cell(m.board_c[z]) == z, "blocked drop " + str(z))
			if not measure:
				await frame("layout-" + str(layout))
				if layout == 1:
					await battlefield()
			m.handheld = true
			if not quick:
				await coverage(layout)
				if m.rim.has_method("build_region"):
					await landmarks(layout)
		print("ARENA_SAMPLES ", id, " ", probes, " markers ", occluded)
		# The original build is a reference whose overlaps must be counted.
		if m.rim.has_method("build_region") and not quick:
			check(probes > 55000 and occluded == 0, "environment overlap " + str(id))
		if not quick and not measure:
			m.handheld = false
			await activity()
			await historical()
			battle(1, true)
			m._process(.8)
			await frame("opening")
		await process_frame
	if not quick and not measure and m.hud.has_method("skill_face"):
		for id in realms:
			theme = id
			await skill_cache(id)
	print("REGION_REVIEW ", realms.size(), " realms ", errors, " errors")
	RenderingServer.render_loop_enabled = true
	if errors:
		m.sound.release_audio()
		quit(1)
	else:
		m.finish()
