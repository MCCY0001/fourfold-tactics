extends RefCounted
const ExpansionArt = preload("res://src/world/expansion_art.gd")

const Sculpt = preload("res://src/world/sculpt.gd")
const Structures = preload("res://src/world/structures.gd")
const Infantry = preload("res://src/world/field_units.gd")
const Special = preload("res://src/world/special_units.gd")
const DB = preload("res://data/cards.gd")
const KinHeroes = preload("res://src/world/kin_heroes.gd")
const HornedHeroes = preload("res://src/world/horned_heroes.gd")
const HeroBlock = preload("res://src/world/hero_block.gd")
const Devices = preload("res://src/world/board_devices.gd")
# Immutable reference transforms for the legacy motion channels. The visible
# sculpt and the mutable MultiMesh buffer always belong to a single actor.
var rig_templates = {}
var device_material: ShaderMaterial
var hero_mesh: ArrayMesh
var item_material: ShaderMaterial
# Batch cuboids into one MultiMesh per actor for inexpensive 3D silhouettes.
var cubes = []
var gold = "ffc54a"
var dark = "30223a"
var iron = "96b1d2"
var light = "fff3cc"
var team = "2485fc"
var trim = "113a94"
var skin = "ffb979"


func box(x, y, z, w, h, d, c, angle = 0.0):
	var basis = Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3(w, h, d))
	cubes.append([Transform3D(basis, Vector3(x, y, z)), Color(c)])


var lacquer = ShaderMaterial.new()


func _init():
	lacquer.shader = preload("res://shaders/enamel.gdshader")


func make(detailed = false):
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	if detailed:
		if hero_mesh == null:
			hero_mesh = HeroBlock.new().build()
		var paint = hero_mesh.surface_get_material(0)
		for param in ["sun_tint", "light_axis"]:
			paint.set_shader_parameter(param, lacquer.get_shader_parameter(param))
		mm.mesh = hero_mesh
		mm.use_custom_data = true
	else:
		var geom = BoxMesh.new()
		geom.material = lacquer
		mm.mesh = geom
	mm.instance_count = cubes.size()
	for i in cubes.size():
		mm.set_instance_transform(i, cubes[i][0])
		if detailed:
			HeroBlock.paint(mm, i, cubes[i])
		else:
			mm.set_instance_color(i, cubes[i][1])
	var instance = MultiMeshInstance3D.new()
	instance.multimesh = mm
	cubes.clear()
	return instance


func make_device():
	var result = make(true)
	var paint = hero_mesh.surface_get_material(0)
	if device_material == null:
		device_material = paint.duplicate()
		device_material.set_shader_parameter("prop", true)
	for param in ["sun_tint", "light_axis"]:
		device_material.set_shader_parameter(param, paint.get_shader_parameter(param))
	result.material_override = device_material
	return result


func ground(cells, space, biome = 0):
	# Only rule-defined obstacles live here. Scenic models never block a tile.
	return preload("res://src/world/outcrop.gd").new().build(cells, space, biome)


func actor(u, on_board=false):
	var original = u
	if u.k in ExpansionArt.TROOPS or u.get("w",-1) in ExpansionArt.WEAPONS:
		u = u.duplicate()
		if u.k in ExpansionArt.TROOPS:
			u.variant = u.k
		u.k = ExpansionArt.body(u.k)
		u.w = ExpansionArt.gear(u.get("w",-1))
	joints = {}
	team = "2485fc" if u.s == 0 else "e7333b"
	trim = "153f9d" if u.s == 0 else "a11932"
	var device = u.k in DB.BUILDINGS or u.k == 32
	var use_template = not device and u.k != 12 and DisplayServer.get_name()!="headless"
	var rig_key = Vector2i(88 if u.get("phantom",false) else u.k, u.s)
	var model
	if use_template and rig_key in rig_templates:
		var template = rig_templates[rig_key]
		joints = template.parts
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = hero_mesh
		mm.instance_count = template.count
		mm.buffer = template.buffer
		model = MultiMeshInstance3D.new()
		model.multimesh = mm
	else:
		if original.k in ExpansionArt.TROOPS:
			faction_piece(original.k,u.s)
		elif u.k == 12:
			champion(u)
		elif u.k == 32:
			Devices.new(self, u.s).catapult()
		elif u.k == 10:
			Devices.new(self, u.s).tower()
		elif u.k == 25:
			Devices.new(self, u.s).fountain()
		elif u.get("phantom", false):
			Special.new(self).build(88)
		else:
			faction_piece(u.k, u.s)
		model = make_device() if device else make(true)
		if use_template:
			rig_templates[rig_key] = {"parts":joints,"count":model.multimesh.instance_count,"buffer":model.multimesh.buffer}
	if u.get("phantom", false):
		model.set_meta("phantom", true)
	model.set_meta("parts", joints)
	joints = {}
	var f = 1 if u.s == 0 else -1
	model.set_meta("side_sign", f)
	model.set_meta("kind", u.k)
	model.set_meta("card_id", original.k)
	if u.k == 12:
		model.set_meta("race", u.race)
	if u.k in DB.BUILDINGS:
		model.rotation.y = Structures.deployment_yaw(u.k, u.s)
	else:
		model.rotation.y = (-.51 if u.k == 32 else -.26) * f
	var size = DB.FIGURE_SCALE[88 if u.get("phantom", false) else original.k]
	model.scale = Vector3(size * f, size, size)
	if u.k == 12 or u.k in DB.ARMY or u.get("phantom", false):
		# Retain the old animation channels and hit anchors without drawing their boxes.
		model.multimesh.visible_instance_count = 0
		var figure = Sculpt.new()
		figure.defer_shapes = on_board and u.k!=12
		figure.battle_view = on_board
		figure.name = "Figure"
		figure.dress(u, original.get("w",-1))
		ExpansionArt.embellish_weapon(figure,original.get("w",-1))
		model.add_child(figure)
		model.set_meta("sculpt", figure)
		if u.k != 32:
			model.rotation.y = -.78 * f
	return model


const Wardrobe = preload("res://data/wardrobe.gd")


# Raised breastplate and fauld ornaments are separate from the suit lining.
func regalia(race, parts, height, half, only):
	var chest = parts[Wardrobe.CHEST]
	var legs = parts[Wardrobe.LEGS]
	var dye = Wardrobe.FABRIC[race]
	var edge = Wardrobe.EDGE[race]
	var waist = height * .38
	for s in [-1, 1]:
		var z = float(s)
		if only == Wardrobe.CHEST:
			if chest >= 3:
				insignia(race, chest, half, waist, s, dye[chest], edge[chest])
				var long_coat = chest != 4
				var sleeve = s * .265
				for n in 3 if long_coat else 2:
					var x = .041 - .058 * n
					box(x, height * .465 + .041 * n, sleeve, .184, .062, .041, dye[chest], .37 * z)
					box(
						x, height * .444 + .041 * n, sleeve + s * .021, .181, .022, .029, edge[chest], .37 * z
					)
				box(half + .019, waist + .122, .074 * s, .055, .189, .155, dye[chest])
				box(half + .046, waist + .126, .075 * s, .022, .04, .15, edge[chest])
				box(half + .055, waist + .13, .035 * s, .032, .086, .094, edge[chest], .785)
				if chest == 5:
					box(-half - .069, height * .53, .265 * s, .152, .051, .098, edge[chest], .54)
			for j in 1 + chest if chest < 3 else 0:
				var y = height * .446 + .043 * j
				box(half + .009, y, z * .083, .044, .036, .145, edge[chest] if j == 0 else dye[chest], .08)
				box(-.033, y, z * .166, .18 + .027 * chest, .028, .056, edge[chest], .36 * z)
		if only == Wardrobe.LEGS:
			var count = [2, 3, 4, 4, 2, 5][legs]
			for j in count:
				var x = half * (.77 - 1.54 * j / (count - 1.))
				var len0 = (
					[.09, .116, .142, .153, .086, .126][legs]
					+ (.05 if race in [0, 2, 7] else .012)
					+ .018 * (j % 2)
				)
				if legs >= 3:
					len0 += .028 * sin(j * 1.33)
					box(
						x,
						waist - .038,
						z * .208,
						half * 1.59 / count,
						.068,
						.044,
						edge[legs],
						.24 if legs == 3 else -.19
					)
				box(x, waist - len0 * .56, z * .183, half * 1.67 / count, len0, .057, dye[legs], -.11)
				box(x, waist - len0, z * .187, half * 1.7 / count, .027, .065, edge[legs])
			if legs >= 3:
				var buckle = edge[legs]
				var x0 = -half * .52
				if race in [0, 1, 4]:
					box(x0, waist - .061, z * .235, .111, .115, .053, dye[legs], .08)
					box(x0, waist - .031, z * .255, .117, .035, .029, buckle, .08)
				elif race in [2, 5, 7]:
					for j in 3:
						box(x0 - .042 * j, waist - .046 - .033 * j, z * .218, .044, .108, .036, buckle, -.49)
				else:
					for j in 3:
						box(x0 + .089 * j, waist - .086, z * .218, .061, .083, .038, buckle, .785)
			if race == 1 and s == 1:
				box(half + .031, waist - .079, 0, .043, .182, .309, dye[legs])
				box(half + .058, waist - .113, 0, .03, .057, .195, edge[legs])


func shoulder_piece(race, choice, h, s, base, edge):
	if choice >= 3:
		mantle(race, choice, h, s, base, edge)
		return
	var z = s * .332
	match race:
		0:  # Fluted lion guard, with silver pinions on the night set.
			box(-.029, h, z, .237, .165, .064, base)
			for i in 3:
				box(-.098 + i * .073, h - .056, z + s * .036, .036, .133, .047, edge, .25)
			if choice == 1:
				box(.021, h + .022, z + s * .077, .118, .112, .069, gold, .785)
				box(.055, h + .008, z + s * .121, .051, .036, .026, dark)
			elif choice == 2:
				for i in 3:
					box(-.158 - i * .058, h + .024 + i * .052, z, .099, .081, .053, light, .45)
		1:  # Rivets, exhaust sockets or ore crystals.
			box(-.042, h, z, .302, .152, .099, base)
			for i in 3:
				var x = .058 - i * .105
				box(x, h, z + s * .056, .05, .053, .022, gold, .78)
				if choice == 1:
					box(x, h + .117, z, .083, .136, .089, iron)
					box(x, h + .185, z, .048, .012, .056, dark)
				elif choice == 2:
					box(x, h + .103, z, .064, .134 + .069 * (i % 2), .08, edge, .32)
		2:
			for i in 3 + choice:
				box(.038 - i * .062, h - .056 + i * .033, z, .078, .177, .042, base if i % 2 else edge, -.62)
				box(.078 - i * .062, h - .111 + i * .033, z + s * .026, .041, .076, .037, edge, -.62)
		3:
			box(0, h, z, .241, .153, .098, "24142c", .16)
			for i in 2 + choice:
				box(.061 - i * .066, h + .075, z, .043, .143 + .041 * i, .055, edge, .31 + i * .19)
				box(.05 - i * .061, h - .024, z + s * .06, .024, .098, .016, edge, .39)
		4:
			box(-.06, h, z, .297, .173, .091, base)
			for i in 2 + choice:
				var x = .058 - i * .077
				box(x, h - .069, z + s * .067, .063, .156, .043, light, -.28)
				box(x - .035, h - .143, z + s * .063, .044, .066, .039, edge, -.61)
			box(-.051, h + .034, z + s * .069, .301, .039, .032, edge)
		5:  # Knotted silk, a little bell and split sleeve.
			for i in 3:
				box(-.051, h - .048 * i, z, .225 - .019 * i, .059, .062, edge if i == 2 else base, .18)
			for i in [-1, 1]:
				box(-.038 + i * .063, h + .016, z + s * .056, .119, .062, .063, edge, i * .41)
			box(-.064, h - .109, z + s * .068, .071, .073 + .033 * choice, .056, gold, .78)
		6:
			for i in 3 + choice:
				box(.067 - i * .052, h - .05 + i * .029, z, .083, .16, .047, base, .36)
				box(.034 - i * .052, h + .024 + i * .034, z, .071, .075 + .025 * choice, .061, edge, .48)
		7:
			for i in 5:
				var a = TAU * i / 5.
				box(-.049 + .096 * cos(a), h + .077 * sin(a), z, .041, .041, .048, edge, a)
			box(-.043, h, z, .085, .085, .085, base, .785)
			for i in 1 + choice:
				box(-.196 - i * .061, h + .012 + i * .059, z, .061, .061, .046, edge, .785)


func back_piece(race, choice, height, half):
	var fabric = Wardrobe.FABRIC[race][choice]
	var edge = Wardrobe.EDGE[race][choice]
	var x = -half - .085
	var y = height - .225
	if choice >= 3:
		relic(race, choice, x, y, fabric, edge)
		return
	match race:
		0:
			if choice == 1:
				box(x - .1, y + .193, -.17, .037, .819, .033, gold)
				box(x - .246, y + .468, -.17, .289, .237, .035, fabric)
				box(x - .245, y + .468, -.146, .088, .088, .027, edge, .78)
		1:
			box(x - .05, y - .011, 0, .236, .346, .383, fabric)
			for s in [-1, 1]:
				box(x - .054, y - .04, s * .16, .255, .073, .095, edge)
				box(
					x - .095,
					y + .164,
					s * .112,
					.099,
					.13 + .072 * choice,
					.11,
					iron if choice == 1 else edge,
					.19
				)
				box(x - .11, y + .247 + .035 * choice, s * .112, .109, .037, .122, edge)
		3, 6:
			for s in [-1, 1]:
				for i in 5 + choice:
					var span = .17 + .056 * i
					var crest = y + .036 * i + .08 * sin(i * .71)
					box(x - .053 * i, crest, s * span, .106, .148 + .028 * i, .105, fabric, -.29)
					box(x - .055 * i, crest + .086 + .014 * i, s * span, .105, .05, .106, edge)
					if i % 2 == 0:
						box(x - .062 * i, crest - .09, s * span, .072, .213, .071, edge, -.59)
		2:
			for s in [-1, 1]:
				for j in 3 + choice:
					box(
						x - .046 * j,
						y + .044 * j,
						s * (.18 + .039 * j),
						.08,
						.171,
						.063,
						edge if j % 2 == 0 else fabric,
						.43
					)
		4:
			box(x - .06, y, 0, .246, .343, .358, fabric)
			for s in [-1, 1]:
				box(x - .06, y + .129 * s, 0, .278, .062, .389, edge)
				box(x - .06, y + .214, s * .144, .064, .198 + .065 * choice, .066, light, .32)
		5, 7:
			if choice == 2:
				for j in 16:
					var a = j * TAU / 16.
					box(x - .144, y + .307 * sin(a), .307 * cos(a), .058, .07, .066, edge, a)
			else:
				for s in [-1, 1]:
					box(x, y, s * .279, .102, .067, .206, fabric, .22)
					box(x, y - .12, s * .33, .028, .221, .028, edge)
					box(x, y - .214, s * .33, .094, .101 + choice * .055, .086, edge, .78)


# Each race has its own silhouette. Keep team colour on the sash and boots.
func champion(u):
	var race = u.race
	var parts = Wardrobe.shapes(race, u.look)
	if HornedHeroes.supports(race):
		HornedHeroes.new(self, race, parts).build(u.w)
	else:
		KinHeroes.new(self, race, parts).build(u.w)
		return


func company(k):
	if k in Infantry.ROLE:
		Infantry.new(self, Infantry.ROLE[k], Wardrobe.expand(0)).muster(k)
	else:
		Special.new(self).build(k)


# Local coordinates point along +X. The wrist stays in the same place when weapons change.
func held_item(w, h, with_forearm = true):
	if w in ExpansionArt.WEAPONS:
		box(.44, h+.08, .19, .06+.01*(w%7), .032, .094, "f9c55d", w*.02)
		w = ExpansionArt.gear(w)
	if w < 0:
		return
	var pivot = Vector3(.452, h + .032, .187)
	if with_forearm:
		var arm = cubes.size()
		box(.319, h + .011, .209, .27, .119, .129, "493248", .17)
		box(.362, h + .02, .205, .077, .14, .151, gold, .17)
		record("forearm", arm, Vector3(.189, h - .014, .215))
	var first = cubes.size()
	var string_start = -1
	var ammo_start = -1
	var other_blade = -1
	box(.442, h + .032, .19, .111, .118, .132, "805339")
	var steel = "c5dcf1"
	var edge = "f7fdff"
	var oak = "683925"
	var red = "e33a43"
	if w in [1, 35]:
		var bark = "c28434" if w == 1 else "27744d"
		for i in range(-5, 6):
			var px = .497 - i * i * .0075
			var angle = atan(i * .20548)
			box(px, h + .052 + i * .073, .216, .06, .077 / cos(angle), .067, bark, angle)
			box(
				px - .009,
				h + .052 + i * .073,
				.248,
				.019,
				.074 / cos(angle),
				.012,
				"ad6a30" if w == 1 else "82cc43",
				angle
			)
			if abs(i) in [1, 4]:
				box(px, h + .052 + i * .073, .219, .077, .052, .084, gold, angle)
			if w == 35 and abs(i) in [2, 3, 4]:
				box(px + .055, h + .05 + i * .076, .216, .107, .045, .052, "69c04d", .51 * sign(i))
				cubes[-1].append(Color(-.71, 0., .11, .19))
		box(.495, h + .088, .25, .095, .095, .05, "38cfec" if w == 1 else "b9ff56", .79)
		string_start = cubes.size()
		for s in [-1, 1]:
			box(.31, h + .052 + s * .1825, .225, .017, .365, .018, edge)
		box(.31, h + .052, .235, .084, .089, .104, "c99464")
		ammo_start = cubes.size()
		box(.596, h + .052, .246, .572, .025, .03, light)
		box(.885, h + .052, .246, .086, .086, .055, iron, .79)
		box(.368, h + .052, .246, .098, .057, .04, trim)
	elif w == 20:
		box(.468, h + .107, .21, .662, .107, .118, "764231")
		box(.468, h + .055, .21, .077, .177, .088, "633422", -.13)
		box(.236, h + .112, .21, .16, .141, .137, gold)
		for s in [-1, 1]:
			for j in 4:
				box(
					.673 - j * j * .012,
					h + .151,
					.213 + s * (.054 + j * .097),
					.091,
					.073,
					.105,
					trim if j < 3 else gold
				)
		string_start = cubes.size()
		for s in [-1, 1]:
			box(.471, h + .167, .213 + s * .174, .023, .023, .363, light)
		box(.377, h + .167, .213, .051, .048, .048, steel)
		ammo_start = cubes.size()
		box(.574, h + .167, .213, .403, .043, .054, steel)
		box(.782, h + .167, .213, .083, .084, .071, gold, .79)
		box(.407, h + .167, .213, .077, .074, .053, red)
	elif w in [0, 2, 33, 36, 38]:
		for f in [1, -1] if w in [2, 38] else [1]:
			var s = cubes.size()
			if f < 0:
				other_blade = s
			var tint = {0: "b4caeb", 2: "9ec8dc", 33: "ffd657", 36: "47182b", 38: "70ffed"}[w]
			var shine = {0: edge, 2: edge, 33: light, 36: "ff4a23", 38: edge}[w]
			var length = .44 if w in [2, 38] else .61
			box(0, .008, 0, .055, .31, .064, oak)
			box(0, -.146, 0, .081, .08, .08, gold, .78)
			box(0, .103, 0, .272, .048, .105, gold)
			box(0, .12, .052, .083, .083, .066, red if w == 36 else "1585de", .78)
			for n in 6:
				var width = (.161 if w in [33, 36] else .113) * (1. if n < 4 else (6. - n) * .34)
				var x = pow(n / 5., 2.) * .104 if w == 38 else 0.
				var y = .143 + (n + .5) * length / 6.
				box(x, y, 0, width, length / 6. + .002, .073, tint)
				cubes[-1].append(Color(0., -.62 if n == 5 else 0., 0., .71))
				if w in [33, 36, 38]:
					metal_band(x + .19 * width, y, .038, .018, length / 6., .013, shine)
				box(x - width * .32, y, .033, width * .33, length / 6. + .003, .027, shine)
				if w == 36 and n % 2 == 1:
					box(x + width * .53, y, 0, .06, .12, .06, red, -.26)
			if w == 33:
				for u in [-1, 1]:
					box(u * .112, .166, 0, .068, .18, .106, gold, -u * .67)
			transform_group(s, pivot + Vector3(0, 0, .06 if f < 0 else 0), -.67 if f > 0 else -2.04)
	else:
		var longarm = w in [17, 39, 40]
		var s = cubes.size()
		box(0, .075, 0, .064, 1.02 if longarm else .79, .065, oak if w != 39 else "22517e")
		for n in [-1, 1]:
			box(0, .174 * n, 0, .079, .044, .086, gold)
		box(0, -.311, 0, .086, .087, .09, gold, .785)
		if w == 18:
			# Separate concave blade and shaft make the crescent readable from above.
			box(.005, .401, 0, .131, .136, .098, gold, .785)
			for n in 10:
				var a = 1.62 - n * .195
				box(
					-.014 + .416 * cos(a),
					.091 + .369 * sin(a),
					0,
					.123 - n * .009,
					.125 - n * .004,
					.082,
					"ac1744",
					-a
				)
				box(
					-.014 + .457 * cos(a),
					.091 + .409 * sin(a),
					.04,
					.032,
					.116 - n * .003,
					.035,
					"ff9175",
					-a
				)
		elif w in [3, 37]:
			for f in [-1, 1]:
				box(.087 * f, .406, 0, .21, .156, .121, "546897" if w == 3 else "a52822")
				for j in range(-3, 4):
					var width = .128 if w == 3 else .113
					var dx = .205 - .007 * j * j
					box(f * dx, .405 + j * .056, 0, width, .06, .111, "8098b4" if w == 3 else red)
					box(f * (dx + .062), .405 + j * .056, .01, .045, .062, .123, edge if w == 3 else "ff9b41")
			box(.006, .413, .073, .132, .132, .062, gold, .785)
			box(.006, .413, .106, .075, .075, .041, "2158ac" if w == 3 else red, .785)
		elif w in [19, 34]:
			var bronze = w == 34
			box(0, .424, 0, .41, .204, .195, "873722" if bronze else "3f5482")
			for f in [-1, 1]:
				box(.184 * f, .424, 0, .095, .263, .246, "ce7732" if bronze else steel)
				box(.223 * f, .424, 0, .043, .205, .186, "ff8a19" if bronze else "7aeeff")
			box(0, .424, .12, .157, .157, .07, gold, .785)
			box(0, .424, .157, .091, .091, .036, "ff741c" if bronze else "43ebff", .785)
		elif w == 40:
			for n in 8:
				var a = n * PI * .25
				box(.161 * cos(a), .585 + .161 * sin(a), 0, .04, .144, .07, gold, a)
			box(0, .585, 0, .166, .166, .161, "b252fc", .785)
			box(0, .605, .085, .07, .07, .026, "ffccff", .785)
			box(0, .802, 0, .078, .078, .078, light, .785)
		else:
			box(0, .456, 0, .101, .161, .093, gold)
			for i in 4:
				box(0, .532 + i * .075, 0, .157 - i * .036, .078, .073, "7cecff" if w == 39 else steel)
				box(0, .532 + i * .075, .041, .03, .078, .02, edge)
			if w == 39:
				for f in [-1, 1]:
					box(f * .091, .476, 0, .083, .245, .094, "28bffd", -f * .71)
					box(f * .16, .606, 0, .05, .196, .063, "9affff", f * .15)
			else:
				box(-.113, .409, 0, .245, .105, .06, red, .28)
		if w in [19, 34, 37, 40]:
			for j in 4:
				metal_band(.001, -.254 + j * .108, .0, .084, .029, .088, light if j % 2 else gold)
			for j in 6:
				var t = TAU * j / 6.
				metal_band(
					.091 * cos(t),
					(.586 if w == 40 else .412) + .09 * sin(t),
					.095 if w != 34 else .114,
					.038,
					.033,
					.038,
					light if w == 40 else gold
				)
			if w in [19, 34]:
				for side in [-1, 1]:
					for j in range(-1, 2):
						metal_band(side * .143, .424 + .064 * j, .109, .033, .036, .044, light)
		transform_group(
			s, pivot, -.57 if longarm else (-.48 if w == 18 else (-.998 if w in [37, 34] else -.81))
		)
	for j in range(first + 1, cubes.size()):
		var t = cubes[j][0]
		var gain = 1.09 if w not in [17, 39, 40] else 1.
		t.origin = pivot + (t.origin - pivot) * gain
		t.basis = t.basis.scaled(Vector3.ONE * gain)
		cubes[j][0] = t
	record("grip", first, pivot)
	if other_blade >= 0:
		record("second", other_blade, pivot)
	if string_start >= 0:
		record("string", string_start, cubes[string_start + 2][0].origin)
		record("ammo", ammo_start, cubes[ammo_start][0].origin)
		joints.string[1].resize(3)


func metal_band(x, y, z, w, h, d, color):
	box(x, y, z, w, h, d, color)
	cubes[-1].append(Color(0., 0., 0., .81))


func transform_group(first, offset, angle):
	var t = Transform3D(Basis(Vector3.BACK, angle), offset)
	for i in range(first, cubes.size()):
		cubes[i][0] = t * cubes[i][0]


var joints = {}


func record(label, first, center):
	var batch = []
	for i in range(first, cubes.size()):
		batch.append([i, cubes[i][0]])
	joints[label] = [center, batch]


func turn(mesh, label, axis, angle, stretch = Vector3.ONE):
	if mesh.has_meta("sculpt"):
		mesh.get_meta("sculpt").turn(label, axis, angle, stretch)
	var rig = mesh.get_meta("parts", {})
	if not rig.has(label):
		return
	var joint = rig[label]
	var rot = Basis(axis, angle) * Basis.from_scale(stretch)
	var xf = Transform3D(rot, joint[0] - rot * joint[0])
	for piece in joint[1]:
		mesh.multimesh.set_instance_transform(piece[0], xf * piece[1])


func trap(kind, side):
	joints = {}
	if kind == 13:
		Devices.new(self, side).trap()
	else:
		Structures.new(self, side).vines()
	var device = make_device()
	device.set_meta("parts", joints)
	joints = {}
	return device


func faction_piece(k, side = 0):
	if k in ExpansionArt.TROOPS:
		var base = ExpansionArt.body(k)
		if base == 32:
			Devices.new(self,side).catapult()
		else:
			company(base)
		return
	if k in DB.ARMY:
		company(k)
	else:
		Structures.new(self, side).build(k)


func healing_spark():
	var parts = Devices.new(self)
	parts.block(0, 0, 0, .085, .085, .085, "94fff2", .785, 0, 0, .29, .88)
	for j in 3:
		parts.block(
			-.072 - .051 * j,
			.011 * sin(j),
			0,
			.047 - j * .009,
			.047 - j * .009,
			.047 - j * .009,
			"32dcce",
			.34,
			0,
			0,
			.21,
			.76
		)
	return make_device()


func released_mesh(source):
	var part = MeshInstance3D.new()
	part.mesh = source.mesh
	# An attack reveals its owner, but the previous frame's veil may still
	# be installed when the missile is built. It belongs only to the owner.
	part.material_override = source.get_meta("before_veil", source.material_override)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


# Keep the silhouette, shader and size of the part that just left the hand.
func thrown_prop(figure):
	var holder = Node3D.new()
	var part = released_mesh(figure.joints.grip.get_child(0))
	part.basis = Basis(Vector3.RIGHT, -PI * .5) if figure.variant == 93 else Basis(Vector3.UP, PI)
	part.scale = Vector3.ONE * figure.global_basis.x.length()
	holder.add_child(part)
	return holder


# Use the very same authored load in flight as on the knots / launcher.
# Flight tracks the tip of the arrow and the centre of the stone respectively.
func payload(figure, rock):
	var mounted = figure.variant == 148
	var socket = "stone" if rock else "riderAmmo" if mounted else "ammo"
	var source = figure.joints[socket].get_child(0)
	var holder = Node3D.new()
	var part = released_mesh(source)
	if rock:
		# Siege flight applies the launcher scale to the holder in main.gd.
		part.basis = Basis.IDENTITY * figure.SCALE
		part.position = -(part.basis * Vector3(0.,264.5,-107.5))
	elif mounted:
		part.basis = Basis(Vector3.UP,PI) * figure.global_basis.z.length()
		part.position = -(part.basis * Vector3(0,0,193))
	else:
		part.basis = Basis(Vector3.UP,PI*.5) * figure.global_basis.x.length()
		part.position = -(part.basis * Vector3(114.,0.,0.))
	holder.add_child(part)
	return holder


func projectile(kind, side = 0):
	if kind==5:
		box(0,0,0,.085,.10,.28,"994725")
		box(0,.044,-.117,.097,.082,.10,"f1cc7e")
		for s in [-1,1]:
			box(.15*s,.033,0,.25,.043,.121,"b77334",s*.29)
			box(.32*s,.06,.046,.15,.024,.095,"542818",-s*.32)
		return make()
	if kind == 2:
		Devices.new(self, side).rock(Vector3.ZERO)
		return make_device()
	if kind == 4:
		Devices.new(self, side).bolt(Vector3.ZERO)
		for piece in cubes:
			piece[0] = Transform3D(Basis(Vector3.UP, PI * .5), Vector3.ZERO) * piece[0]
		return make_device()
	if kind == 1:
		box(0, 0, 0, .171, .171, .157, "4ddaff", .78)
		box(0, 0, 0, .114, .113, .295, "f1fdff")
		box(0, 0, .189, .062, .062, .264, "81baff")
	elif kind == 3:
		box(0, 0, 0, .054, .047, .334, "cedde7")
		box(0, 0, -.163, .087, .084, .091, gold, .785)
		box(0, 0, .133, .093, .068, .098, "d63627")
	else:
		box(0, 0, 0, .045, .045, .531, "ffda90")
		box(0, 0, -.236, .099, .089, .126, "ecf9ff", .785)
		box(0, 0, .228, .048, .117, .121, "c65d20")
	return make()


# Every design occupies just one socket. Soles move with the ankle joints,
# while pennants, fans and wings are part of the animated cape.
func mantle(race, choice, h, s, base, edge):
	var z = s * .336
	var n = choice - 3
	box(-.04, h, z, .259, .165, .088, base, .18)
	if race == 1:
		if n == 0:
			for i in 8:
				var a = i * PI * .25
				box(-.044 + .111 * cos(a), h + .111 * sin(a), z + s * .061, .064, .079, .048, edge, a)
		else:
			for i in 2 + n:
				box(.061 - i * .086, h + .018, z + s * .061, .064, .132 + i * .038, .057, edge, .11)
				box(.061 - i * .086, h + .024, z + s * .096, .027, .082, .025, dark)
	elif race in [5, 7]:
		for i in 3 + n:
			box(
				-.009 - i * .037,
				h - .038 * i,
				z + s * .052,
				.193 - i * .019,
				.062,
				.073,
				edge if i % 2 else base,
				.33
			)
			if race == 7:
				box(-.174 - .058 * i, h + .041 * i, z, .055, .055, .061, edge, .785)
		if race == 5:
			for f in [-1, 1]:
				box(-.042 + f * .099, h + .06, z + s * .082, .162, .094, .048, edge, f * .56)
	elif race == 6 and n == 1:
		for i in 6:
			box(-.065 - i * .059, h + .053 * i, z, .079, .288 - .041 * i, .05, base, .27)
			box(-.09 - i * .059, h + .136 + .03 * i, z, .082, .049, .068, edge, .38)
	else:
		var talon = race in [3, 4]
		for i in 3 + n:
			var x = .04 - i * .073
			var y = h + .01 + i * (.047 if n == 2 else .021)
			var a = .32 + .12 * i if race != 2 else -.57
			box(x, y, z + s * .045, .095, .17, .066, base, a)
			var tip = -1 if talon else 1
			box(x - .035, y + tip * (.058 + .012 * i), z + s * .074, .056, .113 + .015 * i, .051, edge, a)
			if n == 0:
				box(x, y - .055, z + s * .098, .04, .04, .033, edge, .785)
	box(.015, h + .031, z + s * .112, .085, .088, .044, edge, .785)
	box(.015, h + .031, z + s * .137, .043, .046, .037, base, .785)


func relic(race, design, x, y, fabric, edge):
	var n = design - 3
	if race == 0 or (race == 4 and n > 0):
		for s in [-1, 1]:
			box(x - .044, y + .158, s * .141, .049, .81, .05, gold, -.08)
			if n == 1 and race == 4:
				box(x - .072, y + .594, s * .14, .083, .134, .082, edge, .5)
				continue
			for j in 5:
				var h = .355 - j * .034 if n != 1 else .18
				box(x - .083 - j * .072, y + .55 - h * .5 + .031 * sin(j), s * .14, .09, h, .036, fabric)
				box(x - .083 - j * .072, y + .55 - h + .031 * sin(j), s * .14, .091, .044, .04, edge)
			box(x - .185, y + .436, s * .167, .114, .118, .032, edge, .78)
	elif race == 1 or (n == 1 and race in [2, 3, 7]):
		box(x - .085, y, 0, .23, .372, .394, fabric)
		for s in [-1, 1]:
			box(x - .087, y + s * .147, 0, .26, .053, .43, edge)
			for j in 2 + n:
				var z = s * (.083 + j * .031)
				var top = y + .237 + j * .059
				box(x - .114 - j * .045, top, z, .083, .259, .081, edge, .37)
				if race == 2:
					box(x - .176 - j * .04, top + .117, z, .141, .088, .063, "89dc72", -.33)
				elif race == 1 and n == 1:
					box(x - .173, top + .086, z, .213, .061, .086, iron)
				else:
					box(x - .165 - j * .045, top + .119, z, .099, .052, .1, dark)
		if race == 7:
			box(x - .22, y, 0, .071, .194, .21, "fff6b6")
	elif race == 4:
		box(x - .073, y, 0, .337, .336, .46, fabric)
		for s in [-1, 1]:
			box(x - .073, y, s * .24, .359, .356, .057, edge)
			box(x - .073, y, s * .278, .178, .183, .032, fabric, .785)
			box(x - .109, y + .159, s * .1, .069, .415, .06, light, s * .65)
	elif race in [5, 7] and n != 1 and not (race == 5 and n == 2):
		for i in 18:
			var a = i * TAU / 18.
			var p = Vector3(x - .121, y + .363 * sin(a), .375 * cos(a))
			box(p.x, p.y, p.z, .057, .115, .114, edge if i % 3 else fabric, a)
			if i % 3 == 0:
				box(p.x, p.y, p.z, .118, .154, .14, fabric, .785)
				box(p.x - .058, p.y, p.z, .073, .103, .087, edge, .785)
	elif race == 5 and n == 1:
		box(x - .071, y + .072, 0, .053, .788, .057, edge, .25)
		for i in 5:
			box(
				x - .155,
				y + .53 - .051 * i,
				0,
				.192 + .113 * i,
				.055,
				.214 + .128 * i,
				fabric if i != 4 else edge
			)
	else:
		for s in [-1, 1]:
			for j in 6 + n:
				var z = s * (.115 + .057 * j)
				var lift = .051 * j + .055 * sin(j * .97)
				var h = .217 + .049 * j if n != 1 else .451 - .038 * j
				var a = -.46 if race == 3 else (.27 if race == 6 else .59)
				box(x - .06 * j, y + lift, z, .093, h, .088, fabric, a)
				box(
					x - .06 * j - sin(a) * h * .5, y + lift + cos(a) * h * .5, z, .101, .088, .102, edge, .785
				)
				if j % 2 == 0 and n != 1:
					box(
						x - .06 * j + sin(a) * h * .46,
						y + lift - cos(a) * h * .46,
						z,
						.079,
						.157,
						.071,
						edge,
						a
					)


# Reuse the worn geometry for a single transparent strip of inventory thumbnails.
func miniature(race, slot, item):
	var parts = Wardrobe.expand(0)
	parts[slot] = item.shape
	joints = {}
	if HornedHeroes.supports(race):
		HornedHeroes.new(self, race, parts).wear(slot, true)
	else:
		KinHeroes.new(self, race, parts).wear(slot, true)
	joints = {}
	var tile = center_miniature(slot, true)
	tile.multimesh.visible_instance_count = 0
	var item_mesh = Sculpt.new()
	item_mesh.tile(race, slot, item)
	tile.add_child(item_mesh)
	return tile


# Encode the slot's rank on its metalwork. A complete set shares a
# continuous pulse across the seams, keyed by race and set ID.
func inlay(race, parts, slot, first):
	var item = Wardrobe.items(race, slot)[parts[slot]]
	if item.rank < 2:
		return
	var code = item.rank - 1
	if item.set_id in [2, 3] and parts.count(item.set_id) == Wardrobe.SLOTS.size():
		code = 4 + 2 * race + item.set_id - 2
	for i in range(first, cubes.size()):
		var c = cubes[i]
		if (c.size() > 2 and c[2].a > .48) or c[1].is_equal_approx(Color(item.trim)):
			if c.size() < 3:
				c.append(Color(0, 0, 0, .73))
			c.append(code)


func center_miniature(slot, detailed):
	var yaw = [-.67, -.95, -.43, -.55, -.55, 1.1][slot]
	var basis = Basis(Vector3.RIGHT, .25) * Basis(Vector3.UP, yaw)
	var bounds = AABB(basis * cubes[0][0].origin, Vector3.ZERO)
	for piece in cubes:
		var cube = Transform3D(basis, Vector3.ZERO) * piece[0]
		bounds = bounds.merge(cube * AABB(-Vector3.ONE * .5, Vector3.ONE))
		piece[0] = cube
	var scale = .84 / maxf(bounds.size.x, bounds.size.y)
	for piece in cubes:
		piece[0].origin = (piece[0].origin - bounds.get_center()) * scale
		piece[0].basis = piece[0].basis.scaled(Vector3.ONE * scale)
	var tile = make(detailed)
	if detailed:
		# The isolated item has been recentered, so it no longer has the
		# contact shadows that belong to the head, shoulders and floor.
		if item_material == null:
			item_material = hero_mesh.surface_get_material(0).duplicate()
			item_material.set_shader_parameter("isolated", true)
		tile.material_override = item_material
	return tile


func insignia(race, design, half, waist, s, base, edge):
	var x = half + .077
	var y = waist + .133
	var z = s * .104
	match race:
		0:
			box(x, y, z, .039, .117, .042, edge)
			box(x, y + .018, z, .042, .035, .092, edge)
		1:
			for j in 3:
				box(x, y - .061 + j * .054, z, .042, .025, .117, iron)
			box(-.138, y + .044, s * .247, .085, .124, .067, edge, .36)
		2, 5:
			box(x, y, z, .04, .094, .09, base, .65)
			for i in 3:
				box(-.094 - i * .025, y + .025 * i, s * .278, .085, .052, .04, edge if i % 2 else base, -.65)
			if race == 5:
				box(-.104, y - .073, s * .273, .064, .061, .061, edge, .78)
		3, 4:
			for j in 2:
				box(x, y - .046 * j, z, .042, .068, .074 - .032 * j, light if race == 4 else edge, .3)
		6:
			for j in 2 + design % 3:
				box(.053 - .066 * j, y - .031, s * .281, .055, .076, .035, edge, .78)
		7:
			for j in 4:
				var a = j * PI * .5
				box(.091 + cos(a) * .093, y + sin(a) * .103, s * .291, .047, .053, .026, edge, .78)
