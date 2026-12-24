extends Node
const Game = preload("res://src/core/battle.gd")
const Model = preload("res://src/world/models.gd")
const HUD = preload("res://src/ui/lobby.gd")
const SoundEffects = preload("res://src/app/sound.gd")
const DB = preload("res://data/cards.gd")
var g = Game.new()
var model = Model.new()
var hud = HUD.new()
var sound = SoundEffects.new()
var touch = preload("res://src/app/touch_pointer.gd").new()
var handheld = (
	OS.has_feature("android") or OS.has_feature("handheld") or OS.get_environment("FJ_TOUCH_TEST") == "1"
)
var world = Node3D.new()
var cam = Camera3D.new()
var bodies = {}
var focused = -1
var chosen = -1
var casting = ""
var enhanced = false
var anchor = -1
var focus_path = {}
var marks = []
var aim = []
var screen = "menu"
var wait = 0.0
var deck = 4
var opponent = -1
var help = false
var confirm = false
var haste = false
var floats = []
var tick = 0.0
var landed = -10.0
var quiet = false
var message = ""
var until = 0.0
var board_c = []
var tile = Vector2(94, 72)
var dragging = false
var down = Vector2.ZERO
var pressed = -1
var history = []
var n_ai = 0
var ground_fx = ShaderMaterial.new()
var mark_pixels = Image.create(9, 9, false, Image.FORMAT_RGBA8)
var mark_tex = ImageTexture.create_from_image(mark_pixels)
var mark_key = []
var impact_time = -5.0
var change_time = 0.0
var grid_level = 1
var layout = 1
var profile = preload("res://src/app/profile.gd").new()
var animals = true
var previous = -1
var strategy = 0
var normal_layout = 1
var stage = 0
var played = []
var scenery = 0
var cycle = []
var sun
var home_pic
const TEXTURES = [
	preload("res://assets/terrace.png"),
	preload("res://assets/snow.png"),
	preload("res://assets/dune.png"),
	preload("res://assets/night.png")
]


func next_terrain():
	if cycle.is_empty():
		cycle = [0, 1, 2, 3]
		cycle.shuffle()
		if cycle.back() == previous:
			cycle.reverse()
	if strategy == 2:
		for i in range(cycle.size() - 1, -1, -1):
			if cycle[i] not in played:
				return cycle.pop_at(i)
		var choices = [0, 1, 2, 3].filter(func(t): return t not in played)
		var value = choices.pick_random()
		cycle.clear()
		return value
	return cycle.pop_back()


func save_options():
	profile.full = get_window().mode == Window.MODE_FULLSCREEN
	return profile.save(self)


func set_volume():
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, profile.volume / 100.0)))
	AudioServer.set_bus_mute(0, quiet or profile.volume == 0)


func fullscreen():
	if handheld:
		return
	var win = get_window()
	win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	save_options()


func lobby():
	clear_objects()
	if strategy == 1:
		layout = normal_layout
	strategy = 0
	screen = "menu"
	world.hide()
	confirm = false
	clear_focus()
	hud.go("home")


var spacing = Vector2.ONE
var obstacles
var book = false
var group = 0
var entry = 0
var page = 0


func set_layout():
	var sz = Game.SIZES[layout]
	spacing = Vector2.ONE * (9.0 / sz.x)
	ground_fx.set_shader_parameter("step_size", spacing)
	ground_fx.set_shader_parameter("bounds", Vector2(sz) * spacing * .5)
	ground_fx.set_shader_parameter("meadow", TEXTURES[scenery])
	ground_fx.set_shader_parameter("biome", scenery)
	var rock_map = Image.create(9, 9, false, Image.FORMAT_RGBA8)
	var stones = Game.FIELDS[scenery][layout]
	for z in stones:
		rock_map.set_pixel(z % 9, int(z / 9), Color.WHITE)
	ground_fx.set_shader_parameter("rocks", ImageTexture.create_from_image(rock_map))
	if is_instance_valid(obstacles):
		obstacles.queue_free()
	obstacles = model.ground(stones, spacing, scenery)
	world.add_child(obstacles)
	sun.light_color = Color(["fff0cd", "e2f2ff", "ffe0ae", "e2caff"][scenery])
	position_view()


var faction_light = 1.0
var scenic = false
var view_target = Vector3(0, 0, 2.67)
var orbit = Vector2.ZERO
var current_pan = Vector2.ZERO
var dragging_view = false


func decorate():
	ground_fx.shader = preload("res://shaders/clearing.gdshader")
	ground_fx.set_shader_parameter("meadow", preload("res://assets/terrace.png"))
	ground_fx.set_shader_parameter("mask", mark_tex)
	world.add_child(preload("res://src/world/terrain.gd").make(cam, ground_fx))


func position_view():
	var zoom = maxf(0., abs(current_pan.x) - .004) * .74 + maxf(0., abs(current_pan.y) - .003) * 1.96
	cam.fov = rad_to_deg(2.0 * atan(450.0 / (4930.0 * (1. + zoom))))
	var pitch = deg_to_rad(39.) + current_pan.y
	var offset = Vector3(0, 58 * sin(pitch), 58 * cos(pitch))
	cam.position = view_target + offset.rotated(Vector3.UP, current_pan.x)
	cam.look_at(view_target)
	for z in 81:
		board_c[z] = cam.unproject_position(Vector3((z % 9 - 4) * spacing.x, 0, (int(z / 9) - 4) * spacing.y))
	tile = Vector2(board_c[41].x - board_c[40].x, board_c[49].y - board_c[40].y)


func update_ground(delta):
	var active = not scenic and g.side == 0 and wait <= 0 and g.winner < 0
	var state = [active, focused, chosen, casting, g.serial, g.side, g.players[0].round]
	if state != mark_key:
		mark_key = state
		mark_pixels.fill(Color.TRANSPARENT)
		if active:
			for z in focus_path:
				mark_pixels.set_pixel(z % 9, int(z / 9), Color("16baf966"))
			for z in aim:
				mark_pixels.set_pixel(z % 9, int(z / 9), Color("ffb12287"))
			for z in marks:
				mark_pixels.set_pixel(z % 9, int(z / 9), Color("ff302d8c"))
			if focused >= 0:
				mark_pixels.set_pixel(focused % 9, int(focused / 9), Color("ffda3088"))
		mark_tex.update(mark_pixels)
		ground_fx.set_shader_parameter("focus", 1.0 if active and (chosen >= 0 or focused >= 0) else 0.0)
	faction_light = move_toward(faction_light, 1.0 - g.side, delta * 2.5)
	ground_fx.set_shader_parameter("wind", tick if animals else 0.0)
	ground_fx.set_shader_parameter("animated", animals)
	ground_fx.set_shader_parameter("blue_turn", faction_light)
	ground_fx.set_shader_parameter("alert", exp(-2.2 * (tick - change_time)))
	ground_fx.set_shader_parameter("age", tick - impact_time)
	ground_fx.set_shader_parameter("grid_alpha", -1.0 if scenic else [0.05, 0.31, 0.63][grid_level])


var closing = false


func finish():
	if closing:
		return
	closing = true
	sound.release_audio()
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.22, true, false, true).timeout
	get_tree().quit()


func _ready():
	get_tree().auto_accept_quit = false
	var bg = TextureRect.new()
	home_pic = bg
	bg.texture = preload("res://assets/titlepic.png")
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(1600, 900)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back = CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(bg)
	add_child(world)
	var env = Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e1eeff")
	env.ambient_light_energy = 0.47
	var sky = WorldEnvironment.new()
	sky.environment = env
	world.add_child(sky)
	world.add_child(cam)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = rad_to_deg(2.0 * atan(450.0 / 2710.0))
	board_c.resize(81)
	position_view()
	sun = DirectionalLight3D.new()
	sun.light_color = Color("fff0cd")
	sun.light_energy = 1.02
	sun.rotation_degrees = Vector3(-51, -39, 0)
	sun.shadow_enabled = false
	sun.shadow_bias = 0.026
	sun.shadow_normal_bias = 0.36
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42
	world.add_child(sun)
	decorate()
	set_layout()
	var args = OS.get_cmdline_user_args()
	profile.volatile_mode = (
		args.has("--capture") or args.has("--autoplay") or OS.get_environment("FJ_TEST") == "1"
	)
	profile.read_data(self)
	normal_layout = layout
	if profile.full and not handheld:
		get_window().mode = Window.MODE_FULLSCREEN
	set_volume()
	add_child(sound)
	hud.m = self
	var overlay = CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(hud)
	hud.size = Vector2(1600, 900)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.hide()
	for section in ["settings", "modes", "decks", "setup", "editor"]:
		if args.has("--" + section):
			if section == "editor":
				hud.edit_deck(3)
			else:
				hud.go(section)
	if OS.get_cmdline_user_args().has("--book"):
		book = true
		entry = 17
	if OS.get_cmdline_user_args().has("--showcase"):
		opponent = 2
		var which = int(OS.get_environment("FJ_FIELD"))
		layout = clampi(int(OS.get_environment("FJ_GRID")), 0, 2) if OS.has_environment("FJ_GRID") else 1
		start(67, which)
		g.players[0].hand = [9, 15, 5, 17]
		until = 0
		g.last = "我方回合"
		g.players[0].round = 3
		g.players[0].energy = 5
		g.players[0].cap = 5
		for item in [[4, 0, 30], [5, 0, 48], [9, 0, 55], [6, 1, 32], [5, 1, 50], [10, 1, 61]]:
			if not g.free_cell(item[2]):
				continue
			var u = g.spawn(item[0], item[1], item[2])
			u.ap = DB.CARDS[u.k].ap
		sync()
		select_unit(g.heroes[0].z)
	if OS.get_cmdline_user_args().has("--small"):
		layout = 2
		start(14)
	if OS.get_cmdline_user_args().has("--pan"):
		scenic = true
		orbit = Vector2(.061, -.045)
	if OS.get_cmdline_user_args().has("--autoplay"):
		autoplay()
	if OS.get_cmdline_user_args().has("--capture"):
		capture()


func capture():
	await get_tree().create_timer(1.7).timeout
	await RenderingServer.frame_post_draw
	var path = OS.get_environment("FJ_SHOT")
	print(
		"Scene ",
		screen,
		" tile ",
		tile,
		" origin ",
		board_c[0],
		" capture ",
		get_viewport().get_texture().get_image().save_png(path)
	)
	finish()


func autoplay():
	Engine.time_scale = 5.0
	haste = true
	for i in 4:
		layout = [1, 2, 0, 1][i]
		strategy = [0, 1, 2, 0][i]
		stage = 0
		played.clear()
		profile.hero = [6, 1, 5, 7][i]
		deck = 4 + profile.hero * 2 + i % 2
		opponent = [10, 7, 2, 15][i]
		start(140 + i, i)
		while g.winner < 0 or wait > 0:
			await get_tree().process_frame
			if wait <= 0 and g.side == 0 and g.winner < 0:
				command.callv(g.choose())
		print("COMPLETE ", i, " winner=", g.winner, " turn=", g.players[0].round)
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.62).timeout
	print("SMOKE_OK")
	finish()


func point(z):
	return Vector3((z % 9 - 4) * spacing.x, 0.02, (int(z / 9) - 4) * spacing.y + 0.19)


func cell(pos):
	var v = cam.project_ray_normal(pos)
	var ground = cam.global_position + v * (-cam.global_position.y / v.y)
	var x = floori(ground.x / spacing.x + 4.5)
	var y = floori(ground.z / spacing.y + 4.5)
	return y * 9 + x if x >= 0 and x < 9 and y >= 0 and y < 9 and g.inside(y * 9 + x) else -1


func begin_run():
	stage = 0
	played.clear()
	start()


func start(number = 0, theme_id = -1):
	if not DB.compatible(profile.get_deck(deck).counts, profile.hero):
		hud.tip("牌组含其他种族的职业牌，请更换英雄或编辑牌组")
		return
	mark_key = []
	clear_objects()
	clear_focus()
	for body in bodies.values():
		body.queue_free()
	bodies.clear()
	floats.clear()
	hud.vitals.clear()
	hud.bursts.clear()
	world.show()
	screen = "battle"
	landed = tick
	change_time = tick
	wait = 0
	n_ai = 0
	until = 0
	confirm = false
	help = false
	var options = DB.setup(
		strategy,
		opponent,
		stage,
		profile.hero,
		absi(number) % 7 if number else randi_range(0, 6),
		absi(number) % 100 if number else randi_range(0, 99)
	)
	var foe = options[0]
	if strategy == 1:
		layout = 2
	else:
		normal_layout = layout
	scenery = theme_id if theme_id >= 0 else next_terrain()
	previous = scenery
	if strategy == 2:
		played.append(scenery)
	if not profile.volatile_mode:
		save_options()
	orbit = Vector2.ZERO
	current_pan = Vector2.ZERO
	impact_time = -5.
	scenic = false
	dragging_view = false
	history = []
	set_layout()
	var rival = options[1]
	g.reset(
		deck,
		foe,
		number if number != 0 else randi(),
		layout,
		scenery,
		profile.get_deck(deck).counts,
		strategy == 1,
		[profile.hero, rival],
		[profile.outfits[profile.hero], 0]
	)
	sync()
	select_unit(g.heroes[0].z)
	tone(1)
	tell("对手  ·  " + DB.DECKS[foe].name + "   /   我方先行", 2.3)


func enhancement():
	if chosen >= 0 and chosen < g.players[0].hand.size():
		var k = g.players[0].hand[chosen]
		if k in [59, 60, 64]:
			return "血契 · 支付 %d 生命" % (3 if k == 64 else 2)
	if focused in g.units and g.units[focused].s == 0:
		return g.alt_name(g.units[focused])
	return ""


func bonus_origin(z):
	var info = g.steps[z]
	if info.size() > 2 and info[2] is Dictionary and info[2].has(focused):
		return focused
	return info[0]


func play_card(z):
	var k = g.players[0].hand[chosen]
	if anchor >= 0:
		command("card", chosen, anchor, enhanced, z)
	elif k in [71, 75] or (k == 47 and g.repairs(z).size() > 1):
		anchor = z
		aim = g.blink_cells(g.units[z]) if k != 47 else g.repairs(z)
		mark_key = []
		tell("再选瞬移落点" if k != 47 else "选择要修复的建筑")
	else:
		command("card", chosen, z, enhanced)


func clear_focus():
	enhanced = false
	anchor = -1
	casting = ""
	chosen = -1
	focused = -1
	focus_path = {}
	marks = []
	aim = []
	pressed = -1
	dragging = false


func select_unit(z):
	clear_focus()
	if z in g.units:
		focused = z
		var u = g.units[z]
		if u.s == 0 and g.side == 0:
			focus_path = g.routes(u)
			marks = g.strikes(u)


func prepare_skill():
	if g.winner >= 0 or g.side != 0 or wait > 0:
		return
	clear_focus()
	var hero = g.heroes[0]
	var p = g.players[0]
	if p.round < hero.ready:
		tell("技能冷却中")
		return
	if p.energy < Game.H.COST:
		tell("技能需要 2 点能量")
		return
	if hero.race == 3 and hero.hp <= 2:
		tell("生命不足，无法献祭")
		return
	aim = g.skill_targets(0)
	if aim.is_empty():
		tell("技能范围内没有可用目标")
		return
	tell("点击金色目标施放  ·  右键取消")
	casting = "skill"
	tone(0)


func pick_card(i):
	clear_focus()
	if i < 0 or i >= g.players[0].hand.size():
		return
	var k = g.players[0].hand[i]
	if g.players[0].energy < DB.CARDS[k].c:
		tell("能量不足   ·   需要 " + str(DB.CARDS[k].c) + " 点")
		return
	chosen = i
	aim = g.targets(k, 0)
	if aim.is_empty():
		tell("范围内没有合法目标")
	elif k in DB.SPELLS:
		tell("选择金色目标施放   ·   右键取消")
	elif k in DB.WEAPONS:
		tell("选择我方英雄装备   ·   旧武器将被替换")
	else:
		tell("选择金色方格部署   ·   右键取消")


func tell(s, seconds = 1.8):
	if handheld:
		s = s.replace("右键取消", "点左侧取消").replace("按 E 关闭血契", "点左侧关闭血契").replace("按 Esc 跳过", "点左侧放弃")
	message = s
	until = tick + seconds


func tone(k):
	if not quiet:
		sound.play_note(k)


var mechanisms = {}
var retired = []


func clear_objects():
	for obj in mechanisms.values():
		obj.queue_free()
	mechanisms.clear()
	for obj in retired:
		if is_instance_valid(obj):
			obj.queue_free()
	retired.clear()
	clock_reset()


func sync(keep = -1):
	for z in g.traps:
		if z not in mechanisms:
			var t = g.traps[z]
			var mesh = model.trap(t.k, t.s)
			world.add_child(mesh)
			mesh.position = point(z) - Vector3(0, 0, .16)
			mesh.scale = Vector3.ONE * spacing.x * .92
			mesh.set_meta("k", t.k)
			mechanisms[z] = mesh
	for u in g.units.values():
		if u.id == keep and bodies.has(keep):
			continue
		if u.id not in bodies or bodies[u.id].get_meta("weapon") != u.w:
			if u.id in bodies:
				bodies[u.id].queue_free()
			var root = Node3D.new()
			world.add_child(root)
			var pivot = Node3D.new()
			root.add_child(pivot)
			pivot.add_child(model.actor(u))
			pivot.scale = Vector3.ONE * (0.94 if layout == 0 else 1.13)
			pivot.rotation.x = -0.205 if u.k not in DB.BUILDINGS else -0.075
			for k in 2:
				var shadow = MeshInstance3D.new()
				var circle = CylinderMesh.new()
				circle.top_radius = 0.38 - k * 0.1
				circle.bottom_radius = circle.top_radius
				circle.height = 0.005
				circle.radial_segments = 12
				var mat = StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color = Color("1c252078")
				circle.material = mat
				shadow.mesh = circle
				shadow.position = Vector3(0.115 - k * 0.07, k * 0.01, -0.027)
				shadow.scale.z = 0.58
				root.add_child(shadow)
			root.position = point(u.z)
			root.set_meta("card", u.k)
			root.set_meta("weapon", u.w)
			bodies[u.id] = root


func command(t, a = -1, z = -1, plus = false, choice = -1):
	if wait > 0 or g.winner >= 0:
		return
	var local = g.side == 0
	var before = g.units[a].duplicate() if t == "hit" and g.units.has(a) else {}
	var prev = focused
	if not g.act(t, a, z, plus, choice):
		if not local:
			command("end")
			return
		if plus and t == "card":
			tell("生命不足 · 按 E 关闭血契")
			return
		tell("目标无效   ·   请查看高亮范围")
		return
	clear_focus()
	until = 0
	var speed = 0.46 if haste else 1.0
	wait = (0.21 if local else 0.48) * speed
	if t == "end":
		change_time = tick
		n_ai = 0
		wait = 0.64 * speed
		tone(1)
		tell(g.last, 1.25)
	play_events(t, before, speed)
	if t != "end":
		history.push_front(("我方  " if local else "敌方  ") + g.last.trim_prefix("我方").trim_prefix("敌方"))
		if history.size() > 3:
			history.pop_back()
	if g.winner >= 0:
		wait = maxf(wait, 0.92 * (0.7 if haste else 1.))
		tone(4 if g.winner == 0 else 5)
	elif local and t != "end":
		var sel = z if t == "walk" or t == "card" else a
		if t == "card" and z in g.units and g.units[z].ap == 0 and prev in g.units:
			sel = prev
		if t == "card" and (z not in g.units or g.units[z].s != 0 or g.units[z].ap == 0):
			sel = g.heroes[0].z
		if t == "skill":
			sel = g.heroes[0].z
		if t in ["step", "return"]:
			sel = z if z in g.units else g.heroes[0].z
		select_unit(sel)
		if not g.steps.is_empty():
			tell("点击金色文字行动，或按 Esc 跳过", 3.)
	elif g.side == 0:
		select_unit(g.heroes[0].z)


func _process(delta):
	if closing:
		return
	tick += delta
	if screen == "battle":
		advance_visuals()
	hud.queue_redraw()
	if screen == "battle":
		var target = orbit

		current_pan = current_pan.lerp(target, 1.0 - exp(-delta * 8.0))
		position_view()
		update_ground(delta)
	if screen != "battle" or book or scenic or help or confirm:
		return
	wait = maxf(0.0, wait - delta)
	while floats.size() > 0 and tick - floats[0].time > 0.87:
		floats.pop_front()
	if g.winner >= 0:
		return
	if wait <= 0 and g.side == 1:
		n_ai += 1
		var cmd = g.choose() if n_ai <= 55 else ["end", -1, -1]
		command.callv(cmd)
	for u in g.units.values():
		var node = bodies[u.id].get_child(0)
		var crowded = g.units.has(u.z - 9)
		var factor = [0.94, 1.13, 1.19][layout] * ([0.73, 0.76, 0.91][layout] if crowded else 1.)
		node.scale = node.scale.lerp(Vector3.ONE * factor, clampf(delta * 15., 0., 1.))
		var mesh = node.get_child(0)
		var phase = tick * 3. + u.id
		if u.k not in DB.BUILDINGS and u.k != 32:
			var flying = u.k in Game.FLY
			mesh.position.y = (.084 if flying else .012) * (1 + sin(phase)) if animals else 0.
			if mesh.has_meta("parts"):
				if flying:
					for f in [-1, 1]:
						model.turn(
							mesh,
							"wing" + str(f),
							Vector3.RIGHT,
							f * .31 * sin(phase * 2.3) if animals else .0
						)
				elif mesh.get_meta("parts").has("cape"):
					model.turn(mesh, "cape", Vector3.BACK, -.09 * (1. + sin(phase)) if animals else .0)
		elif u.k in DB.BUILDINGS:
			if mesh.get_meta("parts").has("gear"):
				model.turn(mesh, "gear", Vector3.BACK, tick * .71 if animals else 0.)
			if mesh.get_meta("parts").has("engine"):
				model.turn(mesh, "engine", Vector3.UP, .31 * sin(phase * .63) if animals else 0.)


func cancel():
	if help:
		help = false
	elif confirm:
		confirm = false
	elif casting != "" or chosen >= 0 or dragging:
		clear_focus()
	elif not g.steps.is_empty():
		g.steps.clear()
	elif focused >= 0:
		clear_focus()
	elif screen == "battle":
		confirm = true
	until = 0


func system_back():
	touch.reset()
	if book:
		book = false
	elif help or confirm:
		cancel()
	elif screen == "menu":
		if hud.input.has_focus():
			hud.input.release_focus()
			DisplayServer.virtual_keyboard_hide()
		elif hud.section == "home":
			finish()
		else:
			hud.back()
	elif g.winner >= 0:
		lobby()
	elif chosen >= 0 or dragging or casting != "" or not g.steps.is_empty():
		cancel()
	else:
		confirm = true


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree() and not closing:
		system_back()
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		finish()
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and not OS.get_cmdline_user_args().has("--pan"):
		touch.reset()
		scenic = false
		dragging_view = false
		orbit = Vector2.ZERO
		if pressed >= 0:
			clear_focus()


func _input(e):
	if closing:
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		var pointer = touch.translate(e)
		get_viewport().set_input_as_handled()
		if pointer == null:
			return
		if pointer is InputEventMouseButton and pointer.canceled:
			clear_focus()
			return
		# Keep GUI controls (including LineEdit and the virtual keyboard) in the input path.
		get_viewport().push_input(pointer, true)
		return
	if screen == "menu" and not book and not help:
		hud.handle(e)
		return
	if (
		e is InputEventKey
		and e.pressed
		and not e.echo
		and e.keycode == KEY_C
		and not help
		and not scenic
		and not confirm
	):
		if pressed >= 0:
			clear_focus()
		book = not book
		return
	if book:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			book = false
		elif e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT, KEY_RIGHT]:
			var arrow = "pgnext" if e.keycode == KEY_RIGHT else "pgprev"
			if arrow in hud.buttons:
				hud.book_click(hud.buttons[arrow].get_center())
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT:
				book = false
			elif e.button_index == MOUSE_BUTTON_LEFT:
				hud.book_click(e.position)
		return
	if screen == "battle" and not help and not confirm and g.winner < 0:
		if e is InputEventKey and e.keycode == KEY_TAB:
			if e.pressed and pressed >= 0:
				clear_focus()
			scenic = e.pressed
			if not scenic:
				orbit = Vector2.ZERO
				dragging_view = false
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_MIDDLE:
			dragging_view = e.pressed
			if not dragging_view:
				orbit = Vector2.ZERO
			return
		if (
			e is InputEventMouseMotion
			and (dragging_view or scenic)
			and not OS.get_cmdline_user_args().has("--pan")
		):
			var lim = 1.0 if scenic else .22
			orbit.x = clampf(orbit.x - e.relative.x * 0.00055, -0.061 * lim, 0.061 * lim)
			orbit.y = clampf(orbit.y + e.relative.y * 0.00045, -0.045 * lim, 0.043 * lim)
			return
		if scenic:
			return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			cancel()
		elif e.keycode == KEY_F11:
			fullscreen()
		elif e.keycode == KEY_G and screen == "battle":
			grid_level = (grid_level + 1) % 3
			save_options()
			tell("格线   ·   " + ["轻柔", "标准", "清晰"][grid_level])
		elif e.keycode == KEY_H and not confirm:
			if dragging or pressed >= 0:
				clear_focus()
			help = not help
		elif not help and not confirm and screen == "battle" and g.winner < 0 and g.side == 0 and wait <= 0:
			if e.keycode == KEY_E and enhancement() != "":
				enhanced = not enhanced
			elif e.keycode == KEY_R and focused in g.units and g.can_return(g.units[focused]):
				command("return", focused)
			elif e.keycode == KEY_Q:
				prepare_skill()
			elif e.keycode == KEY_SPACE:
				command("end")
			elif e.keycode >= KEY_1 and e.keycode <= KEY_8:
				pick_card(e.keycode - KEY_1)
	if (
		e is InputEventMouseMotion
		and not help
		and not confirm
		and pressed >= 0
		and e.position.distance_to(down) > (24 if handheld else 10)
	):
		dragging = true
	if not (e is InputEventMouseButton):
		return
	var pos = e.position
	if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		cancel()
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if not e.pressed:
		if dragging:
			var dest = cell(pos)
			if not help and not confirm and g.side == 0 and g.winner < 0 and chosen >= 0 and dest in aim:
				play_card(dest)
			else:
				clear_focus()
				tell("部署已取消   ·   资源保留")
		pressed = -1
		dragging = false
		return
	var action = hud.button_at(pos)
	if help:
		help = false
		return
	if confirm:
		if action == "leave":
			lobby()
		elif action == "stay":
			confirm = false
		return
	match action:
		"book", "book2":
			book = true
			return
		"map":
			layout = (layout + 1) % 3
			return
		"help":
			help = true
			return
		"sound":
			quiet = not quiet
			set_volume()
			save_options()
			tone(0)
			return
		"speed":
			haste = not haste
			save_options()
			return
		"menu":
			if g.winner < 0:
				confirm = true
			else:
				lobby()
			return
		"exit":
			finish()
			return
		"foe":
			opponent = (opponent + 2) % 5 - 1
			return
		"start":
			if strategy == 2 and stage < 2 and g.winner == 0:
				stage += 1
				start()
			else:
				begin_run()
			return
	if wait > 0 or g.side != 0 or g.winner >= 0:
		return
	if action == "abort":
		cancel()
		return
	if action == "enhance":
		enhanced = not enhanced
		return
	if action == "rewind":
		command("return", focused)
		return
	if action == "skip":
		g.steps.clear()
		until = 0.
		return
	if action == "skill":
		prepare_skill()
		return
	if action == "next":
		command("end")
		return
	var i = hud.card_at(pos)
	if i >= 0:
		if handheld and i == chosen:
			clear_focus()
			return
		pick_card(i)
		pressed = chosen
		down = pos
		tone(0)
		return
	var z = cell(pos)
	if casting != "":
		if z in aim:
			command("skill", -1, z)
		else:
			clear_focus()
	elif chosen >= 0:
		if z in aim:
			play_card(z)
		else:
			clear_focus()
			tell("已取消出牌")
	elif z in g.steps:
		command("step", bonus_origin(z), z)
	elif z in marks:
		command("hit", focused, z, enhanced)
	elif z in focus_path:
		command("walk", focused, z)
	else:
		select_unit(z)
		tone(0)


# Game state settles once in Battle. Visual cues consume the ordered events.
var films = []
var debris = []
var cues = []
var held = {}
var trace = []
var shot_speed = 1.


func clock_reset():
	for f in films:
		if f.kind == "shot" and is_instance_valid(f.body):
			f.body.queue_free()
	films.clear()
	cues.clear()
	debris.clear()
	held.clear()
	trace.clear()


func enqueue(kind, obj, delay, duration, opts = {}):
	var f = {"kind": kind, "body": obj, "at": tick + delay, "len": duration}
	f.merge(opts)
	films.append(f)
	return f


func prepare_strike(e, unit, rate):
	var b = bodies.get(e.id)
	var k = unit.k
	var w = unit.w
	var siege = k == 32
	var ranged = e.r > 1 and w not in [17, 39]
	var flight = 0.0
	var aim_time = .135
	if ranged:
		aim_time = .195 if siege else .114
		flight = clampf(point(e.a).distance_to(point(e.z)) * .056, .128, .29) + (.124 if siege else .0)
	var landing = aim_time + flight
	var dir = point(e.a).direction_to(point(e.z))
	enqueue(
		"swing",
		b,
		0.,
		(aim_time + .183) * rate,
		{"dir": dir, "weapon": w, "k": k, "ranged": ranged, "release": aim_time * rate}
	)
	if ranged:
		var kind = 2 if siege else (1 if k in [8, 28, 80, 82, 87] or w == 40 else 0)
		var bolt = model.projectile(kind)
		world.add_child(bolt)
		bolt.visible = false
		var start_pt = (
			point(e.a) + Vector3.UP * (1.13 if siege else (.93 if k in DB.BUILDINGS else .62)) + dir * .29
		)
		if siege and is_instance_valid(b):
			var launcher = b.get_child(0).get_child(0)
			var hub = Vector3(0, .62, 0)
			start_pt = launcher.to_global(hub + (Vector3(-.46, 1.12, 0) - hub).rotated(Vector3.BACK, -1.36))
			enqueue("reload", launcher, landing * rate, .126 * rate)
		var end_pt = point(e.z) + Vector3.UP * .46
		enqueue(
			"shot",
			bolt,
			aim_time * rate,
			flight * rate,
			{"start": start_pt, "end": end_pt, "arc": .91 if siege else .126, "type": kind, "z": e.z}
		)
	wait = maxf(wait, (landing + .204) * rate)
	return landing * rate


func queue_cue(e, when):
	cues.append({"event": e, "time": tick + when})


func cue(e):
	var z = e.z
	var p = point(z)
	trace.append([e.t, z, e.get("dmg", 0), tick])
	if trace.size() > 96:
		trace.pop_front()
	if e.t == "break":
		held.erase(e.id)
		burst(p + Vector3.UP * .6, "ffcd68", 10)
		if g.units.has(z) and g.units[z].id == e.id:
			sync()
		return
	if e.t == "impact":
		impact_time = tick
		ground_fx.set_shader_parameter("impact", Vector2(p.x, p.z - .19))
		burst(p + Vector3.UP * .44, e.get("tint", "ffd47c"), 8)
		return
	if e.t == "trigger":
		burst(p, e.tint, 11)
		return
	hud.life_change(e, 0.)
	var healing = e.t == "heal"
	var cl = "86ffae" if healing else "ff8566"
	floats.append({"z": z, "time": tick, "text": ("+" if healing else "−") + str(e.dmg), "color": Color(cl)})
	if healing:
		burst(p + Vector3.UP * .35, cl, 6)
		return
	var building = e.unit.k in DB.BUILDINGS
	var target = bodies.get(e.id)
	if target == null:
		return
	if e.dead:
		retired.append(target)
		bodies.erase(e.id)
	enqueue(
		"wound", target, 0., (.291 if e.dead else .166) * shot_speed, {"dead": e.dead, "building": building}
	)
	if e.dead or building:
		burst(p + Vector3.UP * .32, "dfa868" if building else "ffad6e", 14 if e.dead else 5)


func burst(pt, color, n):
	if not animals:
		return
	for i in n:
		var angle = i * 2.39996
		var delta = Vector3(cos(angle) * (.28 + .12 * (i % 4)), .77 + .29 * (i % 3), sin(angle) * .419)
		debris.append([pt, delta, tick, shot_speed, Color(color) if i % 3 else Color("fff1c7")])


func play_events(t, attacker, rate):
	var keep = -1
	var hit_at = 0.
	shot_speed = rate
	if t == "hit" and not attacker.is_empty():
		keep = attacker.id
		if attacker.w >= 0:
			held[keep] = attacker
	sync(keep)
	for e in g.events:
		match e.t:
			"swing":
				tone(3)
				hit_at = prepare_strike(e, attacker, rate)
				queue_cue({"t": "impact", "z": e.z}, hit_at)
				if e.id in held:
					if attacker.dur == 1:
						queue_cue({"t": "break", "z": e.a, "id": e.id}, hit_at + .066 * rate)
					else:
						held.erase(e.id)
			"walk":
				tone(0)
				var dest = e.path.back()
				var start_at = hit_at + .078 * rate if hit_at > 0 else 0.
				var mover = bodies.get(e.id)
				if mover == null:
					continue
				var fly = mover.get_meta("card") in Game.FLY
				var length = (.186 if t != "walk" else (.116 if fly else .142)) * rate * e.path.size()
				enqueue(
					"move",
					mover,
					start_at,
					length,
					{"path": e.path, "flight": fly, "source": mover.position, "forced": t != "walk"}
				)
				hit_at = start_at + length
				if dest in mechanisms and dest not in g.traps:
					var obj = mechanisms[dest]
					mechanisms.erase(dest)
					retired.append(obj)
					enqueue(
						"trigger", obj, hit_at, .274 * rate, {"trap": obj.get_meta("k"), "base": obj.scale}
					)
					hit_at += .081 * rate
					queue_cue(
						{
							"t": "trigger",
							"z": dest,
							"tint": "ffcc72" if obj.get_meta("k") == 13 else "83ff45"
						},
						hit_at
					)
				wait = maxf(wait, hit_at + .012 * rate)
			"card":
				tone(2)
				var obj = bodies.get(e.get("id", g.units[e.z].id if g.units.has(e.z) else -1))
				if obj:
					enqueue("deploy", obj, 0., .267 * rate, {"building": e.k in DB.BUILDINGS})
				wait = maxf(wait, .285 * rate)
				queue_cue({"t": "impact", "z": e.z}, .109 * rate)
				floats.append({"z": e.z, "time": tick, "text": g.C[e.k].n, "color": Color("ffea91")})
			"skill", "effect":
				var k = e.get("k", -1)
				tone(3 if k in [15, 16, 24] else 2)
				var source = bodies.get(g.heroes[g.side].id)
				if source:
					enqueue("cast", source, 0., .236 * rate)
				if k == 79 or e.t == "skill":
					hit_at = .119 * rate
				queue_cue(
					{"t": "impact", "z": e.z, "tint": "7ee4ff" if k in [77, 79, 16] else "ffcf82"}, hit_at
				)
				if e.t == "skill":
					tell(g.last, 1.5)
				if k in [13, 14, 22, 23]:
					floats.append({"z": e.z, "time": tick, "text": g.C[k].n, "color": GOLD_FX, "label": true})
				wait = maxf(wait, hit_at + .24 * rate)
			"hit", "heal":
				queue_cue(e, hit_at)
				wait = maxf(wait, hit_at + (.31 if e.get("dead", false) else .183) * rate)
	advance_visuals()


const GOLD_FX = Color("ffcc5f")


func advance_visuals():
	while cues.size() > 0:
		var first = -1
		for j in cues.size():
			if cues[j].time <= tick + .00001 and (first < 0 or cues[j].time < cues[first].time):
				first = j
		if first < 0:
			break
		var task = cues.pop_at(first)
		cue(task.event)
	for i in range(films.size() - 1, -1, -1):
		var f = films[i]
		if tick < f.at:
			continue
		var o = f.body
		if not is_instance_valid(o) or o.is_queued_for_deletion():
			films.remove_at(i)
			continue
		var u = clampf((tick - f.at) / f.len, 0., 1.)
		var wave = sin(u * PI)
		match f.kind:
			"swing":
				var mesh = o.get_child(0).get_child(0)
				var t = (tick - f.at) / f.release
				var recoil = sin(minf(1., t) * PI)
				var arc = (
					smoothstep(.34, 1., t) * (1. - smoothstep(1., 1.0 + .178 * shot_speed / f.release, t))
				)
				if u >= 1.:
					arc = 0.
				var dir = f.dir
				var pivot = o.get_child(0)
				if f.k == 32:
					model.turn(mesh, "arm", Vector3.BACK, -1.36 * arc + .12 * recoil)
					# Follow the throwing arm until release. Reload only once the missile has landed.
					model.turn(
						mesh,
						"stone",
						Vector3.BACK,
						-1.36 * arc + .12 * recoil,
						Vector3.ONE * (.001 if t >= 1.0 else 1.)
					)
				elif f.k in DB.BUILDINGS:
					pivot.rotation.y = atan2(-dir.z, dir.x * (1 if dir.x >= 0 else -1)) * wave
					pivot.position = -dir * .092 * arc
				else:
					var angle = .57 * recoil - .993 * arc
					if f.weapon == 18:
						angle = .48 * recoil - 1.49 * arc
					if f.weapon in [17, 39]:
						angle = -.89 * arc
					if f.weapon in [19, 34, 3, 37]:
						angle = .93 * recoil - 1.16 * arc
					if f.ranged:
						angle = .32 * recoil - .197 * arc
					if f.weapon == 40 or f.k in [8, 87]:
						angle = .53 * wave
					if f.weapon in [2, 38]:
						angle = .72 * sin(u * TAU)
					model.turn(mesh, "grip", Vector3.BACK, angle)
					pivot.position = (
						dir * ((.28 if not f.ranged else .073) * arc - .075 * recoil)
						+ Vector3.UP * .052 * wave
					)
					pivot.rotation.z = dir.x * (.117 * recoil - .157 * arc)
			"reload":
				model.turn(o, "stone", Vector3.BACK, 0., Vector3.ONE * maxf(.001, u))
			"shot":
				o.visible = true
				o.position = f.start.lerp(f.end, u) + Vector3.UP * 4. * f.arc * u * (1. - u)
				if f.type == 2:
					o.rotation.z = u * TAU
				else:
					# The parabolic tangent remains defined even at the impact point.
					var tangent = f.end - f.start + Vector3.UP * 4. * f.arc * (1. - 2. * u)
					if tangent.length_squared() > .0001:
						o.look_at(
							o.position + tangent,
							Vector3.RIGHT if absf(tangent.normalized().y) > .999 else Vector3.UP
						)
				if u >= 1.:
					o.queue_free()
			"move":
				var step = u * f.path.size()
				var idx = mini(floori(step), f.path.size() - 1)
				var t = step - idx
				var a = f.source if idx == 0 else point(f.path[idx - 1])
				var b = point(f.path[idx])
				o.position = (
					a.lerp(b, t)
					+ Vector3.UP * (.24 * wave if f.flight else (.056 if f.forced else .103) * sin(t * PI))
				)
				o.rotation.z = sin(t * TAU) * (.17 if f.forced else .079)
				if o.get_meta("card") == 6:
					o.rotation.z = -.246 * wave
				if f.path.size() > 1:
					o.rotation.x = .071 * sin(step * PI)
			"trigger":
				var amt = smoothstep(.0, .38, u)
				for side in [-1, 1]:
					if f.trap == 13:
						model.turn(o, "jaw" + str(side), Vector3.RIGHT, -1.27 * side * amt)
					else:
						model.turn(
							o, "jaw" + str(side), Vector3.UP, 1.7 * amt, Vector3(1., 1. + amt * 4., 1.)
						)
				o.scale = f.base * maxf(.001, 1. - smoothstep(.6, 1., u))
				if u >= 1.:
					retired.erase(o)
					o.queue_free()
			"deploy":
				var rise = .01 + smoothstep(0., .82, u) * .99
				o.scale = Vector3(1., rise, 1.) if f.building else Vector3.ONE * (rise + .158 * wave)
				o.rotation.y = .21 * wave
			"wound":
				o.rotation.z = wave * (.062 if f.building else .21)
				if f.dead:
					o.scale = Vector3(1., 1., 1.).lerp(
						Vector3(.91, .01, .91) if f.building else Vector3(.16, .16, .16), u * u
					)
					if not f.building:
						o.rotation.x = u * 1.38
					if u >= 1.:
						retired.erase(o)
						o.queue_free()
				else:
					o.scale = Vector3(1. + wave * .097, 1. - wave * .151, 1. + wave * .097)
			"cast":
				o.rotation.y = .282 * wave
				o.get_child(0).position.y = wave * .16
		if u >= 1.:
			films.remove_at(i)
	while not debris.is_empty() and tick - debris[0][2] > .58:
		debris.pop_front()
