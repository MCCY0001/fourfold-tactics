extends SceneTree
## Run with a graphics device to check animated MultiMesh transforms.
const Model = preload("res://src/world/models.gd")
const Motion = preload("res://src/world/weapon_motion.gd")
const Cards = preload("res://data/cards.gd")
const Wardrobe = preload("res://data/wardrobe.gd")

var artist = Model.new()
var failures = 0
var checks = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func check_head(race):
	var sculpt = Model.HornedHeroes.new(artist, race, Wardrobe.expand(0))
	sculpt.head()
	# All parts of the unadorned head must have a counterpart, including
	# the eye sockets, nose insets and the jaw hinges.
	var positions = {}
	var eyes = [0, 0]
	for part in artist.cubes:
		var pt = part[0].origin
		positions[[part[1], pt]] = true
		if part[2].b > .8 and absf(pt.z) > .1:
			eyes[int(pt.z > 0.)] += 1
	for key in positions:
		var pt = key[1]
		check(positions.has([key[0], Vector3(pt.x, pt.y, -pt.z)]), "unpaired feature %s" % pt)
	check(eyes[0] == eyes[1] and eyes[0] > 0, "both eyes")
	artist.cubes.clear()


func check_crowns(race):
	# Above the brow, the demon keeps one central horn and the dragon
	# keeps both lateral horns, even when changing a single item.
	var inventory = Wardrobe.items(race, Wardrobe.HEAD)
	var silhouettes = {}
	for id in inventory:
		var look = Wardrobe.expand(0, race)
		look[Wardrobe.HEAD] = id
		var sculpt = Model.HornedHeroes.new(artist, race, Wardrobe.shapes(race, look))
		sculpt.wear(Wardrobe.HEAD)
		var label = inventory[id].name
		var geometry = []
		var lateral = {}
		for piece in artist.cubes:
			geometry.append(piece[0])
			var p = piece[0].origin
			if p.y > 1.07:
				lateral[signi(roundi(p.z * 10.))] = true
				if race == Model.HornedHeroes.DEMON:
					check(is_zero_approx(p.z), label + " horn must stay on the midline")
		if race == Model.HornedHeroes.DEMON:
			check(lateral.has(0), label + " central horn")
		else:
			check(lateral.has(-1) and lateral.has(1) and not lateral.has(0), label + " paired horns")
		check(not silhouettes.has(geometry), label + " must have its own geometry")
		silhouettes[geometry] = true
		artist.cubes.clear()
		var tile = artist.miniature(race, Wardrobe.HEAD, inventory[id])
		check(
			tile.material_override != null and tile.material_override.get_shader_parameter("isolated"),
			label + " standalone light"
		)
		check(
			not tile.multimesh.mesh.surface_get_material(0).get_shader_parameter("isolated"),
			label + " preserve actor light"
		)
		tile.free()


func palm(mesh, joint):
	var xf = mesh.multimesh.get_instance_transform(joint[1][0][0])
	return xf * Vector3(0, .5, 0)


func relative_pose(mesh, joint):
	var first = joint[1][0]
	return mesh.multimesh.get_instance_transform(first[0]) * first[1].affine_inverse()


func check_motion(race, side, weapon):
	var u = {"k": 12, "race": race, "s": side, "look": 0, "w": weapon}
	var mesh = artist.actor(u)
	var rig = mesh.get_meta("parts")
	var body = Node3D.new()
	var pivot = Node3D.new()
	root.add_child(body)
	body.add_child(pivot)
	pivot.add_child(mesh)
	weapon = preload("res://src/world/expansion_art.gd").gear(weapon)
	var style = Motion.family(12, weapon)
	var timing = Motion.timing(style, weapon)
	var f = {
		"body": body,
		"style": style,
		"k": 12,
		"release": timing.x,
		"len": timing.x + timing.y,
		"travel": .42,
		"dir": Vector3.RIGHT if side == 0 else Vector3.LEFT
	}
	var label = str([race, side, weapon])
	check(rig.has("support") == (weapon in [3, 18]), "two hands " + label)
	check(rig.has("draw_hand") == (weapon in [1, 35]), "bow hand " + label)
	check(rig.has("forearm") and rig.has("grip"), "grip " + label)
	if DisplayServer.get_name() != "headless":
		for t in [.17, .62, .88, 1., 1.3, 1.65]:
			Motion.animate(artist, f, timing.x * t)
			var xf = relative_pose(mesh, rig.grip)
			check(palm(mesh, rig.forearm).distance_to(xf * rig.grip[0]) < .0002, "wrist " + label)
			if rig.has("support"):
				check(palm(mesh, rig.support).distance_to(xf * rig.support[2]) < .0002, "haft " + label)
			if rig.has("off_arm"):
				var off = rig.second if rig.has("second") else rig.draw_hand
				var target = relative_pose(mesh, off) * off[0]
				check(palm(mesh, rig.off_arm).distance_to(target) < .0002, "moving hand " + label)
		Motion.animate(artist, f, f.len)
		for joint in rig.values():
			for part in joint[1]:
				if not mesh.multimesh.get_instance_transform(part[0]).is_equal_approx(part[1]):
					check(false, "rest pose " + label)
					break
	body.free()


func run():
	for race in [6, 3]:
		check_head(race)
		check_crowns(race)
		for side in 2:
			for weapon in Cards.WEAPONS:
				check_motion(race, side, weapon)
			await process_frame
	for kind in [60, 78]:
		var soldier = artist.actor({"k": kind, "s": 0, "w": -1})
		check(
			soldier.multimesh.mesh == artist.hero_mesh and soldier.multimesh.use_custom_data,
			"guard uses bevels"
		)
		check(soldier.get_meta("parts").has("skull") and not soldier.has_meta("race"), "separate guard rig")
		soldier.free()
	print("HORNED_HEROES ", DisplayServer.get_name(), " ", checks, " ERRORS ", failures)
	quit(int(failures > 0))
