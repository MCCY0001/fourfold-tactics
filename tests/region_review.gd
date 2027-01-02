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
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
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


func battle(mode, opening = false, tutorial = false):
	m.strategy = m.Campaign.MODES.find("新人引导") if tutorial and "新人引导" in m.Campaign.MODES else m.Campaign.DUEL
	m.stage = 0
	m.layout = mode
	m.start(412, theme, opening, 0)
	m.clear_focus()
	# Keep desktop shortcuts but prevent a physical mouse moving over this
	# background window from opening a card preview in either release.
	if not m.handheld:
		m.touch.active = 0
		m.touch.position = Vector2(-120, -120)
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


# Read the actual light camera. A hidden or retired actor must disappear from
# the mask even with time stopped. Also exercise each category on its own.
func shadow_mask(label):
	await frame()
	var bitmap = m.sun_shadow.get_texture().get_image()
	check(bitmap != null and bitmap.get_size() == m.sun_shadow.size, label + " texture")
	if not bitmap:
		return -1
	var data = bitmap.get_data()
	var covered = 0
	for offset in range(3, data.size(), 4):
		if data[offset] > 32:
			covered += 1
	return covered


func inspect_shadows():
	var categories = {}
	for u in g.units.values():
		var group = "building" if u.k in m.DB.BUILDINGS else ("hero" if u in g.heroes else "soldier")
		if not categories.has(group):
			categories[group] = m.bodies[u.id]
	var counts = {}
	var blocked = await shadow_mask("blocked")
	check(blocked > 50, "obstacle shadow")
	m.obstacles.hide()
	var hidden = await shadow_mask("empty")
	check(hidden == 0, "invisible obstacle cast a shadow")
	for group in ["building", "hero", "soldier"]:
		check(categories.has(group), group + " in scene")
		if not categories.has(group):
			continue
		var root0 = categories[group]
		root0.show()
		var pixels = await shadow_mask(group)
		check(pixels > 48, group + " silhouette")
		counts[group] = pixels
		root0.hide()
		var residue = await shadow_mask(group + " hidden")
		check(residue == 0, group + " hidden shadow")
		hidden += residue
	m.obstacles.show()
	check(await shadow_mask("restore") == blocked, "unstable obstacle projection")
	print("SHADOW_MASK ", theme, " obstacles ", blocked, " silhouettes ", counts, " hidden ", hidden)


# Sample the fixed 7x7 camera without HUD or cards. Use the same scene with
# figures hidden to separate model pixels from paving, including in night arenas.
func check_exposure(army, empty):
	var floor_sum = 0.
	var count = 0
	var actors = []
	for y in range(140, 604, 4):
		for x in range(396, 1200, 4):
			var a = army.get_pixel(x, y)
			var b = empty.get_pixel(x, y)
			if x>=480 and x<1120 and y>=205 and y<553:
				floor_sum += b.get_luminance()
				count += 1
			if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b) > .31:
				actors.append(a.get_luminance())
	var floor_mean = 255. * floor_sum / count
	# Mean paving brightness in the eight original scenes, in display RGB.
	var reference = [140,162,108,121,156,111,125,128][theme]
	check(absf(floor_mean-reference)<reference*.1, "board exposure "+str(theme))
	check(actors.size()>800, "visible army "+str(theme))
	if actors.is_empty(): return
	actors.sort()
	var high = actors[int(actors.size()*.9)]*255.
	var low = actors[int(actors.size()*.2)]*255.
	print("EXPOSURE ", theme, " board %.1f army %.1f..%.1f" % [floor_mean,low,high])
	check(high-low>88. and high<245., "army contrast "+str(theme))


func obstacle_detail():
	m.hud.hide()
	var army = await frame("actors")
	var prior = []
	for body in m.bodies.values():
		if body.visible:
			prior.append(body)
			body.hide()
	check_exposure(army, await frame())
	pose(1.37, -m.view_target)
	m.ground_fx.set_shader_parameter("grid_alpha", -1.)
	await frame("obstacles")
	if "sun_shadow" in m and m.sun_shadow:
		await inspect_shadows()
	pose(1.84, -m.view_target)
	m.obstacles.hide()
	m.ground_fx.set_shader_parameter("grid_alpha", -1.)
	await frame("crest")
	m.obstacles.show()
	for body in prior:
		body.show()
	pose(1.)
	m.hud.show()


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
	await obstacle_detail()
	m.scenic = true
	m._process(1.25)
	await frame("vista")
	m.scenic = false
	m._process(1.)
	m.hud.hide()
	for shot in [["west", -4.36, -4.6], ["east", 4.36, -4.6], ["south", -4.4, 4.61], ["gate", 4.54, -.4]]:
		pose(1.82, Vector3(shot[1], 0, shot[2]))
		if shot[0] == "gate":
			# The dial stands above the pier. A mirrored shot of the southern
			# bank can show the entire pier but crop out the clickable ring.
			var dial = m.rim.gate.dial
			var bounds = dial.get_aabb()
			var safe = root.get_visible_rect().grow(-72.)
			for i in 8:
				var point = dial.to_global(bounds.get_endpoint(i))
				check(safe.has_point(m.cam.unproject_position(point)), "gate close-up " + str(theme))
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


func tap(pos):
	for pressed in [true, false]:
		var e = InputEventScreenTouch.new()
		e.index = 0
		e.position = pos
		e.pressed = pressed
		root.push_input(e, true)


func gate_input():
	# Keep the guide visible to exercise its panel exclusion area. Calling
	# Diorama.activate directly would miss a HUD widget covering the entrance.
	var prior = m.star_bits
	var bit = 1 << theme
	m.profile.guide_enabled = true
	for layout in [1, 2, 0]:
		for touch in [false, true]:
			m.handheld = touch
			m.star_bits = prior & ~bit
			battle(layout,false,true)
			m.feedback.settle()
			m.touch.active = -1
			await frame()
			var gate = m.rim.gate
			var point = m.cam.unproject_position(gate.global_position)
			var rng_state = g.rng.state
			var serial = g.serial
			var hero = g.heroes[0]
			var origin = hero.z
			var actions = hero.ap
			var energy = g.players[0].energy
			var label = str([theme, layout, touch])
			check(m.guide.showing, "guide fixture " + label)
			check(m.cell(point) < 0 and not m.hud.over_panel(point), "clear star gate " + label)
			if touch:
				tap(point)
			else:
				for pressed in [true, false]:
					var e = InputEventMouseButton.new()
					e.button_index = MOUSE_BUTTON_LEFT
					e.position = point
					e.pressed = pressed
					root.push_input(e, true)
			check(gate.awake == m.tick and m.star_bits == (prior | bit), "star gate activation " + label)
			m._process(1.8)
			await frame()
			check(gate.seals[theme].visible and gate.visitor.visible, "visitor " + label)
			check(not m.guide.showing and not m.hud.buttons.has("guide_skip"), "visitor clear " + label)
			m._process(gate.DURATION)
			await frame()
			check(not gate.visitor.visible and m.guide.showing, "guide restored " + label)
			check(
				(
					g.rng.state == rng_state
					and g.serial == serial
					and hero.z == origin
					and hero.ap == actions
					and energy == g.players[0].energy
				),
				"no move or cost " + label
			)
			print("GATE_INPUT ", theme, " ", layout, " ", "touch" if touch else "mouse", " ", point)
	m.star_bits = prior
	m.profile.guide_enabled = false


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
	# Supply legal targets for the heal, attacks and friendly battle cry.
	hero.hp -= 2
	hero.ap = 2
	for z in g.adj(hero.z):
		if g.free_cell(z):
			g.spawn(4, 1, z)
			break
	m.sync()
	var worst = 0.
	for state in ["ready", "selected", "cooldown", "disabled", "restored"]:
		g.skill_access[0] = state != "disabled"
		if state != "selected":
			m.clear_focus()
		hero.ready = g.players[0].round + (2 if state == "cooldown" else 0)
		m.sync()
		var targets = g.skill_targets(0)
		var available = state in ["ready", "selected", "restored"]
		check(available == (not targets.is_empty()), "skill targets " + state)
		if state == "restored":
			h.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		# Tap ripples advance on wall time even while the simulation is paused.
		if "pointer" in h:
			h.pointer.ripples.clear()
		var panels = h.panels
		h.panels = {}
		var direct = await frame()
		var buttons = h.buttons.duplicate()
		h.panels = panels
		var cached = await frame()
		# The first-battle guide explains an unavailable skill on tap.
		# Older builds omit the disabled button from hit testing.
		var actionable = g.skill_access[0] or "guide" in m
		check(buttons == h.buttons and buttons.has("skill") == actionable, "skill hit " + state)
		if "guide" in m:
			check(h.turn_hints.skill_ready == available, "skill hint " + state)
		var diff = 0.
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var a = direct.get_pixel(x, y)
				var b = cached.get_pixel(x, y)
				diff += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
		worst = maxf(worst, diff / (3. * area.get_area()))
		if state != "selected" and buttons.has("skill"):
			var energy = g.players[0].energy
			tap(buttons.skill.get_center())
			check((m.casting == "skill") == available and m.aim == targets, "skill input " + state)
			if not available and "guide" in m:
				check(
					m.guide.notice == h.turn_hints.skill_issue(g) and not m.guide.notice.is_empty(),
					"skill explanation " + state
				)
				check(energy == g.players[0].energy, "no skill cost " + state)
		if state == "restored" and not targets.is_empty():
			var before = g.players[0].energy
			tap(m.board_c[targets.front()])
			check(
				g.players[0].energy == before - h.H.COST and hero.ready == g.players[0].round + 2,
				"skill spend and cooldown"
			)
			m._process(2.)
			m._process(.1)
			await frame()
	print("SKILL_PANEL ", id, " race ", hero.race, " states 5 worst_mean_delta ", worst)
	check(worst < .012, "skill panel mismatch " + str(id))
	h.mobile_panels(false)


# Alternate live and retained UI with a stationary simulation. Desktop
# cursor entry, crossing and exit must not leave a raised card behind.
func desktop_hand():
	m.deck = 4
	m.profile.hero = 0
	m.opponent = 14
	m.handheld = false
	theme = 4
	battle(1)
	m.feedback.settle()
	var h = m.hud
	var player = g.players[0]
	player.hand = [4, 9, 31, 84, 75, 132, 113, 20]
	player.energy = 8
	player.cap = 8
	m.sync()
	var idle = Vector2(-120, -120)
	var pointer = h.card_rect(2).get_center()
	var worst = 0.
	var probes0 = 0
	for state in ["idle", "enter", "cross", "leave", "energy", "swap", "restore"]:
		m.touch.position = (
			pointer if state == "enter" else (h.card_rect(6).get_center() if state == "cross" else idle)
		)
		if state == "energy":
			player.energy = 1
		if state == "swap":
			player.hand.reverse()
		if state == "restore":
			h.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		var saved = h.panels
		h.panels = {}
		var live = await frame()
		var hot = h.card_at(m.touch.position)
		check(h.card_at(h.mouse) == hot, "desktop pointer " + state)
		var hit = h.buttons.duplicate()
		h.panels = saved
		var cached = await frame()
		check(h.buttons == hit and hot == h.card_at(m.touch.position), "desktop hand input " + state)
		# Isolate the energy crystals. Averaging a missed cost forecast
		# over the whole resource bar could hide a stale hover state.
		var crystals = Rect2(465, 668, 164, 30)
		for area in [h.PANELS.hand, h.PANELS.header, h.PANELS.meter, h.PANELS.skill, crystals]:
			var diff = 0.
			var n = 0
			for y in range(int(area.position.y), int(area.end.y), 3):
				for x in range(int(area.position.x), int(area.end.x), 3):
					var a = live.get_pixel(x, y)
					var b = cached.get_pixel(x, y)
					diff += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
					n += 1
			worst = maxf(worst, diff / (3. * n))
		probes0 += 1
	print("DESKTOP_HAND ", probes0, " worst_mean_delta ", worst)
	check(worst < .012, "retained desktop panels")
	if "guide" in m:
		await hand_eligibility(h, player)
	h.mobile_panels(false)


func hand_eligibility(h, player):
	# Same card and energy. Only the presence of a legal heal target changes.
	player.hand = [21]
	player.energy = 8
	var hero = g.heroes[0]
	for wounded in [false, true, false]:
		hero.hp = g.maxhp(hero) - int(wounded)
		m.sync()
		var panels = h.panels
		h.panels = {}
		var live = await frame()
		h.panels = panels
		var cached = await frame()
		check((0 in h.turn_hints.playable) == wounded, "heal target eligibility")
		var card = h.card_rect(0)
		var diff = 0.
		for y in range(card.position.y, card.end.y):
			for x in range(card.position.x, card.end.x):
				var a = live.get_pixel(x, y)
				var b = cached.get_pixel(x, y)
				diff += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
		check(diff / (3. * card.get_area()) < .012, "heal hand refresh " + str(wounded))
	print("HAND_ELIGIBILITY 3")


func compare_badge_numbers(label):
	# Stop the simulation. Hide the world so animated water and mist cannot
	# mask a single changed pixel in the numerals or their outlines.
	var h = m.hud
	h.batch_badges = false
	await frame()
	var separate = await frame()
	var calls = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	h.batch_badges = true
	var together = await frame()
	var grouped = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	check(h.badge_numbers.is_empty(), "no queued text " + label)
	check(separate.get_data() == together.get_data(), "badge pixels " + label)
	print("BADGE_ORDER ", label, " calls ", calls, " -> ", grouped)


func badge_order():
	theme = 7
	m.handheld = true
	m.animals = false
	for layout in [1, 2, 0]:
		battle(layout)
		var units = []
		for z in range(81):
			if g.free_cell(z):
				var u = g.spawn(4, z % 2, z)
				u.plate = 1 + z % 10
				u.hp = 2 if z % 3 else 11
				units.append(u)
		m.sync()
		m.feedback.settle()
		m.world.hide()
		for zoom in [.76, 1., 1.82]:
			pose(zoom)
			await compare_badge_numbers(str([layout, zoom]))
		pose(1.)
		# A moving figure directly above another, with a third unit taking
		# damage. In both cases the original painter's order must be kept.
		var mid = units.size() / 2
		m.bodies[units[mid].id].position = m.bodies[units[mid - 1].id].position
		var hit = units[mid + 1]
		m.hud.life_change({"t": "hit", "id": hit.id, "unit": hit, "before": hit.hp + 1, "after": hit.hp}, -.1)
		m.hud.armour_change({"id": units[mid + 2].id})
		await compare_badge_numbers("overlap and impact " + str(layout))
		m.world.show()


func run(dest):
	RenderingServer.render_loop_enabled = false
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode = true
	# Use returning-player settings on both sides of the image comparison.
	if "guide_enabled" in m.profile:
		m.profile.guide_enabled = false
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
			if "guide" in m and "sun_shadow" in m:
				await gate_input()
		await process_frame
	if not quick and not measure and m.hud.has_method("skill_face"):
		for id in realms:
			theme = id
			await skill_cache(id)
		if "sun_shadow" in m:
			await desktop_hand()
		if "batch_badges" in m.hud:
			await badge_order()
	print("REGION_REVIEW ", realms.size(), " realms ", errors, " errors")
	RenderingServer.render_loop_enabled = true
	if errors:
		m.sound.release_audio()
		quit(1)
	else:
		m.finish()
