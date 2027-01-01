extends Node3D
## Articulated, rigid 3D figures. Model space is in sculpt units, facing +Z.
## Use absolute joint transforms throughout so a missed frame or an interrupted
## attack can return directly to rest. The board's +X faces the opponent.
const Troop = preload("res://src/world/troop_motion.gd")
const Character = preload("res://src/world/character_motion.gd")
const Wardrobe = preload("res://data/wardrobe.gd")
const AttireFX = preload("res://src/world/attire_fx.gd")
const Finish = preload("res://shaders/sculpt.gdshader")
const AXES = Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT)
const SCALE = .004
# Scale in local anatomy axes before rotating onto the board. The same basis
# drives the hand, weapon and hit samples, including mirrored opponents.
const BUILD = {
	66: Vector3(1.09,.95,1.06), 67: Vector3(.96,1.04,1.),
	95: Vector3(.91,.98,.93), 129: Vector3(1.05,.92,1.06),
	132: Vector3(1.08,1.,1.08), 133: Vector3(.83,1.08,.86),
	134: Vector3(1.,.92,1.), 136: Vector3(1.04,1.07,1.),
	98: Vector3(.82,1.05,.84), 113: Vector3(.95,.89,.92),
	114: Vector3(.89,1.04,1.), 115: Vector3(.88,1.04,.94),
	117: Vector3(.83,1.08,.96), 120: Vector3(1.07,.97,1.),
}
const TROOPS = {
	4: [0, 0], 5: [0, 1], 8: [0, 42], 30: [0, 3], 31: [0, 45], 42: [0, 0], 46: [0, 0],
	47: [1, 46], 55: [2, 1], 58: [2, 35], 60: [3, 47], 66: [4, 41], 67: [4, 2],
	73: [5, 0], 76: [5, 38], 78: [6, 41], 84: [7, 43], 87: [7, 44]
}
# Shoulder half span, height, upper arm and forearm length, relaxed stance.
const FRAME = [
	[72, 149, 56, 58, 54], [79, 141, 55, 58, 62], [53, 152, 55, 55, 39], [72, 148, 58, 60, 53],
	[87, 147, 62, 64, 68], [50, 141, 51, 55, 46], [76, 148, 57, 60, 55], [61, 150, 55, 58, 47]
]
# Amount to bring each boot inward from its authored rest socket.
# Keep the planted hip and the actual boot mesh at their original size.
const HERO_INSET = [16, 15, 11, 15, 18, 15, 12, 0]
# Boot centres for grounded troop rigs, in sculpt units. roster.mjs also
# reads this table when baking the leg meshes and the shield's standing LOD.
const TROOP_STANCE = {
	4:43, 5:37, 8:37, 30:43, 31:40, 42:43, 46:41, 47:47,
	55:29, 58:30, 60:40, 66:51, 67:49, 73:32, 76:34, 78:44, 84:36
}
const HIP_LIFT = [13, 10, 15, 13, 12, 14, 12, 8]
const ARM_DROP = [67, 58, 70, 68, 61, 64, 66, 69]
const ARM_SPREAD = [16, 19, 16, 16, 20, 17, 18, 16]
const POLES = [17, 18, 36, 39]
const HEAVY = [3, 17, 18, 19, 34, 36, 37, 39, 47]
const TWIN = [2, 38]
const BOW = [1, 35]
static var libraries = {}
static var materials = {}
var finery: AttireFX
var joints = {}
var rig_id = -1
var variant = -1
var motion_id = -1
var study = false
var battle_view = false
var motion_state = &"Idle"
var reaction = Vector2.ZERO
var relief = false
const BOW_SUBSTITUTES = [93, 145, 146, 150]
var race = -1
var weapon = -1
var team = 0
var hitting = false
var wincing = false
var expression: MeshInstance3D
var motion_parts = []
var standing: MeshInstance3D
var leg_parts: Array[MeshInstance3D] = []
# Dozens of new actors can share the authored neutral surfaces. Godot
# allocates per-instance morph buffers only on their first nonzero pose.
static var rest_meshes = {}
var defer_shapes = false
var sleeping = {}
var cloth = preload("res://src/world/secondary_motion.gd").new()
var relaxed = {}
var shoulder_shift = Vector3.ZERO
var rest = Transform3D.IDENTITY
var free = Transform3D.IDENTITY
var support = 0.
const CATCH = .54
const DROP_HEIGHT = 1.26


static func library(id, board = false):
	if not libraries.has(id):
		var resource = load("res://assets/sculpts/%s.res" % id)
		for key in ["", "board"]:
			if key and not resource.has_meta(key):
				continue
			var group = resource.get_meta(key) if key else resource
			var meshes = {}
			for i in group.get_item_list():
				meshes[group.get_item_name(i)] = group.get_item_mesh(i)
			libraries[id+key] = meshes
	return libraries.get(id+"board",libraries[id]) if board else libraries[id]


static func neutral(source):
	if not rest_meshes.has(source):
		var mesh = ArrayMesh.new()
		for i in source.get_surface_count():
			mesh.add_surface_from_arrays(source.surface_get_primitive_type(i),source.surface_get_arrays(i))
		rest_meshes[source] = mesh
	return rest_meshes[source]


func activate(part, weight):
	if not sleeping.has(part): return true
	if weight == 0.: return false
	part.mesh = sleeping[part]
	sleeping.erase(part)
	return true


func attach(label, mesh, rank = 0, complete = false):
	if not joints.has(label):
		var joint = Node3D.new()
		joint.name = label
		add_child(joint)
		joints[label] = joint
	var part = MeshInstance3D.new()
	var count = mesh.get_blend_shape_count()
	var sway = count == 2 and mesh.get_blend_shape_name(0) == &"SwayLeft"
	if defer_shapes and (sway or (label=="skull" and count==6)):
		sleeping[part] = mesh
		part.mesh = neutral(mesh)
	else:
		part.mesh = mesh
	if label == "skull" and count == 6:
		expression = part
	elif sway:
		var pace = 1.
		var lag = .28
		match label:
			"tail":
				pace = .67
				lag = 1.55
			"skull":
				pace = 1.23 if race == 5 else .87
				lag = .97
			"skirt", "wisps":
				lag = .71
			"cape", "carry":
				pace = .79
				lag = 1.23
		if label.begins_with("wing"):
			pace = 1.4 if rig_id == 61 else 1.
			lag = .65
		motion_parts.append([part, pace, lag])
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var accent = race if rank >= 3 else -1
	var key = Vector4i(team, rank, int(complete), accent)
	if not materials.has(key):
		var finish = ShaderMaterial.new()
		finish.shader = Finish
		finish.set_shader_parameter("team", team * .48)
		finish.set_shader_parameter("garment_rank", float(rank))
		finish.set_shader_parameter("full_set", complete)
		if accent >= 0:
			finish.set_shader_parameter("regalia_light", Color(AttireFX.LIGHT[race]))
			finish.set_shader_parameter("regalia_accent", Color(AttireFX.ACCENT[race]))
		materials[key] = finish
	part.material_override = materials[key]
	if label in ["tail", "cape", "charm"]:
		cloth.bind(part, label, race, study and race == 1)
	joints[label].add_child(part)


func wardrobe(id, slots, look, isolated = -1):
	var meshes = library(id, defer_shapes and study)
	var collection = AttireFX.collection(race, look) if rig_id == 12 and isolated < 0 else -1
	for key in meshes:
		var info = key.split(".")
		var rank = 0
		var complete = false
		if info[0] == "body":
			if info[1] in ["hair","cropped"] and (info[1]=="cropped") != (slots[0] in [1,3,4]):
				continue # Leon's closed helmets cover the loose curls.
			if isolated >= 0 or info[1] in ["upper", "lower", "fist", "open", "closed", "relaxed"]:
				continue
		else:
			var slot = int(key[0])
			if isolated >= 0 and isolated != slot:
				continue
			if slots[slot] != int(key[1]):
				continue
			if rig_id == 12 or isolated >= 0:
				var item = Wardrobe.items(race, slot)[look[slot]]
				rank = item.rank
				complete = collection >= 0
		attach("skull" if info[1] in ["expression","hair","cropped"] else info[1], meshes[key], rank, complete)
	if collection >= 0:
		finery = AttireFX.new(race, collection, battle_view)
		add_child(finery)


func dress(u, equipped_id = null):
	rig_id = 88 if u.get("phantom", false) else u.k
	team = -1 if u.s == 0 else 1
	var slots = [0, 0, 0, 0, 0, 0]
	var look = slots
	variant = u.get("variant", -1)
	var id = "v%d" % variant if variant >= 0 else "u%d" % rig_id
	motion_id = preload("res://src/world/expansion_art.gd").MOTION.get(variant,variant)
	if rig_id == 12:
		race = u.race
		weapon = u.w
		id = "h%d" % race
		look = Wardrobe.expand(u.look, race)
		slots = Wardrobe.shapes(race, look)
	elif TROOPS.has(rig_id):
		race = TROOPS[rig_id][0]
		weapon = TROOPS[rig_id][1]
	study = Character.included(rig_id, race, motion_id)
	basis = AXES * Basis.from_scale(BUILD.get(motion_id if motion_id >= 0 else rig_id, Vector3.ONE)) * SCALE
	# Mirror the throwing stance so the casting arm stays on the near
	# shoulder for both armies instead of vanishing behind the hood.
	if motion_id in [93,150]:
		basis.x = -basis.x
	wardrobe(id, slots, look)
	if joints.has("planted"):
		standing = joints.planted.get_child(0)
		for label in ["leg1","leg-1","shin1","shin-1","thigh1","thigh-1"]:
			leg_parts.append(joints[label].get_child(0))
		set_planted(true)
	if motion_id == 148:
		rider_draw(0., 0., -1.)
	if motion_id in BOW_SUBSTITUTES or motion_id in [94,107,125,160]:
		# Never bind the parent rig’s string, quiver or hammer to a different prop.
		weapon = motion_id
	if race < 0:
		return
	var parts = library(id, defer_shapes and study)
	for s in ["1", "-1"]:
		attach("upper" + s, parts["body.upper"])
		attach("lower" + s, parts["body.lower"])
		var open = s == "-1" and race == 7 and weapon == 40
		var grasp = weapon >= 0 and (s == "1" or motion_id in [89,146,160,163] or weapon in HEAVY or weapon in TWIN or weapon in [20, 107] or joints.has("tool") or (study and joints.has("shield")))
		relaxed[int(s)] = not (grasp or open or joints.has("shield") or rig_id == 66)
		var hand = "relaxed" if relaxed[int(s)] else "closed"
		if open:
			hand = "open"
		elif grasp:
			hand = "fist"
		attach("palm" + s, parts["body." + hand])
	equip(u.get("w",-1) if equipped_id==null else equipped_id)
	if rig_id == 12:
		for side in [-1,1]:
			pose("leg"+str(side),Transform3D.IDENTITY)
	bind_pose()
	idle(0., false)


static func ammunition(armament, equipped_id):
	# Troops 58/114 and bow 147 borrow the draw of 35, but use the
	# standard longbow's original string and arrow.
	return 1 if armament==35 and equipped_id!=35 else armament


func equip(equipped_id = -1):
	if weapon < 0:
		return
	# Troops bring card-specific props. Only heroes and drag previews
	# select the shaft from the shared rack. Strings keep the same endpoints.
	var key = "w%d." % weapon
	if not joints.has("grip"):
		attach("grip", library("weapons")[key + "grip"])
	if weapon in TWIN:
		attach("second", joints.grip.get_child(0).mesh)
	elif weapon in BOW or weapon == 20:
		var rack = library("weapons")
		key = "w%d." % ammunition(weapon,equipped_id)
		for s in ["1", "-1"]:
			attach("string" + s, rack[key + "string"])
		attach("ammo", rack[key + "ammo"])


func tile(r, slot, item):
	race = r
	var slots = [0, 0, 0, 0, 0, 0]
	slots[slot] = item.shape
	var look = Wardrobe.expand(0,r)
	look[slot] = item.id
	wardrobe("h%d" % r, slots, look, slot)
	var rot = Basis(Vector3.RIGHT, .22) * Basis(Vector3.UP, -2.73 if slot == 5 else .38)
	var bounds
	for joint in joints.values():
		for part in joint.get_children():
			var box = Transform3D(rot, Vector3.ZERO) * part.get_aabb()
			bounds = box if bounds == null else bounds.merge(box)
	var factor = .87 / maxf(bounds.size.x, bounds.size.y)
	transform = Transform3D(rot * factor, -bounds.get_center() * factor)


# Deployment uses the equipped 3D parts, including the taut string and bolt.
func weapon_preview(k, hero = -1):
	if weapon < 0:
		weapon = preload("res://src/world/expansion_art.gd").gear(k)
		equip(k)
		preload("res://src/world/expansion_art.gd").embellish_weapon(self,k)
	if hero >= 0:
		# Share the release pose with the live rig, without creating an extra hero.
		race = hero
		relaxed = {1: false, -1: false}
		bind_pose()
		race = -1
		var lift = Vector3(0., Character.catch_height(hero,weapon), 9.)
		set_hands(rest.translated(lift), free.translated(lift))
		return
	var a = Transform3D(Basis(Vector3.BACK, -.48), Vector3.ZERO)
	var b = Transform3D(Basis(Vector3.BACK, .48), Vector3(-42, 0, 0))
	set_hands(a, b)
	var rot = Basis(Vector3.RIGHT, -.46) * Basis(Vector3.UP, -.22)
	var box = Transform3D(rot, Vector3.ZERO) * a * joints.grip.get_child(0).get_aabb()
	if weapon in TWIN:
		box = box.merge(Transform3D(rot, Vector3.ZERO) * b * joints.second.get_child(0).get_aabb())
	var scale_by = 1.03 / maxf(box.size.x, box.size.y)
	transform = Transform3D(rot * scale_by, -box.get_center() * scale_by)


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
		if weapon in [19, 34]:
			support = 64. if race in [1, 4, 6] else 56.
		elif weapon in POLES:
			support = (72. if weapon in [17, 39] else 64.) + (5. if race in [4, 6] else 0.)
			right = Vector3(30., shoulder + 4., 81.)
			roll = -.97 if weapon in [17, 39] else -.77
			tilt = .14
			yaw = -.16
	elif weapon in [40, 42, 44]:
		right = Vector3(span + 22, shoulder - 14, 69)
		roll = -.32 if weapon in [40, 44] else -.09
		tilt = .09
		yaw = -.21
	elif weapon in BOW:
		right = Vector3(span + 57, 158, 74)
		roll = 0.
		yaw = -.24
		tilt = 0.
	elif weapon == 20:
		right = Vector3(16, 129, 57)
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
		right = Vector3(span + 22, 74, 34)
		tilt = -.05
	if joints.has("shield"):
		left = Vector3(-span + 5, 107, 73)
		left_basis = Basis(Vector3.UP, -.24)
	match rig_id:
		31:
			right = Vector3(span + 16, 137, 67)
			tilt = -.1
			roll = -.045
			yaw = -.14
		47:
			right = Vector3(span + 8, 147, 70)
			left = Vector3(-span, 102, 70)
			tilt = .31
			left_basis = Basis(Vector3.RIGHT, -.2)
		60:
			right = Vector3(18, 162, 85)
			support = 61.
			roll = -.59
			tilt = .13
		66:
			right = Vector3(span + 19, 90, 44)
			left = Vector3(-span - 12, 96, 54)
		67:
			right = Vector3(span - 10, 96, 68)
			left = Vector3(-span + 10, 96, 68)
			roll = .51
			tilt = .26
			left_basis = Basis(Vector3.UP, PI) * Basis(Vector3.BACK, .51) * Basis(Vector3.RIGHT, -.26)
		73:
			tilt = 1.31
			right.y -= 25
		76:
			roll = -.18
			tilt = .65
			left_basis = Basis(Vector3.BACK, .27) * Basis(Vector3.RIGHT, 1.02)
		78:
			left = Vector3(-span + 19, 114, 95)
		84:
			right = Vector3(span + 13, 161, 67)
			left = Vector3(-span - 13, 110, 57)
			roll = .015
			tilt = -.055
			left_basis = Basis.IDENTITY
		87:
			right = Vector3(span + 13, 139, 61)
			roll = .17
			tilt = -.23
	if motion_id in BOW_SUBSTITUTES or motion_id == 107:
		right = Vector3(span + 20, 131, 71)
		yaw = -.13
		roll = -.27 if motion_id == 93 else 0.
		tilt = -.14 if motion_id == 93 else -.12
	if race == 7 and weapon == 40:
		left = Vector3(-span - 42, 135, 47)
		left_basis = Basis.IDENTITY
	rest = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, tilt), right)
	free = Transform3D(left_basis, left)
	if motion_id in [89,133,138]:
		rest.origin = Vector3(span+13.,shoulder-19.,65.)
		rest.basis = Basis.from_euler(Vector3(.37 if motion_id==133 else .18,-.08,-.12))
	if motion_id == 89:
		rest = Transform3D(Basis(Vector3.UP,-.96) * Basis(Vector3.RIGHT,1.24),Vector3(49.,104.,55.))
	if motion_id == 145:
		rest.origin = Vector3(106,122,103)
		rest.basis = Basis.IDENTITY
	if motion_id == 107:
		rest.origin.x = 23.
		free = rest.translated_local(Vector3(-27.,-4.,39.))
	Troop.guard(self)
	if relaxed[1]:
		rest = hanging(1)
	if relaxed[-1]:
		free = hanging(-1)
	if study or (rig_id < 0 and race in Character.HEROES):
		Character.ready_pose(self)


func hanging(side):
	var frame = FRAME[race]
	var drop = ARM_DROP[race]
	var spread = ARM_SPREAD[race]
	if study:
		drop += [4,3,4,0,0,1][race]
		spread -= [6,4,6,0,0,5][race]
	var center = Vector3(side * (frame[0] + spread), frame[1] - drop, 7 + 1.5 * side)
	# A soft wrist break follows the forearm, thumb to the front.
	return Transform3D(Basis.from_euler(Vector3(-.12, -.19 * side, -.045 * side)), center)


# A two-bone solution with a fixed elbow pole. The wrist is behind the
# palm, not on the shaft. Orient the fingers using the local handle frame.
func arm(side, palm):
	var suffix = str(side)
	var frame = FRAME[race]
	var shoulder = Vector3(frame[0] * side, frame[1], 0) + shoulder_shift
	var loose = relaxed[side]
	var wrist = palm * (Vector3(0, 10, 0) if loose else Vector3(-5 * side, -5, -14))
	if study or weapon in BOW:
		shoulder = Character.shoulder(self, side, wrist)
	var ray = wrist - shoulder
	var dir = ray.normalized()
	var pole = Vector3(.092 * side, -.1, -1.) if loose else Vector3(.65 * side, -1., -.31)
	if study or weapon in BOW:
		pole = Character.elbow_pole(self, side, loose, dir)
	var bend = (pole - dir * dir.dot(pole)).normalized()
	var d = maxf(1., ray.length())
	var a = frame[2]
	var b = frame[3]
	# Leave part of the upper sleeve under the pauldron in a relaxed stance.
	# Ease back to full reach when lifting the arm or drawing the bowstring.
	if loose:
		var resting = Vector2(ARM_DROP[race] - 10., ARM_SPREAD[race]).length() + 2.2
		var extension = smoothstep(resting, a + b, d)
		var length = minf(a + b, maxf(resting, d + 1. + 7. * sin(extension * PI)))
		var share = lerpf(.47,float(a)/(a+b),extension) if study else .47
		a = length * share
		b = length * (1.-share)
	var along = (a * a - b * b + d * d) / (2. * d)
	var elbow = shoulder + dir * along + bend * sqrt(maxf(0., a * a - along * along))
	if study:
		Character.pauldron(self,side,shoulder,elbow)
	link("upper" + suffix, shoulder, elbow, 60.)
	link("lower" + suffix, elbow, wrist, 60.)
	if loose:
		var width = lerpf(.86, 1., smoothstep(64., 114., d))
		var taper = Vector3(width, 1., width)
		for label in ["upper" + suffix, "lower" + suffix]:
			joints[label].basis = joints[label].basis.scaled_local(taper)
	joints["palm" + suffix].transform = palm.scaled_local(Vector3(side, 1, 1))


func link(label, start, end, length):
	var line = end - start
	var orient = Basis(Quaternion(Vector3.UP, line.normalized()))
	orient.y = line / length
	joints[label].transform = Transform3D(orient, start)


# The six absolute shape keys are shared across races, weights are per actor.
# Keep their sum <= 1 so corners of lids and lips stay on the facial surface.
func emote(blink = 0., focus = 0., strike = 0., hurt = 0., gaze = 0.):
	if expression == null or not activate(expression,blink+focus+strike+hurt+absf(gaze)):
		return
	var weights = [blink, focus * (1. - strike), strike, hurt, maxf(-gaze, 0.), maxf(gaze, 0.)]
	var left = 1.
	for i in [3, 2, 1, 0, 4, 5]:
		var value = clampf(weights[i], 0., left)
		shape(expression, i, value)
		left -= value


func head_pose(nod = 0., yaw = 0., tilt = 0., focus = 0.):
	var neck = Vector3(0, FRAME[race][1] + 26, 0)
	var chin = .073 if race == 6 else 0.
	if rig_id != 12:
		chin += .155 if rig_id in [5, 8, 55, 58, 84, 87] else .095
	if battle_view and study and not wincing:
		# Look across the field at rest. The neck leads back to the
		# targeting line as the shoulders load, without tilting the feet.
		var watch = 1.-smoothstep(0.,.84,focus)
		chin += .066+.082*watch
		if rig_id == 12:
			chin += Character.WATCH[race].x*watch
			yaw -= Character.WATCH[race].y*watch
	if rig_id == 12 and race == 5 and weapon < 0 and not battle_view:
		tilt += .072
		yaw -= .056
		chin += .046
	var rot = Basis.from_euler(Vector3(nod - chin, yaw, tilt))
	joints.skull.transform = Transform3D(rot, neck - rot * neck + shoulder_shift)
	if study and rig_id==12 and weapon>=0:
		# A small chin tuck for guards that cross below the braids.
		if (race==1 and weapon not in [19,34]) or (race==2 and weapon not in BOW):
			joints.skull.position += Vector3(-2.,3.,-9.)


func breathe(offset):
	if study or weapon in BOW:
		Character.torso(self, offset, 0.)
		return
	shoulder_shift = offset
	joints.torso.position = offset


static func lid(t):
	return smoothstep(0., .066, t) * (1. - smoothstep(.087, .192, t))


func attention(t, wave):
	# Irregular spacing. The eyes move first, followed by a small head turn.
	var pace = [1., 1.21, .94, 1.32, 1.13, .88, 1.44, 1.59][race]
	var cycle = fposmod(t / pace + race * 1.69 + team * .46, 12.)
	var blink = maxf(lid(cycle - 1.18), maxf(lid(cycle - 6.05), lid(cycle - 9.29)))
	if race in [0, 5]:
		blink = maxf(blink, lid(cycle - 6.38))
	var look = glance(cycle) * (.64 if race in [1, 3, 6] else .9)
	var follow = glance(cycle - .14)
	var tilt = [.012, .01, .024, -.023, -.014, .061, .008, .046][race]
	emote(blink, 0., 0., 0., look * (1. - blink))
	head_pose(wave * .024 + .013 * follow, .058 * follow, tilt * follow + .008 * wave)


static func glance(t):
	var left = smoothstep(1.26, 1.38, t) * (1. - smoothstep(2.8, 3.08, t))
	var right = smoothstep(7.4, 7.55, t) * (1. - smoothstep(8.92, 9.12, t))
	return right - left


static func shape(part, channel, weight):
	# A redundant blend write can still schedule a complete mesh update
	# on compatibility renderers. Each instance owns its own weights.
	if not is_equal_approx(part.get_blend_shape_value(channel), weight):
		part.set_blend_shape_value(channel, weight)


func curl_fingers(side, amount):
	if relaxed[side]:
		var hand = joints["palm" + str(side)].get_child(0)
		shape(hand, 0, amount)
		shape(hand, 1, 0.)
		shape(hand, 2, 0.)


func swing_hand(side, amount, lag, rise):
	var hand = rest if side == 1 else free
	hand.origin += Vector3(side * absf(amount) * 3., rise, amount * 34.)
	hand.basis = Basis(Vector3.RIGHT, -.31 * lag) * hand.basis
	return hand


# Chest height, head centre, pitch and juvenile scale in drakes.mjs.
const DRAGONS = {
	82:[124,197,122,7,1.],97:[156,175,142,7,1.],161:[104,143,106,7,.84],
	165:[104,179,85,10,1.05],167:[175,166,139,22,1.],168:[153,242,85,-12,1.]
}


func dragon_profile():
	return DRAGONS[motion_id if motion_id>=0 else rig_id]


func dragon_socket(point):
	var d = dragon_profile()
	return Vector3(0,d[1],d[2]) + Basis(Vector3.RIGHT,deg_to_rad(d[3])) * (point*d[4])


func dragon_head(xf, gape = 0.):
	joints.skull.transform = xf
	var hinge = dragon_socket(Vector3(0,-15,8))
	var rot = Basis(Vector3.RIGHT, gape)
	joints.jaw.transform = xf * Transform3D(rot,hinge-rot*hinge)


func dragon_strike(wind,cut,settle,sample):
	var nest = motion_id==165
	var root = Vector3(0,dragon_profile()[0],32)
	var pitch = (-.22*wind + (.09 if motion_id==167 else .24)*cut - .07*settle) * (.42 if nest else 1.)
	var neck = Basis.from_euler(Vector3(pitch,.09*wind-.035*settle,0.))
	var shift = Vector3(0,8*wind-3*cut,(9 if nest else 21)*cut-12*wind)
	var xf = Transform3D(neck,root-neck*root+shift)
	if not sample:
		hitting = true
		dragon_head(xf,.12*wind+(.26 if nest else .46)*cut+.09*settle)
		var span = {161:.82,165:.34,167:1.14,168:.94}.get(motion_id,1.)
		for side in [-1,1]:
			turn("wing"+str(side),Vector3.RIGHT,side*span*(.48*wind-.56*cut+.16*settle),Vector3.ONE)
	return to_global(xf * dragon_socket(Vector3(0,-34,72 if nest else 99)))


func idle(phase, moving):
	if joints.has("jaw") and not hitting and not wincing:
		var wave = sin(phase*.68) if moving else 0.
		var root = Vector3(0,dragon_profile()[0],32)
		var neck = Basis.from_euler(Vector3(.037*wave,.065*sin(phase*.43) if moving else 0.,0.))
		dragon_head(Transform3D(neck,root-neck*root),.046*maxf(0.,wave))
	if race < 0 or hitting or wincing:
		return
	motion_state = &"Idle"
	var pace = [.91, .78, .96, .87, .83, 1.1, .77, .7][race]
	var clock = phase * pace
	var wave = sin(clock) if moving else 0.
	var lag = sin(clock - .57) if moving else 0.
	var drift = sin(clock * .47 + .5) if moving else 0.
	if not study or not moving:
		breathe(Vector3(1.15 * drift, 1.95 * wave, .82 * lag))
	if expression != null and moving:
		attention(phase / 3., wave)
	else:
		emote()
		head_pose()
	var a = rest.translated(Vector3(0, wave * (1. if weapon in BOW else 2.4), wave))
	var b = free.translated(Vector3(0, wave * (5. if race == 7 else 1.7), -wave))
	if race == 7 and joints.has("wisps"):
		joints.wisps.rotation.y = wave * .34
	if relaxed[1]:
		a = swing_hand(1, -.091 * lag + .05 * drift, -.19 * wave, lag * 1.62)
	if relaxed[-1]:
		b = swing_hand(-1, .086 * wave - .061 * drift, .17 * lag, wave * 1.94)
	# The idle finger flex is sub-pixel on the board. Keep wrist motion
	# and restore both relaxed hands after a cast, gesture or punch.
	var fine = not (battle_view and study)
	curl_fingers(1, maxf(0., lag * .12) if fine else 0.)
	curl_fingers(-1, maxf(0., wave * .1) if fine else 0.)
	if study and moving:
		var before = shoulder_shift
		Character.idle(self, phase, wave, drift, a, b)
		joints.skull.position += shoulder_shift-before
		if rig_id==12 and race in [1,2,5]:
			# Beard and braid tips follow at low amplitude at rest. Sample
			# them at 12 Hz from the phase clock, with no per-actor timer.
			var sample_time = floorf(phase*4.)*.25 if battle_view else phase
			var tail = sin(sample_time * pace * .47 + .5)
			flow(sample_time*.58,.11+.058*tail)
		return
	if study and not moving:
		flow(0.,0.)
	set_hands(a, b)


# Only the public armour / ward / heal cue can start a reaction. Damage,
# movement, death and the actor's own attack always take priority.
func feedback(now):
	if reaction.y<=0.: return
	var u = (now-reaction.x)/reaction.y
	if u>=1. or wincing or hitting:
		reaction = Vector2.ZERO
		if motion_state in [&"Guard",&"Heal"]: idle(0.,false)
		return
	if u<0.: return
	var pulse = sin(PI*u)
	if relief:
		motion_state = &"Heal"
		emote(.56*pulse)
		Character.torso(self,Vector3.UP*4.*pulse,.04*pulse)
		head_pose(-.14*pulse,0.,.04*pulse)
		set_hands(rest.translated(Vector3.UP*5.*pulse),free.translated(Vector3.UP*4.*pulse))
	else:
		motion_state = &"Guard"
		emote(.0,.68*pulse)
		Character.guard(self,pulse,true,0.)


# Legacy shape keys still articulate earrings, crests and beards.
# Cloth and tails use the continuous solver, not stride phase.
func flow(phase, weight):
	for channel in motion_parts:
		var part = channel[0]
		if part.get_parent().name in [&"tail", &"cape"]:
			continue
		if not activate(part,weight): continue
		var sway = sin(phase * channel[1] - channel[2])
		shape(part, 0, weight * (.5 - .5 * sway))
		shape(part, 1, weight * (.5 + .5 * sway))


# All translations are relative to the authored grip, in sculpt units.
# Keep the loaded hand steady on a heavy haft, pumping the wrist for blades.
func run_grip(a, phase, weight):
	var swing = -cos(phase - .23)
	var beat = sin(phase * 2. - .64)
	var lag = -cos(phase - .63)
	var offset = Vector3.ZERO
	var angles = Vector3.ZERO
	match weapon:
		0, 33:
			var long_blade = weapon == 33
			var reach = 17. if long_blade else 26.
			offset = Vector3(12, -19 + 9 * swing + 3 * beat, -29 + reach * swing)
			angles = Vector3((-.57 if long_blade else -.81) + .36 * lag, -.07, -.27 + .08 * swing)
		19, 34:
			var mass = 1. if weapon == 34 else .76
			offset = Vector3(2 * swing, 10 + 7 * mass + 4 * beat, -5 + 5 * swing)
			angles = Vector3(.14 - .09 * mass + .06 * beat, -.095 * lag, -.19 * mass + .058 * swing)
		93, 107, 145, 146, 150:
			offset = Vector3(4 * lag, 5 * beat, 11 * swing)
			angles = Vector3(.14 * swing, -.08, -.06 * lag)
		43, 45:
			offset = Vector3(6, 6 + 4 * beat, 4 + 11 * swing)
			angles = Vector3((-.34 if weapon == 45 else .4) + .09 * lag, .07 * swing, -.06)
		46:
			offset = Vector3(7, -9 + 7 * beat, -7 + 21 * swing)
			angles = Vector3(.27 * lag, .15, -.15)
		47:
			offset = Vector3(11, -5 + 4 * beat, -4 + 7 * swing)
			angles = Vector3(.23 * lag, .06, -.37 + .09 * swing)
		3, 37, 39:
			var pitch = {3: .18, 37: -.16, 39: .4}[weapon]
			offset = Vector3(4 + 6 * swing, 5 + 5 * beat, -5 + 8 * swing)
			angles = Vector3(pitch + .11 * lag, .13 - .14 * swing, -.15 + .1 * lag)
		17:
			offset = Vector3(5, -9 + 4 * beat, 4 + 8 * swing)
			angles = Vector3(.53 + .085 * lag, .09 + .058 * swing, -.14)
		18, 36:
			offset = Vector3(6, 6 + 7 * swing, 3 + 9 * swing)
			angles = Vector3(.15 + .12 * lag, .09, -.18 - .07 * lag)
		1, 35:
			offset = Vector3(-6, -13 + 5 * beat, -8 + 14 * swing)
			angles = Vector3((.59 if weapon == 35 else .42) + .095 * lag, -.13, -.22 + .036 * beat)
		20:
			offset = Vector3(-4 + 4 * swing, 6 + 3 * beat, -11 + 4 * swing)
			angles = Vector3(.16 + .052 * beat, -.32 + .1 * lag, .14)
		2, 38:
			offset = Vector3(7, -6 + 10 * swing, -19 + 32 * swing)
			angles = Vector3((-.84 if weapon == 38 else .32) + .5 * lag, .44, -.26)
		40, 42, 44:
			offset = Vector3(3, 4 + 9 * beat, 1 + 13 * swing)
			angles = Vector3(.24 * lag, -.23 * swing, -.12 + .09 * beat)
		41:
			offset = Vector3(0, 17 + 14 * swing, 25 * swing)
			angles = Vector3(-.34 * lag, 0., .07 * swing)
	if study:
		if weapon == 20:
			return Character.carry_crossbow(self,weight,lag,beat)
		elif weapon in [3,37] or weapon in POLES:
			offset = Vector3(4.*swing,4.+4.*beat,3.+3.*swing)
			angles = Vector3(.051*beat,-.052*lag,-.08+.035*swing)
		elif weapon in [0,33] and race!=0:
			offset = Vector3(15.,-14.+7.*swing,-18.+12.*swing)
			angles = Vector3(-.36+.16*lag,-.055,-.34)
		elif weapon in TWIN:
			offset = Vector3(14.,-14.+10.*swing,-9.+22.*swing)
			angles = Vector3(-.41+.29*lag,.32,-.39)
		elif weapon in BOW:
			offset = Vector3(4.,-12.+5.*beat,3.+9.*swing)
			angles = Vector3(.32+.071*lag,.04,-.17)
		elif weapon in [19,34] and race in [1,2]:
			offset = Vector3(4.*swing,4.+6.*beat,2.*swing)
			angles = Vector3(.044*beat,-.045*lag,-.09+.026*swing)
	a.origin += offset * weight
	a.basis = Basis.from_euler(angles * weight) * a.basis
	return a


func stride_pose(phase, weight, carry):
	if race < 0 or hitting or wincing:
		return
	# Legs are named in board space (leg1 sits under palm-1).
	# Counter-swing the arm on the same side, letting its wrist trail.
	var swing = -cos(phase - .16) * weight
	var follow = -cos(phase - .46) * weight
	var reach = [.82, .63, .79, .87, .95, 1.07, .72, .55][race]
	motion_state = &"Move" if weight > 0. else &"Idle"
	if study:
		Character.torso(self,Vector3(-3.*swing,-3.4*weight,1.5*weight),.138*follow,.043*swing,.068*weight)
	else:
		breathe(Vector3(0, .95 * weight * sin(phase * 2.), 0))
	emote(0., weight * .27)
	var a = run_grip(rest, phase, weight)
	var b = free.translated(Vector3(0, -23, -67) * carry)
	if rig_id == 67:
		b.origin += Vector3(-7 * weight, 7 * weight - 8 * swing, -12 * weight - 19 * swing)
		b.basis = Basis(Vector3.RIGHT, .16 * weight - .32 * follow) * free.basis
	elif weapon in TWIN:
		b.origin += Vector3(-10 * weight, 11 * weight - 9 * swing, -23 * weight - 27 * swing)
		var pitch = -.97 if weapon == 38 else -.31
		b.basis = Basis.from_euler(Vector3(pitch * weight - .51 * follow, .41 * weight, .94 * weight)) * free.basis
	elif joints.has("shield"):
		b.origin += Vector3(-4, 11, 7) * weight
		b.basis = Basis(Vector3.UP, -.16 * weight + .12 * follow) * free.basis
	elif rig_id == 66:
		b.origin += Vector3(0., 9. * weight, -26. * swing)
	elif rig_id == 84:
		b.basis = Basis(Vector3.RIGHT, .17 * follow)
	elif race == 7 and not relaxed[-1]:
		b.origin.y += 10. * follow
	if motion_id in Troop.SPECIAL:
		var pair = Troop.walk(self,swing,follow,weight)
		a = pair[0]
		b = pair[1]
	if relaxed[1]:
		a = swing_hand(1, swing * reach, follow, 7. * absf(swing) + 6. * maxf(0., swing))
	if relaxed[-1]:
		b = swing_hand(-1, -swing * reach, -follow, 7. * absf(swing) + 6. * maxf(0., -swing))
	curl_fingers(1, weight * .26)
	curl_fingers(-1, weight * .26)
	set_hands(a, b)
	if motion_id==Troop.LANTERN:
		Troop.suspend_lamp(self,a,follow*.6)


func turn_step(twist):
	motion_state = &"Turn"
	# The head initiates the turn while the outside foot lifts and the cape trails.
	var local = twist * -team
	head_pose(.025 * absf(local), .31 * local, -.038 * local)
	turn("cape", Vector3.UP, -.19 * local, Vector3.ONE)
	turn("tail", Vector3.UP, -.28 * local, Vector3.ONE)
	for side in [-1, 1]:
		turn("leg" + str(side), Vector3.BACK, .48 * local * side, Vector3.ONE)
	var shift = Vector3(0., 2. * absf(local), 8. * local)
	set_hands(rest.translated(shift), free.translated(-shift))


func defeat_pose(recoil, buckle, fall_back, sway = 0.):
	motion_state = &"Death"
	wincing = true
	emote(buckle, 0., 0., recoil)
	breathe(Vector3(0., 4. * recoil - 13. * buckle, -6. * recoil))
	head_pose(.34 * buckle - .23 * recoil, -.21 * fall_back + .29 * sway, .13 * buckle + .12 * sway)
	for side in [-1, 1]:
		turn("leg" + str(side), Vector3.BACK, side * .52 * buckle, Vector3.ONE)
		curl_fingers(side, .6 * recoil)
	turn("cape", Vector3.RIGHT, -.35 * fall_back, Vector3.ONE)
	turn("tail", Vector3.UP, .48 * buckle, Vector3.ONE)
	var sink = Vector3(19. * sway, 11. * recoil - 32. * buckle, -12. * recoil)
	set_hands(rest.translated(sink), free.translated(sink + Vector3.LEFT * 15. * buckle))


func unclasp():
	# The released fingers are the same relaxed mesh as the bare-handed hero.
	for side in [1, -1]:
		if not relaxed[side]:
			var palm = joints["palm" + str(side)].get_child(0)
			palm.mesh = library("h%d" % race)["body.relaxed"]
			relaxed[side] = true
			curl_fingers(side, .68)


func knight_fall(fall_style, kneel, brace, drop, shock, bounce):
	var front = fall_style == 0
	var roll = float(fall_style == 2)
	var slump = kneel * (1. - drop)
	# Let the fabric lag the body, then settle against the back or the floor.
	var drape = (.47 if front else .65) * drop - .22 * brace - .18 * bounce
	turn("cape", Vector3.BACK, drape, Vector3.ONE)
	var nod = .46 * slump + (.09 if front else -.14) * drop - .2 * shock + .11 * bounce
	head_pose(nod, -.36 * drop + .38 * roll * brace, .14 * kneel - .38 * roll * drop)
	breathe(Vector3(12 * roll * brace, -11 * slump, 11 * slump - 7 * shock))
	for s in [-1, 1]:
		var ankle = Vector3(-s * FRAME[race][4], 24, 0)
		var tuck = (1. if front or s == 1 else .65) * slump
		var kick = (24 + 12 * s) * brace + 18 * bounce
		var trailing = (-68 if front else 26) * tuck + kick * (.26 if front else 1.)
		var offset = Vector3(0, 52 * tuck + 6 * bounce, trailing + (15. if front else -12.) * drop)
		var rot = Basis(Vector3.RIGHT, (1.23 if front else -.34) * tuck + .22 * s * drop)
		var step = Transform3D(rot, ankle + offset - rot * ankle)
		pose("leg" + str(s), transform * step * transform.affine_inverse())
	var reach = 87. * brace if front else -27. * brace
	var a = rest
	var b = free
	a.origin = rest.origin.lerp(Vector3(86, 90 + 29 * brace, 25 + reach), kneel)
	b.origin = free.origin.lerp(Vector3(-90 - 22 * roll, 96 + 44 * brace, 28 + reach), kneel)
	a.basis = rest.basis.slerp(Basis(Vector3.BACK, -1.42), drop)
	b.basis = Basis(Vector3.RIGHT, -.72 * brace) * free.basis
	if front:
		# Reach to break the fall, then slide the palms apart as the elbows give.
		a.origin = a.origin.lerp(Vector3(104, 183 + 7 * bounce, 38), drop)
		b.origin = b.origin.lerp(Vector3(-117, 157, 41 - 9 * bounce), drop)
		b.basis = b.basis.slerp(Basis(Vector3.BACK, 1.35), drop)
	else:
		var hang = smoothstep(0., .88, kneel)
		var open = 33. * drop
		a = a.interpolate_with(hanging(1).translated(Vector3(open, 10 * bounce, 12. * shock)), hang)
		b = b.interpolate_with(hanging(-1).translated(Vector3(-open, 10 * bounce, -7. * shock)), hang)
	set_hands(a, b)


func hurt(u, heavy, defended = false, dead = false):
	if expression == null and not (study and rig_id == 4):
		return
	wincing = u < 1.
	if motion_state != &"Death":
		motion_state = &"Hit" if wincing else (&"Attack" if hitting else &"Idle")
	var shock = smoothstep(0., .14, u) * (1. - smoothstep(.31, 1., u))
	var power = shock * (.78 + .22 * heavy)
	if study and not hitting:
		emote(.0, .26*power if defended else .0, .0, .0 if defended else power)
		Character.guard(self,power,defended,smoothstep(.19,1.,u) if dead else 0.)
		return
	emote(0., 0., 0., power)
	breathe(Vector3(0, 2., -4.) * power)
	var recoil = [-.17, -.09, -.13, -.11, -.12, -.156, -.085, -.098][race]
	head_pose(power * recoil, power * -.15, .09 * power)
	if not hitting:
		var a = rest.translated(Vector3(2, 10, -7) * power)
		var b = free.translated(Vector3(-4, 8, 9) * power)
		curl_fingers(1, .76 * power)
		curl_fingers(-1, .63 * power)
		set_hands(a, b)


func set_hands(a, b, draw = 0., after = -1., aim = 0.):
	if weapon >= 0:
		if joints.grip.get_parent() != self:
			arm(1, a)
			arm(-1, b)
			return Vector3.ZERO
		joints.grip.transform = a
	if motion_id==Troop.LANTERN:
		Troop.suspend_lamp(self,a,0.)
	if motion_id in [89,146,160,163]:
		b = Troop.support(motion_id,a)
	elif weapon in HEAVY:
		b = a.translated_local(Vector3.DOWN * support)
	elif weapon in TWIN:
		joints.second.transform = b
	elif weapon == 20:
		# Follow the stock pin during catch, sighting, recoil and guard.
		b = a.translated_local(Character.CROSSBOW_SUPPORT if study else Vector3(-9,-6,38))
	if joints.has("shield"):
		joints.shield.transform = b.translated_local(Vector3.BACK * (21. if study else 14.))
	if joints.has("tool"):
		joints.tool.transform = b
	if motion_id == 93:
		joints.spares.position = shoulder_shift
	var release = Vector3.ZERO
	if weapon in BOW or weapon == 20:
		var crossbow = weapon == 20
		var snap = sin(maxf(0., after) * PI * 4.) * exp(-after * 6.)
		var pull = (41. if weapon==35 else 36.)*draw
		var nock = Vector3(0,14,-42+68*snap) if crossbow else Vector3(-62-pull+15*snap,Character.ARROW_REST.y,0)
		for s in [-1, 1]:
			var tip = Vector3(88.8 * s, 14, 62) if crossbow else Vector3(-62, 148 * s, 0)
			link("string" + str(s), a * tip, a * nock, 1.)
		if not crossbow and race >= 0:
			b = Character.bow_string(self,a,b,draw,after,aim)
		var shaft = a.translated_local(nock)
		if crossbow:
			shaft.basis *= Basis(Vector3.UP, -PI * .5)
			shaft.origin += shaft.basis.x * 63. + shaft.basis.z * 9.
		else:
			# The hand brings the nock to the string. Keep the shaft above
			# the knuckles and rotate it through the side rest during draw.
			if after < 0. and aim > 0.:
				shaft.origin = b.origin
			shaft.basis *= Basis(Vector3.UP, -atan(Character.ARROW_REST.z/(62.+pull)))
			shaft.origin += shaft.basis.x * 63.
		joints.ammo.transform = shaft
		joints.ammo.visible = motion_id not in BOW_SUBSTITUTES and (crossbow or aim > .26) and after < 0.
		release = shaft * Vector3(102 if crossbow else 114, 0, 0)
	if race >= 0:
		arm(1, a)
		arm(-1, b)
	return release


# Model-space emitter on the fitted weapon, shared with blade trajectory sampling.
func weapon_tip():
	if study:
		if rig_id == 4: return Vector3.UP * 161.
		if weapon == 33: return Vector3.UP * 202.
		if weapon == 34: return Vector3(76.,104.,0.)
	match motion_id:
		89: return Vector3.UP * 220.
		94,125: return Vector3(0,0,32)
		96: return Vector3(-40,29,13)
		134: return Vector3(0,0,125)
		153: return Vector3(0,63,0)
		155: return Vector3(-63,88,0)
		157: return Vector3(0,-7,98)
		158: return Vector3(0,-60,0)
		160: return Vector3.UP * 168.
		133: return Vector3.UP * 222.
		138: return Vector3.UP * 249.
		163: return Vector3.UP * 252.
		93: return Vector3.UP * 193.
		145: return Vector3(0.,48.,18.)
		146: return Vector3(0.,27.,72.)
		148: return Vector3.ZERO
		107: return Vector3(0.,21.,112.)
		150: return Vector3.DOWN * 46.
	match rig_id:
		6: return Vector3(-63, 287, 236)
		30: return Vector3(56, 130, 0)
		47: return Vector3(40, 99, 0)
		67: return Vector3(51, 96, 0)
		84: return Vector3.DOWN * 159.
	match weapon:
		18: return Vector3(101, 103, 0)
		36: return Vector3(11,235,0)
		17: return Vector3.UP * 214.
		39: return Vector3.UP * 218.
		3, 37: return Vector3(68, 137, 0)
		19, 34: return Vector3(57, 124, 0)
		2, 38: return Vector3(-22, 159, 0)
		1, 35: return Vector3(0, 10, 0)
		20: return Vector3(0, 14, 124)
		40: return Vector3.UP * 144.
		41: return Vector3(0, 0, 20)
	return Vector3.UP * 183.


# The palm sockets and the visible weapons use the same transforms. During
# the drop only the hands move up. At contact the shaft locks to both palms.
func catch_weapon(t, previous = {}):
	if weapon < 0 or t >= 1.:
		recover()
		return
	hitting = true
	motion_state = &"Equip"
	var raise = smoothstep(.0, .46, t)
	var lower = smoothstep(CATCH, 1., t)
	var impact = sin(PI * smoothstep(CATCH, .82, t))
	var height = Character.catch_height(race,weapon) if study else 44.
	var shift = Vector3(0., height * (1. - lower) - 18. * impact, 9. * (1. - lower))
	var a = rest.translated(shift)
	var b = free.translated(shift if weapon in TWIN else Vector3.ZERO)
	breathe(Vector3(0., 5. * raise * (1. - lower) - 10. * impact, 0.))
	head_pose(-.31 * raise * (1. - lower) + .18 * impact)
	emote(0., .5 * raise * (1. - lower), .37 * impact)
	set_hands(a, b)
	if t < CATCH:
		var fall = 1. - pow(t / CATCH, 2.)
		for s in [1, -1]:
			var palm = joints["palm" + str(s)].transform
			var target = Transform3D(palm.basis.scaled_local(Vector3(s, 1, 1)), palm.origin)
			arm(s, previous.get(s, hanging(s)).interpolate_with(target, raise))
		for label in ["grip", "second", "string1", "string-1", "ammo"]:
			if joints.has(label):
				joints[label].global_position += Vector3.UP * fall * DROP_HEIGHT


# The striking face (+X) follows a single plane about the grip midpoint.
# The cross-body shaft narrows at the brow. The wrists never orbit the head.
func overhead(wind, cut, settle, face, forging = false):
	var active = clampf(wind + cut, 0., 1.)
	var arc = cut / active if active > .001 else 0.
	if study:
		var half = support*.5
		var low = race==1
		var h = FRAME[race][1]
		var base_mid = rest*(Vector3.DOWN*half)
		var depth = 116. if low else 113. if race==2 else 97.
		if forging and weapon in [3,37] and race in [0,5]:
			depth -= 16.
		var gather_mid = Vector3(16.,h+30.,depth)
		var contact_mid = Vector3(-3.,h+(-6. if low else -19. if race==2 else 14.),114. if low else depth)
		var bow = sin(PI*arc)
		var tilt = lerpf(-.18,1.236 if low else 1.065,arc)
		var cant = lerpf(-1.164,-1.19,arc) if low else lerpf(-1.14,-.71,arc)
		if forging:
			# A short downward tap to set the keystone. No combat lunge.
			contact_mid = Vector3(-5.,h-29.,114. if low else depth)
			tilt = 1.59*arc
			cant = lerpf(-1.115,-1.161,arc) if low else lerpf(-.984,-.34,arc)
		if race==2:
			cant = lerpf(-1.12,-1.22,arc)
		var next = Basis(Vector3.RIGHT,tilt) * Basis(Vector3.BACK,cant) * Basis(Vector3.UP,-PI*.5)
		var axes = rest.basis.slerp(next,active)
		var pivot = base_mid.lerp(gather_mid.lerp(contact_mid,arc)+Vector3(6.,11.,-3.)*bow,active)
		pivot.y += 5.*settle
		return Transform3D(axes,pivot+axes.y*half)
	var wide = FRAME[race][0] / 79.
	var height = FRAME[race][1]
	var base = rest * (Vector3.DOWN * support * .5)
	var gather = face * (1. - active)
	var turn = Basis(Vector3.RIGHT, lerpf(-.38, 1.59, arc) - .11 * settle)
	var axe = turn * Basis(Vector3.BACK, -.53 * wide) * Basis(Vector3.UP, -PI * .5)
	var axis = rest.basis.slerp(axe, active)
	var lift = Vector3(6 * wide, height + 66, 85)
	var land = Vector3(1., height - 15., 90.)
	var mid = base.lerp(lift.lerp(land, arc) + Vector3(1, 21, 10) * sin(PI * arc), active)
	mid += Vector3(-8, -11, 4) * gather + Vector3(0, 9., -3.) * settle
	return Transform3D(axis, mid + axis.y * support * .5)


# The forward hand guides the shaft. The other remains a fixed distance
# down the same axis. Pitch levels the tip before extension, never after.
func pole_motion(wind, cut, follow):
	var weight = clampf(wind + cut, 0., 1.)
	var drive = cut / maxf(.001, weight)
	var h = FRAME[race][1]
	var point
	var yaw
	var pitch
	var roll
	if weapon in [17, 39]:
		var fork = weapon == 39
		var back = Vector3(2., h - 18., 72.)
		var thrust = Vector3(-2., h - (8. if fork else 19.), 117.)
		point = back.lerp(thrust, drive) + Vector3(6., -6., -19.) * follow
		yaw = lerpf(.82, .57, drive)
		pitch = lerpf(1.29, 1.42 if fork else 1.46, drive) - .09 * follow
		roll = -1.36 if fork else -1.18
	else:
		# The inside edge of the hook leads. Keep the butt outside the
		# ribs while the head travels in a broad, nearly level arc.
		var hook = 1. if weapon == 18 else .74
		point = Vector3(56., h + (34. if weapon == 18 else 61.), 73.).lerp(Vector3(19., h - 11., 114.), drive)
		point += Vector3(-17., -13., -18.) * follow
		yaw = lerpf(1.09, .62, drive) - .29 * follow
		pitch = lerpf(.86 * hook, 1.47, drive) + .18 * follow
		roll = lerpf(-1.86, -2.88, drive) + .32 * follow * hook
	if study:
		if weapon in [17,39]:
			if race in [1,2]:
				point.y -= (36. if race==1 else 29.) + (11. if weapon==39 else 0.)
				point.z += 22.*(1.-drive)
		else:
			if race in [1,2]:
				point.y -= lerpf(19.,43. if race==1 else 28.,drive)
			# A low recovery sweeps the rear hand under the beard.
			if race==1 and weapon==18:
				point.y -= 9.*follow
			if weapon==36:
				point.y -= 16.*(1.-drive)
				if race==1:
					point.x -= 4.*(1.-drive)
			point.z += 29.*(1.-drive)
	var axis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, roll)
	return Transform3D(rest.basis.slerp(axis, weight), rest.origin.lerp(point, weight) - Vector3.BACK * 17. * follow)


# Mounted archer. Endpoints live in rider space, independent of the horse's yaw.
func rider_draw(face, draw, after):
	# Solve in the saddle's frame even while galloping. The bow passes
	# outside the horse's ear and the string hand stays on the near cheek.
	var saddle = joints.carry.transform
	var grip = Vector3(-85.,210.,39.).lerp(Vector3(-73.,232.,111.),face)
	var bow = saddle * Transform3D(Basis(Vector3.UP,.31*(1.-face)),grip)
	joints.grip.transform = bow
	var snap = sin(maxf(0.,after)*PI*4.) * exp(-maxf(0.,after)*7.)
	var nock = bow * Vector3(0.,18.,-61.-43.*draw+16.*snap)
	var hook = nock
	if after>=0.:
		hook = saddle * Vector3(-73.,250.,7.)
		hook += saddle.basis * Vector3(14.,4.,-34.)*sin(PI*clampf(after/.72,0.,1.))
	var pull = smoothstep(.02,.52,face)*(1.-smoothstep(.28,.88,after))
	for s in [-1,1]:
		var socket = saddle * Vector3(32.*s,224,2)
		var palm = bow.origin if s<0 else (saddle*Vector3(57,199,38)).lerp(hook,pull)
		if s>0:
			palm += saddle.basis.z*42.*sin(PI*pull)
		var midpoint = (socket+palm)*.5
		var pole = saddle.basis*Vector3(s*.5,-.75 if s<0 else .1,-.8)
		var bend = pole.slide(socket.direction_to(palm)).normalized()
		var elbow = midpoint+bend*sqrt(maxf(16.,58.*58.-midpoint.distance_squared_to(palm)))
		link("riderArm"+str(s),socket,elbow,1.)
		link("riderCuff"+str(s),elbow,palm,1.)
		joints["riderHand"+str(s)].transform = Transform3D(bow.basis,palm)
		link("riderCord"+str(s),bow * Vector3(0.,107.*s,-46.),nock,1.)
	joints.riderAmmo.transform = Transform3D(bow.basis,nock)
	joints.riderAmmo.visible = after < 0. and face>=.52
	return to_global(nock + bow.basis.z * 193.) if is_inside_tree() else Vector3.ZERO


# Move the actual prop from a hand socket to its flight path. The return
# motion is sampled absolutely, including when a frame skips the release.
func ranged_pose(a, b, wind, cut, face, after):
	var back = smoothstep(.05, .46, after)
	var recover_hand = smoothstep(.52, 1., after)
	var thrown = motion_id in [93,150]
	if thrown:
		var load_arm = Transform3D(Basis(Vector3.RIGHT,1.25),Vector3(60.,265.,-63.))
		var extend = Transform3D(Basis(Vector3.RIGHT,1.38),Vector3(41.,206.,103.))
		var swing = clampf(wind + cut, 0., 1.)
		a = rest.interpolate_with(load_arm.interpolate_with(extend, cut/maxf(.001,swing)),swing)
		if after >= 0.:
			var follow = Transform3D(Basis(Vector3.RIGHT,2.12),Vector3(13.,126.,83.))
			var take = Transform3D(Basis(Vector3.BACK,-.33),Vector3(77.,206.,-48.))
			a = extend.interpolate_with(follow,smoothstep(0.,.29,after))
			a = a.interpolate_with(take,smoothstep(.29,.65,after))
			a = a.interpolate_with(rest,smoothstep(.65,1.,after))
		b = free.translated(Vector3(-8.,76.,81.)*wind + Vector3(-18.,34.,-42.)*cut)
		joints.grip.visible = after < 0. or after >= .65
		joints.grip.get_child(0).scale = Vector3.ONE * (smoothstep(.64,.78,after) if after >= .65 else 1.)
	elif motion_id == 145:
		a.origin = rest.origin + Vector3(7., -19., -21.)*wind + Vector3(-23.,63.,39.)*cut
		a.basis = rest.basis.slerp(Basis(Vector3.BACK,-.55),face)
		joints.grip.visible = after < 0. or after >= .84
		joints.grip.get_child(0).position = Vector3.UP * (1.-smoothstep(.84,1.,after))*85. if after >= .84 else Vector3.ZERO
	else:
		a = rest.interpolate_with(Transform3D(Basis(Vector3.RIGHT,-.17*back*(1.-recover_hand)), Vector3(18.,151.,64.-24.*back)),face)
		b = a.translated_local(Vector3(-27.,-4.,39.))
	hitting = true
	breathe(Vector3(9.*wind-9.*cut, 4.*wind-5.*cut, 12.*cut-8.*wind))
	head_pose(.09 * cut,.23*wind-.12*cut)
	emote(0.,wind,cut)
	set_hands(a,b)
	var offset = Vector3.ZERO
	if motion_id == 107: offset = Vector3(0,21,112)
	return to_global(a * offset)


func action(rot, wrist, wind, cut, settle, draw, after, face, sample, reverse = false):
	if not sample and not wincing:
		motion_state = &"Attack"
	if motion_id == 148:
		return rider_draw(face, draw, after)
	if joints.has("jaw"):
		return dragon_strike(wind,cut,settle,sample)
	if rig_id == 6:
		if not joints.has("grip"):
			var height = {90:78,149:125,151:118,152:189}.get(motion_id,155)
			var reach = {90:24.,149:30.,151:48.,152:44.}.get(motion_id,41.)
			var lunge = Transform3D(Basis.IDENTITY, Vector3(0, 12 * wind - 5 * cut, reach * cut - 12 * wind))
			if sample:
				return to_global(lunge * Vector3(0, height, 182))
			joints.skull.transform = lunge
			return Vector3.ZERO
		var socket = Vector3(-63, 209, 39)
		var lance = Basis(Vector3.RIGHT, -.32 * wind + .39 * cut)
		var swing = Transform3D(lance, socket - lance * socket)
		if motion_id == 143:
			lance = Basis(Vector3.RIGHT,-.21*wind+.35*cut+.11*settle)
			swing = Transform3D(lance,socket-lance*socket)
		if motion_id == 135:
			var knot = Vector3(-69,261,56)
			var drag = Basis(Vector3.RIGHT,.21*wind - .24*cut + .27*settle)
			var loop = swing * Transform3D(drag,knot - drag*knot)
			if sample:
				return to_global(loop * Vector3(-122,292,210))
			joints.loop.transform = loop
			flow(2.4*cut+4.1*settle,clampf(wind+cut+.67*settle,0.,1.))
		elif sample:
			return to_global(swing * Vector3(-63,287,236))
		joints.grip.transform = swing
		return Vector3.ZERO
	if race < 0:
		if sample:
			return Vector3.ZERO
		hitting = true
		if rig_id == 50:
			for label in ["hand-1", "piston-1"]:
				turn(label, Vector3.BACK, -.49 * wind + 1.03 * cut, Vector3.ONE)
		if rig_id in [7, 61, 82]:
			turn("skull", Vector3.BACK, .37 * wind - .5 * cut, Vector3.ONE)
			for s in [-1, 1]:
				for j in (3 if rig_id == 61 else 1):
					turn("wing" + str(s * (j + 1)), Vector3.RIGHT, s * (.75 * wind - .62 * cut + .22 * settle), Vector3.ONE)
		return Vector3.ZERO
	if motion_id in Troop.SPECIAL:
		var lag = smoothstep(0.,.32,after)*(1.-smoothstep(.32,1.,after))
		return Troop.attack(self,wind,cut,lag,face,sample,reverse)
	var delta = AXES.transposed() * rot * AXES
	var reach = AXES.transposed() * wrist / SCALE
	var a = Transform3D(delta * rest.basis, rest.origin + reach)
	var b = free
	if motion_id in BOW_SUBSTITUTES or motion_id == 107:
		return ranged_pose(a, b, wind, cut, face, after)
	var follow = smoothstep(.0, .32, after) * (1. - smoothstep(.32, 1., after))
	if weapon in POLES:
		a = pole_motion(wind, cut, follow)
	elif weapon in [19, 34] or (study and weapon in [3,37]):
		a = overhead(wind, cut, settle, face)
	elif weapon in [46, 3, 37]:
		# Two-handed overhead arc. The face of the head is local +X.
		# Raise the haft beside the cheek. Rotate the striking face down
		# as the grip passes the brow, follow through and let it rebound.
		var hammer = weapon == 46
		var span = FRAME[race][0]
		var shoulder = FRAME[race][1]
		var top = Vector3(span * .74, shoulder + (89 if hammer else 67), 55)
		var low = Vector3(span * .37, shoulder - (9 if hammer else 1), 96 if hammer else 113)
		var peak = Basis(Vector3.RIGHT, -.34 if hammer else -.81) * Basis(Vector3.BACK, -.62 if hammer else -.79)
		var end = Basis(Vector3.RIGHT, 1.29 if hammer else 1.34) * Basis(Vector3.BACK, -.22) * Basis(Vector3.UP, -1.3)
		var drive = clampf(wind + cut, 0., 1.)
		var arc = cut / drive if drive > .0001 else 0.
		var crest = sin(arc * PI)
		a.origin = rest.origin.lerp(top.lerp(low, arc) + Vector3(11, 16, 17) * crest, drive)
		a.basis = rest.basis.slerp(peak.slerp(end, arc), drive)
		a.basis = Basis(Vector3.RIGHT, -.19 * settle) * a.basis
		a.origin.y += 13. * settle
		if rig_id == 47:
			b.origin += Vector3(-12., 24., 25.) * wind + Vector3(-8., -22., -31.) * cut
	elif weapon == 47:
		# The branded guard grips a sword with two hands.
		a.origin = rest.origin + Vector3(36, 41, -18) * wind + Vector3(-25, -22, 24) * cut
		a.basis = (Basis(Vector3.RIGHT, -.49 * wind) * rest.basis).slerp(Basis(Vector3.RIGHT, 1.39), cut)
	elif rig_id == 84:
		# Strike with the metal end of a shovel whose handle is above the hand.
		a.origin = rest.origin + Vector3(3 * wind, 24 * wind + 14 * cut, -13 * wind + 22 * cut)
		a.basis = Basis(Vector3.RIGHT, -1.64 * wind - .43 * cut) * rest.basis
		b.origin.z -= 13. * cut
	elif weapon in BOW:
		a = Character.bow(self,face,draw,after)
	elif study and weapon == 20:
		a = Character.crossbow(self,face,wind,settle)
	elif weapon == 20:
		a.origin += Vector3(-15. * face, 31. * face - 19. * settle, 1. * face - 22. * settle)
		a.basis = Basis(Vector3.RIGHT, -.12 * wind + .31 * settle) * rest.basis
	elif weapon in TWIN:
		# Cross both edges through the target, then open the elbows again.
		var arc = 1.12 if weapon == 38 else .92
		a.basis = Basis(Vector3.UP, .51 * wind - .77 * cut) * Basis(Vector3.RIGHT, 1.16 * cut - .49 * wind) * rest.basis
		b.basis = Basis(Vector3.UP, -.42 * wind + .78 * cut) * Basis(Vector3.RIGHT, arc * cut - .55 * wind) * free.basis
		a.origin += Vector3(14 * wind - 48 * cut, 33 * wind + 26 * cut, -42 * wind + 33 * cut)
		b.origin += Vector3(-9 * wind + 48 * cut, 26 * wind + 14 * cut, -38 * wind + 34 * cut)
	elif weapon == 45:
		# Drive the ferrule and keep the cloth clear of the guard's face.
		a.origin = rest.origin + Vector3(8, 24, -23) * wind + Vector3(-8, -8, 36) * cut
		a.basis = Basis(Vector3.RIGHT, -.32 * wind + .79 * cut) * rest.basis
	elif weapon in [0, 33]:
		# Clear the shoulder on the wind-up, finish past the far hip.
		var diagonal = .55 if weapon == 33 else .39
		var high = Basis(Vector3.UP, .43) * Basis(Vector3.RIGHT, -.46) * rest.basis
		var low = Basis(Vector3.UP, -diagonal - .45 * follow) * Basis(Vector3.RIGHT, 1.47 + .47 * follow)
		var weight = clampf(wind + cut, 0., 1.)
		a.basis = rest.basis.slerp(high.slerp(low, cut / maxf(.001, weight)), weight)
		a.origin += Vector3(9, 57, -32) * wind + Vector3(-39, -3, 28) * cut + Vector3(-17, -23, -14) * follow
	elif study and weapon == 40:
		a = Character.staff(self,wind,cut,follow)
	elif weapon in [40, 42, 44]:
		a.origin += Vector3(-19 * face, 46 * wind + 7 * cut, -24 * wind + 23 * cut)
		a.basis = Basis(Vector3.RIGHT, -.47 * wind + .96 * cut) * rest.basis
		if weapon == 40:
			a.origin.x -= 22. * cut
			a.basis = a.basis.slerp(Basis(Vector3.UP, -.29) * Basis(Vector3.RIGHT, 1.01), cut)
		b.origin += Vector3(-12 * wind, 31 * wind, 38 * cut)
	elif weapon == -1:
		# Close the fingers through wind-up, then lead with the knuckles.
		a.origin = rest.origin.lerp(Vector3(rest.origin.x - 11., rest.origin.y + 52., 52.), wind)
		a.origin = a.origin.lerp(Vector3(FRAME[race][0] - 21, FRAME[race][1] - 12, ARM_DROP[race] + 5.), cut)
		a.basis = rest.basis.slerp(Basis.from_euler(Vector3(-1.43, -.2, .22)), face)
		b = swing_hand(-1, .68 * wind - .54 * cut, .66 * wind - .58 * cut, 31. * wind + 16. * cut)
	elif weapon == 41:
		if joints.has("shield"):
			b.origin += Vector3(-4, 7, -35) * wind + Vector3(17, 19, 24) * cut
			b.basis = Basis(Vector3.UP, -.33 * wind + .24 * cut) * free.basis
			a.origin += Vector3(-9, 34, -21) * cut
		else:
			a.origin = rest.origin + Vector3(5, 36, -29) * wind + Vector3(-27, 43, 74) * cut
			a.basis = Basis(Vector3.RIGHT, -.68 * wind + .81 * cut) * rest.basis
			b.origin += Vector3(12, 28, 25) * wind + Vector3(-14, 9, -31) * cut
	else:
		b.origin += Vector3(-5, 17, -19) * cut
	if motion_id == 141:
		var active = clampf(wind+cut,0.,1.)
		a = rest.interpolate_with(Transform3D(Basis(Vector3.RIGHT,-.18),Vector3(75.,164.,114.)),active)
		b = free.translated(Vector3(12.,19.,26.)*active)
	elif motion_id in [89,133,138]:
		# Keep the spear outside the shield rim. Set, drive and settle
		# using the existing lance timing, including interrupted recovery.
		var active = clampf(wind+cut,0.,1.)
		var h = FRAME[race][1]
		var x = FRAME[race][0]+12.
		var load_pose = Transform3D(Basis(Vector3.RIGHT,1.28),Vector3(x,h-29.,27.))
		var thrust = Transform3D(Basis(Vector3.RIGHT,1.61),Vector3(x-19.,h-7.,115.))
		if motion_id == 89:
			load_pose = Transform3D(Basis(Vector3.UP,-.92)*Basis(Vector3.RIGHT,1.19),Vector3(61.,96.,40.))
			thrust = Transform3D(Basis(Vector3.UP,-.59)*Basis(Vector3.RIGHT,1.52),Vector3(18.,129.,89.))
		a = rest.interpolate_with(load_pose.interpolate_with(thrust,cut/maxf(.001,active)),active)
		b = free.translated(Vector3(-4.,13.,16.)*wind + Vector3(-8.,6.,-14.)*cut)
	elif study and weapon in [0,33]:
		var active = clampf(wind+cut,0.,1.)
		var arc = cut/maxf(.001,active)
		var shoulder = FRAME[race]
		var high = Vector3(shoulder[0]+49.,shoulder[1]+50.,54.)
		var low = Vector3(.54*shoulder[0],shoulder[1]-12.,106.)
		if race in [1,2]:
			low.y -= 14.
			low.z = 122.
		var first = Basis.from_euler(Vector3(-.39,.18,-.39))
		var last = Basis(Vector3.UP,-.49-.38*follow)*Basis(Vector3.RIGHT,1.47+.38*follow)
		var point = high.lerp(low,arc)+Vector3(24.,16.,20.)*sin(PI*arc)
		point += Vector3(-21.,-17.,-8.)*follow
		a = rest.interpolate_with(Transform3D(first.slerp(last,arc),point),active)
		if rig_id==4:
			b.origin += Vector3(4,17,12)*wind + Vector3(-12,7,-22)*cut
			b.basis = Basis(Vector3.UP,-.29*wind-.37*cut)*free.basis
	elif study and weapon in TWIN:
		var blades = Character.blades(self,wind,cut,follow,reverse)
		a = blades[0]
		b = blades[1]
	elif study and weapon==-1:
		a.origin += Vector3(21.*wind,0.,32.*cut+8.*wind)
	if relaxed[-1] and weapon >= 0 and weapon not in BOW:
		b = swing_hand(-1, .59 * wind - .68 * cut, .45 * wind - .74 * cut, 18. * wind + 13. * cut + 5. * settle)
	if sample:
		return to_global((b if reverse and study and weapon in TWIN else a) * weapon_tip())
	hitting = true
	if not wincing and (study or weapon in BOW):
		Character.attack(self,wind,cut,follow,face,draw,after,reverse)
	elif not wincing:
		var drive = weapon in [19, 34, 46, 3, 37] or weapon in POLES or motion_id in [89,133,138]
		var lift = (11. if drive else 2.) * wind
		var weight = Vector3(0, lift - (9. if drive else 1.6) * cut, (12. if drive else 2.4) * cut)
		if weapon in POLES:
			weight.x = -6. * cut - 6. * follow
			weight.z += 7. * cut
			if weapon in [17, 39]:
				weight.y -= 16. * wind
		breathe(weight)
		emote(0., wind, cut)
		var pitch = [.094, .154, .022, .044, .126, .079, -.091, -.081][race]
		var track = .13 * wind - .087 * cut
		if weapon in [18, 36]:
			track = -.39 * wind + .14 * cut + .27 * follow
		elif weapon in [17, 39]:
			track = .45 * wind + .36 * cut
		head_pose(.063 * wind + pitch * cut, track, (.07 if race == 5 else .025) * wind)
	curl_fingers(1, face)
	curl_fingers(-1, (.24 * smoothstep(.16,.43,face) + .34 * draw) * (1.-smoothstep(0.,.17,after)) if weapon in BOW else .54 * face)
	var arrow = set_hands(a, b, draw, after, face)
	return to_global(arrow) if weapon in BOW or weapon == 20 else Vector3.ZERO


func cast(u, spell = true, self_target = false, lead = 0., skill = -1, release = .42):
	if expression == null:
		return
	if u >= 1.:
		recover()
		return
	hitting = true
	if wincing:
		return
	motion_state = &"Cast" if spell else &"Deploy"
	if study:
		Character.cast(self,u,spell,self_target,lead,skill,release)
		return
	var lift = smoothstep(0., .38, u) * (1. - smoothstep(.62, 1., u))
	var flare = smoothstep(.16, .42, u) * (1. - smoothstep(.58, .95, u))
	emote(0., lift, (.79 if spell else .26) * flare)
	breathe(Vector3(0, 3. * lift, 4. * flare))
	head_pose((.18 if self_target else .073) * lift, lead, .032 * lift)
	var a = rest.translated(Vector3(0., 13., -6.) * lift)
	var b = free.translated(Vector3(-2., 18., 22.) * lift)
	var sign_hand = 1 if weapon < 0 else -1
	curl_fingers(1, 0.)
	curl_fingers(-1, 0.)
	if relaxed[sign_hand]:
		# Draw the bow or sword off the line of sight as the other arm extends.
		if weapon >= 0:
			a.origin += Vector3(4., -17., -35.) * lift
			a.basis = Basis(Vector3.RIGHT, -.29 * lift) * rest.basis
		var hand = rest if sign_hand == 1 else free
		var mesh = joints["palm" + str(sign_hand)].get_child(0)
		mesh.set_blend_shape_value(2 if spell else 1, lift)
		var height = FRAME[race][1]
		var x = sign_hand * FRAME[race][0]
		var reach = Vector3(.77 * x, height + (13 if spell else -7), 103.)
		if self_target:
			reach = Vector3(.4 * x, height + 5., 64.)
		hand.origin = hand.origin.lerp(Vector3(1.1 * x, height - 8., 52.), lift).lerp(reach, flare)
		var pitch = -2.28 if spell else -1.44
		var target = Basis(Vector3.UP, -.2 * sign_hand) * Basis(Vector3.RIGHT, pitch)
		target *= Basis(Vector3.UP, sign_hand * (.54 if spell else .18))
		hand.basis = hand.basis.slerp(target, lift)
		if sign_hand == 1:
			a = hand
		else:
			b = hand
	else:
		# Both hands occupied. Signal with the weapon, preserving every socket.
		a.origin += Vector3(-7, -6, 26) * flare
		a.basis = Basis(Vector3.RIGHT, .79 * flare - .21 * lift) * rest.basis
		b.basis = Basis(Vector3.RIGHT, -.23 * lift) * free.basis
	set_hands(a, b)


func recover():
	motion_state = &"Hit" if wincing else &"Idle"
	if study or motion_id==135:
		flow(0.,0.)
	if motion_id == 148:
		rider_draw(0.,0.,-1.)
	elif motion_id in [93,145,150]:
		joints.grip.show()
		joints.grip.get_child(0).transform = Transform3D.IDENTITY
	elif motion_id in [91,109,111,130]:
		joints.arm.transform = Transform3D.IDENTITY
	if race < 0 and motion_id != 148:
		for label in joints:
			if label in ["grip", "loop", "hand-1", "piston-1", "skull", "jaw"] or label.begins_with("wing"):
				joints[label].transform = Transform3D.IDENTITY
	hitting = false
	idle(0., false)


# Both representations share the same six sets of triangles. The cached
# standing piece is never deformed, and switching needs no allocation.
func set_planted(planted):
	standing.visible = planted
	for part in leg_parts:
		part.visible = not planted


func hovering():
	# Keep the display tilt and whole-body drift only on airborne rigs.
	return rig_id in [7,61,82,87,88] or (rig_id==12 and race==7)


func wears_boots():
	return (rig_id == 12 and race != 7) or (rig_id in TROOP_STANCE and motion_id not in [98,125])


func ankle_socket():
	if rig_id in TROOP_STANCE and motion_id not in [98,125]:
		return TROOP_STANCE[rig_id]
	return FRAME[race][4] if race >= 0 else 56


func stance_half_width():
	return ankle_socket() - (HERO_INSET[race] if rig_id == 12 else 0)


func pose(label, xf):
	if not joints.has(label):
		return
	var local = transform.affine_inverse() * xf * transform
	if rig_id == 12 and label.begins_with("leg"):
		# Evaluate from rest on every sample. The same transformed ankle
		# drives the boot and both leg solvers, including after a reset.
		local = local.translated_local(Vector3.RIGHT * int(label.substr(3)) * HERO_INSET[race])
	if label=="skull" and joints.has("jaw"):
		dragon_head(local)
		return
	joints[label].transform = local
	if label=="arm" and joints.has("haul"):
		haul(local)
	if label.begins_with("leg"):
		if standing:
			var still = joints.leg1.transform.is_equal_approx(Transform3D.IDENTITY) and joints["leg-1"].transform.is_equal_approx(Transform3D.IDENTITY)
			if standing.visible != still:
				set_planted(still)
		var suffix = label.substr(3)
		if joints.has("shin" + suffix):
			if study and joints.has("thigh" + suffix):
				Character.knee(self, int(suffix), local)
				return
			if local.is_equal_approx(Transform3D.IDENTITY):
				joints["shin" + suffix].transform = Transform3D.IDENTITY
				return
			var x = -int(suffix) * (FRAME[race][4] if race >= 0 else 56)
			var ankle = Vector3(-int(suffix) * ankle_socket(), 24, 0)
			var hip = Vector3(x * .68, 86 + (HIP_LIFT[race] if race >= 0 else 0), 0)
			# Use the same small-angle alignment as articulated legs near toe-off.
			joints["shin" + suffix].transform = Character.align_segment(hip, ankle, hip, local * ankle)


func turn(label, axis, angle, stretch):
	# Legacy reset calls must not overwrite the freshly solved weapon sockets.
	if label in ["grip", "second", "forearm", "support", "draw_hand", "off_arm"]:
		return
	if label in ["tail", "cape"] and not wincing:
		return
	if label == "carry" and race >= 0:
		return
	if label == "skull" and race >= 0:
		if not wincing and not hitting:
			head_pose(-angle if axis == Vector3.BACK else 0., angle if axis == Vector3.UP else 0.)
		return
	if not joints.has(label):
		return
	var center = Vector3(0, 151, 0)
	if label.begins_with("wing"):
		center = Vector3(-signf(float(label.substr(4))) * 38, 151, 28)
		if joints.has("jaw"):
			center = Vector3(-signf(float(label.substr(4))) * (32 if motion_id in [161,165] else 38),dragon_profile()[0]+24,23)
		if rig_id == 61:
			var bat = int(label.substr(4))
			center = [Vector3(0, 194, 14), Vector3(-79, 100, 6), Vector3(76, 109, -10)][absi(bat) - 1]
			center.x -= signi(bat) * 19
	elif label.begins_with("hand") or label.begins_with("piston"):
		center = Vector3((94 if label.ends_with("-1") else -94), 171, 0)
	elif label.begins_with("wheel") or label.begins_with("hoof"):
		center = joints[label].get_child(0).get_aabb().get_center()
		if label.begins_with("hoof"):
			center.y = {90:59,149:87,151:95,152:125}.get(motion_id,109)
	elif label == "skirt":
		center.y = 92 + (HIP_LIFT[race] if race >= 0 else 0)
	elif label == "tail":
		center = Vector3(0, 82 + (HIP_LIFT[5] if race == 5 else 0), -33)
	elif label == "cape":
		center = Vector3(0, 154, -30)
	elif label == "skull":
		center.y = FRAME[race][1] + 26 if race >= 0 else 170
		if joints.has("jaw"):
			center = Vector3(0,dragon_profile()[0],32)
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
	if label=="skull" and joints.has("jaw"):
		dragon_head(xf)
		return
	joints[label].transform = xf
	if label=="arm" and joints.has("haul"):
		haul(xf)
	if label == "carry" and rig_id == 6 and joints.has("grip"):
		if motion_id==148:
			rider_draw(0.,0.,-1.)
		else:
			joints.grip.transform = xf
			if motion_id == 135:
				joints.loop.transform = xf


func haul(arm):
	var spool = Vector3(0.,109.,-83.)
	var hook = Vector3(0.,200.,-69.)
	# Unclip before firing. The light cord runs back to the spool and
	# reattaches only on the return stroke.
	var end = arm*hook
	var taut = 1.-smoothstep(-42.,16.,end.z)
	joints.haul.visible = taut>.01
	joints.haul.transform = Character.align_segment(spool,hook,spool,spool.lerp(end,maxf(.001,taut)))


func collapse(t):
	motion_state = &"Death"
	if standing and standing.visible:
		set_planted(false)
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
			var local = transform * joint.transform
			var orbit = INF
			# An upright, centred joint can use its baked orbit at every yaw.
			if (part.mesh.has_meta("orbit_radius") and local.origin.is_zero_approx()
					and local.basis.y.normalized().is_equal_approx(Vector3.UP)):
				var scale_xz = maxf(local.basis.x.length(), local.basis.z.length())
				orbit = part.mesh.get_meta("orbit_radius") * scale_xz * maxf(absf(scale_factor.x), absf(scale_factor.z))
			for i in 8:
				var p = local * box.get_endpoint(i) * scale_factor
				bounds.append(Vector2(absf(p.y - .65), minf(orbit, Vector2(p.x, p.z).length())))
	return bounds

