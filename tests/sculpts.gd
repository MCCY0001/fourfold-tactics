extends SceneTree
## Exercise the displayed rigid meshes, independently of old motion-channel tests.
const Review = preload("res://src/ui/figure_review.gd")
const Wardrobe = preload("res://data/wardrobe.gd")
const Cards = preload("res://data/cards.gd")
var total = 0
var failures = 0
var room


func _initialize():
	call_deferred("run")


func expect(ok, detail):
	total += 1
	if not ok:
		failures += 1
		if failures < 8:
			printerr("FAIL ", room.actor, " gear ", room.gear, " ", room.at, " ", detail)


func check_hands(f):
	var j = f.joints
	for s in ["1", "-1"]:
		var sleeve = j["upper" + s]
		var cuff = j["lower" + s]
		expect((sleeve.transform * (Vector3.UP * 60.)).distance_to(cuff.position) < .002, "elbow")
		expect((cuff.transform * (Vector3.UP * 60.)).distance_to(j["palm" + s].position) < 18., "wrist")
	if f.weapon == -1:
		expect(not j.has("grip"), "unarmed")
		return
	expect(j.palm1.position.distance_to(j.grip.position) < .001, "primary grip")
	expect(j.palm1.basis.y.dot(j.grip.basis.y) > .999, "shaft axis")
	if j.has("tool"):
		expect(j.tool.position.distance_to(j["palm-1"].position) < .001, "off-hand tool")
	if f.weapon in f.HEAVY:
		expect((j.grip.transform * (Vector3.DOWN * f.support)).distance_to(j["palm-1"].position) < .001, "haft")
	if f.weapon in f.TWIN:
		expect(j.second.position.distance_to(j["palm-1"].position) < .001, "second grip")
	if f.weapon in f.BOW or f.weapon == 20:
		var knot = j.string1.transform * Vector3.UP
		expect(knot.distance_to(j["string-1"].transform * Vector3.UP) < .001, "string")
		if f.weapon in f.BOW and room.mode == 2 and is_equal_approx(room.at, .48):
			expect(knot.distance_to(j["palm-1"].position) < .01, "draw")


func exercise(mode):
	room.choose("mode" + str(mode))
	var f = room.figure
	var j = f.joints
	expect(room.model.multimesh.visible_instance_count == 0 and j.has("torso"), "visible sculpt")
	if mode == 1:
		expect(not f.motion_parts.is_empty(), "secondary motion")
	var stand = {}
	for label in j:
		stand[label] = j[label].transform
	if room.actor == 0 and room.gear in [0, 33]:
		expect(j.grip.basis.y.dot(Vector3.UP) > .97, "upright sword")
	for t in [0., .13, .28, .48, .63, .89, 1.]:
		room.at = t
		room.sample()
		if mode in [1,2] and f.wears_boots():
			var x = f.ankle_socket()
			var left = j.leg1.transform * Vector3(-x,0,0)
			var right = j["leg-1"].transform * Vector3(x,0,0)
			var width = (right.x-left.x)/(2.*f.stance_half_width())
			expect(width > .8 and width < 1.2, ["no crossing or splay",width])
			for side in [-1,1]:
				var ankle = Vector3(-side*x,24,0)
				var shin = j["shin"+str(side)].transform
				var foot = j["leg"+str(side)].transform
				expect((shin*ankle).distance_to(foot*ankle)<.003, "ankle follows boot")
			if mode == 1:
				expect(room.film.has("contacts"), "walking on planned contacts")
			if t == 1.:
				expect(is_equal_approx(width,1.), "return to idle width")
		if mode == 1 and t in [.48, 1.]:
			for entry in f.motion_parts:
				var part = entry[0]
				var weight = part.get_blend_shape_value(0) + part.get_blend_shape_value(1)
				if part.get_parent().name in [&"tail", &"cape"]:
					expect(is_zero_approx(weight) and part.material_override in f.cloth.paints, "dynamic cloth")
				else:
					expect(weight > .9 if t < 1. else is_zero_approx(weight), "wind weight")
			if t < 1. and f.race >= 0 and f.weapon >= 0:
				expect(not f.rest.basis.is_equal_approx(j.grip.basis), "weapon running angle")
		for label in j:
			expect(j[label].transform.is_finite(), label)
			if mode == 2 and t == 1.:
				expect(stand[label].is_equal_approx(j[label].transform), "recover " + label)
		if f.race >= 0:
			check_hands(f)


func check_emotions():
	room.choose("bare")
	room.choose("mode0")
	var f = room.figure
	var j = f.joints
	expect(f.expression != null and f.expression.get_blend_shape_count() == 6, "facial mesh")
	var peaks = 0
	var last = 0.
	var glance = 0.
	for i in range(900):
		f.idle(i * .06, true)
		var closed = f.expression.get_blend_shape_value(0)
		if closed > .93 and last <= .93:
			peaks += 1
		last = closed
		glance = maxf(glance, maxf(f.expression.get_blend_shape_value(4), f.expression.get_blend_shape_value(5)))
	expect(peaks >= 2 and peaks <= 9 and glance > .5, "idle blinks and gaze")
	f.idle(0., false)
	for s in ["1", "-1"]:
		var palm = j["palm" + s]
		var elbow = j["lower" + s]
		if f.race == 5:
			var near = s == "1"
			var target = Vector3(55,101,47) if near else Vector3(-68,75,16)
			expect(palm.position.distance_to(target)<.01, "Ling: raised wrist and low free hand")
			expect(palm.basis.y.dot(Vector3.UP) > (.78 if near else .95), "relaxed cuff")
		else:
			expect(palm.position.y > 75. and palm.position.y < 91., "hand beside thigh")
			expect(absf(palm.position.z) < 11. and palm.basis.y.dot(Vector3.UP) > .95, "natural wrist")
		expect(absf(elbow.position.z) < 16. and elbow.position.y > palm.position.y, "loose elbow")
		expect(palm.get_child(0).mesh.get_blend_shape_name(0) == "Clench", "fingers")
	room.choose("mode1")
	room.at = (room.film.wind_time + room.film.travel_time * (.22 if room.figure.race == 7 else .48)) / room.film.len
	room.sample()
	f = room.figure
	var p = f.joints
	expect((p.palm1.position.z - f.rest.origin.z) * (p["palm-1"].position.z - f.free.origin.z) < -90., "opposite arm swing")
	if f.race != 7:
		var ankle = Vector3(-f.FRAME[f.race][4], 24, 0)
		expect((p.leg1.transform * ankle).z * (p["palm-1"].position.z - f.free.origin.z) < 0., "arm counters the same-side leg")
	room.choose("mode2")
	room.at = room.film.release * .61 / room.film.len
	room.sample()
	expect(room.figure.expression.get_blend_shape_value(1) > .97, "wind-up")
	room.at = room.film.release / room.film.len
	room.sample()
	f = room.figure
	expect(f.expression.get_blend_shape_value(2) > .97, "contact")
	expect(f.joints.palm1.get_child(0).get_blend_shape_value(0) > .97, "closed punch")
	f.hurt(.2, 1.)
	room.sample()
	expect(f.expression.get_blend_shape_value(3) > .97, "wound takes priority")
	f.hurt(1., 1.)
	f.recover()
	f.cast(.5)
	expect(f.expression.get_blend_shape_value(2) > .6, "cast")
	f.cast(1.)
	for i in 6:
		expect(is_zero_approx(f.expression.get_blend_shape_value(i)), "restored face")
	for mode in [3, 4]:
		room.choose("mode" + str(mode))
		room.at = .25 if mode == 3 else .46
		room.sample()
		var key = 3 if mode == 3 else 0
		expect(room.figure.expression.get_blend_shape_value(key) > .95, "scrub")
		room.at = 1.
		room.sample()
		expect(is_zero_approx(room.figure.expression.get_blend_shape_value(key)), "end scrub")
	room.choose("mode0")
	room.choose("original")


func check_leg_line(f, side):
	var suffix = str(side)
	var x = -side * f.FRAME[f.race][4]
	var hip = Vector3(x*.68, 86. + f.HIP_LIFT[f.race], 0)
	var foot = f.joints["leg"+suffix]
	var ankle = foot.transform * Vector3(-side*f.ankle_socket(), 24, 0)
	var shin = f.joints["shin"+suffix]
	var knee: Vector3
	if f.joints.has("thigh"+suffix):
		knee = shin.transform * f.Character.knee_socket(f,side)
	else:
		# Measure the actual knee cross section on single-piece legs.
		var ring = AABB()
		var found = false
		for p in shin.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(p.y-56.) < 2.:
				ring = ring.expand(p) if found else AABB(p,Vector3.ZERO)
				found = true
		expect(found, "knee section present")
		knee = shin.transform * ring.get_center()
	var t = inverse_lerp(hip.y, ankle.y, knee.y)
	expect(knee.z > 0. and absf(knee.x-lerpf(hip.x,ankle.x,t)) < .1, "bend forward along hip-ankle line")


# Optional dense sweep. Approximate the tread by a horizontal convex hull,
# then check the two projected outlines even while a boot is off the ground.
func sole_outline(boot):
	var points = PackedVector2Array()
	for v in boot.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y < 13.5:
			points.append(Vector2(v.x, v.z))
	var outline = Geometry2D.convex_hull(points)
	expect(outline.size() >= 4, "boot has a sole")
	return outline


func projected_sole(outline, boot):
	var points = PackedVector2Array()
	for v in outline:
		var p = boot.transform * Vector3(v.x, 5., v.y)
		points.append(Vector2(p.x, p.z))
	return points


func check_footwork():
	var samples = 0
	for actor in 8 + Cards.ARMY.size() + 1:
		room.actor = actor
		room.gear = 33 + actor if actor < 8 else -1
		room.mode = 0
		room.suit = 0
		room.rebuild()
		if not room.figure.wears_boots():
			continue
		for look in (6 if actor < 8 else 1):
			room.suit = [look, look, look, look, look, look]
			for action in ["walk", "attack", "left", "right"]:
				room.mode = 2 if action == "attack" else 1
				room.rebuild()
				if action in ["left", "right"]:
					room.body.position = Vector3.ZERO
					room.body.get_child(0).rotation = Vector3.ZERO
					room.film.erase("contacts")
					var end = Vector3(1., 0., -1. if action == "left" else 1.)
					room.Gait.prepare(room.film, [Vector3.RIGHT, end])
				var a = room.figure.joints.leg1
				var b = room.figure.joints["leg-1"]
				var left = sole_outline(a)
				var right = sole_outline(b)
				for i in 241:
					room.at = i / 240.
					room.sample()
					var p = projected_sole(left, a)
					var q = projected_sole(right, b)
					expect(Geometry2D.intersect_polygons(p, q).is_empty(), ["sole overlap", look, action])
					samples += 1
	print("FOOTWORK ", samples, " poses")


func check_finishes(r):
	var status = preload("res://src/ui/status_fx.gd").new()
	var end = preload("res://src/world/hero_finale.gd")
	var marks = room.Models.Sculpt.AttireFX
	var expected = [marks.FEATHER,marks.GEAR,marks.BUTTERFLY,marks.BLAZE,marks.CLAW,marks.FOX,marks.FLAKE,marks.SOUL]
	var unit = {"k":12,"race":r,"w":-1,"s":0,"look":0}
	for look in [0,1,[5,5,5,5,5,5],[2,2,2,3,2,2],[3,3,3,3,3,5]]:
		unit.look = look
		var mixed = room.artist.actor(unit)
		expect(not mixed.get_meta("sculpt").finery,"no set effect on ordinary or mixed clothes")
		mixed.free()
	var sizes = []
	for group in [2,3]:
		unit.look = group
		var model = room.artist.actor(unit)
		var f = model.get_meta("sculpt")
		var batch = f.finery.multimesh
		var kinds = []
		# The dummy rendering server does not retain GPU custom data.
		for mark in marks.pattern(r,group==3,false):
			kinds.append(roundi(mark[1].r*255.))
		expect(kinds.size()==batch.instance_count,"one quad per mark")
		expect(expected[r] in kinds, "signature motif")
		sizes.append(kinds.size())
		expect(not batch.mesh.material.get_shader_parameter("board"), "full display in hall")
		expect(batch.mesh.material.get_shader_parameter("glory") == (group==3), "collection tier")
		# A second copy must share the batch, never the visibility state.
		unit.look = Wardrobe.expand(group,r)
		var other = room.artist.actor(unit)
		var twin = other.get_meta("sculpt").finery
		expect(twin.multimesh == batch and twin != f.finery, "immutable batch shared")
		status.set_veil(model,true)
		expect(not f.finery.visible and twin.visible, "no marks while concealed")
		status.set_veil(model,false)
		expect(f.finery.visible and not f.finery.material_override, "show original marks")
		var body = Node3D.new()
		root.add_child(body)
		body.add_child(model)
		end.prepare({"body":body,"race":r,"variant":0},f)
		expect(not f.finery.visible and twin.visible, "no leftover marks during defeat")
		body.free()
		other.free()
		var combat = room.artist.actor(unit,true)
		var board = combat.get_meta("sculpt").finery.multimesh
		expect(board.mesh.material.get_shader_parameter("board") and board.instance_count < batch.instance_count,"reduced field batch")
		combat.free()
	expect(sizes[1] > sizes[0],"glory adds a distinct second layer")


func run():
	room = Review.new()
	root.add_child(room)
	var count = 0
	for r in 8:
		check_finishes(r)
		for slot in 6:
			for item in Wardrobe.items(r, slot).values():
				var tile = room.artist.miniature(r, slot, item)
				expect(tile.get_child(0).get_child_count() > 0 and not tile.get_child(0).finery, "tile without a set effect")
				for joint in tile.get_child(0).get_children():
					for part in joint.get_children():
						var mat = part.material_override
						expect(mat.get_shader_parameter("garment_rank")==item.rank and not mat.get_shader_parameter("full_set"), "individual rarity")
				tile.free()
				count += 1
		room.choose("select" + str(r))
		check_emotions()
		var figure = room.figure
		if r != 7:
			for s in [-1,1]:
				check_leg_line(figure,s)
				var shoe = figure.joints["leg"+str(s)]
				var sole = Vector3(-s*figure.FRAME[r][4],0,0)
				var desired = Vector3(-s*figure.stance_half_width(),0,0)
				expect((shoe.transform*sole).distance_to(desired)<.001 and absf(desired.x)<absf(sole.x),"resting width after recovery")
		exercise(0)
		exercise(1)
		exercise(5)
		for w in [-1] + Cards.WEAPONS:
			room.gear = w
			for mode in [1, 2, 5, 6, 7]:
				exercise(mode)
	expect(count == 288, "wardrobe")
	for i in Cards.ARMY.size()+1:
		room.choose("select" + str(i + 8))
		expect(room.figure.rig_id == room.Models.ExpansionArt.body((Cards.ARMY + [88])[i]), "troop")
		var f = room.figure
		var k = f.rig_id
		if f.wears_boots():
			for side in [-1,1]:
				check_leg_line(f,side)
		var real_id = (Cards.ARMY + [88])[i]
		expect(room.reviewed_card() == real_id, "display name uses actual card")
		if real_id == 88: expect(room.film.style=="bash" and room.film.weapon==-1, "phantom unarmed in review")
		var source = "v%d" % real_id if real_id >= 89 else "u%d" % k
		var meshes = f.library(source)
		for key in meshes:
			var label = key.get_slice(".", 1)
			if label in ["fist", "open", "closed", "upper", "lower", "relaxed"]: continue
			expect(f.joints.has(label) and f.joints[label].get_children().any(func(piece): return piece.mesh == meshes[key]), "source " + source + key)
		if real_id in [90,149,151,152]:
			expect(f.rig_id == 6 and not f.joints.has("grip") and f.joints.has("tail"),"four-footed creature")
			for leg in ["hoof1_1","hoof-1_1","hoof1_-1","hoof-1_-1"]:
				expect(f.joints.has(leg),"creature leg "+leg)
		if f.race >= 0:
			expect(meshes.has("body.grip") and f.joints.grip.get_child_count() == 1 and f.joints.grip.get_child(0).visible, "one troop prop")
			if real_id in [93, 145, 146, 150]:
				expect(not f.joints.has("ammo") and not f.joints.has("string1") and f.weapon == real_id, "no inherited bow parts")
				if real_id == 93: expect(f.joints.has("spares"), "spare javelins")
			expect(f.joints.has("shield") == (real_id in [4,42,46,78,137,138,139,140,169,185]), "shield")
			expect(f.joints.has("tool") == (real_id in [94,125,141,157,184] or (k in [47,84] and real_id not in [107,178])), "tool, lantern or order scroll")
			expect(f.joints.has("tail") == (k == 73), "fox tail")
			expect(f.joints.has("second") == (k in [67, 76] and real_id != 160), "paired weapons")
			expect(f.joints.has("skiff") == (real_id in [87,120]), "ferryman")
		for action in 3:
			exercise(action)
	if OS.get_cmdline_user_args().has("--footwork"):
		check_footwork()
	room.free()
	print("SCULPTS_OK ", total, " checks, ", count, " outfits, ",8*(Cards.WEAPONS.size()+1)," hero loadouts, ",Cards.ARMY.size()+1," units, ERRORS ", failures)
	quit(1 if failures else 0)

