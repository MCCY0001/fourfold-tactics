extends Node3D
## Articulated, rigid 3D figures. Model space is in sculpt units, facing +Z.
## Use absolute joint transforms throughout so a missed frame or an interrupted
## attack can return directly to rest. The board's +X faces the opponent.
const Wardrobe = preload("res://data/wardrobe.gd")
const Finish = preload("res://shaders/sculpt.gdshader")
const AXES = Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT)
const SCALE = .004
const TROOPS = {
	4: [0, 41], 5: [0, 1], 8: [0, 42], 30: [0, 3], 31: [0, 0], 42: [0, 0], 46: [0, 33],
	47: [1, 34], 55: [2, 1], 58: [2, 35], 60: [3, 36], 66: [4, 41], 67: [4, 37],
	73: [5, 2], 76: [5, 38], 78: [6, 39], 84: [7, 43], 87: [7, 44]
}
# Shoulder half span, height, upper arm and forearm length, relaxed stance.
const FRAME = [
	[72, 149, 56, 58, 54], [79, 141, 55, 58, 62], [53, 152, 55, 55, 39], [72, 148, 58, 60, 53],
	[87, 147, 62, 64, 68], [50, 141, 51, 55, 46], [76, 148, 57, 60, 55], [61, 150, 55, 58, 47]
]
const HEAVY = [3, 19, 34, 37, 39, 43]
const TWIN = [2, 38]
const BOW = [1, 35]
static var libraries = {}
static var materials = {}
var joints = {}
var rig_id = -1
var race = -1
var weapon = -1
var team = 0
var hitting = false
var rest = Transform3D.IDENTITY
var free = Transform3D.IDENTITY
var support = 0.


static func library(id):
	if not libraries.has(id):
		var resource = load("res://assets/sculpts/%s.res" % id)
		var meshes = {}
		for i in resource.get_item_list():
			meshes[resource.get_item_name(i)] = resource.get_item_mesh(i)
		libraries[id] = meshes
	return libraries[id]


func attach(label, mesh, sheen = 0):
	if not joints.has(label):
		var joint = Node3D.new()
		joint.name = label
		add_child(joint)
		joints[label] = joint
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key = Vector2i(team, sheen)
	if not materials.has(key):
		var finish = ShaderMaterial.new()
		finish.shader = Finish
		finish.set_shader_parameter("team", team * .48)
		finish.set_shader_parameter("sheen", sheen * .074)
		materials[key] = finish
	part.material_override = materials[key]
	joints[label].add_child(part)


func wardrobe(id, slots, look, isolated = -1):
	for key in library(id):
		var info = key.split(".")
		var sheen = 0
		if info[0] == "body":
			if isolated >= 0 or info[1] in ["upper", "lower", "fist", "open", "closed"]:
				continue
		else:
			var slot = int(key[0])
			if isolated >= 0 and isolated != slot:
				continue
			if slots[slot] != int(key[1]):
				continue
			if rig_id == 12:
				var item = Wardrobe.items(race, slot)[look[slot]]
				sheen = maxi(0, item.rank - 1)
				if item.set_id in [2, 3] and slots.count(item.set_id) == 6:
					sheen += 2
		attach(info[1], libraries[id][key], sheen)


func dress(u):
	rig_id = 88 if u.get("phantom", false) else u.k
	team = -1 if u.s == 0 else 1
	var slots = [0, 0, 0, 0, 0, 0]
	var look = slots
	var id = "u%d" % rig_id
	if rig_id == 12:
		race = u.race
		weapon = u.w
		id = "h%d" % race
		look = Wardrobe.expand(u.look, race)
		slots = Wardrobe.shapes(race, look)
	elif TROOPS.has(rig_id):
		race = TROOPS[rig_id][0]
		weapon = TROOPS[rig_id][1]
	basis = AXES * SCALE
	wardrobe(id, slots, look)
	if race < 0:
		return
	var parts = library(id)
	for s in ["1", "-1"]:
		attach("upper" + s, parts["body.upper"])
		attach("lower" + s, parts["body.lower"])
		var open = s == "-1" and race == 7 and weapon in [-1, 40, 44]
		var grasp = weapon >= 0 and (s == "1" or weapon in HEAVY or weapon in TWIN or weapon in BOW or weapon == 20)
		var hand = "fist" if grasp else "closed"
		attach("palm" + s, parts["body.open" if open else "body." + hand])
	if weapon >= 0:
		var rack = library("weapons")
		var key = "w%d." % weapon
		attach("grip", rack[key + "grip"])
		if weapon in TWIN:
			attach("second", rack[key + "grip"])
		elif weapon in BOW or weapon == 20:
			for s in ["1", "-1"]:
				attach("string" + s, rack[key + "string"])
			attach("ammo", rack[key + "ammo"])
	bind_pose()
	idle(0., false)


func tile(r, slot, item):
	race = r
	var slots = [0, 0, 0, 0, 0, 0]
	slots[slot] = item.shape
	wardrobe("h%d" % r, slots, slots, slot)
	var rot = Basis(Vector3.RIGHT, .22) * Basis(Vector3.UP, -2.73 if slot == 5 else .38)
	var bounds
	for joint in joints.values():
		for part in joint.get_children():
			var box = Transform3D(rot, Vector3.ZERO) * part.get_aabb()
			bounds = box if bounds == null else bounds.merge(box)
	var factor = .87 / maxf(bounds.size.x, bounds.size.y)
	transform = Transform3D(rot * factor, -bounds.get_center() * factor)


func bind_pose():
	var span = FRAME[race][0]
	var shoulder = FRAME[race][1]
	var right = Vector3(span + 17, shoulder - 65, 36)
	var left = Vector3(-span - 16, shoulder - 68, 35)
	var tilt = .47
	var roll = -.23
	var yaw = -.28
	var left_basis = Basis(Vector3.BACK, -.34) * Basis(Vector3.RIGHT, .51)
	if weapon in [0, 33]:
		right = Vector3(span + 14, shoulder - 17, 74)
		tilt = .045
		roll = -.145
	elif weapon in HEAVY:
		# Grip near the head, brace lower on the SAME rigid shaft.
		right = Vector3(41, shoulder - 7, 81 if race != 4 else 90)
		roll = -.86 if weapon in [34, 19, 43] else -.79
		tilt = -.05
		yaw = -.10
		support = 99. if race in [4, 6] else 92.
	elif weapon in [17, 18, 36, 40, 42, 44]:
		right = Vector3(span + 22, shoulder - 14, 69)
		roll = -.32 if weapon in [40, 44] else -.09
		tilt = .09
		yaw = -.21
		left.y += 17
	elif weapon in BOW:
		right = Vector3(span + 57, 158, 74)
		roll = 0.
		yaw = -.24
		tilt = 0.
		left = Vector3(-span + 14, 104, 69)
	elif weapon == 20:
		right = Vector3(24, 128, 82)
		yaw = -.18
		tilt = .05
		roll = 0.
		left = Vector3(-28, 123, 81)
	elif weapon in TWIN:
		right = Vector3(span + 15, 106, 63)
		left = Vector3(-span - 4, 88, 76)
		yaw = -.43
		roll = -.44
		tilt = .3
		left_basis = Basis(Vector3.UP, -.37) * Basis(Vector3.BACK, -.61) * Basis(Vector3.RIGHT, .75)
	elif weapon == 41:
		right = Vector3(span + 10, 110, 69)
	if joints.has("shield"):
		left = Vector3(-span + 5, 107, 73)
		left_basis = Basis(Vector3.UP, -.24)
	if race == 7 and weapon in [40, 44, -1]:
		left = Vector3(-span - 42, 135, 47)
		left_basis = Basis.IDENTITY
	rest = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, tilt), right)
	free = Transform3D(left_basis, left)


# A two-bone solution with a fixed elbow pole. The wrist is behind the
# palm, not on the shaft. Orient the fingers using the local handle frame.
func arm(side, palm):
	var suffix = str(side)
	var frame = FRAME[race]
	var shoulder = Vector3(frame[0] * side, frame[1], 0)
	var wrist = palm * Vector3(-5 * side, -5, -14)
	var ray = wrist - shoulder
	var dir = ray.normalized()
	var pole = Vector3(.65 * side, -1., -.31)
	var bend = (pole - dir * dir.dot(pole)).normalized()
	var d = maxf(1., ray.length())
	var a = frame[2]
	var b = frame[3]
	var along = (a * a - b * b + d * d) / (2. * d)
	var elbow = shoulder + dir * along + bend * sqrt(maxf(0., a * a - along * along))
	link("upper" + suffix, shoulder, elbow, 60.)
	link("lower" + suffix, elbow, wrist, 60.)
	joints["palm" + suffix].transform = palm.scaled_local(Vector3(side, 1, 1))


func link(label, start, end, length):
	var line = end - start
	var orient = Basis(Quaternion(Vector3.UP, line.normalized()))
	orient.y = line / length
	joints[label].transform = Transform3D(orient, start)


func idle(phase, moving):
	if race < 0 or hitting:
		return
	var wave = sin(phase * [.91, .78, .96, .87, .83, 1.1, .77, .7][race]) if moving else 0.
	var a = rest.translated(Vector3(0, wave * (1. if weapon in BOW else 2.4), wave))
	var b = free.translated(Vector3(0, wave * (5. if race == 7 else 1.7), -wave))
	if race == 7 and joints.has("wisps"):
		joints.wisps.rotation.y = wave * .34
	if race == 5 and joints.has("tail"):
		turn("tail", Vector3.UP, .09 * wave, Vector3.ONE)
	set_hands(a, b)


func set_hands(a, b, draw = 0., after = -1., aim = 0.):
	if weapon >= 0:
		joints.grip.transform = a
	if weapon in HEAVY:
		b = a.translated_local(Vector3.DOWN * support)
	elif weapon in TWIN:
		joints.second.transform = b
	elif weapon == 20:
		b = a.translated_local(Vector3(0, 4, 46))
	if joints.has("shield"):
		joints.shield.transform = b.translated_local(Vector3.BACK * 14.)
	var release = Vector3.ZERO
	if weapon in BOW or weapon == 20:
		var crossbow = weapon == 20
		var snap = sin(maxf(0., after) * PI * 4.) * exp(-after * 6.)
		var nock = Vector3(0, 14, -42 + 68 * snap) if crossbow else Vector3(-62 - 24 * draw + 15 * snap, 0, 0)
		for s in [-1, 1]:
			var tip = Vector3(88.8 * s, 14, 62) if crossbow else Vector3(-62, 148 * s, 0)
			link("string" + str(s), a * tip, a * nock, 1.)
		if not crossbow:
			var hook = a * Vector3(-62 - 24 * draw, 0, 0)
			b.origin = b.origin.lerp(hook, smoothstep(0., .56, aim))
			b.basis = b.basis.slerp(a.basis, aim)
		var shaft = a.translated_local(nock)
		if crossbow:
			shaft.basis *= Basis(Vector3.UP, -PI * .5)
		shaft.origin += shaft.basis.x * 63. + shaft.basis.z * 9.
		joints.ammo.transform = shaft
		joints.ammo.visible = (crossbow or aim > .27) and after < 0.
		release = shaft * Vector3(102, 0, 0)
	arm(1, a)
	arm(-1, b)
	return release


func action(rot, wrist, wind, cut, settle, draw, after, face, sample):
	if rig_id == 6:
		var socket = Vector3(-63, 209, 39)
		var lance = Basis(Vector3.RIGHT, -.32 * wind + .39 * cut)
		var swing = Transform3D(lance, socket - lance * socket)
		if sample:
			return to_global(swing * Vector3(-63, 287, 236))
		joints.grip.transform = swing
		return Vector3.ZERO
	if race < 0:
		if rig_id == 50:
			turn("hand-1", Vector3.BACK, -.49 * wind + 1.03 * cut, Vector3.ONE)
		return Vector3.ZERO
	var delta = AXES.transposed() * rot * AXES
	var reach = AXES.transposed() * wrist / SCALE
	var a = Transform3D(delta * rest.basis, rest.origin + reach)
	var b = free
	if weapon in HEAVY:
		# Keep the head clear of the face and the lower hand on the haft.
		var arc = Basis(Vector3.RIGHT, -.49 * wind + 1.21 * cut)
		var plane = Basis(Vector3.BACK, -.29 * wind + .28 * cut)
		a.basis = arc * plane * rest.basis
		a.origin = rest.origin + Vector3(4 * wind, 56 * wind - 17 * cut, 14 * wind + 24 * cut)
	elif weapon in BOW:
		a.basis = rest.basis.slerp(Basis(Vector3.UP, -PI * .5), face)
		a.origin = rest.origin.lerp(Vector3(10, 169, 132), face)
	elif weapon in TWIN:
		b.basis = Basis(Vector3.RIGHT, -.52 * wind + .84 * settle) * free.basis
		b.origin += Vector3(-6 * cut, 24 * settle, 17 * settle)
	elif weapon in [-1, 41]:
		a.origin += Vector3(-9, 22, 42) * cut
		if joints.has("shield"):
			b.origin += Vector3(15, 18, 42) * cut
	else:
		b.origin += Vector3(-5, 17, -19) * cut
	if sample:
		var end = Vector3(0, 183, 0)
		if weapon in HEAVY:
			end = Vector3(73, 112, 0)
		elif weapon in TWIN:
			end = Vector3(-22, 159, 0)
		elif weapon in [36, 18]:
			end = Vector3(109, 100, 0)
		return to_global(a * end)
	hitting = true
	var arrow = set_hands(a, b, draw, after, face)
	return to_global(arrow) if weapon in BOW or weapon == 20 else Vector3.ZERO


func recover():
	if rig_id in [6, 50]:
		joints["grip" if rig_id == 6 else "hand-1"].transform = Transform3D.IDENTITY
	hitting = false
	idle(0., false)


func pose(label, xf):
	if not joints.has(label):
		return
	var local = transform.affine_inverse() * xf * transform
	joints[label].transform = local
	if label.begins_with("leg"):
		var suffix = label.substr(3)
		if joints.has("shin" + suffix):
			var x = -int(suffix) * (FRAME[race][4] if race >= 0 else 56)
			var ankle = Vector3(x, 24, 0)
			var hip = Vector3(x * .68, 86, 0)
			var dir = ankle - hip
			var target = local * ankle - hip
			var unit = dir.normalized()
			var bridge = Basis(Quaternion(unit, target.normalized()))
			var extra = target.length() / dir.length() - 1.
			var stretch = Basis.IDENTITY
			stretch.x += unit * extra * unit.x
			stretch.y += unit * extra * unit.y
			bridge *= stretch
			joints["shin" + suffix].transform = Transform3D(bridge, hip - bridge * hip)


func turn(label, axis, angle, stretch):
	# Legacy reset calls must not overwrite the freshly solved weapon sockets.
	if label in ["grip", "second", "forearm", "support", "draw_hand", "off_arm"]:
		return
	if label == "carry" and race >= 0 and not hitting:
		var step = Vector3(0, 23, 67) * angle
		set_hands(rest.translated(step), free.translated(-step))
		return
	if not joints.has(label):
		return
	var center = Vector3(0, 151, 0)
	if label.begins_with("wing"):
		center = Vector3(-signf(float(label.substr(4))) * 38, 151, 28)
		if rig_id == 61:
			var bat = int(label.substr(4))
			center = [Vector3(0, 194, 14), Vector3(-79, 100, 6), Vector3(76, 109, -10)][absi(bat) - 1]
			center.x -= signi(bat) * 19
	elif label.begins_with("hand"):
		center = Vector3(-int(label.substr(4)) * 94, 171, 0)
	elif label.begins_with("wheel") or label.begins_with("hoof"):
		center = joints[label].get_child(0).get_aabb().get_center()
		if label.begins_with("hoof"):
			center.y = 109
	elif label == "skirt":
		center.y = 92
	elif label == "tail":
		center = Vector3(0, 82, -33)
	elif label == "cape":
		center = Vector3(0, 154, -30)
	elif label == "skull":
		center.y = FRAME[race][1] + 26 if race >= 0 else 170
	elif label in ["arm", "stone"]:
		center.y = 155
	elif label == "wisps":
		center.y = 23
	if label.begins_with("leg"):
		# The supporting foot stays planted. Let only the leading heel lift.
		var t = maxf(0., angle)
		var step = Transform3D(Basis(Vector3.RIGHT, .23 * t), Vector3(0, 12, 52) * t)
		pose(label, transform * step * transform.affine_inverse())
		return
	var rot = AXES.transposed() * Basis(axis, angle) * Basis.from_scale(stretch) * AXES
	var xf = Transform3D(rot, center - rot * center)
	joints[label].transform = xf
	if label == "carry" and rig_id == 6:
		joints.grip.transform = xf


func collapse(t):
	for child in get_children():
		var angle = t * (1. + child.get_index() % 5)
		child.basis = Basis(Vector3.RIGHT, angle) * maxf(.001, 1. - t * t)
		child.position.y = 10. * sin(PI * t)


func envelope(scale_factor):
	var bounds = PackedVector2Array()
	for joint in joints.values():
		for part in joint.get_children():
			if not part.visible:
				continue
			var box = part.get_aabb()
			for i in 8:
				var p = transform * joint.transform * box.get_endpoint(i) * scale_factor
				bounds.append(Vector2(absf(p.y - .65), Vector2(p.x, p.z).length()))
	return bounds

