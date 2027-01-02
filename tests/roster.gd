extends "res://tests/board_models.gd"
## Test the presentation clock through real combat commands. The extra
## phantom shares a rules card with the shield carrier but not its skeleton.
const Cards = preload("res://data/cards.gd")
const Gait = preload("res://src/world/locomotion.gd")
const Buildings = preload("res://src/world/structures.gd")
const Equipment = preload("res://data/wardrobe.gd")
const ARMS = [33, 34, 35, 18, 37, 38, 3, 40]
const SECONDS = [.405, .46, .37, .41, .435, .345, .47, .31]
var paths_checked = 0


func travel(k, r):
	if k == 12:
		m.profile.hero = r
		m.deck = 4 + 2 * r
	fresh()
	g.obstacles = []
	var unit
	if k == 12:
		unit = g.heroes[0]
		g.units.erase(unit.z)
		unit.z = 40
		unit.w = ARMS[r]
		unit.dur = 4
		g.units[40] = unit
	else:
		unit = g.spawn(4 if k == 88 else k, 0, 40)
		unit.phantom = k == 88
	m.sync()
	var mesh = actor(unit)
	var body = m.bodies[unit.id]
	body.position = m.point(40)
	var tag = str([k, r])
	check(mesh.multimesh.use_custom_data, tag + " bevels")
	var sec = Gait.seconds_per_tile(mesh)
	if k == 12:
		check(is_equal_approx(sec, SECONDS[r]), tag + " race timing")
	elif k in [32, 88]:
		check(is_equal_approx(sec, .40 if k == 32 else .23), tag + " cart / spirit timing")
	var parts = mesh.get_meta("parts")
	var main = "leg1"
	var rig = m.Model.ExpansionArt.body(k)
	if rig == 32:
		main = "wheel1_1"
	elif rig in [7, 61, 82]:
		main = "wing1"
	elif rig == 6:
		main = "hoof1_-1"
	elif rig in [87, 88] or r == 7:
		main = "wisps"
	check(parts.has(main), tag + " main joint " + main)
	for fast in [false, true]:
		m.haste = fast
		for dest in [41, 40, 31, 40]:
			m.wait = 0.
			unit.ap = 2
			var spent = unit.spent
			m.command("walk", unit.z, dest)
			var moving = films("move")
			check(moving.size() == 1, tag + " exactly one route")
			if moving.size() != 1:
				return
			var f = moving.front()
			check(is_equal_approx(f.travel_time, sec * (.46 if fast else 1.)), tag + " speed")
			check(unit.ap == 1 and unit.spent == spent + 1, tag + " charged once")
			var sample_time = f.get("wind_time", 0.) + .265 * f.travel_time
			advance(sample_time)
			if gpu:
				check(not restored(mesh, main), tag + " articulate " + main)
			advance(f.len - sample_time)
			check(body.position.is_equal_approx(m.point(dest)), tag + " destination")
			check(
				unit.ap == 1 and unit.spent == spent + 1 and not mesh.has_meta("walking"), tag + " committed"
			)
			check(body.get_child(0).position.is_zero_approx() and films("move").is_empty(), tag + " neutral")
			if gpu and rig != 32:
				check(restored(mesh, main), tag + " rest transforms")
			paths_checked += 1
	m.haste = false
	if k in [73, 6, 7, 61, 82] or k == 12:
		m.wait = 0.
		unit.ap = 3
		m.command("walk", 40, 30)
		var f = films("move").front()
		var count = 2 if k == 12 else 1
		check(is_equal_approx(f.travel_time, count * sec) and unit.ap == 3 - count, tag + " diagonal vs two steps")
		advance(f.len + .01)
	m.wait = 0.
	unit.ap = 0
	g.steps[unit.z + 1] = [unit.z, "鼓舞"]
	m.command("step", unit.z, unit.z + 1)
	var steps = films("move")
	check(steps.size() == 1 and is_equal_approx(steps[0].travel_time, sec) and unit.ap == 0, tag + " free step")
	advance(.7)


func mechanisms():
	fresh()
	for k in Cards.BUILDINGS:
		if k in [10, 25]:
			continue
		var obj = m.model.actor({"k": k, "s": 1})
		var parts = obj.get_meta("parts")
		check(obj.multimesh.instance_count > 60 and parts.size() > 0, "structure " + str(k))
		var turret = parts.has("turret")
		if turret:
			# Firing sets the bearing. At rest a turret holds that direction,
			# so testing a new one at zero bearing cannot demonstrate motion.
			Buildings.cycle(obj, 0., 0.)
			if gpu:
				check(restored(obj,"turret"),"neutral turret "+str(k))
			obj.set_meta("bearing",.47)
		Buildings.cycle(obj, 1.1, .7)
		if gpu:
			check(parts.keys().any(func(key): return not restored(obj, key)), "active " + str(k))
			if turret:
				var facing = pose_of(obj,"turret")
				check(not restored(obj,"turret"),"traverse "+str(k))
				Buildings.cycle(obj, 2., 0.)
				check(facing.is_equal_approx(pose_of(obj,"turret")),"hold bearing "+str(k))
		if turret:
			obj.set_meta("bearing",0.)
		Buildings.cycle(obj, 0., 0.)
		if gpu and turret:
			check(restored(obj,"turret"),"reset bearing "+str(k))
		D.collapse(obj, 1.)
		obj.free()
	for k in Cards.BUILDINGS.filter(func(key): return m.Model.ExpansionArt.body(key) in Buildings.MUZZLES):
		for s in [0, 1]:
			fresh()
			g.side = s
			var a = g.spawn(k, s, 40)
			a.ap = 1
			g.spawn(4, 1 - s, 42 if s == 0 else 38)
			m.sync()
			m.command("hit", 40, 42 if s == 0 else 38)
			var swings = films("swing")
			check(swings.size() == 1 and films("shot").size() == 1, "tower shot " + str(k))
			if swings.is_empty():
				continue
			var f = swings[0]
			advance(f.release)
			var mesh = actor(a)
			check(is_zero_approx(mesh.get_parent().rotation.y), "footing stays put")
			check(
				films("shot").front().body.position.distance_to(Buildings.muzzle(mesh, f.azimuth)) < .001,
				"launch socket"
			)
			advance(.97)
			check(not mesh.has_meta("firing") and films("shot").is_empty(), "reset turret")
	fresh()
	g.traps[38] = {"k": 14, "s": 1}
	m.sync()
	var plant = m.mechanisms[38]
	m.command("walk", 37, 38)
	var route = films("move").front()
	advance(route.len * .71)
	check(g.heroes[0].ap == 0 and not plant.is_queued_for_deletion(), "vines wait for landing")
	advance(route.len * .48)
	if gpu:
		check(not restored(plant, "jaw1"), "curling vines")
	advance(.7)
	check(plant.is_queued_for_deletion(), "no vines left")


func inlays():
	var artist = m.Model.new()
	for race in 8:
		for look in [2, 3]:
			var pieces = Equipment.expand(look, race)
			var tags = []
			for partial in [false, true]:
				if partial:
					pieces[Equipment.HEAD] = 0
				artist.joints = {}
				artist.champion({"k": 12, "s": 0, "race": race, "look": pieces, "w": -1})
				tags = artist.cubes.filter(func(c): return c.size() == 4).map(func(c): return c[3])
				check(
					(
						not tags.is_empty()
						and tags.all(func(v): return v == (look if partial else 4 + 2 * race + look - 2))
					),
					"inlay " + str([race, look, partial])
				)
				artist.cubes.clear()


func bindings():
	for k in [4, 66, 67, 84]:
		fresh()
		var fighter = g.spawn(k, 0, 40)
		fighter.ap = 2
		g.spawn(4, 1, 41)
		m.sync()
		m.command("hit", 40, 41)
		var swing = films("swing")[0]
		var mesh = actor(fighter)
		var rig = mesh.get_meta("parts")
		for t in [.26, .63, 1., 1.33, 1.67]:
			m.Motion.animate(m.model, swing, t * swing.release)
			for pair in [["forearm", "grip"], ["off_arm", "second"]] if k == 67 else [["forearm", "grip"]]:
				var grip = rig[pair[1]]
				var link = rig[pair[0]]
				var xf = pose_of(mesh, pair[1]) * grip[1][0][1].affine_inverse()
				var palm = pose_of(mesh, pair[0]) * (Vector3.UP * .5)
				check(palm.distance_to(xf * grip[0]) < .0001, "palm attached during attack " + str([k, t]))
		advance(1.)
	var swarm = m.model.actor({"k": 61, "s": 0})
	for phase in [.21, .67, 1.32, 2.04, 4.1, 6.55]:
		Gait.wings(m.model, swarm, phase, .61, .21)
		for i in [-3, -2, -1, 1, 2, 3]:
			var key = "wing" + str(i)
			var origin = swarm.get_meta("parts")[key][0]
			check(pose_of(swarm, key).origin.distance_to(origin) < .001, "individual bat shoulder " + str(i))
	swarm.free()


func triggers():
	for k in [54, 86]:
		for enemy in [false, true]:
			fresh()
			var source = g.spawn(k, 1, 42)
			if enemy:
				g.spawn(4, 0, 41)
			m.sync()
			m.command("end")
			check(actor(source).has_meta("pulse") == enemy, "provider has a target " + str([k, enemy]))
			if gpu and k == 86 and enemy:
				m.animals = false
				m._process(.16)
				check(not restored(actor(source), "bell"), "ring without weather")
				m.animals = true
	fresh()
	var gate = g.spawn(56, 0, 31)
	var tower = g.spawn(10, 0, 40)
	tower.ap = 1
	g.spawn(4, 1, 41)
	m.sync()
	m.command("hit", 40, 41)
	check(not actor(gate).has_meta("pulse"), "tower cannot earn a step")
	fresh()
	var lethal = g.spawn(29, 1, 38)
	g.heroes[0].hp = 1
	m.sync()
	m.command("end")
	check(g.winner == 1 and actor(lethal).has_meta("pulse"), "winning tower")
	if gpu:
		m.animals = false
		m._process(.21)
		check(not restored(actor(lethal), "orbit"), "last pulse")
		m.animals = true
	for side in [0, 1]:
		fresh()
		var mirror = g.spawn(72, side, 28)
		m.sync()
		m.command("walk", 37, 38)
		check(actor(mirror).has_meta("pulse") == (side == 0), "only allied mirror responds")
	for k in [51, 74]:
		fresh()
		var source = g.spawn(k, 0, 31)
		var striker = g.spawn(50, 0, 40)
		striker.ap = 2
		g.spawn(4, 1, 41)
		m.sync()
		m.command("hit", 40, 41)
		check(not actor(source).has_meta("pulse"), "ordinary hit does not activate " + str(k))


func facings():
	for k in Cards.BUILDINGS:
		var left = m.model.actor({"k": k, "s": 0, "w": -1})
		var right = m.model.actor({"k": k, "s": 1, "w": -1})
		var ghost = m.deployment.miniature(m, k)
		var front = Vector3.RIGHT if Buildings.firing_axis(k) else Vector3.BACK
		var a = (left.basis * front).normalized()
		var b = (right.basis * front).normalized()
		check(a.x > .73 and a.z > 0., "left faces enemy " + str(k))
		check(b.is_equal_approx(Vector3(-a.x, a.y, a.z)), "opposing fronts " + str(k))
		check(ghost.basis.is_equal_approx(left.basis), "preview matches placement " + str(k))
		ghost.free()
		right.free()
		left.free()


# Independent of the pose solver: project actual vertices, not box corners.
# The latter can be well below the wing membrane even on a correct landing.
var floor_points = {}


func check_ground(fig, body, tag, landed = false):
	var lowest = INF
	var part_name = ""
	for label in fig.joints:
		var joint = fig.joints[label]
		if not joint.visible: continue
		for part in joint.get_children():
			if not part.visible or not part is MeshInstance3D: continue
			var xf: Transform3D = part.global_transform
			if (xf * part.get_aabb()).position.y > lowest: continue
			if not floor_points.has(part.mesh):
				var vertices = PackedVector3Array()
				for i in part.mesh.get_surface_count():
					vertices.append_array(part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
				floor_points[part.mesh] = vertices
			var points: PackedVector3Array = floor_points[part.mesh]
			for v: Vector3 in points:
				var y = (xf * v).y
				if y < lowest:
					lowest = y
					part_name = label
	var gap = lowest - body.global_position.y
	check(is_finite(gap) and gap >= -.00001, ["below board", tag, part_name, gap])
	if landed:
		check(gap < .015, ["floating after contact", tag, gap])


func exits():
	# Exercise the real public damage path, including every expansion rig,
	# the catapult's hidden motion channels and the spectral shield bearer.
	for k in Cards.ARMY + Cards.BUILDINGS + [88]:
		fresh()
		var u = g.spawn(4 if k == 88 else k, 1, 40)
		u.phantom = k == 88
		m.sync()
		var root_node = m.bodies[u.id]
		var mesh = actor(u)
		var anchor = root_node.position
		g.events.clear()
		g.hit(40, 20, true)
		m.play_events("effect", {}, 1.)
		var death = films("wound").back()
		check(death.len >= (1.1 if k in Cards.BUILDINGS else .75), "readable exit " + str(k))
		advance(death.at - m.tick + .56 * death.len)
		check(root_node in m.retired and not m.bodies.has(u.id), "retired on lethal " + str(k))
		check(root_node.position == anchor and root_node.get_child(0).transform.is_finite(), "local fall " + str(k))
		if k in Cards.BUILDINGS:
			check(mesh.has_meta("breaking") and films("dust").size()==1, "independent rubble " + str(k))
			if gpu:
				var mm = mesh.multimesh
				var lower = 0
				for i in mm.instance_count:
					var at = mm.get_instance_transform(i)
					if at.is_finite() and at.origin.y < mesh.get_meta("breaking")[i][0].origin.y - .04:
						lower += 1
				check(lower > mm.instance_count * .25, "masonry falls " + str(k))
		else:
			var figure = mesh.get_meta("sculpt")
			check(figure.motion_state == &"Death", "death pose " + str(k))
			if k != 88:
				check_ground(figure, root_node, str(k))
		advance(death.len * .44 + .02)
		check(root_node.is_queued_for_deletion() and m.retired.is_empty(), "retired actor released " + str(k))
		advance(1.)
		check(films("dust").is_empty() and films("wound").is_empty(), "debris cleared " + str(k))
		await process_frame


func fall_directions():
	# Fire at the same square from three directions, then mirror the armies.
	for team in 2:
		for k in [4, 6, 7, 151, 152, 82, 97, 161, 165, 167, 168, 205]:
			for z in [38, 42, 22, 58]:
				fresh()
				g.side = team
				g.grass = []
				g.obstacles = []
				g.spawn(5, team, z).ap = 2
				var victim = g.spawn(k, 1 - team, 40)
				victim.hp = 1
				m.sync()
				var pivot = m.bodies[victim.id].get_child(0)
				var fig = actor(victim).get_meta("sculpt")
				var tag = str([team, k, z])
				m.command("hit", z, 40)
				advance(.8)
				var hits = films("wound")
				check(hits.size() == 1 and hits[0].dead, "lethal shot " + tag)
				if hits.is_empty(): continue
				var f = hits[0]
				var direction = m.point(z).direction_to(m.point(40))
				check(f.direction.is_equal_approx(direction), "shot direction " + tag)
				advance(f.at + f.len * .32 - m.tick)
				check_ground(fig, f.body, tag + " folding")
				if k == 4:
					var front = z == (38 if team == 0 else 42)
					var pose = &"side" if z in [22, 58] else (&"sit" if front else &"dive")
					check(f.style == pose, "fall relative to facing " + tag)
					advance(f.at + f.len * .45 - m.tick)
					var lean = pivot.basis.y.normalized().dot(direction)
					if pose == &"sit":
						check(lean < .3 and pivot.position.y < 0., "hips down before rolling back " + tag)
					elif pose == &"dive":
						check(lean > .6, "fall forward without sitting " + tag)
				advance(f.at + f.len * .69 - m.tick)
				check(pivot.transform.is_finite() and pivot.basis.y.dot(direction) > .05, "falls away from blow " + tag)
				check(not g.units.has(40) and not m.bodies.has(victim.id), "cell free while falling " + tag)
				if k != 4:
					check(not fig.joints.hoof1_1.transform.is_equal_approx(Transform3D.IDENTITY), "fold legs " + tag)
					if fig.joints.has("jaw"):
						check(fig.joints.jaw.transform.is_finite() and not fig.joints.wing1.transform.is_equal_approx(Transform3D.IDENTITY), "dragon wing and jaw " + tag)
				check_ground(fig, f.body, tag + " falling")
				advance(f.at + f.len * .82 - m.tick)
				check_ground(fig, f.body, tag + " down", true)
				advance(.6)
				check(m.retired.is_empty(), "fall cleanup " + tag)
				await process_frame


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.layout = 1
	m.animals = true
	check(
		(
			Gait.ARMY_SECONDS.size() == 24
			and Cards.ARMY.all(func(k): return Gait.ARMY_SECONDS.has(m.Model.ExpansionArt.body(k)))
		),
		"all troop times"
	)
	for r in 8:
		travel(12, r)
		await process_frame
	for k in Cards.ARMY + [88]:
		travel(k, -1)
		await process_frame
	facings()
	mechanisms()
	triggers()
	await exits()
	await fall_directions()
	if gpu:
		bindings()
	inlays()
	await process_frame
	print("ROSTER_OK ", DisplayServer.get_name(), " ", checks, " PATHS ", paths_checked, " ERRORS ", failures)
	quit(int(failures > 0))
