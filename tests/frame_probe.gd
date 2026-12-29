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
var scene_times = []
var trials = {}
var scene_ready = []
var footprint = []
var switch_start = 0
var errors = 0
var pending_actors = []
const REPEATS = 10


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func scene(theme):
	var at=Time.get_ticks_usec()
	switch_start=at
	m.start(201,theme)
	m.clear_focus()
	m._process(3.)
	setup[str(theme)]=Time.get_ticks_usec()-at
	scene_times.append([theme,setup[str(theme)]])


func segment(label,frames,action=Callable(),dt=1./60.):
	var values=[]
	var last=Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var start=Time.get_ticks_usec()
		if action.is_valid():
			action.call(i)
		m._process(dt)
		var app=Time.get_ticks_usec()-start
		# A covered macOS window can skip render passes entirely.
		# Force exactly one frame per sample, without presenting it.
		RenderingServer.force_draw(false,dt)
		var end=Time.get_ticks_usec()
		if i==0 and switch_start:
			# First submitted frame after the fixture's setup and model sync.
			scene_ready.append([label,start-switch_start,end-switch_start])
			switch_start=0
		if label == "warm" and i == 0:
			first_frame = end - started
		# Each entry stores wall time and update time (microseconds), calls and primitives.
		values.append([end - last, app,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		last=end
	footprint.append([label,get_node_count(),OS.get_static_memory_usage(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)])
	if label not in rows: rows[label]=[]
	rows[label].append_array(values)
	trials[label] = trials.get(label,0)+1
	if trials[label]==1: print("PROBE ",label," ",values.size()," ",values[0])


# Run on a settled board. Count the command and creation frame, as well
# as the following renders. Reset only the fixture between repetitions.
func require(ok, label):
	if not ok:
		errors += 1
		push_error("Missing probe transition: "+label)


func dispose(z):
	var id = g.units[z].id
	g.units.erase(z)
	m.bodies[id].queue_free()
	m.bodies.erase(id)


func deploy(i):
	if i: return
	g.players[0].energy = 10
	g.players[0].hand = [4]
	m.command("card",0,38)


func batch(i):
	if i: return
	for z in [20,21,22,23,24,29,30,31,32,33,39,41,47,48,49,50,51,56,57,58,59,60]:
		if g.free_cell(z):
			g.spawn([4,5,8,42,145,143,30,6][z%8],int(z%9>4),z)
			pending_actors.append(z)
	m.sync()


func same_board():
	scene(4)
	await segment("city_start",12)
	for n in REPEATS:
		await segment("deploy",20,deploy,.05)
		require(38 in g.units and g.units[38].k==4 and m.wait<=0.,"deploy")
		if 38 in g.units: dispose(38)
		m.sync()
		await segment("clear_unit",3)
		await segment("batch",9,batch)
		require(pending_actors.size()>=14,"batch")
		await segment("crowd_deploy",20,deploy,.05)
		require(38 in g.units and g.units[38].k==4 and m.wait<=0.,"crowded deploy")
		if 38 in g.units: dispose(38)
		for z in pending_actors: dispose(z)
		pending_actors.clear()
		m.sync()
		await segment("clear_batch",4)
	scene(0)
	g.obstacles=[]
	g.grass=[38,40]
	var foe=g.spawn(4,1,40)
	m.sync()
	await segment("forest_start",14)
	var hero=g.heroes[0]
	for n in REPEATS:
		for step in [["enter",38,true,false],["scout",39,false,true],["retreat",38,true,false],["leave",37,false,false]]:
			hero.ap=3
			await segment(step[0],24,func(i):
				if not i: m.command("walk",hero.z,step[1]),.05)
			require(hero.z==step[1] and m.wait<=0. and m.cues.is_empty(),str([step[0],hero.z,m.wait,m.cues.size()]))
			require(m.bodies[hero.id].get_child(0).get_meta("veiled",false)==step[2],step[0]+" veil")
			require(m.bodies[foe.id].visible==step[3],step[0]+" scout")
		# Exercise the visual change of plots, independent of turn length.
		await segment("reseed",16,func(i):
			if not i: g.grass=[29,51],.05)
		require(m.rim.props.tiles.has(29) and m.bodies[foe.id].visible,"old grass retired")
		await segment("regrow",16,func(i):
			if not i: g.grass=[38,40],.05)
		require(m.rim.props.tiles.has(40) and not m.bodies[foe.id].visible,"fresh cover")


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
	RenderingServer.render_loop_enabled = false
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
	var ai = actions.duplicate(true)
	await same_board()
	if errors:
		quit(1)
		return
	var file = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	if not file:
		printerr("Unable to write probe file")
		quit(1)
		return
	file.store_string(JSON.stringify({
		"engine": Engine.get_version_info().string, "size": str(root.size),
		"device": RenderingServer.get_video_adapter_name(), "setup": setup, "frames": rows,
		"ready":scene_ready,"footprint":footprint,
		"ai": ai, "trials":trials, "nodes":get_node_count(),"scenes":scene_times, "crowd": crowd, "first_frame": first_frame
	}))
	file.close()
	RenderingServer.render_loop_enabled=true
	Engine.max_fps=120
	print("PROBE_OK")
	m.finish()
