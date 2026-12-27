extends SceneTree
## Run with a release bundle and -s /absolute/path/to/this/file -- /path/to/output.json.
## Simulate fixed ticks, but sample real intervals between rendered frames.
var m
var g
var rows = {}
var setup = {}
var actions = []
var started
var first_frame


func _initialize():
	OS.set_environment("FJ_TEST","1")
	call_deferred("run")


func scene(theme):
	var at=Time.get_ticks_usec()
	m.start(201,theme)
	m.clear_focus()
	m._process(3.)
	setup[str(theme)]=Time.get_ticks_usec()-at


func segment(label,frames,action=Callable()):
	var values=[]
	var last=Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var start=Time.get_ticks_usec()
		if action.is_valid():
			action.call(i)
		m._process(1./60.)
		var app=Time.get_ticks_usec()-start
		await RenderingServer.frame_post_draw
		var end=Time.get_ticks_usec()
		if label == "warm" and i == 0:
			first_frame = end - started
		# Each entry stores wall time and update time (microseconds), calls and primitives.
		values.append([end - last, app,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		last=end
	rows[label]=values
	print("PROBE ",label," ",values.size()," ",values[0])


func weapon_frame(i):
	if i in [0,128,360]:
		var k = 3 if i == 128 else 1
		g.players[0].hand=[k]
		g.players[0].energy=10
		if m.wait>0.: push_error("overlap")
		m.command("card",0,37)
	if i in [56,185,418]:
		var hero=g.heroes[0]
		hero.ap=3
		hero.used=0
		if m.wait>0.: push_error("overlap")
		m.command("hit",37,38)


func ai_frame(i):
	if i==0:
		g.side=1
		g.players[1].hand=[15,5,21]
		g.players[1].energy=3
		g.heroes[1].ap=0
		if m.wait>0.: push_error("overlap")


func run():
	if OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless":
		printerr("A graphics device and an output JSON path are required")
		quit(1)
		return
	started = Time.get_ticks_usec()
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.executed.connect(func(cmd): actions.append(cmd))
	m.profile.volatile_mode=true
	g=m.g
	m.quiet=false
	m.haste=false
	m.animals=true
	m.layout=1
	scene(4)
	await segment("warm",45)
	await segment("idle",100)
	var unit=g.spawn(4,1,38)
	unit.hp=100
	m.sync()
	await segment("weapons",485,weapon_frame)
	if actions.map(func(a): return a[0]) != ["card", "hit", "card", "hit", "card", "hit"]:
		push_error("Incomplete weapon sequence")
	actions.clear()
	scene(6)
	g.realm.cells=[30,50]
	g.realm.forecast=[23,57]
	for z in [20,21,22,23,24,29,30,31,32,33,39,41,47,48,49,50,51,56,57,58,59,60]:
		if g.free_cell(z):
			var actor=g.spawn([4,5,8,42,145,143,30,6][z%8],int(z%9>4),z)
			actor.plate=1
			actor.ap=2
	m.sync()
	var crowd = g.units.size()
	await segment("spawn",25)
	await segment("crowd",100)
	await segment("pan",110,func(i):
		m.zoom_goal=1.+.42*sin(PI*i/110.)
		m.pan_offset=Vector3(sin(i*.06)*.6,0.,.4*cos(i*.06)))
	await segment("terrain",100,func(i):
		if i%26==0: m.realm_effect("drum",30,31))
	scene(0)
	g.grass=[29,51]
	g.spawn(4,1,51)
	for z in [20,21,24,30,31,33,39,40,41,47,48,49]:
		if g.free_cell(z): g.spawn(5,int(z%9>4),z)
	m.sync()
	await segment("conceal",95)
	scene(3)
	g.spawn(4,0,41)
	m.sync()
	await segment("ai",182,ai_frame)
	if actions.is_empty() or actions[0][0] != "card" or m.ai_failures:
		push_error("Missing AI card play")
	var file = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	if not file:
		printerr("Unable to write probe file")
		quit(1)
		return
	file.store_string(JSON.stringify({
		"engine": Engine.get_version_info().string, "size": str(root.size),
		"device": RenderingServer.get_video_adapter_name(), "setup": setup, "frames": rows,
		"ai": actions, "crowd": crowd, "first_frame": first_frame
	}))
	file.close()
	print("PROBE_OK")
	m.finish()
