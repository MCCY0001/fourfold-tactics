extends SceneTree
## Identical external script for each release, timer rows: [wall µs, app µs, calls, primitives].
## Game --resolution 1600x900 --disable-vsync -s /path/region_profile.gd -- /output run_id [arena IDs]
var selection = []
var m
var g
var segments = {}
var setup = {}
var units = {}
var started
var boot_us
var stem
var dest


func _initialize():
	var args = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.size() < 2:
		printerr("Run with a display and -- /output/path run_id")
		quit(1)
		return
	stem = args[0].path_join(args[1])
	DirAccess.make_dir_recursive_absolute(args[0])
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	for j in range(2, args.size()):
		if not args[j].is_valid_int() or int(args[j]) not in range(8):
			printerr("Invalid arena ", args[j])
			quit(1)
			return
		selection.append(int(args[j]))
	if selection.is_empty():
		selection = range(8)
	call_deferred("run")


func segment(label, count, move = false):
	var rows = []
	var last = Time.get_ticks_usec()
	for i in count:
		await process_frame
		var tick = Time.get_ticks_usec()
		if move:
			m.zoom_goal = 1. + .61 * sin(i * PI / count)
			m.pan_offset = Vector3(sin(i * .047) * 1.5, 0., cos(i * .047) * 1.3)
		m._process(1. / 60.)
		var app = Time.get_ticks_usec() - tick
		await RenderingServer.frame_post_draw
		var now = Time.get_ticks_usec()
		if label == "first" and i == 0:
			boot_us = now - started
		rows.append(
			[
				now - last,
				app,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			]
		)
		last = now
	segments[label] = rows
	units[label] = g.units.size()
	print(label, " ", g.units.size(), " ", rows[count / 2])


func capture(theme):
	segments = {}
	units = {}
	setup = {}
	dest = stem + "-" + str(theme) + ".json"
	started = Time.get_ticks_usec()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode = true
	if "guide_enabled" in m.profile:
		m.profile.guide_enabled = false
	m.quiet = true
	m.haste = false
	m.animals = true
	m.handheld = true
	m.touch.position = Vector2(-200, -200)
	m.profile.hero = 2
	m.deck = 9
	m.opponent = 14
	g = m.g
	for mode in [1, 2, 0]:
		var begin = Time.get_ticks_usec()
		m.layout = mode
		m.start(412, theme)
		assert(g.terrain == theme and g.mode == mode)
		m.clear_focus()
		m._process(3.)
		m.hud.dismiss_preview()
		m.wait = 0.
		setup[str(mode)] = Time.get_ticks_usec() - begin
		await segment("first" if mode == 1 else "load" + str(mode), 55)
		await segment("idle" + str(mode), 240)
		for z in [
			19,
			21,
			23,
			25,
			28,
			29,
			30,
			31,
			32,
			33,
			34,
			38,
			39,
			41,
			42,
			46,
			47,
			48,
			49,
			50,
			51,
			52,
			55,
			57,
			59,
			61
		]:
			if g.free_cell(z):
				var actor = g.spawn([4, 5, 9, 42, 145, 143, 30, 6][z % 8], int(z % 9 > 4), z)
				actor.plate = 1
				actor.ap = 2
		m.sync()
		await segment("settle" + str(mode), 45)
		await segment("crowd" + str(mode), 240)
		if mode == 1:
			await segment("pan", 240, true)
			m.scenic = true
			await segment("pullback", 90)
			await segment("vista", 240)
			m.scenic = false
			m.zoom_goal = 1.
			m.pan_offset = Vector3.ZERO
			m.animals = false
			await segment("reset", 90)
			await segment("still", 240)
			m.animals = true
	var f = FileAccess.open(dest, FileAccess.WRITE)
	if not f:
		printerr("Cannot write ", dest)
		quit(1)
		return
	f.store_string(
		JSON.stringify(
			{
				"engine": Engine.get_version_info().string,
				"device": RenderingServer.get_video_adapter_name(),
				"size": str(root.size),
				"render": RenderingServer.get_current_rendering_method(),
				"units": units,
				"setup": setup,
				"boot": boot_us,
				"frames": segments
			}
		)
	)
	f.close()
	print("ARENA_PROFILE_OK ", theme)
	m.sound.release_audio()
	m.queue_free()
	await process_frame


func run():
	for theme in selection:
		await capture(theme)
	print("REGION_PROFILE_OK ", selection.size())
	quit()
