extends Node
const Gait = preload("res://src/world/locomotion.gd")
const Structures = preload("res://src/world/structures.gd")
const Devices = preload("res://src/world/board_devices.gd")
const WeaponBreak = preload("res://src/world/weapon_break.gd")
const Motion = preload("res://src/world/weapon_motion.gd")
const CommandRange = preload("res://src/ui/command_range.gd")
const Game = preload("res://src/core/battle.gd")
const Model = preload("res://src/world/models.gd")
const HUD = preload("res://src/ui/lobby.gd")
const SoundEffects = preload("res://src/app/sound.gd")
const DB = preload("res://data/cards.gd")
const KEYBOARD_SWITCH_MS = 500
var g = Game.new()
var model = Model.new()
var hud = HUD.new()
var impact = preload("res://src/ui/impact.gd").new()
var feedback = preload("res://src/ui/battle_fx.gd").new()
var sound = SoundEffects.new()
var touch = preload("res://src/app/touch_pointer.gd").new()
var keyboard_owner: LineEdit
var keyboard_switch_until := 0
var handheld = (
	OS.has_feature("android") or OS.has_feature("handheld") or OS.get_environment("FOURFOLD_TACTICS_TOUCH_TEST") == "1"
)
var world = Node3D.new()
var cam = Camera3D.new()
var bodies = {}
var focused = -1
var chosen = -1
var casting = ""
var enhanced = false
var special_shots = {}
var choice_target = -1
var card_picks = []
var choice_payments = []
var choice_plus = false
var anchor = -1
var focus_path = {}
var marks = []
var approaches = {}
var queued_hit = {}
var aim = []
var screen = "menu"
var wait = 0.0
var deck = 4
var opponent = -1
var confirm = false
var confirm_from_pause = false
var ending_puzzle = false
var battle_options_open = false
var battle_settings = false:
	set(value):
		battle_settings = value
		if not value:
			battle_options_open = false
var haste = false
var floats = []
var tick = 0.0
var landed = -10.0
var quiet = false
var board_c = []
var tile = Vector2(94, 72)
var dragging = false
var drag_position = Vector2.ZERO
var status_fx = preload("res://src/ui/status_fx.gd").new()
const SpellFX = preload("res://src/ui/spell_fx.gd")
var deployment = preload("res://src/ui/deployment.gd").new()
const Campaign = preload("res://data/campaign.gd")
var guide = preload("res://src/ui/first_battle.gd").new()
const Tryout = preload("res://src/app/hero_tryout.gd")
var tryout = null
var journey = preload("res://src/app/journey.gd").new()
var story_view = preload("res://src/ui/story_view.gd").new()
var intro = preload("res://src/ui/duel_intro.gd").new()
var page_fade = preload("res://src/ui/page_fade.gd").new()
var opening_hand = preload("res://src/ui/opening_hand.gd").new()
var down = Vector2.ZERO
var pressed = -1
var history = preload("res://src/ui/battle_log.gd").new()
var n_ai = 0
var pending_ai = []
var thinking = null
var ai_failures = 0
signal executed(cmd)
var ai_stage = 0
var queued_step = []
var bonus_actor = -1
var revealed_card = -1
const AI_REVEAL = 1.6
const AI_AIM = .5
var ai_speed = 1.


func reveal_time():
	return AI_REVEAL * ai_speed


func aim_time():
	return AI_AIM * ai_speed


var ground_fx = ShaderMaterial.new()
var mark_pixels = Image.create(9, 9, false, Image.FORMAT_RGBA8)
var mark_tex = ImageTexture.create_from_image(mark_pixels)
var target_pixels = Image.create(9, 9, false, Image.FORMAT_RGBA8)
var target_tex = ImageTexture.create_from_image(target_pixels)
# One empty texel around the board lets the perimeter close at all four edges.
var walk_pixels = Image.create(11, 11, false, Image.FORMAT_R8)
var walk_tex = ImageTexture.create_from_image(walk_pixels)
var frost_pixels = Image.create(9, 9, false, Image.FORMAT_R8)
var frost_tex = ImageTexture.create_from_image(frost_pixels)
var frost_key = -1
var mark_key = []
var impact_time = -5.0
var change_time = 0.0
var grid_level = 1
var layout = 1
var profile = preload("res://src/app/profile.gd").new()
# The motion preference suppresses ambient movement without losing the
# player's weather option, including across a save while it is enabled.
var environment_enabled = true
var animals:
	get:
		return environment_enabled and not profile.reduced_motion
	set(value):
		environment_enabled = value
var previous = -1
var strategy = 0
var normal_layout = 1
var stage = 0
var scenery = 0
var star_bits = 0
var cycle = []
var sun
var poster = preload("res://src/ui/living_poster.gd").new()
const TEXTURES = [
	preload("res://assets/terrace.png"),
	preload("res://assets/snow.png"),
	preload("res://assets/dune.png"),
	preload("res://assets/night.png")
]


func next_terrain():
	if Campaign.fixed(strategy):
		return Campaign.chapters(strategy)[stage].realm
	if strategy == Campaign.TUTORIAL:
		return Game.FOREST
	if cycle.is_empty():
		cycle = range(Game.THEMES.size())
		cycle.shuffle()
		if cycle.back() == previous:
			cycle.reverse()
	return cycle.pop_back()


func save_options():
	profile.full = get_window().mode == Window.MODE_FULLSCREEN
	return profile.save(self)


func set_volume():
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, profile.volume / 100.0)))
	AudioServer.set_bus_mute(0, quiet or profile.volume == 0)
	sound.configure()


func fullscreen():
	if handheld:
		return
	var win = get_window()
	win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	save_options()


# A championship result can outlive the 3D board when a trial is played
# from it. Returning shows the saved result without replaying a battle.
var result_only = false


func result_back():
	if g.winner<0 or wait>0 or screen!="battle": return
	if animals and tick-impact.final_at < impact.FALL+impact.FREEZE+impact.RESULT_DELAY+.55: return
	if tryout!=null and tryout.detail>=0:
		tryout.detail=-1
	elif journey.review>=0:
		journey.review=-1
	elif journey.save_failed or not journey.settled:
		return
	elif tryout!=null:
		tryout.return_to_source(self)
	else:
		journey.select_again(self)
	hud.buttons.clear()


func lobby():
	result_only = false
	hud.from_review = false
	tryout = null
	story_view.return_to_goal = false
	guide.reset()
	ending_puzzle = false
	hud.mobile_panels(false)
	clear_objects()
	if strategy != Campaign.DUEL:
		layout = normal_layout
	strategy = 0
	screen = "menu"
	sound.music("hall")
	world.hide()
	confirm = false
	confirm_from_pause = false
	battle_settings = false
	clear_focus()
	hud.go("home")


var spacing = Vector2.ONE
var obstacles
var rim
var relief
var cached_relief = {}
var contact = PlaneMesh.new()
var contact_mat = ShaderMaterial.new()
var sun_shadow
const Diorama = preload("res://src/world/diorama.gd")
var book = false
var group = 0
var entry = 0
var page = 0


func set_layout():
	var sz = Game.SIZES[layout]
	spacing = Vector2.ONE * (9.0 / sz.x)
	ground_fx.set_shader_parameter("step_size", spacing)
	ground_fx.set_shader_parameter("bounds", Vector2(sz) * spacing * .5)
	ground_fx.set_shader_parameter("biome", scenery)
	ground_fx.set_shader_parameter("chapter",stage+1 if strategy==Campaign.STORY else 0)
	var rock_map = Image.create(9, 9, false, Image.FORMAT_RGBA8)
	var stones = Game.FIELDS[scenery][layout]
	for z in stones:
		rock_map.set_pixel(z % 9, int(z / 9), Color.WHITE)
	ground_fx.set_shader_parameter("rocks", ImageTexture.create_from_image(rock_map))
	if is_instance_valid(obstacles):
		obstacles.queue_free()
	obstacles = model.ground(stones, spacing, scenery)
	world.add_child(obstacles)
	sun.light_color = Color(["fff0cd", "d0eeff", "ffb489", "d9c5ff", "fff2ce", "ffca8a", "ffddaa", "ffe0e9"][scenery])
	var key = Diorama.SUN_AXES[scenery]
	if obstacles.material_override:
		obstacles.material_override.set_shader_parameter("sun_axis", key)
		if scenery in [1, 6]:
			obstacles.material_override.set_shader_parameter("heraldry", Diorama.HERALDRY)
			obstacles.material_override.set_shader_parameter("home_race", Diorama.HOME_RACE[scenery])
	sun.basis = Basis.looking_at(-key, Vector3.UP)
	contact_mat.set_shader_parameter("shade", Color(["251d18", "202544", "49241a", "100c26", "2c3340", "301e19", "381815", "361f42"][scenery]))
	position_view()
	var extent = Vector2(sz) * spacing * .5
	var map_key = Vector2i(scenery, layout)
	if not cached_relief.has(map_key):
		cached_relief[map_key] = preload("res://src/world/terrain.gd").make(scenery, extent, spacing)
	relief.mesh = cached_relief[map_key]
	if is_instance_valid(rim):
		rim.queue_free()
	rim = Diorama.new()
	world.add_child(rim)
	rim.build(model, scenery, extent, ground_fx)
	rim.gate.attune(star_bits)
	if obstacles.material_override:
		obstacles.material_override.set_shader_parameter("sky_depth", ground_fx.get_shader_parameter("grove_depth"))
	if sun_shadow:
		sun_shadow.set_sun(key, ground_fx)
		sun_shadow.watch(obstacles, [obstacles])


var faction_light = 1.0
var scenic = false
var panorama = 0.
var view_target = Vector3(0, 0, 2.07)
var prepared_combat = false
var zoom = 1.
var zoom_goal = 1.
var zoom_center = Vector3.ZERO
var zoom_focus = Vector3.ZERO
var orbit = Vector2.ZERO
var current_pan = Vector2.ZERO
var dragging_view = false
var pan_offset = Vector3.ZERO
var pan_down = Vector2.ZERO
var pan_anchor = Vector3.ZERO
var pan_started = false


func decorate():
	ground_fx.shader = preload("res://shaders/clearing.gdshader")
	ground_fx.set_shader_parameter("mask", mark_tex)
	ground_fx.set_shader_parameter("targets", target_tex)
	ground_fx.set_shader_parameter("walk_mask", walk_tex)
	ground_fx.set_shader_parameter("frost_mask", frost_tex)
	relief = MeshInstance3D.new()
	relief.material_override = ground_fx
	relief.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(relief)
	contact_mat.shader = preload("res://shaders/contact.gdshader")
	contact.material = contact_mat
	contact.size = Vector2(1.09, .82)
	if DisplayServer.get_name() != "headless":
		sun_shadow = preload("res://src/world/sun_shadow.gd").new()
		sun_shadow.setup(self)


func wheel_zoom(event):
	var sign0 = 1. if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.
	var amount = event.factor if event.factor > 0. else 1.
	var goal = clampf(zoom_goal + sign0 * amount * .12, .76, 1.84)
	if is_equal_approx(goal, zoom_goal):
		return
	if goal <= 1.:
		zoom_focus = Vector3.ZERO
	elif goal > zoom_goal:
		# Keep the hovered area near the cursor while narrowing the field of view.
		var ray = cam.project_ray_normal(event.position)
		var ground = cam.position - ray * cam.position.y / ray.y
		var anchor = ground - view_target - pan_offset
		anchor.x = clampf(anchor.x, -4.5, 4.5)
		anchor.z = clampf(anchor.z, -7., 1.85)
		zoom_focus = zoom_focus.lerp(anchor, 1. - maxf(zoom_goal, 1.) / goal)
	else:
		zoom_focus *= (1. - 1. / goal) / (1. - 1. / zoom_goal)
	if goal < zoom_goal:
		pan_offset *= goal / zoom_goal
	zoom_goal = goal


func position_view():
	var tilt_zoom = maxf(0., abs(current_pan.x) - .004) * .74 + maxf(0., abs(current_pan.y) - .003) * 1.96
	# Leave the outer ranks between the objective and the action controls.
	var fit = [.76,.87,.97][layout] if screen=="battle" else 1.
	cam.fov = rad_to_deg(2.0 * atan(450.0 / ((5510. if layout==2 else 5180.) * fit * (1. + tilt_zoom) * zoom)))
	# Steeper angles clear the near scenery on the largest board and
	# keep flag progress above the next unit on the narrow board.
	var pitch = deg_to_rad(35. if screen=="battle" and layout==1 else 40.) + current_pan.y
	var center = view_target + zoom_center + pan_offset
	var yaw = current_pan.x
	var sweep = smoothstep(0., 1., panorama)
	if intro.active and intro.age < 0.:
		sweep = 1. - smoothstep(-intro.SWEEP + .34, 0., intro.age)
	if sweep > 0.:
		pitch = lerpf(pitch, deg_to_rad(22.) + current_pan.y, sweep)
		yaw -= .12 * sweep
		center = center.lerp(Vector3(0., 1.42, -1.48), sweep)
		cam.fov = lerpf(cam.fov, 14.2, sweep)
	if impact.final_at >= 0.:
		var age = tick - impact.final_at
		var push = smoothstep(0., .7, age)
		var loser = g.fallen_hero()
		var framing = impact.focus
		var fov = 4.36
		if loser.race in [0, 1, 4]:
			# Read the knees and the release of the weapon, then follow the chest down.
			var descent = smoothstep(.78, 3.1, age)
			pitch = lerpf(pitch, deg_to_rad(29. + 5. * descent), push)
			framing.y -= .16 * descent
			fov = 4.18 - .37 * descent
		elif loser.race == 5:
			# Allow space for the fox to accelerate out of frame.
			var run = smoothstep(1.87, 3.73, age)
			framing += Vector3(-.76 if loser.s == 0 else .76, 0., -.32) * run
			fov += run * .95
		center = center.lerp(framing, push)
		cam.fov = lerpf(cam.fov, fov, push)
	var offset = Vector3(0, 58 * sin(pitch), 58 * cos(pitch))
	cam.position = center + offset.rotated(Vector3.UP, yaw)
	cam.look_at(center)
	var shake = impact.offset(tick,0 if profile.reduced_motion else profile.shake)
	if shake != Vector2.ZERO:
		var units_per_pixel = offset.length() * tan(deg_to_rad(cam.fov * .5)) / 450.
		cam.translate_object_local(Vector3(shake.x, shake.y, 0) * units_per_pixel)
	for z in 81:
		board_c[z] = cam.unproject_position(Vector3((z % 9 - 4) * spacing.x, 0, (int(z / 9) - 4) * spacing.y))
	tile = Vector2(board_c[41].x - board_c[40].x, board_c[49].y - board_c[40].y)


func update_walk_mask(available):
	var cells = CommandRange.selection(self) if available else {}
	ground_fx.set_shader_parameter("show_walk",not cells.is_empty())
	walk_pixels.fill(Color.BLACK)
	for z in cells:
		walk_pixels.set_pixel(z%9+1,int(z/9)+1,Color.WHITE)
	if cells:walk_tex.update(walk_pixels)


func update_ground(delta):
	rim.animate(tick, animals)
	rim.props.update(self)
	rim.covenant.update(self)
	var frozen = hash(g.ice)
	if frost_key != frozen:
		frost_key = frozen
		frost_pixels.fill(Color.BLACK)
		for z in g.ice:
			frost_pixels.set_pixel(z % 9, int(z / 9), Color(1. if g.ice[z].s == 0 else .5, 0, 0))
		frost_tex.update(frost_pixels)
	var active = not intro.active and not opening_hand.active and not scenic and g.side == 0 and wait <= 0 and g.winner < 0
	var available = active and can_inspect() and not touch.pinching
	var hints = hud.turn_hints
	if available:
		hints.update(g)
	var end_source = hud.belt.answers.end_source()
	var borders = hints.actors if available and end_source<0 and chosen<0 and casting.is_empty() and g.steps.is_empty() else []
	if guide.course != null:
		borders = borders.filter(func(z): return z == guide.course.actor())
	var state = [active,available,end_source,focused,chosen,casting,anchor,hash(card_picks),bonus_actor,
		hash(aim),g.serial,g.side,g.players[0].round,hash(borders),hash(g.steps)]
	if state != mark_key:
		mark_key = state
		update_walk_mask(available)
		mark_pixels.fill(Color.TRANSPARENT)
		if active and end_source<0:
			for z in focus_path:
				mark_pixels.set_pixel(z % 9, int(z / 9), Color("16baf966"))
			for z in aim:
				mark_pixels.set_pixel(z % 9, int(z / 9), Color("ffb12287"))
			for z in marks:
				mark_pixels.set_pixel(z % 9, int(z / 9), Color("ff302d8c"))
			if focused >= 0:
				mark_pixels.set_pixel(focused % 9, int(focused / 9), Color("ffda3088"))
			# Alpha 1 reserves a border-only tile in the ground shader. The
			# model occludes its far edge, even when zoomed out or rotated.
			for z in borders:
				mark_pixels.set_pixel(z%9,int(z/9),Color("ffda30ff" if z==focused else "46ff97ff"))
		mark_tex.update(mark_pixels)
		ground_fx.set_shader_parameter("focus", 1.0 if active and (chosen >= 0 or focused >= 0) else 0.0)
	faction_light = move_toward(faction_light, 1.0 - g.side, delta * 2.5)
	ground_fx.set_shader_parameter("wind", tick if animals else 0.0)
	ground_fx.set_shader_parameter("animated", animals)
	ground_fx.set_shader_parameter("seal_glint", animals and profile.flash>0)
	ground_fx.set_shader_parameter("blue_turn", faction_light)
	ground_fx.set_shader_parameter("alert", exp(-2.2 * (tick - change_time)))
	ground_fx.set_shader_parameter("age", tick - impact_time)
	ground_fx.set_shader_parameter("grid_alpha", -1.0 if scenic else [0.05, 0.31, 0.63][grid_level])


var closing = false


func finish(exit_code=0):
	if closing:
		return
	closing = true
	sound.release_audio()
	if DisplayServer.get_name() != "headless":
		# The audio mixer runs on its own clock, even during fixed-FPS playback.
		# Let it retire the stopped streams before tearing down AudioServer.
		var drain_until = Time.get_ticks_msec() + 260
		while Time.get_ticks_msec() < drain_until:
			await get_tree().process_frame
	get_tree().quit(exit_code)


# Use the battle camera and its actual light/material variants on first load.
# The opaque centre tile covers these samples for their one render pass.
func prepare_combat():
	if prepared_combat or DisplayServer.get_name() == "headless":
		return
	prepared_combat = true
	for rack in ["weapons", "rack"]:
		Model.Sculpt.library(rack)
	var samples = Node3D.new()
	samples.position = point(40) + Vector3.DOWN * .65
	samples.scale = Vector3.ONE * .04
	samples.add_child(model.projectile(0))
	# Compile the transparent variant in the existing, occluded warm-up.
	# On the first real grass transition every joint will need it at once.
	var veiled = MeshInstance3D.new()
	veiled.mesh = Model.Sculpt.library("weapons")["w0.grip"]
	veiled.scale = Vector3.ONE * .004
	var sample_rig = Node3D.new()
	sample_rig.add_child(veiled)
	status_fx.set_veil(sample_rig,true)
	samples.add_child(sample_rig)
	samples.add_child(deployment.miniature(self, 15))
	world.add_child(samples)
	RenderingServer.frame_post_draw.connect(samples.queue_free, CONNECT_ONE_SHOT)


func _ready():
	get_tree().auto_accept_quit = false
	var bg = TextureRect.new()
	bg.texture = poster.ART
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(1600, 900)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back = CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(bg)
	bg.add_child(poster)
	add_child(world)
	world.add_child(cam)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = rad_to_deg(2.0 * atan(450.0 / 2710.0))
	board_c.resize(81)
	position_view()
	sun = preload("res://src/world/lighting.gd").setup(world, true)
	sun.light_energy = 1.04
	decorate()
	set_layout()
	var args = OS.get_cmdline_user_args()
	profile.volatile_mode = (
		args.has("--capture") or args.has("--autoplay") or args.has("--figures") or OS.get_environment("FOURFOLD_TACTICS_TEST") == "1"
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
	overlay.add_child(page_fade)
	hud.cinder = preload("res://src/ui/burning_card.gd").new()
	hud.cinder.m = self
	hud.add_child(hud.cinder)
	hud.size = Vector2(1600, 900)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.hide()
	if args.has("--figures"):
		get_tree().change_scene_to_file.call_deferred("res://src/ui/figure_review.tscn")
		return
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
		# A disposable arena preview starts mid-match. Keep the real first
		# battle and the player's saved tutorial preference untouched.
		if profile.volatile_mode:
			profile.guide_enabled = false
		opponent = 2
		var which = int(OS.get_environment("FOURFOLD_TACTICS_FIELD"))
		layout = clampi(int(OS.get_environment("FOURFOLD_TACTICS_GRID")), 0, 2) if OS.has_environment("FOURFOLD_TACTICS_GRID") else 1
		start(67, which)
		g.players[0].hand = [9, 15, 5, 17]
		g.turn = 5
		g.last = g.action_label()
		g.players[1].round = 2
		g.players[0].round = 3
		g.players[0].energy = 5
		g.players[0].cap = 5
		for item in [[4, 0, 30], [5, 0, 48], [9, 0, 55], [6, 1, 32], [5, 1, 50], [10, 1, 61]]:
			if not g.free_cell(item[2]):
				continue
			var u = g.spawn(item[0], item[1], item[2])
			u.ap = DB.CARDS[u.k].ap
		sync()
		clear_focus()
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
	if not profile.volatile_mode and not profile.prologue_seen and screen == "menu" and hud.section == "home" and not book:
		story_view.show_panel(self,"opening")


func capture():
	await get_tree().create_timer(1.7).timeout
	await RenderingServer.frame_post_draw
	var path = OS.get_environment("FOURFOLD_TACTICS_SHOT")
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


func ground_at(pos):
	var v = cam.project_ray_normal(pos)
	return cam.global_position + v * (-cam.global_position.y / v.y)


func gesture_view(previous_center, center, ratio):
	var anchor = ground_at(previous_center)
	zoom = clampf(zoom * ratio, .76, 1.84)
	zoom_goal = zoom
	zoom_focus = Vector3.ZERO
	zoom_center = Vector3.ZERO
	position_view()
	pan_offset = bounded_pan(pan_offset + anchor - ground_at(center))
	position_view()


func bounded_pan(shift):
	var limit = Vector3(1.65, 0, 1.55) + Vector3(3.6, 0, 4.5) * maxf(zoom - 1., 0.)
	return (shift + zoom_center).clamp(-limit, limit) - zoom_center


func pan_motion(pos):
	if not pan_started and pan_down.distance_to(pos) < 6.:
		return
	pan_started = true
	var shift = pan_offset + pan_anchor - ground_at(pos)
	pan_offset = bounded_pan(shift)
	position_view()
	pan_anchor = ground_at(pos)


func cell(pos):
	var ground = ground_at(pos)
	var x = floori(ground.x / spacing.x + 4.5)
	var y = floori(ground.z / spacing.y + 4.5)
	return y * 9 + x if x >= 0 and x < 9 and y >= 0 and y < 9 and g.inside(y * 9 + x) else -1


# Use public board data for both inspection and commands. Only the lower
# edge of the cell above a model belongs to its silhouette. Keep the centre
# available for terrain, and allow the first rank to extend above the board.
func raised_unit_at(pos, z, board = null):
	if z >= 0 and pos.y < board_c[z].y + tile.y * .16:
		return -1
	if board == null:
		board = player_view()
	if z in board.units or z in board.traps:
		return -1
	for unit in board.units.values():
		var offset = pos - board_c[unit.z]
		var height = 1.02 if unit.k == 12 or unit.k in DB.BUILDINGS else .82
		if absf(offset.x) <= tile.x * .31 and offset.y < 0 and offset.y >= -tile.y * height:
			return unit.z
	return -1


func board_blocked(pos):
	return hud.over_panel(pos) or hud.card_at(pos) >= 0 or hud.button_at(pos) != ""


func action_cell(pos):
	if board_blocked(pos):
		return -1
	var z = cell(pos)
	if z in aim or z in g.steps:
		return z
	var targeting = chosen >= 0 or casting != ""
	var selecting = not targeting and g.steps.is_empty() and z not in focus_path
	if not targeting and not selecting and marks.is_empty():
		return z
	var target = raised_unit_at(pos,z)
	if target < 0:
		return z
	if targeting:
		return target if target in aim else z
	return target if selecting or target in marks else z


func drop_cell(pos):
	return -1 if board_blocked(pos) else cell(pos)


func begin_run():
	journey.begin(self)


func start(number = 0, theme_id = -1, opening = false, starter = -1, course = null):
	if strategy==Campaign.FESTIVAL and profile.saga.run.get("phase")!="battle": return
	if screen == "menu" or strategy == Campaign.DUEL:
		normal_layout = layout
	var loadout = journey.loadout(self,number,theme_id)
	if not loadout.has("cup") and not DB.compatible(loadout.counts,loadout.race):
		hud.tip("牌组含其他职业的牌，请更换英雄或编辑牌组")
		return
	mark_key = []
	result_only = false
	hud.release_studio()
	guide.reset(strategy == Campaign.TUTORIAL,course)
	ending_puzzle = false
	clear_objects()
	clear_focus()
	for body in bodies.values():
		body.queue_free()
	bodies.clear()
	floats.clear()
	hud.vitals.clear()
	hud.armour_hits.clear()
	hud.prior_units.clear()
	hud.gear.reset()
	status_fx.occluders.clear()
	status_fx.watched_id = -1
	status_fx.last_corners.clear()
	status_fx.settle_at=0.
	hud.hand_cards.clear()
	hud.bursts.clear()
	world.show()
	screen = "battle"
	# A second finger press can arrive before the first draw of the battlefield.
	# Deck and mode buttons must never intercept a long press on the hero.
	hud.buttons.clear()
	hud.dismiss_preview()
	touch.reset()
	landed = tick
	change_time = tick
	wait = 0
	n_ai = 0
	confirm = false
	battle_settings = false
	hud.controls_open = false
	layout = loadout.size
	scenery = loadout.realm
	if course == null: previous = scenery
	if not profile.volatile_mode:
		save_options()
	orbit = Vector2.ZERO
	current_pan = Vector2.ZERO
	zoom = 1.
	zoom_goal = 1.
	zoom_center = Vector3.ZERO
	zoom_focus = Vector3.ZERO
	pan_offset = Vector3.ZERO
	feedback.empty_turn = -1
	feedback.announced = false
	impact_time = -5.
	scenic = false
	panorama = 0.
	dragging_view = false
	history.clear()
	hud.goal_stage = null
	hud.goal_since = -1.
	last_chime = -10.
	set_layout()
	if not g.reset(
		loadout.get("deck",deck),
		loadout.foe,
		number if number != 0 or loadout.has("cup") else randi(),
		layout,
		scenery,
		loadout.counts,
		strategy == Campaign.FLAGS,
		[loadout.race, loadout.rival],
		[profile.outfits[loadout.race], 0],
		starter if opening and strategy != Campaign.PUZZLE else 0,
		opening, loadout.get("opposing",[]), loadout.get("cup",{})
	):
		lobby()
		hud.go("setup")
		hud.tip("牌组与英雄不匹配，请重新选择")
		return
	hud.mobile_panels(DisplayServer.get_name() != "headless")
	if not journey.install(self):
		lobby()
		hud.tip("无法还原本战，已保留大典记录")
		return
	# Replay and preview boards must never light the player's live icons.
	if not g.festival.is_empty():g.festival_triggered.connect(hud.belt.flash)
	sound.music("duel")
	rim.covenant.build(self)
	sync()
	prepare_combat()
	if opening and journey.modern(self) and not g.drafting:
		feedback.settle()
	elif opening:
		intro.begin(self)
		sound.fx("card")
	elif course!=null and not profile.reduced_motion:
		intro.begin(self,true)
	elif strategy in [Campaign.PUZZLE, Campaign.TUTORIAL]:
		feedback.settle()
		sound.turn_start()
	else:
		feedback.start_turn(self, 0)
	if opening or course!=null:
		intro.launch(self)


func enhancement():
	if chosen >= 0 and chosen < g.players[0].hand.size():
		var k = g.players[0].hand[chosen]
		if k in [59,60,64,121,122,194]:
			return "血契 %d" % g.card_life(chosen)
	if focused in g.units and g.units[focused].s == 0:
		return g.alt_name(g.units[focused])
	return ""


func bonus_origin(z):
	var info = g.steps[z]
	if bonus_actor >= 0 and info.size() > 2 and info[2] is Dictionary and bonus_actor in info[2]:
		return bonus_actor
	if info.size() > 2 and info[2] is Dictionary and info[2].has(focused):
		return focused
	return info[0]


func bonus_kind(z):
	var info = g.steps[z]
	var origin = bonus_origin(z)
	if info.size()>2 and info[2] is Dictionary and origin!=info[0]:
		return info[2].get(origin,info[1])
	return info[1]


func bonus_sources():
	var sources = []
	for info in g.steps.values():
		if info[0] >= 0 and info[0] not in sources:
			sources.append(info[0])
		if info.size() > 2 and info[2] is Dictionary:
			for source in info[2]:
				if source not in sources:
					sources.append(source)
	return sources


func bonus_targets():
	var sources = bonus_sources()
	if sources.size() <= 1:
		return g.steps.keys()
	if bonus_actor < 0:
		return []
	return g.steps.keys().filter(func(n):
		var info = g.steps[n]
		return info[0] == bonus_actor or (info.size() > 2 and info[2] is Dictionary and bonus_actor in info[2]))


func update_picks(k):
	mark_key = []
	if k in [71,75]:
		aim = g.blink_cells(g.units[anchor])
	elif k in [96,141] and not card_picks.is_empty():
		aim = g.shift_targets(k,anchor,card_picks[0])
	else:
		aim = g.options_for(k,anchor,card_picks)


func back_pick():
	if chosen < 0 or anchor < 0:
		return
	sound.fx("cancel",-3.)
	guide.dismiss()
	var k = g.players[0].hand[chosen]
	if not card_picks.is_empty():
		card_picks.pop_back()
		update_picks(k)
	else:
		deployment.clear()
		anchor = -1
		aim = g.card_targets(0,chosen)
		mark_key = []


func accept_picks():
	var k = g.players[0].hand[chosen]
	if k in [71,75]:
		return
	# Skipping an optional pair abandons the entire pair, including its cost.
	var picks = [] if k in [96,141,127] or k in g.Frontier.MULTI else card_picks.duplicate()
	if g.choices_valid(k,anchor,picks):
		command("card",chosen,anchor,enhanced and k!=194,picks)


func play_card(z, drop_position = null):
	if chosen < 0 or z not in aim or wait > 0:
		return
	guide.dismiss()
	var k = g.players[0].hand[chosen]
	if g.festival.has("v") and g.players[0].tags[chosen].has("summon"):
		command("card",chosen,z,false)
		return
	if g.festival.has("v") and g.V.can_pay_blood(g,k,g.players[0].tags[chosen]) and not g.V.ready(g,"oath"):enhanced=true
	if k==194 and anchor<0 and g.options_for(k,z,[]).is_empty():enhanced=false
	elif anchor<0 and k in [59,60,64,121,122,194] and not enhanced and g.heroes[0].hp > g.card_life(chosen):
		open_choice(z)
		return
	if anchor < 0:
		if (k < 89 and k not in [9,41,47,71,75]) or (k==194 and not enhanced):
			command("card",chosen,z,enhanced)
			return
		anchor = z
	elif k in [71,75]:
		command("card",chosen,anchor,enhanced,z)
		return
	elif k in [96,141] and not card_picks.is_empty():
		var source = card_picks[0]
		if z not in g.shift_targets(k,anchor,source):
			back_pick()
			return
		# Commit only after the destination is known. Let landing finish first.
		command("card",chosen,anchor,enhanced,[source],["step",source,z])
		if chosen < 0 and z in g.steps and g.steps[z][0] == source:
			queued_step = [source,z]
		return
	else:
		card_picks.append(z)
	update_picks(k)
	if aim.is_empty():
		command("card",chosen,anchor,enhanced,card_picks.duplicate())
	else:
		# The accepted pick is often invalid for the following stage.
		# Do not mark it as a new attempt until the pointer leaves it.
		guide.last_pointer = hud.press_pos if drop_position == null else drop_position
		deployment.pin(self,k,anchor,0)


func clear_focus():
	guide.dismiss()
	deployment.clear()
	hud.dismiss_preview()
	enhanced = false
	special_shots.clear()
	choice_target = -1
	card_picks = []
	choice_payments.clear()
	anchor = -1
	casting = ""
	chosen = -1
	focused = -1
	focus_path = {}
	approaches = {}
	marks = []
	aim = []
	pressed = -1
	dragging = false


func select_unit(z, manual = true):
	if manual:
		guide.first_hit = []
	guide.last_pointer = hud.press_pos
	clear_focus()
	if guide.course != null and z != guide.course.actor():
		if manual: guide.tell(self,"请点金色箭头标出的目标")
		return
	if z in g.units and not g.hidden_at(z,0):
		focused = z
		var u = g.units[z]
		if u.s == 0 and g.side == 0:
			focus_path = g.routes(u)
			refresh_attacks(u)
			if guide.course != null:
				guide.course.focus(self)


func refresh_attacks(u):
	marks = g.strikes(u)
	approaches = g.attack_approaches(u, focus_path, marks, enhanced)
	special_shots.clear()
	if not enhanced and g.alt_name(u) != "":
		# Normal and enhanced attacks can require different approach cells.
		var alternate = g.attack_approaches(u, focus_path, marks, true)
		for z in marks:
			alternate[z] = u.z
		for z in alternate:
			if u.k==178 and (g.units[z].k not in DB.ARMY or g.dist(alternate[z],z)!=1):continue
			if g.overload(u) or (g.units[z].k not in DB.BUILDINGS and g.push_pos(alternate[z],z)>=0):
				special_shots[z] = alternate[z]
	marks.append_array(approaches.keys())


func toggle_enhancement():
	if chosen >= 0 and not enhanced:
		var life = g.card_life(chosen)
		if g.heroes[0].hp <= life:
			sound.fx("refuse")
			guide.tell(self,"血契至少需要 %d 点生命，可照常出牌" % (life+1))
			return
	enhanced = not enhanced
	guide.dismiss()
	if focused in g.units:
		refresh_attacks(g.units[focused])


func prepare_skill():
	if guide.course != null and not guide.course.teaching("skill"): return
	if g.winner >= 0 or g.side != 0 or wait > 0:
		return
	var targets = g.skill_targets(0)
	if targets.is_empty():
		clear_focus()
		guide.tell(self,hud.turn_hints.skill_issue(g))
		sound.fx("refuse")
		return
	guide.dismiss()
	feedback.settle()
	clear_focus()
	guide.first_hit = []
	aim = targets
	if guide.course != null:
		aim = aim.filter(func(z): return guide.course.allows("skill",-1,z))
	casting = "skill"
	sound.fx("tap")


func crystal_selected():
	var hand = g.players[0].hand
	return chosen >= 0 and chosen < hand.size() and hand[chosen] == DB.CRYSTAL


func pick_card(i):
	if guide.course != null and not guide.course.teaching("card",i):
		guide.tell(self,"先跟着金色箭头完成这一步")
		return false
	if not g.steps.is_empty() or anchor >= 0 or i < 0 or i >= g.players[0].hand.size():
		return false
	var k = g.players[0].hand[i]
	var issue = hud.turn_hints.card_issue(g,k,i)
	if issue != "":
		# A rejected replacement cannot leave the previous card armed.
		clear_focus()
		guide.tell(self,issue)
		sound.fx("refuse")
		guide.last_pointer = hud.press_pos
		return false
	feedback.settle()
	guide.dismiss()
	clear_focus()
	guide.first_hit = []
	chosen = i
	sound.fx("lift")
	aim = g.card_targets(0,chosen)
	if guide.course != null:
		aim = aim.filter(func(z): return guide.course.allows("card",chosen,z))
	return true


func request_end():
	if wait > 0 or g.side != 0 or g.winner >= 0 or anchor >= 0 or not g.steps.is_empty() or dragging or pressed >= 0:
		return
	if strategy == Campaign.PUZZLE:
		ending_puzzle = true
		confirm = true
		hud.buttons.clear()
		touch.reset()
		return
	if hud.belt.answers.ask_end(self):
		clear_focus()
		return
	command("end")


var mechanisms = {}
var retired = []


func clear_objects():
	if g.festival_triggered.is_connected(hud.belt.flash):g.festival_triggered.disconnect(hud.belt.flash)
	hud.belt.clear()
	hud.mix_open = false
	touch.reset()
	sound.reset()
	thinking = null
	queued_step.clear()
	bonus_actor = -1
	ai_stage = 0
	pending_ai = []
	revealed_card = -1
	hud.indicator.clear()
	queued_hit = {}
	dragging_view = false
	intro.clear()
	story_view.panel = ""
	opening_hand.active = false
	deployment.clear()
	deployment.pulses.clear()
	for obj in mechanisms.values():
		obj.queue_free()
	mechanisms.clear()
	for obj in retired:
		if is_instance_valid(obj):
			obj.queue_free()
	retired.clear()
	clock_reset()


func board_scale():
	return [0.94, 1.13, 1.19][layout]


func sync(keep = -1):
	status_fx.badge_states.clear()
	if sun_shadow:
		sun_shadow.invalidate()
	hud.turn_hints.dirty = true
	hud.g = g.observed(0)
	for z in mechanisms.keys():
		var saved = mechanisms[z]
		if z not in g.traps or saved.get_meta("k")!=g.traps[z].k or saved.get_meta("side",-1)!=g.traps[z].s:
			saved.queue_free()
			mechanisms.erase(z)
	for z in g.traps:
		if z not in mechanisms:
			var t = g.traps[z]
			var mesh = model.trap(t.k, t.s)
			world.add_child(mesh)
			mesh.position = point(z) - Vector3(0, 0, .16)
			mesh.scale = Vector3.ONE * spacing.x * .92
			mesh.set_meta("k", t.k)
			mesh.set_meta("side", t.s)
			mechanisms[z] = mesh
	for u in g.units.values():
		if u.id == keep and bodies.has(keep):
			continue
		if u.id not in bodies or bodies[u.id].get_meta("weapon") != u.w:
			if u.id in bodies:
				bodies[u.id].queue_free()
			var root = Node3D.new()
			var pivot = Node3D.new()
			root.add_child(pivot)
			pivot.add_child(model.actor(u,true))
			pivot.scale = Vector3.ONE * board_scale()
			if u.k not in DB.BUILDINGS and Model.ExpansionArt.body(u.k) != 32:
				if pivot.get_child(0).get_meta("sculpt").hovering():
					pivot.rotation.x = -0.205
			var shadow = MeshInstance3D.new()
			shadow.mesh = contact
			shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var axis = Diorama.SUN_AXES[scenery]
			shadow.position = Vector3(-axis.x * .071, .005, -axis.z * .071 - .14)
			root.add_child(shadow)
			root.position = point(u.z)
			root.set_meta("card", u.k)
			if u.id in bodies:
				pivot.rotation.y = bodies[u.id].get_child(0).rotation.y
			root.set_meta("weapon", u.w)
			bodies[u.id] = root
			if g.hidden_at(u.z,0): root.hide()
			# Register the completed rig at its real tile and visibility.
			world.add_child(root)
			if sun_shadow:
				sun_shadow.watch(root, pivot.find_children("*", "GeometryInstance3D", true, false))


# Decide before the card or movement is applied, while a concealed landing
# may still be empty. Suppress the whole sequence including secondary pins.
func command_hidden(cmd):
	if cmd.is_empty() or g.grass.is_empty() or g.side!=1 or cmd[0]=="end":
		return false
	var target = cmd[2]
	var enters = cmd[0] in ["walk","step","return"]
	var extra_landing = false
	if cmd[0]=="card":
		var k = g.players[1].hand[cmd[1]]
		enters = k in DB.ARMY or k in [22,119]
		extra_landing = k in [71,75,117,119,158,160]
	elif cmd[0]=="skill":
		if g.concealed(g.heroes[1]): return true
		enters = g.heroes[1].race==5
	else:
		if g.hidden_at(cmd[1],0): return true
		if cmd[0]=="return" and cmd[1] in g.units:
			target = g.units[cmd[1]].shadow
	if g.hidden_at(target,0) or (enters and g.unscouted(target,0)):
		return true
	if cmd.size()>4:
		for z in g.selected_cells(cmd[4]):
			if g.hidden_at(z,0) or (extra_landing and g.unscouted(z,0)):
				return true
	return false


# During travel, draw from the last occupied squares. A hidden route never
# provides a destination to the renderer before a scout has landed.
func player_view():
	if g.winner >= 0 or (g.grass.is_empty() and g.realm.cells.is_empty()):
		return g
	var board = g
	for i in range(cues.size()-1,-1,-1):
		var ev = cues[i].event
		if not ev.has("move"):
			continue
		if board==g:
			board = g.preview_copy()
		var u = board.units.get(ev.z)
		if u and u.id==ev.move.id:
			board.units.erase(ev.z)
			u.z = ev.move.origin
			board.units[u.z] = u
	return board.observed(0)


func visible_cover(u):
	for item in cues:
		var e = item.event
		if e.t=="arrival" and e.has("move") and not g.grass.is_empty():
			return e.move.prior.get(u.id,false)
	return g.concealed(u)


# Only advance when the same clock that drives action recovery reaches zero.
# Keep the chosen command intact while the hand and board are still unchanged.
func advance_ai():
	if pending_ai.is_empty():
		ai_speed = .7 if haste else 1.
		if guide.course != null and guide.course.level == guide.course.FINAL:
			ai_speed = .48 if haste else guide.course.OPPONENT_RATE
	var arrow_time = aim_time()
	if pending_ai.is_empty():
		if guide.course != null:
			pending_ai = guide.course.current().slice(0,3)
		else:
			var deadline = Time.get_ticks_usec()+4000
			if thinking == null:
				thinking = g.Policy.new()
				thinking.start(g, 0)
			pending_ai = thinking.advance(deadline)
			if pending_ai.is_empty():
				return
			thinking = null
		ai_stage = 0
		n_ai += 1
		if n_ai>55 and pending_ai[0]!="end":
			ai_failures += 1
			pending_ai = ["end",-1,-1]
		if pending_ai[0] == "card":
			revealed_card = g.players[1].hand[pending_ai[1]]
			wait = reveal_time()
			return
		if pending_ai[0] != "end":
			wait = arrow_time
			return
	elif revealed_card >= 0:
		# Keep the same reading time even when the card has no target.
		revealed_card = -1
		wait = arrow_time
		return
	if pending_ai[0] == "card" and pending_ai.size() > 4:
		var k = g.players[1].hand[pending_ai[1]]
		var picks = g.selected_cells(pending_ai[4])
		if ai_stage < picks.size():
			if ai_stage == 0 and not command_hidden(pending_ai):
				deployment.pin(self,k,pending_ai[2],1)
			ai_stage += 1
			wait = arrow_time
			return
	var cmd = pending_ai
	pending_ai = []
	command.callv(cmd)


func command(t, a = -1, z = -1, plus = false, choice = -1, follow = []):
	if wait > 0 or g.winner >= 0 or opening_hand.active or intro.active or story_view.panel != "":
		return
	var local = g.side == 0
	if guide.course != null and not guide.course.allows(t,a,z):
		clear_focus()
		guide.tell(self,"先完成本关提示的动作")
		return
	var wards = history.ward_snapshot(g)
	var expiring = history.due(g) if t=="end" else []
	var card_id = g.players[0].hand[a] if t=="card" and local and a>=0 and a<g.players[0].hand.size() else -1
	var crystal = card_id == DB.CRYSTAL
	var before = g.units[a].duplicate() if t == "hit" and g.units.has(a) else {}
	var defender = g.units.get(z) if t == "hit" else null
	# Follow only the unit that acted. A card destination may contain a
	# different ally, and the requested destination may be blocked by a scout.
	var direct = t in ["walk","hit","return","travel"] or (t=="step" and queued_step.is_empty())
	var actor = g.units.get(a) if local and direct else null
	var previous_size = g.players[1 - g.side if t == "end" else g.side].hand.size()
	var resources = feedback.snapshot(g) if t != "end" else {}
	# Capture hand position and movement origin before act removes or moves them.
	var arrows = hud.indicator.action(hud, t, a, z, choice) if local else []
	var old_gear = {}
	var origin = Vector2.ZERO
	var user_drop = false
	if t=="card" and a>=0 and a<g.players[g.side].hand.size() and g.players[g.side].hand[a] in DB.WEAPONS:
		old_gear=g.heroes[g.side].duplicate()
		origin=hud.card_rect(a).get_center() if local else hud.indicator.FACE.get_center()
		user_drop=local and deployment.ghost!=null and deployment.ghost.visible and deployment.cell==z
	hud.prior_units.clear()
	if t in ["hit","walk","step","return","travel"]:
		for u in g.units.values():
			if not g.hidden_at(u.z,0):
				hud.prior_units[u.id]=u.duplicate()
	sound.snapshot()
	var prior_log = g.festival.get("log",[]).size()
	if not journey.perform(self,[t,a,z,plus,choice],follow):
		sound.before.clear()
		if local:
			sound.fx("refuse")
		if not local:
			ai_failures += 1
			if t != "end": command("end")
		return
	if g.festival.get("log",[]).size()>prior_log:
		history.add(g,history.unit_label(g.heroes[0]),"触发",{"name":g.festival.log.back()})
	if tryout!=null and card_id>=0 and not crystal:
		tryout.played[card_id]=tryout.played.get(card_id,0)+1
	journey.settle(self)
	executed.emit([t,a,z,plus,choice])
	bonus_actor = -1
	if local:
		hud.indicator.release(arrows, tick)
	if g.pending_magic.is_empty():
		history.record(g, t, before, defender, wards)
		if not expiring.is_empty():
			history.elapsed(g,expiring)
	clear_focus()
	guide.observe(self,"crystal" if crystal else t,local)
	guide.last_pointer = hud.press_pos if local else hud.mouse
	var speed = 0.46 if haste else 1.0
	# Keep turn banners and the player's reading time unchanged.
	if not local and t != "end" and guide.course != null and guide.course.level == guide.course.FINAL:
		speed = minf(speed,guide.course.OPPONENT_RATE)
	wait = (0.21 if local else 0.48) * speed
	if not old_gear.is_empty() and not g.hidden_at(z,0):
		hud.gear.change(g.heroes[g.side],old_gear,tick,.82*Model.Sculpt.CATCH*speed,origin,not user_drop)
	var score_time=0.
	if t=="end" and g.objective!=null and g.objective.rule=="flags":
		score_time=rim.covenant.standards.remaining(tick)
	if t=="end" and g.winner>=0:
		play_events(t,before,speed)
		wait=maxf(wait,score_time)
		return
	if t == "end":
		status_fx.watched_id = -1
		if not touch.pinching:
			touch.reset()
		guide.last_pointer = hud.mouse
		feedback.start_turn(self, previous_size, score_time)
		if previous_size < Game.HAND_LIMIT and g.players[g.side].hand.size() == Game.HAND_LIMIT:
			sound.announce("fullHand", g.side, feedback.deal_time(), Game.HAND_LIMIT)
		change_time = tick
		n_ai = 0
		# Let the opponent banner clear before the first AI move.
		wait = score_time + (feedback.OPPONENT_BANNER if g.side == 1 else feedback.PLAYER_BANNER) * speed
		wait = maxf(wait, feedback.deal_time())
		if g.pending_fatigue:
			wait = maxf(wait, feedback.deal_time() + feedback.FATIGUE_DURATION + .38)
	else:
		feedback.settle()
		feedback.update_resources(self, resources)
	# The defender can already be a tile away when the hit is presented.
	# Follow the visible recipient, never the new occupant of the old cell.
	var blocked_by = -1
	if defender and not defender.shield and (defender.s==0 or not g.concealed(defender)):
		var prior = hud.prior_units.get(defender.id)
		if prior and prior.shield:
			blocked_by = defender.id
	play_events(t, before, speed, 0, blocked_by)
	if g.winner >= 0:
		return
	if actor and g.steps.is_empty() and g.units.get(actor.z) == actor and actor.s == 0:
		select_unit(actor.z,false)
		if focus_path.is_empty() and marks.is_empty() and not g.can_return(actor) and g.realm.destination(g,actor) < 0:
			clear_focus()


func open_choice(z):
	choice_target = z
	hud.dismiss_preview()
	hud.buttons.clear()


func attack_target(z):
	if z in special_shots:
		open_choice(z)
	else:
		choose_payment(z,enhanced)


func attack_origin(z, plus):
	return special_shots[z] if plus and z in special_shots else approaches.get(z,focused)


func choose_payment(z, plus):
	# Check optional armor/trap costs at the actual firing position.
	var actor = g.units[focused]
	var origin = attack_origin(z,plus)
	if actor.k in [111,151]:
		var board = g
		if origin != focused:
			board = g.observed(0).preview_copy()
			if not board.act("walk",focused,origin) or origin not in board.units:
				return
		choice_payments = board.attack_options(board.units[origin])
		if not choice_payments.is_empty():
			choice_plus = plus
			open_choice(z)
			return
	commit_attack(z,plus,-1)


func resolve_choice(action):
	var z = choice_target
	var payment = -1
	if action.begins_with("cost_"):
		payment = int(action.trim_prefix("cost_"))
		if payment not in choice_payments:
			return
	elif action not in ["normal","pay"]:
		cancel()
		return
	elif action == "pay" and not choice_payments.is_empty():
		if choice_payments.size() != 1:
			return
		payment = choice_payments[0]
	choice_target = -1
	hud.buttons.clear()
	if chosen >= 0:
		if action=="pay" and g.players[0].hand[chosen]==194:
			enhanced=true
			play_card(z)
		else:command("card",chosen,z,action=="pay")
	elif choice_payments.is_empty():
		choose_payment(z,action=="pay")
	else:
		choice_payments.clear()
		commit_attack(z,choice_plus,payment)


func commit_attack(z,plus,payment):
	var dest = attack_origin(z,plus)
	if dest == focused:
		command("hit",focused,z,plus,payment)
		return
	var plan = {"from":dest, "to":z, "actor":g.units[focused].id, "target":g.units[z].id, "plus":plus, "payment":payment}
	command("walk",focused,dest,false,-1,["hit",plan])
	if can_finish_attack(plan):
		queued_hit = plan


func can_finish_attack(plan):
	var u = g.units.get(plan.from)
	var v = g.units.get(plan.to)
	return (
		g.side == 0 and g.winner < 0 and u and u.id == plan.actor and u.s == 0
		and v and v.id == plan.target and plan.to in g.strikes(u)
		and (not plan.plus or g.alt_name(u) != "")
	)


func finish_approach():
	var plan = queued_hit
	queued_hit = {}
	if can_finish_attack(plan):
		var unit = g.units[plan.from]
		var pay = plan.get("payment",-1)
		if pay>=0 and unit.k==111: pay = plan.from
		if g.valid_attack_choice(unit,pay): command("hit", plan.from, plan.to, plan.plus,pay)


# Android consumes Back when it hides the soft keyboard. Finish only the
# edit that actually opened it, without falling through to menu navigation.
func track_mobile_keyboard(field: LineEdit, visible_keyboard: bool):
	if field == null:
		keyboard_owner = null
		keyboard_switch_until = 0
		return
	if keyboard_owner != null and field != keyboard_owner:
		# The previous IME can still be closing when the next field is
		# focused. A temporary zero height must not cancel the new edit.
		keyboard_switch_until = Time.get_ticks_msec() + KEYBOARD_SWITCH_MS
		keyboard_owner = null
	if visible_keyboard:
		keyboard_owner = field
	elif keyboard_owner == field and Time.get_ticks_msec() >= keyboard_switch_until:
		keyboard_owner = null
		keyboard_switch_until = 0
		field.release_focus()


func _process(delta):
	if closing:
		return
	advance_game(delta)
	page_fade.advance(self, delta)


func advance_game(delta):
	if handheld and (screen == "menu" or book or keyboard_owner != null):
		var field = get_viewport().gui_get_focus_owner() as LineEdit
		var can_show = field != null and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD)
		track_mobile_keyboard(field, can_show and DisplayServer.virtual_keyboard_get_height() > 0)
	hud.rules.elapsed += delta
	if result_only and screen=="battle":
		tick += delta
		hud.queue_redraw()
		return
	if story_view.panel != "":
		if story_view.panel != "goal":
			tick += delta
		hud.queue_redraw()
		return
	# Do not resolve a concealed fatigue hit or spend the burn behind a menu.
	if screen == "battle" and (book or confirm or battle_settings):
		hud.queue_redraw()
		return
	if screen == "battle" and (scenic or dragging_view):
		if g.pending_fatigue or (not feedback.overflow.is_empty() and tick < feedback.started + feedback.deal_time()):
			hud.queue_redraw()
			return
	tick += delta
	if screen=="menu" and not book and hud.festival_view.stage.pending_stop!="":
		hud.festival_view.stage.advance_stop(hud)
	poster.advance(delta, screen == "menu" and hud.section == "home" and not book and animals)
	var wait_delta = delta
	if screen == "battle":
		if hud.showing_tactic(): g.research.advance_notice(delta)
		var casting_now = not g.pending_magic.is_empty() or g.pending_fatigue > 0
		advance_visuals()
		if casting_now and g.pending_magic.is_empty() and not g.pending_fatigue:
			# Contact schedules a new recovery interval from this frame.
			wait_delta = 0.
		impact.update(self, delta)
		if tick >= impact.stop_until and not intro.active:
			for body in bodies.values():
				var piece = body.get_child(0).get_child(0)
				if piece.has_meta("sculpt"):
					var figure = piece.get_meta("sculpt")
					# A later trap may have removed this actor from Battle. Keep
					# sampling the public body until its actual death cue.
					if figure.reaction.y>0.: figure.feedback(tick)
					figure.cloth.update(figure, delta, animals)
	hud.queue_redraw()
	if screen == "battle":
		var target = orbit

		current_pan = current_pan.lerp(target, 1.0 - exp(-delta * 8.0))
		var blend = 1. - exp(-12. * delta)
		zoom = lerpf(zoom, zoom_goal, blend)
		zoom_center = zoom_center.lerp(zoom_focus, blend)
		panorama = move_toward(panorama, 1. if scenic else 0., delta * (1.18 if scenic else 3.))
		position_view()
		status_fx.update(self)
		if intro.active:
			intro.advance(self, delta)
			update_ground(delta)
			return
		if opening_hand.active:
			opening_hand.advance(self, delta)
			update_ground(delta)
			return
		feedback.check_deck(self)
		feedback.advance(self)
		if dragging:
			deployment.update(self, drag_position, delta)
		update_ground(delta)
	if screen != "battle" or book or scenic or confirm or battle_settings:
		return
	var was_waiting = wait > 0.
	wait = maxf(0.0, wait - wait_delta)
	if was_waiting and wait == 0. and g.winner >= 0:
		sound.result(g.winner == 0)
	if wait <= 0 and not queued_step.is_empty():
		# This displacement is the final stage of the card, not a manual move.
		if queued_step[1] in g.steps:
			command("step",queued_step[0],queued_step[1])
		queued_step = []
	if wait <= 0 and not queued_hit.is_empty():
		finish_approach()
	while floats.size() > 0 and tick - floats[0].time > 0.87:
		floats.pop_front()
	if g.winner < 0 and wait <= 0 and g.side == 1:
		advance_ai()
	if g.side == 0 and wait <= 0.:
		if guide.course != null:
			guide.course.advance(self)
		elif g.winner < 0:
			guide.advance(self)
	for u in g.units.values():
		# A tower that triggered the freeze must still finish its pulse.
		if (g.winner >= 0 or tick < impact.stop_until) and u.id not in g.active_structures:
			continue
		var mesh = bodies[u.id].get_child(0).get_child(0)
		if mesh.has_meta("walking"):
			continue
		var phase = tick * 3. + u.id
		if u.k not in DB.BUILDINGS and Model.ExpansionArt.body(u.k) != 32:
			if mesh.has_meta("sculpt"):
				var actor = mesh.get_meta("sculpt")
				# The deployment film owns the arms and torso until the feet settle.
				if actor.motion_state != &"Spawn" and actor.reaction.y<=0.:
					actor.idle(phase, animals)
			var flying = u.k in Game.FLY
			# Breathe through the torso and hands, never translate planted soles.
			var hover = animals and mesh.get_meta("sculpt").hovering()
			mesh.position.y = (.084 if flying else .012) * (1 + sin(phase)) if hover else 0.
			if mesh.has_meta("parts"):
				if flying and not mesh.get_meta("sculpt").hitting:
					Gait.wings(model, mesh, phase * (3.73 if Model.ExpansionArt.body(u.k) == 61 else 2.3), .31 if animals else 0.)
				elif mesh.get_meta("parts").has("cape"):
					model.turn(mesh, "cape", Vector3.BACK, -.09 * (1. + sin(phase)) if animals else .0)
		elif u.k in [10, 25]:
			Devices.idle(mesh, phase, animals)
		elif u.k in DB.BUILDINGS and not mesh.has_meta("firing"):
			var time = phase if animals else 0.
			var pulse = mesh.get_meta("pulse", Vector2.ZERO)
			var power = 0.
			if pulse.y > 0.:
				var progress = (tick - pulse.x) / pulse.y
				power = sin(PI * clampf(progress, 0., 1.))
				if progress >= 1.:
					mesh.remove_meta("pulse")
			if animals or pulse.y > 0. or not mesh.has_meta("still"):
				Structures.cycle(mesh, time, power)
				if animals:
					mesh.remove_meta("still")
				else:
					mesh.set_meta("still", true)


func cancel():
	if hud.mix_open:
		hud.mix_open = false
		hud.buttons.clear()
	elif choice_target >= 0:
		sound.fx("cancel")
		choice_target = -1
		choice_payments.clear()
		hud.buttons.clear()
		guide.dismiss()
	elif hud.controls_open:
		hud.controls_open = false
		hud.buttons.clear()
	elif confirm:
		confirm = false
		if confirm_from_pause:
			battle_settings = true
			confirm_from_pause = false
		ending_puzzle = false
		hud.buttons.clear()
	elif guide.notes_open:
		guide.close_notes(self)
	elif battle_settings:
		if hud.modal=="abandon_festival":
			hud.activate("no")
		elif battle_options_open:
			battle_options_open = false
		else:
			battle_settings = false
		hud.buttons.clear()
	elif screen=="battle" and g.winner>=0:
		result_back()
	elif not queued_step.is_empty():
		return
	elif anchor >= 0:
		back_pick()
	elif casting != "" or chosen >= 0 or dragging:
		sound.fx("cancel")
		clear_focus()
	elif g.side == 0 and not g.steps.is_empty() and queued_step.is_empty() and wait <= 0:
		if bonus_actor >= 0:
			bonus_actor = -1
		else:
			if journey.record(self,["skip"]): g.steps.clear()
	elif focused >= 0:
		clear_focus()
	elif status_fx.watched_id >= 0:
		status_fx.watched_id = -1
	elif screen == "battle":
		battle_settings = true
		battle_options_open = false
		hud.buttons.clear()


func system_back():
	if intro.covered(self) or page_fade.covered():return
	if screen == "battle" and guide.course != null and guide.course.current().is_empty():
		if guide.course.cleared_at >= 0. and hud.buttons.has("learn_list"): journey.select_again(self)
		return
	if story_view.panel != "":
		if story_view.panel != "duel":story_view.close(self)
		return
	if not touch.unit_drag.is_empty():
		restore_drag(touch.unit_drag)
		touch.reset()
		return
	dragging_view = false
	if intro.active:
		return
	if opening_hand.active:
		touch.reset()
		return
	var inspecting = touch.is_holding() or not hud.pinned.is_empty()
	touch.reset()
	hud.dismiss_preview()
	if inspecting:
		return
	if screen=="battle" and not (book or confirm or battle_settings) and g.winner<0:
		var escape = InputEventKey.new()
		escape.pressed=true
		escape.keycode=KEY_ESCAPE
		if hud.belt.handle(hud,escape):return
		if handheld and history.expanded:
			history.toggle()
			hud.buttons.clear()
			return
	if book: hud.library.atlas.dragging = false
	if book and hud.artwork >= 0:
		hud.artwork = -1
		return
	var bar = hud.active_filter()
	if bar != null and bar.dismiss():
		return
	if book:
		hud.book_back()
	elif hud.controls_open or hud.mix_open or confirm or battle_settings:
		cancel()
	elif screen == "menu":
		if hud.input.has_focus():
			hud.input.release_focus()
			DisplayServer.virtual_keyboard_hide()
		elif hud.section == "home":
			finish()
		else:
			hud.back()
	else:
		cancel()


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree() and not closing:
		system_back()
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		finish()
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and not OS.get_cmdline_user_args().has("--pan"):
		restore_drag(touch.unit_drag)
		touch.reset()
		hud.viewer.cancel()
		hud.setup_drag.clear()
		hud.dismiss_preview()
		scenic = false
		dragging_view = false
		orbit = Vector2.ZERO
		if pressed >= 0:
			clear_focus()


func can_inspect():
	return screen == "battle" and g.winner < 0 and choice_target < 0 and story_view.panel == "" and not (intro.active or opening_hand.active or book or confirm or battle_settings or scenic or dragging_view)


func inspection_slot(pos):
	if opening_hand.active:
		var index = opening_hand.card_at(pos)
		return "opening" + str(index) if index >= 0 else ""
	var button = hud.button_at(pos)
	if book and hud.artwork < 0 and (button.begins_with("item") or button.begins_with("lookup_") or button == "artwork"):
		return button
	if screen == "menu" and hud.section == "editor" and hud.modal == "" and (button.begins_with("add") or button.begins_with("cut") or button.begins_with("inspect_")):
		return button
	return ""


func restore_drag(previous):
	if previous.is_empty():
		return
	touch.unit_drag = {}
	select_unit(previous.focus)
	if g.side==0 and previous.focus in g.units and g.units[previous.focus].s==0:
		enhanced = previous.plus
		refresh_attacks(g.units[previous.focus])


func finish_unit_drag(previous, pos):
	var origin = previous.origin
	if can_inspect() and g.side == 0 and wait <= 0 and origin in g.units and g.units[origin].id == previous.id and focused == origin:
		var dst = action_cell(pos)
		if dst in marks:
			attack_target(dst)
			return
		if dst in focus_path:
			command("walk", origin, dst)
			return
	restore_drag(previous)


func touch_input(event):
	if screen == "menu" and hud.section == "heroes" and not hud.road.full() and not (book or confirm) and hud.modal == "":
		if touch.active == -1 and hud.viewer.touch(event):
			get_viewport().set_input_as_handled()
			return
	var on_board = can_inspect() and not dragging and pressed < 0 and hud.pinned.is_empty() and not hud.over_panel(event.position) and hud.card_at(event.position) < 0 and hud.button_at(event.position) == ""
	var previous = touch.unit_drag
	if touch.camera_gesture(event, on_board, gesture_view):
		restore_drag(previous)
		get_viewport().set_input_as_handled()
		return
	var board_press = touch.board_press
	# translate() releases the pointer on touch-up. Decide using the original press,
	# even when the release and the long-press threshold fall in the same frame.
	var subject = touch.subject
	var actionable = touch.actionable
	var held_long = touch.is_holding()
	var pointer = touch.translate(event)
	get_viewport().set_input_as_handled()
	if pointer == null:
		return
	if pointer is InputEventMouseButton and pointer.canceled:
		hud.library.atlas.dragging = false
		hud.setup_drag.clear()
		restore_drag(previous)
		if pressed >= 0 or dragging:
			clear_focus()
		return
	if not previous.is_empty():
		if pointer is InputEventMouseButton and not pointer.pressed:
			finish_unit_drag(previous,pointer.position)
		return
	# Own the entire gesture. A drag on the journal must not follow a
	# story link or land on a different control after scrolling.
	if subject.has("log"):
		if not can_inspect():return
		if pointer.position.distance_to(touch.origin)>touch.SLOP:subject.moved=true
		if subject.moved:
			if history.expanded:
				history.offset = clampi(subject.offset + roundi((pointer.position.y-touch.origin.y)/history.ROW),0,history.last_offset)
		elif pointer is InputEventMouseButton and subject.log!="" and hud.button_at(pointer.position)==subject.log:
			var click = pointer.duplicate()
			click.pressed=true
			click.button_mask=MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(click,true)
			get_viewport().push_input(pointer,true)
		return
	if handheld and can_inspect() and pointer is InputEventMouseButton and pointer.pressed and history.panel.has_point(pointer.position):
		touch.subject={"aim":true,"log":hud.button_at(pointer.position),"offset":history.offset,"moved":false}
		return
	var atlas = hud.library.atlas
	if subject.has("grid"):
		var moved = pointer.position.distance_to(touch.origin)>touch.SLOP
		if pointer is InputEventMouseMotion and (moved or atlas.dragging):
			atlas.dragging = true
			atlas.scroll(hud,-pointer.relative.y)
		elif pointer is InputEventMouseButton:
			if not (moved or atlas.dragging or held_long) and hud.button_at(pointer.position)==subject.grid:
				hud.book_click(pointer.position)
			atlas.dragging = false
		return
	if book and hud.artwork<0 and hud.library.grid() and atlas.panel=="" and atlas.VIEW.has_point(pointer.position):
		if pointer is InputEventMouseButton and pointer.pressed:
			var field = hud.active_filter()
			if field: field.release_focus()
			atlas.dragging = false
			touch.subject = {"grid":hud.button_at(pointer.position)}
			return
	if subject.has("page"):
		if pointer is InputEventMouseButton and not pointer.pressed and book and hud.library.page == hud.library.WORLD:
			var step = touch.page_step(pointer.position)
			if step:
				hud.library.reader.turn(hud,step)
		return
	if book and hud.library.page == hud.library.WORLD and hud.library.reader.PAPER.has_point(pointer.position) and story_view.panel == "":
		if pointer is InputEventMouseButton and pointer.pressed:
			touch.subject = {"page":true}
			return
	# Reserve the gesture until release. Holding a card never edits the deck or redraws it.
	if pointer is InputEventMouseButton and pointer.pressed:
		var slot = inspection_slot(pointer.position)
		if slot != "":
			touch.subject = {"slot": slot}
			return
	if subject.has("slot"):
		if pointer.position.distance_to(touch.origin) > touch.SLOP or inspection_slot(pointer.position) != subject.slot:
			touch.reset()
		elif pointer is InputEventMouseButton and held_long and tryout!=null and tryout.editing and tryout.race==1 and subject.slot.begins_with("cut"):
			tryout.pin(hud,subject.slot)
		elif pointer is InputEventMouseButton and not held_long:
			var tap = pointer.duplicate()
			tap.pressed = true
			tap.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(tap, true)
			get_viewport().push_input(pointer, true)
		return
	# Board targeting is committed on touch-up, allowing the tip to track a swipe.
	if can_inspect() and g.side == 0 and wait <= 0 and not dragging and pressed < 0 and (chosen >= 0 or casting != "" or not g.steps.is_empty()):
		if pointer is InputEventMouseButton and pointer.pressed and hud.button_at(pointer.position) == "" and hud.card_at(pointer.position) < 0 and not hud.over_panel(pointer.position):
			touch.subject = hud.subject_at(pointer.position)
			if touch.subject.is_empty():
				touch.subject = {"aim":true}
			touch.actionable = true
			return
		if not subject.is_empty() and not subject.has("i") and actionable:
			if pointer is InputEventMouseMotion and not held_long and pointer.position.distance_to(touch.origin) > touch.SLOP:
				touch.subject = {"aim":true}
			if pointer is InputEventMouseButton and not held_long:
				if board_blocked(pointer.position):return
				var tap = pointer.duplicate()
				tap.pressed = true
				tap.button_mask = MOUSE_BUTTON_MASK_LEFT
				get_viewport().push_input(tap,true)
				get_viewport().push_input(pointer,true)
			return
	if pointer is InputEventMouseButton and pointer.pressed and can_inspect():
		touch.subject = hud.inspect_at(pointer.position)
		if on_board or not touch.subject.is_empty():
			touch.actionable = g.side == 0 and wait <= 0
			return
	if board_press or not subject.is_empty():
		if held_long or not actionable or not can_inspect() or g.side != 0 or wait > 0:
			return
		if subject != hud.inspect_at(touch.origin):
			touch.reset()
			return
		var moved = pointer.position.distance_to(touch.origin) > touch.SLOP
		if pointer is InputEventMouseMotion:
			if not moved:
				return
			# A swipe must start on our actor. Dragging from empty terrain
			# remains a no-op and never takes the camera from a second finger.
			var source = subject.get("z",-1)
			if board_press and source in g.units and g.units[source].s==0 and g.steps.is_empty() and chosen<0 and casting=="" and hud.pinned.is_empty():
				touch.unit_drag = {"focus":focused,"origin":source,"id":g.units[source].id,"plus":enhanced}
				touch.subject = {"aim":true}
				if source != focused:
					select_unit(source)
				if g.units[source].k != 12:
					sound.unit(g.units[source].k,"select",-8.,source)
				return
			touch.subject = {}
			if not subject.has("i"):
				touch.actionable = false
				return
			if anchor >= 0 or not g.steps.is_empty():
				return
			if not pick_card(subject.i):
				touch.actionable = false
				return
			pressed = chosen
			down = touch.origin
			dragging = pressed >= 0
			drag_position = pointer.position
			return
		if moved:
			return
		var press = pointer.duplicate()
		press.position = touch.origin
		press.global_position = touch.origin
		press.pressed = true
		press.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(press, true)
	# Keep GUI controls (including LineEdit and the virtual keyboard) in the input path.
	get_viewport().push_input(pointer, true)


func settings_origin():
	hud.mix_open=false
	hud.controls_open=false
	hud.buttons.clear()
	if screen=="battle":
		battle_options_open=false
	else:
		hud.back()


func mix_action(action):
	if action=="settings_origin":
		settings_origin()
		return
	if action == "mix_back":
		cancel()
		return
	if action == "mix_focus" and not handheld:
		profile.mute_unfocused = not profile.mute_unfocused
	elif action == "mix_mute":
		quiet = not quiet
	elif action == "mix_defaults":
		quiet = false
		profile.volume = 80
		profile.mute_unfocused = true
		for bus in profile.mix:
			profile.mix[bus] = 100
	elif action.begins_with("mix_"):
		var pieces = action.split("_")
		if pieces.size()!=3 or not pieces[1].is_valid_int():
			return
		var index = int(pieces[1])
		if index<0 or index>=hud.MIX_GROUPS.size():
			return
		var name = hud.MIX_GROUPS[index]
		var value = profile.volume if index==0 else profile.mix[name]
		match pieces[2]:
			"down": value -= 10
			"up": value += 10
			_:
				if not pieces[2].is_valid_int():
					return
				value = int(pieces[2]) * 10
		if index==0:
			profile.volume = clampi(value,0,100)
			quiet = false
		else:
			profile.mix[name] = clampi(value,0,100)
	else:
		return
	set_volume()
	save_options()
	sound.fx("tap",-3.)


func settings_action(action):
	if hud.modal=="abandon_festival" or action=="abandon_festival":
		hud.activate(action)
		return
	if guide.notes_open:
		if action == "notes_close":
			guide.close_notes(self)
		return
	if action.begins_with("options_tab_"):
		hud.battle_tab = int(action.trim_prefix("options_tab_"))
		sound.fx("tap")
		hud.buttons.clear()
		return
	if action.begins_with("mix_"):
		mix_action(action)
		return
	match action:
		"battle_options", "options_back":
			hud.battle_tab = 0
			battle_options_open = action == "battle_options"
		"guide_notes":
			guide.open_notes(self)
		"mixer":
			hud.mix_open = true
			if screen=="battle": sound.fx("tap")
		"controls":
			hud.controls_open = true
		"resume":
			battle_settings = false
		"book":
			book = true
		"realm_story":
			book = true
			hud.library.open_volume(4,Game.THEMES[scenery])
		"menu":
			confirm_from_pause = true
			battle_settings = false
			confirm = true
		"sound":
			quiet = not quiet
			set_volume()
			save_options()
			sound.fx("tap")
		"reduce_motion":
			profile.reduced_motion = not profile.reduced_motion
			save_options()
		"speed_0", "speed_1":
			haste = action == "speed_1"
			save_options()
		_:
			return
	hud.buttons.clear()


# Let the new LineEdit update the open keyboard. Closing the old one
# here can enqueue a late Android hide over the new field.
func hand_off_mobile_keyboard(previous: LineEdit):
	if previous.has_focus() and previous.virtual_keyboard_enabled:
		previous.virtual_keyboard_enabled = false
		previous.release_focus()
		previous.virtual_keyboard_enabled = true


func _input(e):
	if (screen=="battle" and intro.active) or intro.covered(self) or page_fade.covered():
		get_viewport().set_input_as_handled()
		return
	if screen=="menu" and not book and hud.festival_view.shadow.handle(hud.festival_view,hud,e):
		get_viewport().set_input_as_handled()
		return
	if screen=="menu" and not book and hud.festival_view.stage.hearth.handle(hud.festival_view,hud,e):
		get_viewport().set_input_as_handled()
		return
	hud.pointer.input(e,profile.reduced_motion)
	if e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch:
		hud.keyboard_id = ""
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		hud.press_feedback(e.position)
	elif e is InputEventScreenTouch and e.pressed and e.index == 0:
		hud.press_feedback(e.position)
	if screen == "battle" and guide.course != null and guide.course.current().is_empty():
		guide.course.result_input(self,e)
		return
	if closing or (screen == "battle" and g.winner >= 0 and wait > 0):
		return
	if screen=="battle" and not (book or battle_settings or confirm) and hud.belt.handle(hud,e):
		get_viewport().set_input_as_handled()
		return
	if story_view.panel != "":
		if not (story_view.panel == "goal" and e is InputEventKey and hud.focus_key(e)):
			story_view.input(self,e)
		get_viewport().set_input_as_handled()
		return
	if opening_hand.active and opening_hand.phase==opening_hand.LOTS:
		get_viewport().set_input_as_handled()
		return
	if opening_hand.active:
		if e is InputEventScreenTouch or e is InputEventScreenDrag:
			touch_input(e)
		else:
			opening_hand.input(self, e)
		return
	if choice_target >= 0:
		var action = ""
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode == KEY_E: action = "pay"
			elif e.keycode == KEY_ENTER: action = "normal"
			elif e.keycode != KEY_ESCAPE: return
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_LEFT: action = hud.button_at(e.position)
			elif e.button_index != MOUSE_BUTTON_RIGHT: return
		elif e is InputEventScreenTouch and e.index == 0 and e.pressed:
			action = hud.button_at(e.position)
			get_viewport().set_input_as_handled()
		else:
			return
		resolve_choice(action)
		return
	# Own the gesture through release, even when crossing a card, button or unit.
	if dragging_view:
		if e is InputEventMouseMotion:
			pan_motion(e.position)
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_MIDDLE and not e.pressed:
			dragging_view = false
		elif e is InputEventKey and e.keycode == KEY_ESCAPE:
			dragging_view = false
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		touch_input(e)
		return
	if e is InputEventKey and hud.focus_key(e):
		get_viewport().set_input_as_handled()
		return
	if hud.mix_open:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
			cancel()
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT:
				cancel()
			elif e.button_index==MOUSE_BUTTON_LEFT:
				mix_action(hud.button_at(e.position))
		get_viewport().set_input_as_handled()
		return
	if hud.controls_open:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			cancel()
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT and hud.button_at(e.position)=="settings_origin":
				settings_origin()
			elif e.button_index == MOUSE_BUTTON_RIGHT or (e.button_index == MOUSE_BUTTON_LEFT and hud.button_at(e.position) == "control_back"):
				cancel()
		return
	if book and hud.artwork >= 0:
		if (
			(e is InputEventMouseButton and e.pressed)
			or (e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or (screen == "menu" and e.keycode == KEY_C)))
		):
			hud.artwork = -1
		return
	var bar = hud.active_filter()
	if bar != null:
		if e is InputEventKey and e.pressed:
			if e.keycode == KEY_ESCAPE and bar.dismiss():
				get_viewport().set_input_as_handled()
				return
			if bar.has_focus():
				return
		elif e is InputEventMouseButton and e.pressed:
			if bar.menu!="" and e.button_index==MOUSE_BUTTON_LEFT and not hud.button_at(e.position).begins_with("pick_"):
				bar.dismiss()
				hud.buttons.clear()
				get_viewport().set_input_as_handled()
				return
			if e.button_index == MOUSE_BUTTON_RIGHT and bar.dismiss():
				return
			if handheld and bar == hud.deck_filter and bar.visible and hud.input.visible and e.button_index == MOUSE_BUTTON_LEFT:
				if bar.get_rect().has_point(e.position):
					hand_off_mobile_keyboard(hud.input)
				elif hud.input.get_rect().has_point(e.position):
					hand_off_mobile_keyboard(bar)
			if bar.has_focus() and hud.button_at(e.position) in ["prev","back"]:
				bar.dismiss()
				return
			if bar.get_rect().has_point(e.position):
				if book: hud.library.atlas.dismiss()
				bar.menu = ""
				return
			bar.release_focus()
	if e is InputEventKey and e.pressed and not e.echo:
		var pinned = not hud.pinned.is_empty()
		hud.dismiss_preview()
		if pinned and e.keycode == KEY_ESCAPE:
			return
	if screen == "menu" and not book:
		if tryout!=null and tryout.handle_card(hud,e):return
		hud.handle(e)
		return
	if book:
		if e is InputEventMouseButton and e.pressed and hud.library.grid() and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			hud.library.atlas.scroll(hud,147 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -147)
		elif e is InputEventKey and e.pressed and hud.library.grid() and e.keycode in [KEY_DOWN,KEY_UP,KEY_PAGEDOWN,KEY_PAGEUP]:
			var step = 622 if e.keycode in [KEY_PAGEDOWN,KEY_PAGEUP] else 147
			hud.library.atlas.scroll(hud,step if e.keycode in [KEY_DOWN,KEY_PAGEDOWN] else -step)
		elif e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or (screen == "menu" and e.keycode == KEY_C)):
			hud.book_back()
		elif e is InputEventMouseButton and e.pressed and hud.library.page == hud.library.WORLD and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			hud.library.reader.turn(hud,1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		elif e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT, KEY_RIGHT]:
			var arrow = "pgnext" if e.keycode == KEY_RIGHT else "pgprev"
			if arrow in hud.buttons:
				hud.book_click(hud.buttons[arrow].get_center())
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT:
				hud.book_back()
			elif e.button_index == MOUSE_BUTTON_LEFT:
				hud.book_click(e.position)
		return
	if battle_settings:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			cancel()
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT:
				cancel()
			elif e.button_index == MOUSE_BUTTON_LEFT:
				settings_action(hud.button_at(e.position))
		return
	if screen == "battle" and not confirm and g.winner < 0:
		if e is InputEventKey and e.pressed and e.keycode == KEY_L:
			history.offset = 0
			return
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if not scenic and history.panel.has_point(e.position):
				if pressed < 0 and not dragging:
					history.scroll(e.button_index == MOUSE_BUTTON_WHEEL_UP)
				return
			if pressed < 0 and not dragging and not scenic and hud.card_at(e.position) < 0 and hud.button_at(e.position) == "":
				wheel_zoom(e)
			return
		if e is InputEventKey and e.keycode == KEY_TAB:
			if e.pressed and pressed >= 0:
				clear_focus()
			scenic = e.pressed
			if not scenic:
				orbit = Vector2.ZERO
				dragging_view = false
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_MIDDLE:
			if (e.pressed and pressed < 0 and not dragging and not scenic and touch.active < 0
				and hud.pinned.is_empty() and hud.card_at(e.position) < 0 and hud.button_at(e.position) == ""
				and not hud.over_panel(e.position)):
				if e.double_click:
					pan_offset = Vector3.ZERO
					zoom_focus = Vector3.ZERO
					zoom_goal = 1.
				else:
					dragging_view = true
					pan_started = false
					pan_down = e.position
					pan_anchor = ground_at(e.position)
					hud.dismiss_preview()
			return
		if (
			e is InputEventMouseMotion
			and scenic
			and not OS.get_cmdline_user_args().has("--pan")
		):
			orbit.x = clampf(orbit.x - e.relative.x * 0.00055, -0.061, 0.061)
			orbit.y = clampf(orbit.y + e.relative.y * 0.00045, -0.045, 0.043)
			return
		if scenic:
			return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			cancel()
		elif g.winner >= 0 and e.keycode in [KEY_ENTER,KEY_KP_ENTER] and hud.buttons.has("start"):
			journey.proceed(self)
		elif e.keycode == KEY_F11:
			fullscreen()
		elif e.keycode == KEY_G and screen == "battle" and not confirm and g.winner < 0:
			grid_level = (grid_level + 1) % 3
			save_options()
		elif not confirm and screen == "battle" and g.winner < 0 and g.side == 0 and wait <= 0:
			if not g.steps.is_empty() or anchor >= 0:
				return
			if e.keycode == KEY_E and enhancement() != "":
				toggle_enhancement()
			elif e.keycode == KEY_R and focused in g.units and g.can_return(g.units[focused]):
				command("return", focused)
			elif e.keycode == KEY_Q:
				prepare_skill()
			elif e.keycode == KEY_C and pressed < 0 and not dragging:
				request_end()
			elif e.keycode >= KEY_1 and e.keycode <= KEY_8:
				if pick_card(e.keycode - KEY_1) and crystal_selected():
					play_card(g.heroes[0].z)
	if (
		e is InputEventMouseMotion
		and not confirm
		and pressed >= 0
		and e.position.distance_to(down) > (touch.SLOP if handheld else 10)
	):
		dragging = true
	if dragging and e is InputEventMouseMotion:
		drag_position = e.position
	if not (e is InputEventMouseButton):
		return
	var pos = e.position
	if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		var subject = hud.inspect_at(pos) if can_inspect() and pressed < 0 else {}
		if not subject.is_empty():
			hud.pin_preview(subject)
		elif not hud.pinned.is_empty():
			hud.dismiss_preview()
		elif g.winner>=0 or focused >= 0 or status_fx.watched_id>=0 or chosen >= 0 or casting != "" or not g.steps.is_empty() or confirm or battle_settings or hud.controls_open:
			cancel()
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if not e.pressed:
		if pressed >= 0 and crystal_selected():
			var valid = (drop_cell(pos) >= 0 or feedback.STRIP.has_point(pos)) if dragging else hud.card_at(pos) == pressed
			if valid and not confirm and g.side == 0 and g.winner < 0 and wait <= 0.:
				play_card(g.heroes[0].z)
			else:
				sound.fx("cancel")
				clear_focus()
		elif dragging:
			deployment.clear()
			var dest = action_cell(pos)
			if not confirm and g.side == 0 and g.winner < 0 and chosen >= 0 and dest in aim:
				play_card(dest,pos)
			else:
				sound.fx("cancel" if dest < 0 else "refuse")
				clear_focus()
				if handheld and dest >= 0:
					guide.tell(self,"落点无效，牌已收回。")
				else:
					guide.tell(self,"已取消出牌" if dest < 0 else "目标无效，已收回手牌")
		pressed = -1
		dragging = false
		return
	var was_pinned = not hud.pinned.is_empty()
	var action = hud.button_at(pos)
	hud.dismiss_preview()
	if was_pinned:
		return
	if confirm:
		if ending_puzzle and action == "give_up":
			cancel()
			command("end")
		elif action=="retreat" and journey.modern(self) and profile.saga.run.trial:
			if journey.save_change(self,profile.saga.rev,"retreat"): journey.select_again(self,true)
		elif not ending_puzzle and action == "leave":
			lobby()
		elif action == "stay":
			cancel()
		return
	if action.begins_with("tale_") and can_inspect() and g.side==0 and wait<=0:
		hud.library.open_tale(int(action.get_slice("_",1)))
		book = true
		hud.buttons.clear()
		touch.reset()
		return
	if action.begins_with("try_") and g.winner>=0 and journey.settled:
		hud.buttons.clear()
		if action=="try_crown" and journey.modern(self) and profile.saga.run.result=="夺冠":
			var hero=journey.identity.race
			Tryout.from_crown(self,hero,journey.Path.read(profile.saga,hero).crowns.back())
		elif tryout!=null:
			match action:
				"try_save": tryout.collect(self)
				"try_edit": tryout.edit(self)
				"try_delta": tryout.detail=0
				"try_more": tryout.detail=(tryout.detail+1)%ceili(journey.Path.changes(tryout.previous,tryout.counts).size()/12.)
				"try_close": tryout.detail=-1
		return
	match action:
		"guide_notes":
			guide.open_notes(self)
			return
		"guide_skip":
			if guide.active(self):
				if guide.course != null:
					journey.select_again(self)
				else:
					guide.toggle(self)
				sound.fx("tap")
				hud.buttons.clear()
			return
		"log_toggle":
			history.toggle()
			hud.buttons.clear()
			return
		"log_older", "log_newer":
			history.scroll(action == "log_older")
			return
		"battle_settings":
			if g.winner < 0:
				battle_settings = true
				hud.buttons.clear()
			return
		"menu":
			if g.winner < 0:
				confirm = true
			elif journey.settled and not journey.save_failed:
				lobby()
			return
		"exit":
			finish()
			return
		"objective":
			if g.winner < 0 and wait <= 0 and g.side == 0:
				story_view.objective(self)
			return
		"review","review_full":
			if g.winner>=0:
				journey.review=hud.road.review_page(journey,action=="review_full")
				hud.buttons.clear()
			return
		"review_atlas","review_deck":
			if g.winner>=0 and journey.settled: hud.road.after_battle(hud,action=="review_atlas")
			return
		"story_select","result_back":
			result_back()
			return
		"start":
			journey.proceed(self)
			return
	if wait > 0 or g.side != 0:
		# Inspect without entering command mode or clearing an AI deployment.
		if can_inspect() and not board_blocked(pos):
			status_fx.watched_id = status_fx.actor_at(self,status_fx.visible_actors(self),pos)
			guide.last_pointer = pos
		return
	if g.winner >= 0 or (action == "" and hud.over_panel(pos)):
		return
	if (
		action == ""
		and chosen < 0
		and casting == ""
		and g.steps.is_empty()
		and action_cell(pos) < 0
		and rim.activate(cam, pos, tick)
	):
		if rim.gate.awake == tick:
			star_bits |= 1 << scenery
			rim.gate.attune(star_bits)
			sound.fx(["leaves", "ice", "flame", "mist", "tap", "flame", "turn", "mist"][scenery], -4.)
		return
	feedback.settle()
	if not g.steps.is_empty():
		var cell_id = action_cell(pos)
		if action == "skip":
			if journey.record(self,["skip"]): g.steps.clear()
			bonus_actor = -1
		elif cell_id in bonus_targets():
			command("step",bonus_origin(cell_id),cell_id)
		elif cell_id in bonus_sources():
			bonus_actor = cell_id
		return
	if anchor >= 0:
		if action == "accept_picks":
			accept_picks()
		elif action == "back_pick":
			back_pick()
		elif action == "abort":
			sound.fx("cancel")
			clear_focus()
		else:
			var aimed = action_cell(pos)
			if aimed in aim:
				play_card(aimed)
			else:
				sound.fx("refuse")
				guide.tell(self,"目标无效")
		return
	if action == "abort":
		cancel()
		return
	if action == "enhance":
		toggle_enhancement()
		return
	if action == "realm_travel" and focused in g.units:
		var exit_tile = g.realm.destination(g,g.units[focused])
		if exit_tile >= 0:
			command("travel",focused,exit_tile)
		return
	if action == "rewind":
		command("return", focused)
		return
	if action == "skill":
		prepare_skill()
		return
	if action == "next":
		request_end()
		return
	var i = hud.card_at(pos)
	if i >= 0:
		if handheld and i == chosen:
			sound.fx("cancel")
			clear_focus()
			return
		if pick_card(i):
			pressed = chosen
			down = pos
		return
	var z = action_cell(pos)
	if z >= 0 and focused<0 and chosen<0 and casting=="" and g.steps.is_empty():
		var subject = hud.inspect_at(pos)
		if subject.has("tile"):
			hud.pin_preview(subject)
			return
	if casting != "":
		if z in aim:
			command("skill", -1, z)
		else:
			sound.fx("cancel" if z < 0 else "refuse")
			clear_focus()
			guide.tell(self,"已取消技能" if z < 0 else "目标无效，已取消技能")
	elif chosen >= 0:
		if z in aim:
			play_card(z)
		else:
			sound.fx("cancel" if z<0 else "refuse")
			clear_focus()
			guide.tell(self,"已取消出牌" if z < 0 else "目标无效，已收回手牌")
	elif z in marks:
		attack_target(z)
	elif z in focus_path:
		command("walk", focused, z)
	else:
		select_unit(z)
		if focused==z and z in g.units and g.units[z].k!=12:
			sound.unit(g.units[z].k,"select",-7.,z)
		else:
			sound.fx("tap")


# Game state settles once in Battle. Visual cues consume the ordered events.
var films = []
var debris = []
var cues = []
var held = {}
var trace = []
var shot_speed = 1.


func clock_reset():
	impact.reset()
	for f in films:
		if f.kind in ["shot", "blessing", "spell", "fragments", "dust", "ward_pop"] and is_instance_valid(f.body):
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
	var k = Model.ExpansionArt.body(unit.k)
	# Summoned ghosts use the shield bearer's stats, but have no sword grip.
	var w = -1 if unit.get("phantom",false) else Motion.ARMAMENT.get(k, Model.ExpansionArt.gear(unit.w))
	var style = Motion.style_for(unit.k, k, w)
	var kind = Motion.missile(unit.k, style, e.r)
	var siege = style == "siege"
	var ranged = kind >= 0
	var beats = Motion.strike_beats(unit.k, style, w)
	var aim_time = beats.x
	var distance = point(e.a).distance_to(point(e.z))
	var flight = 0.
	if ranged:
		flight = clampf(distance * .057, .128, .29)
		if siege:
			flight += .124
		elif style == "crossbow":
			flight *= .73
		elif style == "bow":
			flight += .033
		elif style == "falcon":
			flight += .088
		elif style == "throw":
			flight += .058
	flight *= 1.14
	var landing = aim_time + flight
	var dir = point(e.a).direction_to(point(e.z))
	var swing = enqueue(
		"swing",
		b,
		0.,
		(aim_time + beats.y) * rate,
		{
			"dir": dir,
			"heading": b.get_child(0).rotation.y,
			"card_id":unit.k, "weapon_id":unit.w,
			"weapon": w,
			"style": style,
			"tint": impact.WeaponFX.tint(unit.k, unit.w if unit.k == 12 else w),
			"k": k,
			"ranged": ranged,
			"release": aim_time * rate,
			"travel": clampf(distance - (1.39 if w == 17 else 1.27), .09 if k == 12 else .32, 1.14)
		}
	)
	if unit.k in [155,157] or (style == "twin" and unit.k == 12 and unit.race in Model.Sculpt.Character.HEROES):
		swing.reverse = b.get_meta("left_first", false)
		b.set_meta("left_first",not swing.reverse)
	if animals and not ranged:
		Motion.blade_path(model, swing)
	if ranged:
		var actor_mesh = b.get_child(0).get_child(0)
		var figure = actor_mesh.get_meta("sculpt") if actor_mesh.has_meta("sculpt") else null
		var handoff = unit.k in [93, 145, 150]
		var bolt
		if figure != null and ((figure.study and unit.k == 32) or style == "bow"):
			bolt = model.payload(figure, unit.k == 32)
		else:
			bolt = model.thrown_prop(figure) if handoff else model.projectile(kind, unit.s)
		world.add_child(bolt)
		bolt.visible = false
		var start_pt = (
			point(e.a) + Vector3.UP * (1.13 if siege else (.93 if k in DB.BUILDINGS else .62)) + dir * .29
		)
		if style in ["bow", "crossbow", "throw", "falcon", "gun"] or w == 40 or (figure != null and figure.joints.has("jaw")):
			# Sample the actual nock or focus even when a fast frame skips it.
			start_pt = Motion.animate(model, swing, swing.release)
			if style=="bow":
				var mounted = figure.variant==148
				var shaft = figure.joints["riderAmmo" if mounted else "ammo"].global_basis
				var forward = shaft.z if mounted else shaft.x
				bolt.set_meta("launch_frame",Basis.looking_at(forward.normalized(),shaft.y.normalized()))
			if w == 40:
				start_pt = figure.joints.grip.to_global(figure.weapon_tip())
			Motion.animate(model, swing, swing.len)
			b.get_child(0).rotation.y = swing.heading
		if k in Structures.MUZZLES and is_instance_valid(b):
			var turret = b.get_child(0).get_child(0)
			turret.set_meta("firing", true)
			turret.remove_meta("still")
			swing.begin_angle = turret.get_meta("bearing", 0.)
			swing.azimuth = Devices.targeting(turret, dir)
			if unit.k == 108:
				turret.set_meta("last_barrel", -turret.get_meta("last_barrel", .107))
			start_pt = Structures.muzzle(turret, swing.azimuth)
			bolt.scale = Vector3.ONE * turret.global_basis.x.length() * (.67 if k == 49 else .91)
		if unit.k in [10, 32] and is_instance_valid(b):
			var launcher = b.get_child(0).get_child(0)
			launcher.set_meta("firing", true)
			launcher.set_meta("still", false)
			swing.begin_angle = swing.heading * launcher.get_meta("side_sign") if siege else launcher.get_meta("bearing", 0.)
			swing.aim = Devices.targeting(launcher, dir) + (swing.begin_angle if siege else 0.)
			swing.landing = landing * rate
			if siege:
				swing.len = (landing + .126) * rate
			start_pt = Devices.release_position(launcher, swing.aim, bolt if siege else null)
			bolt.scale = Vector3.ONE * launcher.global_basis.x.length()
		swing.muzzle = start_pt
		var end_pt = point(e.z) + Vector3.UP * .46
		enqueue(
			"shot",
			bolt,
			aim_time * rate,
			flight * rate,
			{
				"start": start_pt,
				"end": end_pt,
				"tint": swing.tint,
				"arc": .91 if siege else {0:.21, 3:.038, 5:.44, 6:.19, 7:.31}.get(kind,.126),
				"type": kind,
				"z": e.z
			}
		)
	wait = maxf(wait, maxf(landing + .204, aim_time + beats.y + .004) * rate)
	swing.contact = landing * rate
	return swing


func queue_cue(e, when):
	cues.append({"event": e, "time": tick + when})


func finish_spell(projectile = {}):
	var cast = g.pending_magic
	var skip = g.events.size()
	var resources = feedback.snapshot(g)
	var wards = history.ward_snapshot(g)
	sound.snapshot()
	g.finish_magic()
	journey.settle(self)
	history.record(g, cast.t, {}, null, wards)
	feedback.update_resources(self, resources)
	wait = .24 * shot_speed
	play_events("arrival", {}, shot_speed, skip, -1, projectile)
	# A delayed spell never starts a new move on the hero or its target.


func finish_fatigue():
	var skip = g.events.size()
	sound.snapshot()
	g.finish_fatigue(g.side)
	journey.settle(self)
	var loss = g.fatigue_loss()
	if loss:
		history.add(g, history.unit_label(g.heroes[g.side]), "受到", {"name": "疲劳伤害"}, -loss)
		wait = .38
		play_events("arrival", {}, shot_speed, skip)


var last_chime = -10.


func realm_chime():
	# Published layout and real effects use separate cooldowns. The new
	# tiles may already have occupants when the ribbon is displayed.
	if tick-last_chime < .32: return
	last_chime=tick
	sound.region_cue("rise")


func realm_effect(kind, z, dest = -1):
	rim.props.trigger(kind,z,tick,dest)
	sound.region_cue(kind,z)


func show_reaction(id, task, healing = false):
	var body = bodies.get(id)
	if not is_instance_valid(body) or not body.visible:
		return
	var piece = body.get_child(0).get_child(0)
	if not piece.has_meta("sculpt") or piece.has_meta("walking"): return
	var actor = piece.get_meta("sculpt")
	if actor.study and actor.race>=0 and not actor.wincing and not actor.hitting:
		actor.relief = healing
		actor.reaction = Vector2(task.time+task.get("hold",0.),(.31 if healing else .166)*shot_speed)


func cue(task):
	var e = task.event
	var z = e.z
	var p = point(z)
	if e.t == "arrival":
		if e.has("move") and e.move.has("silent") and e.move.id in bodies:
			var body = bodies[e.move.id]
			body.position = point(z)
			body.visible = not e.move.hidden
			if sun_shadow:
				sun_shadow.invalidate()
		if e.get("move",{}).get("silent",false):
			return
		if e.has("move") and e.kind=="mirror":
			rim.props.trigger(e.kind,z,tick,e.dest)
			sound.region_cue("arrival",z)
		elif e.kind != "":
			realm_effect(e.kind,z,e.dest)
		return
	if e.t == "silent_cast":
		finish_spell()
		return
	if e.t == "release_audio":
		sound.release(e.k, e.ranged, z)
		return
	if e.t == "weapon_audio":
		sound.weapon(e.weapon, e.phase, e.rate,z)
		return
	if e.t == "unit_audio":
		sound.unit(e.k,e.action,e.gain,z)
		return
	if e.get("source") == "地火":
		realm_effect("fire",z)
	elif e.get("source") == "魂火":
		realm_effect("soul",z)
	if e.t == "status_audio":
		var unit=g.units.get(z)
		if unit and unit.id==e.id and not g.hidden_at(z,0):
			sound.fx(e.key,-3.,1.,z)
		return
	if e.t == "travel_audio":
		sound.region_cue("arrival",z)
		return
	if e.t == "motion_audio":
		sound.fx(e.key,-4.,1.,z)
		return
	if e.t == "defence_audio":
		sound.fx(e.key,0.,1.,z)
		return
	if e.t == "armour":
		if e.flag:
			realm_effect("flag",z)
		if e.amount:
			sound.fx("armour",-1.,1.,z)
			if e.amount==e.before:
				sound.fx("armour_crack",-8.,1.,z)
			hud.armour_change(e)
			show_reaction(e.id,task)
			burst(p+Vector3.UP*.47,"91dfff",6)
		return
	if e.t == "exhaustion":
		finish_fatigue()
		return
	trace.append([e.t, z, e.get("dmg", 0), tick])
	if trace.size() > 96:
		trace.pop_front()
	if e.t == "break":
		hud.gear.fracture(e.id,e.swing.weapon_id,tick,shot_speed)
		held.erase(e.id)
		if is_instance_valid(e.swing.body) and bodies.get(e.id) == e.swing.body and g.units.has(z) and g.units[z].id == e.id:
			WeaponBreak.begin(self, task)
		return
	if e.t == "impact":
		var structure = e.get("landing",-1) in DB.BUILDINGS or e.get("wall",false)
		var deployment_hit = structure or e.get("landing",-1) in DB.ARMY
		if e.has("strike"):
			if e.has("attacker_id") and e.attacker_id in held and held[e.attacker_id].dur!=1:
				held.erase(e.attacker_id)
			if e.get("drum",false): realm_effect("drum",e.origin,z)
			impact.strike(self, task)
			if e.get("blocked_by",-1)>=0:
				status_fx.break_ward(self,bodies.get(e.blocked_by),point(e.origin) - p)
				show_reaction(e.blocked_by,task)
		if e.has("landing"):
			if e.landing in DB.SPELLS and not g.pending_magic.is_empty():
				var guarded = g.units.get(z) if e.has("origin") else null
				var had_ward = guarded and guarded.shield
				finish_spell(e if e.has("origin") else {})
				if had_ward and not guarded.shield:
					status_fx.break_ward(self,bodies.get(guarded.id),point(e.origin) - p)
			if e.landing in DB.ARMY or e.landing in DB.BUILDINGS:
				if z in g.grass and e.landing in DB.ARMY: realm_effect("grass",z)
				sound.unit(e.landing,"deploy",-4.,z)
				if e.landing in DB.ARMY and not e.get("phantom",false):
					sound.troop_line(e.landing,false,g.units[z].id if z in g.units else -1)
			elif e.get("wall", false):
				sound.unit(11,"deploy",-4.,z)
			elif e.landing in DB.WEAPONS:
				sound.weapon(e.landing, "equip", shot_speed,z)
			if animals and deployment_hit:
				deployment.raise_dust(self,z,shot_speed,structure)
			deployment.land(self, z, e.landing, shot_speed,not e.get("realm_travel",false))
		impact_time = tick
		ground_fx.set_shader_parameter("element", e.get("landing", -1))
		ground_fx.set_shader_parameter("impact", Vector2(p.x, p.z - .19))
		if e.has("origin"):
			var axis = point(e.origin).direction_to(p)
			var strength = float(e.get("level",0)) / impact.THRESHOLD
			ground_fx.set_shader_parameter("shock", Vector4(axis.x,axis.z,strength,1./shot_speed))
			impact.spray(self, z, e)
		elif deployment_hit:
			ground_fx.set_shader_parameter("shock", Vector4(0.,0.,float(structure),1./shot_speed))
		else:
			ground_fx.set_shader_parameter("shock", Vector4.ZERO)
			burst(p + Vector3.UP * .44, e.get("tint", "ffd47c"), 8)
		return
	if e.t == "trigger":
		sound.fx("trap",0.,1.,z)
		burst(p, e.tint, 11)
		return
	hud.life_change(e, 0.)
	var healing = e.t == "heal"
	var cl = "86ffae" if healing else "ff8566"
	if e.get("source") not in ["疲劳","献祭","消散","血契"]:
		floats.append({"z": z, "time": tick, "text": ("+" if healing else "−") + str(Game.displayed_amount(e)), "color": Color(cl)})
	if healing:
		sound.fx("spring" if e.has("provider_id") else "heal", -3.,1.,z)
		burst(p + Vector3.UP * .35, cl, 6)
		show_reaction(e.id,task,true)
		return
	impact.contact(self, task)
	if not e.dead and e.unit.k!=12 and e.get("source","")!="疲劳":
		sound.material(e.unit.k,"hurt",z)
	if task.get("heavy",false) and not (e.dead and e.unit.k==12):
		sound.fx("heavy",-1.,1.,z)
	if e.get("source") == "疲劳":
		sound.fx("fatigue")
	if e.dead and e.unit.k == 12:
		sound.music("")
		sound.fx("final")
	elif e.unit.k == 12 and e.get("source") != "疲劳":
		sound.fx("hurt" + str(e.unit.race), -1.)
	elif e.dead and e.unit.k in DB.ARMY:
		if e.get("source","") != "消散":
			sound.unit(e.unit.k,"loss",-3.,z)
		if not e.unit.phantom and e.get("source","") != "消散":
			sound.troop_line(e.unit.k,true)
	elif e.dead and e.unit.k in DB.BUILDINGS:
		sound.unit(e.unit.k,"loss",-2.,z)
	elif e.get("source") != "疲劳" and not task.has("strike"):
		sound.fx("hit", -4.,1.,z)
	if e.get("source", "") not in ["", "疲劳", "地火", "魂火"]:
		floats.append({"z": z, "time": tick, "text": e.source, "color": GOLD_FX, "label": true})
	var building = e.unit.k in DB.BUILDINGS
	var target = bodies.get(e.id)
	if target == null:
		return
	if e.dead:
		status_fx.set_veil(target.get_child(0), false)
		status_fx.break_ward(self,target)
		retired.append(target)
		bodies.erase(e.id)
		if e.unit.k == 12:
			# A lethal hero hit is public even in cover. Reveal only on
			# contact, when this node passes to the finale.
			target.show()
			enqueue("fall", target, task.time + task.hold - tick, impact.FALL,
				{"side": e.unit.s, "race": e.unit.race, "landed": false})
			return
	var wound = enqueue(
		"wound",
		target,
		minf(0., task.time - tick) + task.get("hold", 0.),
		(.291 if e.dead else .166) * shot_speed,
		{"dead": e.dead, "building": building, "heavy": impact.strength(e), "recipient": e.id}
	)
	var kick = impact.recoil(self,task,target)
	if not kick.is_zero_approx():
		wound.kick = kick
		wound.hold = task.hold
	if e.dead or building:
		burst(p + Vector3.UP * .32, "dfa868" if building else "ffad6e", 14 if e.dead else 5)


func burst(pt, color, n):
	if not animals:
		return
	for i in n:
		var angle = i * 2.39996
		var delta = Vector3(cos(angle) * (.28 + .12 * (i % 4)), .77 + .29 * (i % 3), sin(angle) * .419)
		debris.append([pt, delta, tick, shot_speed, Color(color) if i % 3 else Color("fff1c7")])


func show_order(z, spell, rate, skill = -1, cast_span = 0.):
	var source = bodies.get(g.heroes[g.side].id)
	if not is_instance_valid(source) or g.hidden_at(g.heroes[g.side].z,0):
		return {}
	var dir = point(z) - source.position
	dir.y = 0.
	var angle = Motion.order_angle(source, dir)
	var duration = (.345 + .018 * absf(angle)) * rate
	var release = clampf(SpellFX.LAUNCH * cast_span / duration,.34,.76) if cast_span>0. else .42
	var order = enqueue("cast", source, 0., duration, {"turn":angle,"spell":spell,"self_target":dir.is_zero_approx(),"skill":skill,"release":release})
	wait = maxf(wait, duration)
	return order


func play_events(t, attacker, rate, skip = 0, blocked_by = -1, projectile = {}):
	var first_film = films.size()
	var first_cue = cues.size()
	var springs = {}
	var keep = -1
	var previous_hands = {}
	if t == "card" and g.events.any(func(e): return e.t == "card" and e.k in DB.WEAPONS):
		var prior = bodies[g.heroes[g.side].id].get_child(0).get_child(0).get_meta("sculpt")
		for s in [1, -1]:
			var palm = prior.joints["palm" + str(s)].transform
			previous_hands[s] = palm.scaled_local(Vector3(s, 1., 1.))
	var hit_at = 0.
	# A staged spell resolves in a separate batch at landing. Only a public
	# projectile or swing can provide a direction for subsequent damage.
	var incoming = projectile
	var teleport = 71 if t == "return" else -1
	shot_speed = rate
	if t == "hit" and not attacker.is_empty():
		keep = attacker.id
		if attacker.w >= 0:
			held[keep] = attacker
	var triggered = {}
	for event in g.events.slice(skip):
		if event.t=="walk" and event.has("triggered"):
			var dest = event.path.back()
			if dest in mechanisms:
				triggered[dest] = mechanisms[dest]
				mechanisms.erase(dest)
	sync(keep)
	var guards = g.protection.duplicate()
	g.protection.clear()
	for i in range(skip, g.events.size()+1):
		while not guards.is_empty() and guards[0].index <= i:
			var guard = guards.pop_front()
			if not g.private_event(guard,0): queue_cue(guard,hit_at)
		if i == g.events.size():
			break
		var e = g.events[i]
		if g.private_event(e,0):
			if e.t == "walk":
				e.silent = true
				hit_at += .22*rate
				var dest = e.path.back()
				if dest in triggered:
					triggered[dest].queue_free()
					triggered.erase(dest)
				queue_cue({"t":"arrival","kind":"","z":e.path.back(),"move":e},hit_at)
				wait = maxf(wait,hit_at)
			elif e.t=="hit" and e.dead and e.id in bodies:
				bodies[e.id].queue_free()
				bodies.erase(e.id)
				hud.vitals.erase(e.id)
			continue
		match e.t:
			"crystal":
				sound.fx("charge", -3.)
				burst(point(e.z) + Vector3.UP * .86, "ffd65d", 13)
			"swing":
				incoming = {}
				# A festival reaction can swing during a move, relic use or
				# another unit's attack. Keep the original weapon snapshot.
				var striker=attacker
				if striker.get("id")!=e.id:
					striker=hud.prior_units.get(e.id)
					if not striker:striker=g.V.find(g,e.id)
				if not striker or e.id not in bodies:continue
				var swing = prepare_strike(e, striker, rate)
				hit_at = swing.contact
				if swing.card_id == 12 and swing.weapon_id in DB.WEAPONS:
					# Snapshot the original item. Its last point can already be
					# spent in Battle even though the bow hasn't fired yet.
					for beat in Motion.weapon_beats(swing):
						queue_cue({"t": "weapon_audio", "phase": beat[0], "weapon": swing.weapon_id,
							"z": e.a, "rate": rate}, beat[1])
				else:
					# Even across a long frame, the release must precede the hit.
					var release_at = Motion.troop_release(swing.release,swing.ranged)
					queue_cue({"t": "release_audio", "k": swing.card_id, "ranged": swing.ranged, "z": e.a}, release_at)
				queue_cue({"t": "impact", "z": e.z, "strike": swing.style, "blocked_by":blocked_by,
					"weapon": swing.weapon_id if swing.card_id == 12 else swing.weapon, "actor": swing.k, "tint": swing.tint,
					"weapon_id":striker.w, "attacker_id":e.id, "origin":e.a, "drum":e.drum}, hit_at)
				incoming = cues.back().event
				if e.id in held:
					hud.gear.swing(striker,tick,hit_at)
					if striker.dur == 1 and g.heroes[striker.s].w < 0:
						var snap = hit_at + .066 * rate
						queue_cue({"t": "break", "z": e.a, "id": e.id, "swing": swing}, snap)
						wait = maxf(wait, snap + WeaponBreak.DURATION * rate)
			"walk":
				incoming = {}
				var dest = e.path.back()
				var start_at = hit_at + .078 * rate if hit_at > 0 or t == "arrival" else 0.
				var mover = bodies.get(e.id)
				if mover == null:
					continue
				if e.get("blink",false): teleport = 71
				if mover.get_meta("card") in DB.ARMY and teleport not in SpellFX.TELEPORT and t in ["walk","step"]:
					queue_cue({"t":"unit_audio","k":mover.get_meta("card"),"action":"move","gain":-7.,"z":dest},start_at)
				if teleport in SpellFX.TELEPORT:
					hit_at = SpellFX.duration(teleport) * rate
					SpellFX.transit(self, teleport, mover, dest, hit_at)
					queue_cue({"t": "impact", "z": dest, "landing": teleport,
						"realm_travel":t=="travel",
						"tint": deployment.tint(teleport).to_html(false)}, hit_at)
					wait = maxf(wait, hit_at + .24 * rate)
					teleport = -1
				else:
					if mover.get_meta("card")==12 and t in ["walk","step"]:
						sound.fx("place",-9.,1.34,dest)
					var fly = mover.get_meta("card") in Game.FLY
					var mesh = mover.get_child(0).get_child(0)
					# A bonus step emits a walk event. A summoned phantom doesn't.
					var forced = t not in ["walk", "step", "travel"]
					var duration = Gait.DISPLACEMENT_SECONDS if forced else Gait.seconds_per_tile(mesh)
					var length = duration * rate * e.path.size()
					var itinerary = enqueue(
						"move",
						mover,
						start_at,
						length,
						{"path": e.path, "flight": fly, "source": mover.position, "forced": forced}
					)
					if not forced:
						var points = []
						for cell_id in e.path:
							points.append(point(cell_id))
						Gait.prepare(itinerary, points, rate)
						length = itinerary.len
						itinerary.initial_roll = mesh.get_meta("roll", Vector2.ZERO)
						# A voluntary step can start before a heal pulse finishes.
						# Only a commanded step takes ownership from the upper body.
						# Knockback retains the original strike's guard pose.
						if mesh.has_meta("sculpt"):
							mesh.get_meta("sculpt").reaction = Vector2.ZERO
						mesh.set_meta("walking", true)
						mesh.position.y = 0.
					wait = maxf(wait, start_at + length + .012 * rate)
					hit_at = start_at + itinerary.get("arrival", length)
					if forced:
						queue_cue({"t":"motion_audio","key":"repel","z":e.origin},start_at)
						queue_cue({"t":"motion_audio","key":"land","z":dest},hit_at)
				var kind = ""
				if e.id in g.realm.halted and dest in g.realm.cells:
					kind = "ice"
				if t == "travel":
					var effect = "mirror" if e.get("blink",false) else "rail"
					queue_cue({"t":"arrival","kind":effect,"z":e.origin,"dest":dest},start_at)
					if effect=="mirror": kind=effect
					else: queue_cue({"t":"travel_audio","z":dest},hit_at)
				if e.origin in g.grass:
					queue_cue({"t":"arrival","kind":"grass","z":e.origin,"dest":dest},start_at)
				if dest in g.grass:
					kind = "grass"
				queue_cue({"t":"arrival","kind":kind,"z":dest,"dest":e.origin,"move":e},hit_at)
				if dest in triggered:
					var obj = triggered[dest]
					triggered.erase(dest)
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
				if t == "card" and (e.k in DB.ARMY or e.k in DB.BUILDINGS):
					show_order(e.z, false, rate)
				sound.fx("card")
				var obj = bodies.get(e.get("id", g.units[e.z].id if g.units.has(e.z) else -1))
				if obj and e.k in DB.WEAPONS:
					var transition=hud.gear.transitions.get(g.heroes[g.side].id,{})
					var origin=transition.origin if transition.get("fly",false) else Vector2.INF
					enqueue("equip",obj,0.,.82*rate,{"hands":previous_hands,"origin":origin})
					wait = maxf(wait, .82 * rate)
				elif obj:
					# Reveal the incoming piece as the hero raises a hand. The
					# contact frame still coincides with the ground pulse.
					obj.get_child(0).scale = Vector3.ONE * board_scale() * .01
					enqueue("deploy", obj, 0., .267 * rate, {"building": e.k in DB.BUILDINGS})
				wait = maxf(wait, .285 * rate)
				var landing = .82 * Model.Sculpt.CATCH if e.k in DB.WEAPONS else .182
				queue_cue({"t": "impact", "z": e.z, "landing": e.k, "phantom": e.has("id") and e.k == 4}, landing * rate)
			"skill", "effect":
				incoming = {}
				var k = e.k if e.t == "effect" else SpellFX.SKILLS[e.race]
				if g.side==1 and (g.hidden_at(e.z,0) or (k==119 and g.unscouted(e.z,0))):
					if not g.pending_magic.is_empty():
						hit_at = SpellFX.duration(k)*rate
						queue_cue({"t":"silent_cast","z":e.z},hit_at)
						wait = maxf(wait,hit_at)
					continue
				if k in [13, 14, 175] and mechanisms.has(e.z):
					var clamp0 = mechanisms[e.z]
					enqueue("set_trap", clamp0, 0., .224 * rate, {"base": clamp0.scale})
				if e.t == "skill":
					sound.announce("skill", g.side)
				sound.fx("magic", -9., 1.09 if k in SpellFX.FLYING else .88)
				hit_at = SpellFX.duration(k, g.dist(g.heroes[g.side].z, e.z)) * rate
				var order = show_order(e.z,true,rate,e.race if e.t=="skill" else -1,hit_at)
				if k in SpellFX.TELEPORT:
					teleport = k
				else:
					if k not in [13, 14, 175]:
						SpellFX.summon(self, k, e.z, hit_at, order)
					queue_cue(
						{"t": "impact", "z": e.z, "landing": k, "wall": e.t == "skill" and e.race == 1,
						 "tint": deployment.tint(k).to_html(false)}, hit_at
					)
					if k in SpellFX.FLYING and not order.is_empty() and e.z in g.units and g.units[e.z].s != g.side:
						cues.back().event.origin = g.heroes[g.side].z
				wait = maxf(wait, hit_at + .24 * rate)
			"hit", "heal":
				if e.t == "heal" and e.has("provider_id"):
					queue_spring(e, springs, hit_at, rate)
				queue_cue(e, hit_at)
				if e.t == "hit" and e.source == "" and not incoming.is_empty():
					impact.bind_spray(cues.back(), incoming)
				wait = maxf(wait, hit_at + (.31 if e.get("dead", false) else .183) * rate)
	if t == "end" and g.pending_fatigue:
		queue_cue({"t": "exhaustion", "z": g.heroes[g.side].z}, feedback.deal_time() + feedback.FATIGUE_DURATION)
	if t != "arrival" or not g.fatigue_loss():
		structure_motion(hit_at, rate)
	sound.bind_defences(self,first_cue)
	impact.schedule(self, first_cue, first_film, rate)
	if t != "arrival":
		advance_visuals()


# A trigger belongs to the actual provider, not every nearby building.
func structure_motion(delay, rate):
	for id in g.active_structures:
		var body = bodies.get(id)
		if not body:
			continue
		var k = body.get_meta("card")
		if k in DB.BUILDINGS:
			for u in g.units.values():
				if u.id==id:
					if sound.public_work(g,u):
						queue_cue({"t":"unit_audio","k":k,"action":"work","gain":-7.,"z":u.z},delay)
					break
		if k in [25, 10]:
			continue
		body.get_child(0).get_child(0).set_meta("pulse", Vector2(tick + delay, .43 * rate))


# One pulse per actual provider in this event batch. Life and floating
# numbers remain exclusively owned by the original heal cue.
func queue_spring(event, springs, delay, rate):
	var source = bodies.get(event.provider_id)
	if not is_instance_valid(source) or source.get_meta("card") != 25:
		return
	var mesh = source.get_child(0).get_child(0)
	if not springs.has(event.provider_id):
		springs[event.provider_id] = true
		mesh.set_meta("pouring", true)
		mesh.set_meta("still", false)
		enqueue("pour", mesh, delay, .414 * rate)
	if animals:
		var mote = model.healing_spark()
		world.add_child(mote)
		mote.visible = false
		var a = mesh.to_global(Devices.SPRING)
		var b = point(event.z) + Vector3.UP * .48
		mote.rotation.y = atan2(a.z - b.z, b.x - a.x)
		enqueue("blessing", mote, delay, .352 * rate, {"start": a, "end": b})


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
		cue(task)
	for i in range(films.size() - 1, -1, -1):
		var f = films[i]
		var o = f.body
		if not is_instance_valid(o) or o.is_queued_for_deletion():
			films.remove_at(i)
			continue
		if f.has("kick"):
			impact.recoil_pose(f, tick)
		if tick < f.at:
			continue
		var elapsed = impact.sample(f, tick)
		# Subtraction at the exact end tick can round below the duration.
		if elapsed >= f.len - .000001:
			elapsed = f.len
		var u = clampf(elapsed / f.len, 0., 1.)
		var wave = sin(u * PI)
		match f.kind:
			"swing":
				var mesh = o.get_child(0).get_child(0)
				var t = elapsed / f.release
				var recoil = sin(minf(1., t / .74) * PI)
				if f.has("aim"):
					Devices.fire(mesh, f, elapsed)
				elif f.has("azimuth"):
					var facing = lerp_angle(f.begin_angle, f.azimuth, smoothstep(.0, .83, t))
					mesh.set_meta("bearing", facing)
					var loaded = 1. if t < 1. else smoothstep(f.release+.6*(f.len-f.release), f.len, elapsed)
					Structures.aim(mesh, facing, recoil, loaded)
					if u >= 1.:
						mesh.remove_meta("firing")
				else:
					Motion.animate(model, f, elapsed)
			"pour":
				Devices.flow(o, tick * 3. if animals else 0., wave)
				if u >= 1.:
					o.remove_meta("pouring")
			"dust":
				deployment.dust_frame(self,f,u)
			"ward_pop":
				o.material_override.set_shader_parameter("rupture",u)
				if u >= 1.: o.queue_free()
			"fragments":
				SpellFX.shatter(f, u)
			"spell":
				SpellFX.sample(self, f, u)
			"blink":
				SpellFX.blink(f, u)
			"blessing":
				o.visible = true
				o.position = f.start.lerp(f.end, u) + Vector3.UP * .23 * wave
				o.scale = Vector3.ONE * (.01 + wave)
				if u >= 1.:
					o.queue_free()
			"set_trap":
				if o.get_meta("k") == 13:
					Devices.clamp_trap(o, u, true)
				else:
					Structures.bind(o, u, true)
				o.scale = f.base * (.14 + .86 * smoothstep(.0, .72, u))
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
						if u<.18 and o.has_meta("launch_frame"):
							o.basis = o.get_meta("launch_frame").slerp(o.basis,smoothstep(0.,.18,u))
				if f.type == 5:
					o.rotate_object_local(Vector3.FORWARD, .39 * sin(u * TAU))
				elif f.type == 7:
					o.rotate_object_local(Vector3.RIGHT, TAU * u)
				if u >= 1.:
					o.queue_free()
			"move":
				if f.has("segments"):
					Gait.sample(model, f, u)
				else:
					var step = u * f.path.size()
					var idx = mini(floori(step), f.path.size() - 1)
					var t = step - idx
					var a = f.source if idx == 0 else point(f.path[idx - 1])
					var b = point(f.path[idx])
					# A push or return travels directly, with no footfall cycle.
					o.position = a.lerp(b, t)
					var pivot = o.get_child(0)
					var lift = (.32 if f.flight else .039) * wave
					var dir = a.direction_to(b)
					pivot.position = Vector3.UP * lift
					pivot.rotation.z = -dir.x * .19 * wave + sin(t * TAU) * .043
					if not f.has("heading"):
						f.heading = pivot.rotation.y
					pivot.rotation.y = f.heading - dir.z * .26 * wave
					o.get_child(1).scale = Vector3.ONE * (1. - lift * .59)
					if u >= 1.:
						pivot.position = Vector3.ZERO
						pivot.rotation.y = f.heading
						pivot.rotation.z = 0.
						o.get_child(1).scale = Vector3.ONE
			"trigger":
				if f.trap == 13:
					Devices.clamp_trap(o, u)
				else:
					Structures.bind(o, u, false)
				o.scale = f.base * maxf(.001, 1. - smoothstep(.6, 1., u))
				if u >= 1.:
					retired.erase(o)
					o.queue_free()
			"disarm":
				WeaponBreak.sample(f, u)
			"equip":
				var rig=o.get_child(0).get_child(0).get_meta("sculpt")
				rig.catch_weapon(u,f.hands)
				if f.origin!=Vector2.INF and u<rig.CATCH:
					var grip=rig.joints.grip.global_position
					var source=Plane(Vector3.UP,grip.y).intersects_ray(cam.project_ray_origin(f.origin),cam.project_ray_normal(f.origin))
					if source==null: source=grip
					var k=u/rig.CATCH
					var shift=(source-grip)*(1.-smoothstep(0.,1.,k))
					for joint in ["grip","second","string1","string-1","ammo"]:
						if joint in rig.joints: rig.joints[joint].global_position+=shift
			"deploy":
				var growth = lerpf(.01, 1., smoothstep(.04, .59, u))
				o.get_child(0).scale = Vector3.ONE * board_scale() * growth
				var rise = .01 + smoothstep(0., .82, u) * .99
				if f.building:
					if o.get_meta("card") == 25:
						var pool = o.get_child(0).get_child(0)
						pool.set_meta("pouring", true)
						Devices.flow(pool, 0., 0., smoothstep(.12, 1., u))
						if u >= 1.:
							pool.remove_meta("pouring")
					if o.get_meta("card") == 10:
						var gun = o.get_child(0).get_child(0)
						gun.set_meta("firing", true)
						Devices.archery(gun, -.48 * (1. - rise), .57 * rise, false, 0.)
						if u >= 1.:
							gun.remove_meta("firing")
					if o.get_meta("card") not in [10, 25]:
						var structure = o.get_child(0).get_child(0)
						structure.set_meta("firing", true)
						Structures.cycle(structure, 0., wave)
						if u >= 1.:
							structure.remove_meta("firing")
					var fall = maxf(0., 1. - pow(u / .68, 2.))
					o.get_child(0).position.y = .41 * fall
					o.get_child(1).scale = Vector3.ONE * (1. - .66 * fall)
				else:
					var drop = maxf(0., 1. - pow(u / .68, 2.))
					o.get_child(0).position.y = drop * .52
					o.get_child(0).rotation.z = -.12 * drop
					o.get_child(1).scale = Vector3.ONE * (1. - .68 * drop)
					var actor = o.get_child(0).get_child(0).get_meta("sculpt")
					if actor.study: actor.Character.land(actor,u)
				o.rotation.y = (0. if f.building else .21 * wave)
			"fall":
				impact.Finale.sample(self, f, u)
			"wound":
				if o.get_meta("card") in [12,4]:
					var struck = o.get_child(0).get_child(0)
					if struck.has_meta("sculpt"):
						struck.get_meta("sculpt").hurt(u, f.heavy, false, f.dead)
				var device = f.building or Model.ExpansionArt.body(o.get_meta("card")) == 32
				if not f.has("kick"):
					o.rotation.z = wave * (.027 if device else .175 + .134 * f.heavy)
				if device and f.dead:
					Devices.collapse(o.get_child(0).get_child(0), u)
					if u >= 1.:
						retired.erase(o)
						o.queue_free()
				elif f.dead:
					o.scale = Vector3(1., 1., 1.).lerp(
						Vector3(.91, .01, .91) if f.building else Vector3(.16, .16, .16), u * u
					)
					if not f.building:
						o.rotation.x = u * 1.38
					if u >= 1.:
						retired.erase(o)
						o.queue_free()
				elif device:
					var part = o.get_child(0).get_child(0)
					match o.get_meta("card"):
						10:
							part.set_meta("firing", u < 1.)
							Devices.archery(part, part.get_meta("bearing", 0.), .57, false, wave)
						25:
							part.set_meta("pouring", u < 1.)
							Devices.flow(part, 0., wave * .37)
						32:
							model.turn(part, "arm", Vector3.BACK, .094 * wave)
							model.turn(part, "stone", Vector3.BACK, .094 * wave)
						_:
							part.set_meta("firing", true)
							Structures.cycle(part, 0., wave)
					if u >= 1.:
						part.remove_meta("firing")
						part.remove_meta("pouring")
			"cast":
				Motion.signal_order(o, f.turn, f.spell, f.self_target, u, f.get("skill",-1), f.get("release",.42))
		if u >= 1.:
			films.remove_at(i)
	while not debris.is_empty() and tick - debris[0][2] > .58:
		debris.pop_front()
