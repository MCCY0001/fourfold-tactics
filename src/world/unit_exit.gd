extends RefCounted
## A defeated piece is already off the rules board. Animate its retired
## instance only, even if another unit immediately takes the same cell.
const Devices = preload("res://src/world/board_devices.gd")
const Finale = preload("res://src/world/hero_finale.gd")
const Ground = preload("res://src/world/fall_contacts.gd")
const FALL = .78
const COLLAPSE = 1.18


static func begin(m, f, task, rate):
	var e = task.event
	var mesh = f.body.get_child(0).get_child(0)
	var side = mesh.get_meta("side_sign")
	f.direction = Vector3(-side, 0., .38).normalized()
	if task.has("origin") and task.origin != e.z:
		f.direction = m.point(task.origin).direction_to(m.point(e.z))
	f.quiet = m.profile.reduced_motion
	f.spirit = e.unit.phantom or e.get("source", "") == "消散"
	# Only the retired model lives this long. Don't hold input, or add
	# several waits when an area spell brings down a group together.
	f.len = (COLLAPSE if f.building else FALL) * rate
	if f.quiet: f.len = .26 * rate
	# Resolve the side of contact once, before any stagger can turn the model.
	if not f.building:
		# Give only this actor a ground plane, including the hit-stop frames.
		f.paint = Finale.farewell_materials(mesh.get_meta("sculpt"))
		for mat in f.paint:
			mat.set_shader_parameter("landing_y", f.body.global_position.y)
	if not f.building and not f.quiet and not f.spirit:
		var figure = mesh.get_meta("sculpt")
		var stance = f.body.get_child(0).basis
		var axes = stance * mesh.basis * figure.basis
		f.front = axes.z.slide(Vector3.UP).normalized()
		f.right = axes.x.slide(Vector3.UP).normalized()
		f.flank = 1. if f.direction.dot(f.right) >= 0. else -1.
		f.unit_scale = axes.y.length()
		var facing = f.direction.dot(f.front)
		# Idle pieces face the camera at three-quarter view. Resolve a
		# glancing hit against the rank, a direct hit against the actual pose.
		var rank = stance.x.slide(Vector3.UP).normalized() * side
		var along = f.direction.dot(rank)
		if absf(facing) > .87 or absf(facing) < .4:
			along = facing
		f.style = &"side" if absf(along) < .48 else (&"dive" if along > 0. else &"sit")
		if figure.wears_boots():
			f.len = {&"sit": .99, &"side": .91, &"dive": .84}[f.style] * rate
		elif figure.joints.has("hoof1_1") or figure.rig_id == 61:
			f.style = &"beast"
			f.len = (1.13 if figure.hovering() else .96) * rate
			f.chest = figure.joints.torso.get_child(0).get_aabb()
	if f.building and not f.quiet and m.animals and f.body.visible:
		m.deployment.ruin_dust(m, e.z, f.at - m.tick, rate, f.direction)


static func sample(m, f, u):
	var root = f.body
	if u >= 1.:
		m.retired.erase(root)
		root.queue_free()
		return
	var pivot = root.get_child(0)
	var mesh = pivot.get_child(0)
	var shadow = root.get_child(1)
	if f.building:
		shadow.scale = Vector3.ONE * (1. - .99 * smoothstep(.42, 1., u))
		if f.quiet:
			pivot.position.y = -1.55 * smoothstep(.08, 1., u)
		else:
			Devices.collapse(mesh, u, f.direction)
		return

	var figure = mesh.get_meta("sculpt")
	if not f.has("stance"):
		f.stance = pivot.basis
		f.hover = mesh.position.y
		f.resting = {}
		for label in ["cape", "skirt", "skiff", "loop"]:
			if label in figure.joints:
				f.resting[label] = figure.joints[label].transform
		figure.motion_state = &"Death"
		figure.wincing = true
	# Ground contact varies by stance. Let the silhouette settle before dissolving.
	var fade = smoothstep(.08 if f.spirit or f.quiet else .80, 1., u)
	var tint = Color("87dbff") if f.spirit else Color("ffbb64")
	for mat in f.paint:
		mat.set_shader_parameter("farewell", Vector4(tint.r, tint.g, tint.b, fade))
	shadow.scale = Vector3.ONE * (1. - .99 * fade)
	if f.quiet:
		return
	if f.spirit:
		pivot.position.y = .21 * fade
		return
	# Release the initial recoil tilt and glide height before touching down.
	if f.has("kick"):
		root.rotation *= 1. - smoothstep(.0, .32, u)
	for label in f.resting:
		figure.joints[label].transform = f.resting[label]
	mesh.position.y = f.hover * (1. - smoothstep(.1, .66, u))
	if figure.rig_id == 32:
		figure.collapse(u)
		for joint in figure.joints.values():
			joint.global_position.y += Ground.clearance(joint, root.global_position.y)
		return

	if f.style == &"beast":
		beast(f, figure, pivot, u)
	elif figure.wears_boots():
		soldier(f, figure, pivot, u)
	else:
		# Mechanical, spectral and floating figures have no boot sockets.
		var drop = smoothstep(.17, .75, u)
		var pitch = Basis(Vector3.UP.cross(f.direction), .13 + .96 * drop)
		var center = Vector3.UP * .29 * f.stance.y.length()
		pivot.basis = pitch * f.stance
		pivot.position = f.get("kick", Vector3.ZERO) + center - pitch * center
		pivot.position += (.15 * f.direction + Vector3.DOWN * .115) * drop * f.stance.y.length()
		if figure.race >= 0:
			var buckle = smoothstep(.02, .5, u)
			figure.defeat_pose(1. - drop, buckle, drop, f.flank * drop)
			var grip = Ground.brace(figure, figure.joints.grip.transform, "grip", f)
			var other = figure.joints["palm-1"].transform
			other.basis.x = -other.basis.x
			figure.set_hands(grip, other)
		else:
			for s in [-1, 1]:
				figure.turn("piston"+str(s), Vector3.BACK, s * .55 * drop, Vector3.ONE)
				var hand = figure.joints["hand"+str(s)]
				var hub = Vector3(-s * 97., 178., 6.)
				hand.transform = hinge(hub, Basis(Vector3.RIGHT, s * .61 * drop))
				Ground.fold(hand, hub, root.global_position.y)
	Ground.settle(f, figure, pivot, u)
	shadow.position = Vector3(0., .005, -.14) + f.direction * (.17 * smoothstep(.06, .72, u))


# Keep the pelvis as the hinge, not the bottom of the feet. Solve each
# ankle back into sculpt space so the feet slide out or trail behind.
static func soldier(f, fig, pivot, u):
	var sit = f.style == &"sit"
	var dive = f.style == &"dive"
	var shock = 1. - smoothstep(.04, .27, u)
	var bend = smoothstep(.04, .39 if sit else .31, u)
	var start = .46 if sit else (.10 if dive else .23)
	var contact = .68 if sit else (.61 if dive else .645)
	var fall = clampf((u - start) / (contact - start), 0., 1.)
	var drop = fall * fall
	var bounce = sin(PI * smoothstep(contact, contact + .105, u))
	var brace = smoothstep(.11, .48, u) * (1. - smoothstep(contact, .84, u))
	var reach = bend * (1. - drop)
	var turn = f.front if dive else (-f.front if sit else f.right * f.flank)
	var yaw = turn.signed_angle_to(f.direction, Vector3.UP)
	var stance = Basis(Vector3.UP, yaw * .81 * smoothstep(.01, contact, u)) * f.stance
	var angle = .113 * shock + (.12 if sit else .34) * reach + (1.51 if sit else (1.46 if dive else 1.36)) * drop - .048 * bounce
	var tilt = Basis(Vector3.UP.cross(f.direction), angle)
	var hip = 86. + fig.HIP_LIFT[fig.race]
	var sit_depth = 58. if sit else (16. if dive else 38.)
	var floor_height = 62. if sit else (72. if dive else 75.) + .56 * (fig.ankle_socket() - 37.)
	var sink = sit_depth * reach + (hip - floor_height) * drop - 8. * bounce
	var slide = (42. if sit else 20.) * bend + (17. if sit else 39.) * drop
	pivot.basis = tilt * stance
	pivot.position = f.get("kick", Vector3.ZERO) + f.unit_scale * (
		f.direction * slide + Vector3.UP * (hip - sink) - tilt * Vector3.UP * hip)

	var lean = .39 * reach if sit else .15 * brace
	var roll = -.28 * f.flank * reach if not sit and not dive else .045 * f.flank * brace
	fig.emote(bend, 0., 0., shock)
	fig.Character.torso(fig, Vector3.ZERO, .13 * f.flank * brace, roll, lean)
	fig.head_pose(.37 * reach - .19 * shock + .13 * bounce + (.35 * drop if sit else 0.), .43 * f.flank * drop, .18 * roll)
	fig.turn("tail", Vector3.UP, (1.56 if sit else .58) * f.flank * smoothstep(.09, .66, u), Vector3.ONE)
	var body_axes = (stance * pivot.get_child(0).basis * fig.basis).orthonormalized()
	var undo = body_axes.transposed() * tilt.inverse() * body_axes
	var pelvis = Vector3.UP * hip
	for s in [-1, 1]:
		var ankle = Vector3(-s * fig.ankle_socket(), 24, 0)
		var lead = 1. if -s == f.flank else 0.
		var delay = .079 * (1. - lead)
		var fold = smoothstep(.04 + delay, .44 if sit else .57, u)
		var sole = 6. if sit else 19. + maxf(0., fig.ankle_socket() - 34.) * .66
		var shift = Vector3(-s * 9. * fold, sink + 5. * bounce + sole * drop, 0)
		var pitch = -.91 * fold
		if sit:
			shift.z = (56. + 11. * lead) * fold
		elif dive:
			shift.z = -65. * fold
			shift.y += (15. + 12. * lead) * sin(PI * fold) + 12. * bounce
			pitch = .89 * fold
		else:
			shift.x -= f.flank * 47. * fold
			shift.z = (37. - 68. * lead) * fold
			pitch *= 1. - 1.65 * lead
		var foot = undo * Basis(Vector3.RIGHT, pitch)
		var goal = pelvis + undo * (ankle + shift - pelvis)
		var step = Transform3D(foot, goal - foot * ankle)
		fig.pose("leg" + str(s), fig.transform * step * fig.transform.affine_inverse())
		fig.curl_fingers(s, .58 * shock)

	# Reach out before a forward impact. A seated soldier braces behind the
	# hips instead, while the outside arm takes the weight of a side fall.
	var hands = [fig.rest, fig.free]
	for i in 2:
		var h = hands[i]
		var s = signf(h.origin.x)
		var at = Vector3(s * 89., 81., -42.)
		if dive:
			at = Vector3(s * 76., 164. + 17. * s, 93.)
		elif not sit:
			at = Vector3(s * (123. if s == f.flank else 65.), 101., 48.)
		h.origin = h.origin.lerp(at, bend)
		h.origin = h.origin.lerp(Vector3(s * 93., 116. + s * 15., 54. if dive else 9.), drop)
		h.basis = Basis(Vector3.BACK, -s * (.36 * drop + .22 * brace)) * h.basis
		var slot = "grip"
		if i == 1:
			slot = "shield" if fig.joints.has("shield") else ("second" if fig.joints.has("second") else "tool")
		hands[i] = Ground.brace(fig, h, slot, f)
	fig.set_hands(hands[0], hands[1])
	if fig.joints.has("carry"):
		Ground.fold(fig.joints.carry, Vector3(0, 145, -39), f.body.global_position.y)
	if fig.joints.has("tail"):
		Ground.fold(fig.joints.tail, Vector3(0, 96, -33), f.body.global_position.y)


static func hinge(center, rotation):
	return Transform3D(rotation, center - rotation * center)


static func beast(f, fig, pivot, u):
	var dragon = fig.joints.has("jaw")
	var young = fig.motion_id in [161, 165]
	var nesting = fig.motion_id == 165
	var air = fig.hovering()
	var along = f.direction.dot(f.front)
	var side = f.flank
	var axis = Vector3.UP.cross(f.right * side)
	var recoil = sin(PI * smoothstep(0., .33, u))
	var sag = smoothstep(.09, .42, u)
	var contact = .72 if air else .64
	var drop = smoothstep(.27 if air else .19, contact, u)
	var rebound = sin(PI * smoothstep(contact, contact + .14, u))
	var settle = smoothstep(.17, .86, u)
	var bank = .16 * sag + (.72 if dragon else 1.08) * drop - .076 * rebound
	var tip = along * (.21 * recoil + .29 * sag - .23 * drop)
	var tilt = Basis(axis, bank) * Basis(Vector3.UP.cross(f.front), tip)
	var box = f.chest
	var center = box.get_center().y
	var ground = .52 * box.size.x + .09 * box.size.y
	if young:
		# The coiled hatchling lands on its egg, the smaller drake on its ribs.
		ground += 20. if nesting else 6.
	var lower = lerpf(.56 * box.position.y, center - ground, drop) * sag
	if air:
		# Brief lift against the hit, then a steeper descent with a folded wing.
		lower = (center - ground) * drop * drop - 27. * recoil
	var drift = 22. * sag + (57. if air else 41.) * drop
	var base = f.stance
	if air:
		var level = Basis(Vector3.UP, base.get_euler().y)
		base = base.orthonormalized().slerp(level, drop).scaled(f.stance.get_scale())
	pivot.basis = tilt * base
	pivot.position = f.get("kick", Vector3.ZERO) + f.unit_scale * (
		f.direction * drift + Vector3.UP * (center - lower + 9. * rebound) - tilt * Vector3.UP * center)

	# The legs on the receiving side give way first. Find their actual
	# sockets: hatchlings and adult dragons use opposite hoof numbering.
	for pair in [-1, 1]:
		for s in [-1, 1]:
			var name = "hoof%d_%d" % [pair, s]
			if not fig.joints.has(name): continue
			var leg = fig.joints[name].get_child(0).get_aabb()
			var root = leg.get_center() + Vector3.UP * leg.size.y * .39
			var contact_side = signf(root.x) * side
			var delay = .07 * (1. - contact_side) + .055 * (1. - pair * along)
			var fold = smoothstep(.043 + delay, .43 + delay, u)
			var curl = 1.14 + .17 * contact_side
			if dragon:
				curl = 1.89 if pair > 0 else 1.77
				if nesting and pair > 0: curl = -.12
			var rotation = Basis(Vector3.RIGHT, pair * curl * fold)
			rotation *= Basis(Vector3.BACK, -signf(root.x) * .32 * fold)
			fig.joints[name].transform = hinge(root, rotation)
			Ground.fold(fig.joints[name], root, f.body.global_position.y)
	if dragon:
		var neck = Vector3(0, fig.dragon_profile()[0], 32)
		# Shorter necks need less downward pitch for the chin to reach the board.
		var head = fig.dragon_profile()
		var bow = clampf((head[1] - center) / head[2], .12, .95)
		var nod = -.23 * recoil + bow * smoothstep(.31, .75, u) - .12 * rebound
		var turn = Vector3(nod, side * (.19 * sag - .24 * settle), side * .17 * drop)
		fig.dragon_head(hinge(neck, Basis.from_euler(turn)), .32 * recoil + .056 * sag)
	else:
		var head_pitch = .38 if fig.motion_id in [151, 152] else -.49
		fig.turn("skull", Vector3.BACK, .27 * recoil + head_pitch * settle, Vector3.ONE)
		fig.turn("carry", Vector3.BACK, -.43 * drop + .19 * rebound, Vector3.ONE)
	if fig.joints.has("tail"):
		var tail = fig.joints.tail.get_child(0).get_aabb()
		var joint = Vector3(0, box.get_center().y, tail.end.z - .13 * tail.size.z)
		var sweep = sin(PI * smoothstep(.12, .89, u))
		var rotation = Basis(Vector3.UP, side * (.33 * sweep + .38 * settle))
		rotation *= Basis(Vector3.RIGHT, .33 * sweep + (.23 if dragon else -.22) * settle)
		if nesting:
			# This tail wraps around the egg. Keep its curve level as the back rolls.
			joint = Vector3(0, 91, -67)
			rotation = Basis(Vector3.BACK, side * bank) * Basis(Vector3.UP, side * .17 * sweep)
			rotation *= Basis(Vector3.RIGHT, -.115 * drop)
		fig.joints.tail.transform = hinge(joint, rotation)
		Ground.fold(fig.joints.tail, joint, f.body.global_position.y)
	if fig.joints.has("loop"):
		Ground.fold(fig.joints.loop, Vector3(-69, 261, 56), f.body.global_position.y)
	for s in [-1, 1]:
		if fig.rig_id == 61:
			for j in range(1, 4):
				var fold = smoothstep(.08 * j, .43 + .09 * j, u)
				fig.turn("wing" + str(j*s), Vector3.RIGHT, s * (1.13 * fold - .48 * recoil), Vector3.ONE)
				var socket = [Vector3(0, 194, 14), Vector3(-79, 100, 6), Vector3(76, 109, -10)][j - 1]
				socket.x -= s * 19
				Ground.fold(fig.joints["wing" + str(j*s)], socket, f.body.global_position.y)
		elif fig.joints.has("wing" + str(s)):
			# A last asymmetric wingbeat. The lower wing folds against the
			# ribs first and the outer wing follows through after landing.
			var lag = .14 if -s != side else 0.
			var fold = smoothstep(.12 + lag, .63 + lag, u)
			var flap = sin(PI * smoothstep(0., .26 + lag, u))
			var root = Vector3(-s * (32. if young else 38.), fig.dragon_profile()[0] + 24. if dragon else 151., 23.)
			var lower_wing = -s == side
			var wing = Basis(Vector3.BACK, -s * bank * .97 if lower_wing else 0.)
			wing *= Basis(Vector3.UP, -s * (.32 if lower_wing else .67) * fold)
			var sweep = (.12 if dragon else -.48) if lower_wing else -.71
			if young: sweep += .47
			wing *= Basis(Vector3.RIGHT, .23 * flap + sweep * fold + .11 * rebound)
			wing *= Basis(Vector3.BACK, s * (.48 * flap - .21 * fold))
			var joint = fig.joints["wing" + str(s)]
			joint.transform = hinge(root, wing)
			Ground.fold(joint, root, f.body.global_position.y)
