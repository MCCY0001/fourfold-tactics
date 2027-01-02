extends SceneTree
## Pilot acceptance: drive ordinary game commands, then sample the actual joints.
## Run once with a graphics device too: the dummy renderer has no instance data.
const D = preload("res://src/world/board_devices.gd")
var m
var g
var checks = 0
var failures = 0
var gpu = DisplayServer.get_name() != "headless"


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func fresh():
	m.start(67, 0)
	m.wait = 0.
	m.feedback.settle()
	g = m.g


func actor(unit):
	return m.bodies[unit.id].get_child(0).get_child(0)


func films(kind):
	return m.films.filter(func(f): return f.kind == kind)


func advance(dt):
	m.tick += dt
	m.advance_visuals()


func pose_of(mesh, group):
	var a = mesh.get_meta("parts")[group][1][0]
	return mesh.multimesh.get_instance_transform(a[0])


func restored(mesh, group):
	var batch = mesh.get_meta("parts")[group][1]
	for part in batch:
		if not mesh.multimesh.get_instance_transform(part[0]).is_equal_approx(part[1]):
			return false
	return true


func hero_walk(side, offset):
	fresh()
	g.side = side
	var unit = g.heroes[side]
	var body = m.bodies[unit.id]
	var mesh = actor(unit)
	var a = unit.z
	if abs(offset) == 1:
		# Allow backing up without walking off the board.
		g.units.erase(a)
		a = 40
		unit.z = a
		body.position = m.point(a)
		g.units[a] = unit
	unit.ap = 3
	var dest = a + offset
	m.command("walk", a, dest)
	var steps = films("move")
	check(steps.size() == 1 and unit.z == dest and unit.ap == 2, "one action " + str([side, offset]))
	if steps.is_empty():
		return
	var f = steps[0]
	check(
		(
			f.has("segments")
			and is_equal_approx(f.travel_time, (.47 if unit.race == 6 else .41) * (.46 if m.haste else 1.))
		),
		"step time"
	)
	check(f.wind_time > 0. and f.plant_time > 0. and f.len > f.arrival + f.plant_time, "turn and plant")
	advance(f.wind_time * .5)
	check(body.position.is_equal_approx(m.point(a)), "turn before push-off")
	var pivot = body.get_child(0)
	var start_yaw = pivot.rotation.y
	advance(f.wind_time * .5)
	check(absf(start_yaw) < absf(pivot.rotation.y), "ease into heading")
	var forward = mesh.global_basis.x
	forward.y = 0.
	check(forward.normalized().dot(m.point(a).direction_to(m.point(dest))) > .998, "face destination")
	advance(f.travel_time * .25)
	check(
		not body.position.is_equal_approx(m.point(dest)) and not body.position.is_equal_approx(m.point(a)),
		"advance continuously"
	)
	if gpu:
		var a0 = pose_of(mesh, "leg1")
		check(not restored(mesh, "leg1") and not restored(mesh, "tail"), "heel and tail follow step")
		advance(f.travel_time * .5)
		check(not a0.is_equal_approx(pose_of(mesh, "leg1")), "alternate support")
	advance(f.travel_time * (.25 if gpu else .75) + f.plant_time * .45)
	check(body.position.is_equal_approx(m.point(dest)) and mesh.has_meta("walking"), "planted at destination")
	var arrival_yaw = pivot.rotation.y
	advance(f.plant_time * .45)
	check(is_equal_approx(pivot.rotation.y, arrival_yaw), "brief hold before turning")
	advance(f.plant_time * .1 + (f.len - f.arrival - f.plant_time) * .5)
	check(absf(pivot.rotation.y) < absf(arrival_yaw) and absf(pivot.rotation.y) > .01, "return in progress")
	advance(f.len)
	check(body.position.is_equal_approx(m.point(dest)) and not mesh.has_meta("walking"), "land")
	check(
		body.get_child(0).position.is_zero_approx() and is_zero_approx(body.get_child(0).rotation.y),
		"back to stance"
	)
	if gpu:
		for name in ["skull", "tail", "leg1", "leg-1", "hand1", "hand-1", "cape"]:
			check(restored(mesh, name), "no residue " + name)


func turns_and_extra_steps():
	fresh()
	var h = g.heroes[0]
	h.ap = 3
	m.command("walk", 37, 30)
	var f = films("move")[0]
	check(f.segments.size() == 3 and is_equal_approx(f.travel_time, 1.41), "three tile route")
	check(f.segments[0].dir != f.segments.back().dir, "path includes a turn")
	if gpu:
		var corner = 1 if f.segments[0].dir != f.segments[1].dir else 2
		var mesh = actor(h)
		var sole = mesh.get_meta("parts").leg1[1][1][0]
		m.Gait.sample(m.model, f, (f.wind_time + (corner - .001) * .47) / f.len)
		var a = mesh.to_global(mesh.multimesh.get_instance_transform(sole).origin)
		m.Gait.sample(m.model, f, (f.wind_time + (corner + .001) * .47) / f.len)
		var b = mesh.to_global(mesh.multimesh.get_instance_transform(sole).origin)
		check(a.distance_to(b) < .02, "no foot pop on corner")
	advance(f.len)
	check(m.bodies[h.id].position.is_equal_approx(m.point(30)), "turn and land")
	m.wait = 0.
	g.steps[31] = [30, "鼓舞"]
	m.command("step", 30, 31)
	check(films("move").size() == 1 and films("move")[0].has("segments") and h.ap == 0, "free stride")
	advance(films("move")[0].len)
	m.wait = 0.
	g.steps[40] = [-1, "幻魂"]
	m.command("step", -1, 40)
	check(films("move").is_empty() and g.units[40].phantom, "summoning has no walk")
	advance(.5)
	m.wait = 0.
	h.shadow = 30
	h.returning = 1
	h.shade_end = g.turn + 1
	m.command("return", 31, 30)
	check(films("move").is_empty() and films("blink").size() == 1, "magical return")
	advance(m.wait + .02)
	check(m.bodies[h.id].position == m.point(30) and m.bodies[h.id].visible, "return complete")


func wagon(offset):
	fresh()
	var cat = g.spawn(32, 0, 40)
	cat.ap = 2
	m.sync()
	var mesh = actor(cat)
	m.command("walk", 40, 40 + offset)
	advance(.12)
	if gpu:
		var wheel = pose_of(mesh, "wheel1_1")
		check(not restored(mesh, "wheel1_1") and not restored(mesh, "arm"), "moving wheels and arm")
		if abs(offset) == 1:
			check(signf(wheel.basis.x.y) == -signf(offset), "wheel spin sign")
	advance(.30)
	check(mesh.has_meta("roll") and not mesh.has_meta("walking"), "continuous wheel roll")
	if gpu:
		check(restored(mesh, "arm") and restored(mesh, "stone"), "wagon settled")


func wheel_corner():
	fresh()
	var cart = g.spawn(32, 0, 40)
	g.spawn(4, 0, 31)
	cart.ap = 3
	m.sync()
	var mesh = actor(cart)
	m.command("walk", 40, 30)
	advance(1.)
	var left = pose_of(mesh, "wheel1_1")
	var right = pose_of(mesh, "wheel1_-1")
	m.wait = 0.
	m.command("walk", 30, 29)
	check(
		left.is_equal_approx(pose_of(mesh, "wheel1_1")) and right.is_equal_approx(pose_of(mesh, "wheel1_-1")),
		"wheel phases preserved after turn"
	)


func fire(k, side, dz, skip):
	fresh()
	g.side = side
	var unit = g.spawn(k, side, 40)
	if k == 10:
		check(g.strikes(unit).is_empty() and unit.ap == 0, "new tower waits until its next turn")
	var target = g.spawn(4, 1 - side, 40 + dz)
	var hp = target.hp
	unit.ap = 2
	m.sync()
	var mesh = actor(unit)
	# Regression for composition of board pitch, team mirroring and yaw.
	if k == 32:
		mesh.get_parent().rotation.x = -.205
	m.command("hit", 40, 40 + dz)
	check(films("shot").size() == 1 and films("swing").size() == 1, "launch " + str(k))
	if films("shot").is_empty():
		return
	var shot = films("shot")[0]
	var swing = films("swing")[0]
	if not skip:
		advance(swing.release * .9999)
		check(not shot.body.visible and m.hud.visible_life(target) == hp, "before release")
		if gpu:
			var payload = "bolt" if k == 10 else "stone"
			var center = pose_of(mesh, payload).origin
			if k == 32:
				center.y += .001
			check(
				mesh.to_global(center).distance_to(shot.start) < .026,
				"release origin " + str([k, side, dz, mesh.to_global(center), shot.start])
			)
		advance(swing.release * .1)
		check(shot.body.visible and m.hud.visible_life(target) == hp, "projectile in flight")
		if k == 10:
			check(is_zero_approx(mesh.get_parent().rotation.y), "tower footing does not turn")
	advance(1.)
	check(not mesh.has_meta("firing") and films("shot").is_empty(), "finish shot")
	check(
		m.trace.filter(func(e): return e[0] == "hit").size() == 1 and target.hp == hp - g.C[k].atk,
		"one impact"
	)
	if gpu:
		if k == 32:
			check(
				restored(mesh, "stone") and restored(mesh, "arm"),
				"one rock loaded, including after frame skip"
			)
		else:
			check(pose_of(mesh, "bolt").basis.x.length() > .4, "bolt reloaded")


func trap_step(friendly, guard):
	fresh()
	var h = g.heroes[0]
	var life = h.hp
	h.shield = guard
	h.plate = 2 if guard else 0
	g.traps[38] = {"k": 13, "s": 0 if friendly else 1}
	m.sync()
	var item = m.mechanisms[38]
	m.command("walk", 37, 38)
	advance(.16)
	check(m.hud.visible_life(h) == life and m.trace.is_empty(), "no early harm")
	advance(films("move")[0].arrival + .11 - .16)
	if friendly:
		check(m.mechanisms.has(38) and h.hp == life, "friendly trap kept")
		return
	check(not m.mechanisms.has(38) and films("trigger").size() == 1, "consume trap")
	check(h.hp == life - (0 if guard else 3), "shielded trap")
	check(m.trace.filter(func(e): return e[0] == "hit").size() == int(not guard), "no phantom hit")
	if gpu:
		check(not restored(item, "pan") and not restored(item, "jaw1"), "pan and jaw move")
	advance(.45)
	check(m.retired.is_empty() and films("trigger").is_empty(), "trap cleanup")


func flight_and_trap(landing):
	fresh()
	var bird = g.spawn(7, 0, 38)
	bird.ap = 2
	var dest = 39 if landing else 40
	g.traps[39] = {"k": 13, "s": 1}
	var hp = bird.hp
	m.sync()
	m.command("walk", 38, dest)
	check(bird.z == dest and bird.hp == hp - (3 if landing else 0), "flight trap damage only on landing")
	check(m.mechanisms.has(39) != landing, "flight pass through")
	advance(1.)
	check(m.retired.is_empty() and films("trigger").is_empty(), "no trap fragments")


func lethal_trap():
	fresh()
	var soldier = g.spawn(4, 0, 38)
	soldier.hp = 2
	soldier.ap = 1
	g.traps[39] = {"k": 13, "s": 1}
	m.sync()
	m.command("walk", 38, 39)
	advance(1.)
	check(not g.units.has(39) and not m.bodies.has(soldier.id), "lethal clamp removes its target")
	check(m.retired.size() == 1 and films("trigger").is_empty(), "clamp clears before soldier finishes falling")
	advance(.7)
	check(m.retired.is_empty() and not m.mechanisms.has(39), "lethal clamp removed once")


func healing(missing, banner, partners = 0):
	fresh()
	var target = g.spawn(4, 0, 40)
	target.hp -= missing
	var well = g.spawn(25, 0, 39)
	if banner:
		g.spawn(45, 0, 41)
	if partners > 0:
		g.spawn(4, 0, 48).hp -= 1
	if partners > 1:
		g.spawn(25, 0, 31)
	m.sync()
	g.side = 1
	m.command("end")
	var healed = g.events.filter(func(e): return e.t == "heal" and e.id == target.id)
	var from_well = healed.filter(func(e): return e.provider_id == well.id)
	var amount = clampi(missing - int(banner), 0, 2)
	check(
		(from_well[0].dmg if not from_well.is_empty() else 0) == amount,
		"provider amount " + str([missing, banner])
	)
	check(
		films("pour").size() == int(amount > 0 or partners > 0) + int(partners == 2), "once per actual source"
	)
	check(films("blessing").size() == int(amount > 0) + partners, "actual recipients")
	check(m.trace.size() == g.events.filter(func(e): return e.t == "heal").size(), "no duplicate healing")
	advance(.21)
	if amount > 0 and gpu:
		check(not restored(actor(well), "crystal"), "well surges")
	advance(.46)
	check(films("pour").is_empty() and not actor(well).has_meta("pouring"), "well returns to idle")


func order(side, k):
	fresh()
	g.side = side
	var hero = g.heroes[side]
	g.players[side].hand = [k]
	g.players[side].energy = 10
	if k == 21:
		hero.hp -= 2
	var z = hero.z if k in [0, 21] else hero.z - 9
	var tag = str([side, k, m.haste])
	check(z in g.targets(k, side), "legal order " + tag)
	m.command("card", 0, z)
	var orders = films("cast")
	if k == 0:
		check(orders.is_empty() and films("equip").size() == 1, "equip only " + tag)
		return
	check(orders.size() == 1, "single gesture " + tag)
	if orders.size() != 1:
		return
	var f = orders[0]
	var mesh = actor(hero)
	var figure = mesh.get_meta("sculpt")
	var hand = figure.joints.palm1.get_child(0)
	var shape = 2 if k in [14, 21] else 1
	if k in [5, 9]:
		check(m.bodies[g.units[z].id].get_child(0).scale.x < .02, "start reveal " + tag)
	advance(f.len * .48)
	check(figure.hitting and hand.get_blend_shape_value(shape) > .95, "hand signal " + tag)
	if z != hero.z:
		var facing = mesh.global_basis.x
		facing.y = 0.
		check(facing.normalized().dot(m.point(hero.z).direction_to(m.point(z))) > .998, "order aim " + tag)
	else:
		check(f.self_target and is_zero_approx(f.turn), "self cast " + tag)
	advance(f.len)
	if k in [5, 9]:
		var target = m.bodies[g.units[z].id].get_child(0)
		check(is_equal_approx(target.scale.x, m.board_scale()) and is_zero_approx(target.position.y), "land " + tag)
	check(not figure.hitting and is_zero_approx(f.body.rotation.y), "return to guard " + tag)
	check(is_zero_approx(hand.get_blend_shape_value(shape)), "relax fingers " + tag)


func first_pose():
	fresh()
	var a=g.spawn(4,0,39)
	var b=g.spawn(4,0,40)
	m.sync()
	var left=actor(a).get_meta("sculpt")
	var right=actor(b).get_meta("sculpt")
	check(not left.sleeping.is_empty(),"shared neutral surfaces")
	for part in left.sleeping:
		var src=left.sleeping[part]
		var neutral=part.mesh
		check(neutral==right.neutral(src),"duplicate units share the neutral surface")
		check(neutral.get_surface_count()==src.get_surface_count(),"surface count")
		for i in src.get_surface_count():
			var before=src.surface_get_arrays(i)
			var after=neutral.surface_get_arrays(i)
			for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
				check(before[channel]==after[channel],"same neutral geometry and colour "+str(channel))
	var old=left.sleeping.duplicate()
	var pivot=m.bodies[a.id].get_child(0)
	m.status_fx.set_veil(pivot,true)
	left.emote(1.)
	left.flow(.37,1.)
	for part in old:
		check(part.material_override==m.status_fx.veil,"morph retains cover")
		if part.get_parent().name in [&"cape",&"tail"]:
			check(part.mesh==left.neutral(old[part]),"cloth continues to use shader")
		else:
			check(part.mesh==old[part],"first expression or motion restores authored mesh")
			check(part.get_blend_shape_value(0)+part.get_blend_shape_value(1)>.99,"first weights applied immediately")
	m.status_fx.set_veil(pivot,false)
	check(right.sleeping.size()==old.size(),"posing does not wake other units")
	for part in old:
		check(part.material_override!=m.status_fx.veil,"original finish restored")


func planted_idle():
	fresh()
	m._process(3.)
	var soldiers=[]
	for k in [4,5,8,30,31,42,46,47,55,58,60,66,67,73,76,78,84]:
		var n=soldiers.size()
		soldiers.append(g.spawn(k,n%2,19+int(n/7)*9+n%7+(1 if n>=14 else 0)))
	var flyer=g.spawn(7,1,50)
	m.sync()
	var torso=actor(soldiers[1]).get_meta("sculpt").joints.torso
	var before=torso.transform
	var lift=0.
	for i in 24:
		m._process(.1)
		lift=maxf(lift,actor(flyer).position.y)
		for u in soldiers:
			var f=actor(u).get_meta("sculpt")
			for side in [-1,1]:
				var boot=f.joints["leg"+str(side)]
				var sole=boot.to_global(Vector3(-side*f.ankle_socket(),0.,0.))
				check(absf(sole.y-m.point(u.z).y)<.0001,"planted sole "+str(u.k))
	check(not torso.transform.is_equal_approx(before) and lift>.10,"breathing and flight remain active")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.profile.hero = 6
	m.deck = 16
	m.opponent = 10
	m.layout = 1
	m.animals = true
	first_pose()
	planted_idle()
	for fast in [false, true]:
		m.haste = fast
		for side in 2:
			for k in [5, 9, 14, 21, 0]:
				order(side, k)
			for offset in [1, -1, 9, -9]:
				hero_walk(side, offset)
			for k in [10, 32]:
				for dz in [2, -2, 18, -18]:
					fire(k, side, dz, false)
				fire(k, side, 2, true)
			await process_frame
	m.haste = false
	fresh()
	g.players[0].energy = 10
	g.players[0].hand = [5]
	m.command("card", 0, g.heroes[0].z)
	check(films("cast").is_empty() and films("deploy").is_empty(), "invalid placement stays idle")
	turns_and_extra_steps()
	if gpu:
		wheel_corner()
	for offset in [1, -1, 9, -9]:
		wagon(offset)
	for args in [[true, false], [false, false], [false, true]]:
		trap_step(args[0], args[1])
	for landing in [false, true]:
		flight_and_trap(landing)
	lethal_trap()
	for hp in 4:
		healing(hp, true)
	healing(2, false, 1)
	healing(4, false, 2)
	await process_frame
	print("PILOT_OK ", DisplayServer.get_name(), " ", checks, " ERRORS ", failures)
	await m.finish(int(failures > 0))
