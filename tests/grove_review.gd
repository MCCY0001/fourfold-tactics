extends SceneTree
## Run the SAME external script against both release builds:
## Game --resolution 1600x900 -s /absolute/path/grove_review.gd -- /output/path
## "bare" hides the HUD, actors, obstacles and tile masks. The three extra
## architecture close-ups hide only the HUD. Battle views use the game HUD.
var m
var g
var output
var errors = 0
var probes = 0
var occluded = 0
var occluded_cells = {}
var is_grove = false


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		printerr("A graphics device and an output directory are required")
		quit(1)
		return
	output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	call_deferred("run")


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
	m.start(412, 0, opening, 0)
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


func turn_events():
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
			if half == 3:
				check(g.sprouts.size() == 4 and g.grass.is_empty(), "forest preview")
				await frame("sprouts")
			else:
				check(g.grass.size() == 4 and g.sprouts.is_empty(), "forest active")
				m.animals = false
				m._process(.2)
				await frame("ambush-weather-off")
				m.animals = true


# Alternate direct drawing and cached drawing without advancing the clock.
# This checks real pixels and hit areas after each change, including a concealed
# opponent. The reference release has no mobile panels.
func compare_panels(label):
	var h = m.hud
	var active = h.panels
	h.panels = {}
	var direct = await frame()
	var expected = h.buttons.duplicate()
	h.panels = active
	var copy = await frame()
	check(expected == h.buttons, "button regions " + label)
	var worst = 0.
	for area in h.PANELS.values():
		var diff = 0.
		var pixels = 0
		for y in range(area.position.y, area.end.y, 3):
			for x in range(area.position.x, area.end.x, 3):
				var a = direct.get_pixel(x, y)
				var b = copy.get_pixel(x, y)
				diff += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
				pixels += 1
		worst = maxf(worst, diff / (3. * pixels))
	print("MOBILE_PIXELS ", label, " worst_mean_delta ", worst)
	# A translucent pixel can round differently when composited offscreen.
	check(worst < .012, "mobile panel mismatch " + label)


func press_history(id):
	check(id in m.hud.buttons, "history control " + id)
	if id not in m.hud.buttons:
		return
	var pos = m.hud.buttons[id].get_center()
	for down in [true, false]:
		var event = InputEventScreenTouch.new()
		event.index = 0
		event.position = pos
		event.pressed = down
		root.push_input(event, true)


func mobile_feedback():
	battle(1)
	m.feedback.settle()
	m.hud.mobile_panels(true)
	await compare_panels("fresh")
	var hero = g.heroes[0]
	var foe = g.heroes[1]
	var p = g.players[0]
	# Exercise all card faces, including generated cards, via the actual HUD.
	# Change both the slot count and the available energy between snapshots.
	var catalogue = g.DB.LIST + [g.DB.CRYSTAL]
	for first in range(0, catalogue.size(), g.HAND_LIMIT):
		p.hand = catalogue.slice(first, first + g.HAND_LIMIT)
		p.energy = (first / g.HAND_LIMIT) % 11
		m.sync()
		await compare_panels("hand-" + str(first))
	print("HAND_CATALOG ", catalogue.size())
	p.hand = [4, 9, 31, 84, 75, 132, 113, 20]
	p.energy = 8
	p.cap = 10
	hero.ap = 0
	p.pile.pop_back()
	foe.hp -= 3
	m.sync()
	await compare_panels("draw-eight")
	m.chosen = 1
	for i in 5:
		m.tick += .05
		await compare_panels("select-" + str(i))
	m.dragging = true
	m.drag_position = Vector2(821, 460)
	await compare_panels("drag")
	m.dragging = false
	m.clear_focus()
	g.grass = [foe.z]
	m.sync()
	check(m.player_view().heroes[1].get("unseen", false), "foe hidden")
	await compare_panels("ambush")
	g.grass.clear()
	g.side = 1
	hero.hp = 4
	m.sync()
	await compare_panels("low-life")
	m.hud.mobile_panels(false)
	battle(1)
	m.feedback.settle()
	m.hud.mobile_panels(true)
	g.players[0].hand = [4, 9, 5, 22]
	g.players[0].energy = 6
	g.players[0].cap = 6
	m.command("card", 0, 28)
	m._process(.126)
	check(not m.history.entries.is_empty(), "deployment log")
	await compare_panels("spend")
	m._process(2.)
	var enemy = g.spawn(4, 1, 38)
	enemy.hp = 12
	g.heroes[0].ap = 3
	m.sync()
	m.command("hit", 37, 38)
	for tick in 20:
		m._process(.048)
		if not m.hud.vitals.is_empty():
			break
	check(not m.hud.vitals.is_empty(), "combat health feedback")
	m._process(.162)
	await compare_panels("contact")
	m._process(1.73)
	await compare_panels("settled")
	for i in 14:
		m.history.add(g, m.history.card_label(i % 7 + 2, i % 2), "攻击", m.history.unit_label(enemy), -2)
	await compare_panels("history")
	if "expanded" in m.history:
		check(not m.history.expanded and "log_older" not in m.hud.buttons, "recent entries only")
		press_history("log_toggle")
		await compare_panels("history-expanded")
		check(m.history.expanded, "expand history")
	check(m.history.can_go_back and "log_older" in m.hud.buttons, "history scroll area")
	press_history("log_older")
	check(m.history.offset == 1, "older entry")
	await compare_panels("scroll")
	m.touch.position = m.hud.buttons["log_newer"].get_center()
	await compare_panels("history-touch")
	check("log_latest" not in m.hud.buttons, "no redundant newest button")
	press_history("log_newer")
	check(m.history.offset == 0, "latest entry")
	if "expanded" in m.history:
		await compare_panels("latest")
		press_history("log_toggle")
		check(not m.history.expanded, "collapse history")
	m.touch.position = Vector2(-120, -120)
	m.hud.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await compare_panels("resume")
	m.hud.mobile_panels(false)


func run():
	RenderingServer.render_loop_enabled = false
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode = true
	m.quiet = true
	m.haste = false
	m.animals = true
	m.handheld = true
	m.profile.hero = 2
	m.opponent = 14
	m.deck = 9
	g = m.g
	for i in [1, 2, 0]:
		battle(i)
		is_grove = m.rim.has_node("ForestRuins")
		if m.hud.has_method("mobile_panels"):
			check(is_grove, "missing forest instance")
		check(g.terrain == 0 and g.mode == i, "correct board dimensions")
		await frame("default-" + str(i))
		m.handheld = false
		await frame("desktop-" + str(i))
		m.handheld = true
		for z in 81:
			if not g.inside(z):
				continue
			check(m.drop_cell(m.board_c[z]) == z, "HUD intercepts cell %d in layout %d" % [z, i])
		if i == 1:
			for item in [[4, 0, 30], [5, 0, 48], [9, 0, 55], [6, 1, 32], [5, 1, 50], [10, 1, 61]]:
				check(g.free_cell(item[2]), "occupied fixture")
				var u = g.spawn(item[0], item[1], item[2])
				u.ap = 2
			m.sync()
			m._process(.25)
			await frame("battle")
			m.handheld = false
			await frame("desktop-battle")
			m.handheld = true
			m.scenic = true
			m._process(1.25)
			await frame("vista")
			m.scenic = false
			m._process(1.)
			pose(1.8, Vector3(4.38, 0, -4.6))
			await frame("detail")
			m.hud.hide()
			await frame("arch")
			m.hud.show()
			pose(1.8, Vector3(-4.39, 0, -4.8))
			await frame("west")
			m.hud.hide()
			await frame("lookout")
			pose(1.84, Vector3(-4.4, 0, 4.61))
			await frame("quay")
			m.hud.show()
			pose(1.)
			bare()
			await frame("bare")
			pose(1., Vector3.ZERO, true)
			bare()
			await frame("bare-vista")
			for sign0 in [-1., 1.]:
				pose(1., Vector3.ZERO, true, Vector2(.061 * sign0, .043 * sign0))
				bare()
				await frame("orbit-" + str(int(sign0)))
			pose(1., Vector3.ZERO)
			m.hud.show()
		await coverage(i)
	print("BOARD_SAMPLES ", probes, " OCCLUDED ", occluded)
	if is_grove:
		check(occluded == 0, "environment overlaps battle area")
	if is_grove:
		await mobile_feedback()
	await turn_events()
	m.strategy = m.Campaign.STORY
	m.stage = 2
	m.start(412)
	m._process(3.)
	m._process(.1)
	check(g.terrain == 0 and g.objective.rule == "escort", "forest campaign")
	await frame("escort")
	battle(1, true)
	m._process(.8)
	await frame("opening")
	print("GROVE_REVIEW ", probes, " samples ", errors, " errors")
	RenderingServer.render_loop_enabled = true
	if errors:
		m.sound.release_audio()
		quit(1)
	else:
		m.finish()
