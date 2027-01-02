extends RefCounted
## A defeated piece is already off the rules board. Animate its retired
## instance only, even if another unit immediately takes the same cell.
const Devices = preload("res://src/world/board_devices.gd")
const Finale = preload("res://src/world/hero_finale.gd")


static func begin(m, f, task, rate):
	var e = task.event
	var mesh = f.body.get_child(0).get_child(0)
	var side = mesh.get_meta("side_sign")
	f.direction = Vector3(-side, 0., .38).normalized()
	if task.has("origin") and task.origin != e.z:
		f.direction = m.point(task.origin).direction_to(m.point(e.z))
	f.quiet = m.profile.reduced_motion
	f.spirit = e.unit.phantom or e.get("source", "") == "消散"
	# A trap or floor effect has no directional stagger before the fall.
	f.len = (.39 if task.has("origin") else .305) * rate
	if f.building: f.len = .66 * rate
	if f.quiet: f.len = .26 * rate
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
	if not f.has("paint"):
		f.paint = Finale.farewell_materials(figure)
		f.stance = pivot.basis
		figure.motion_state = &"Death"
		figure.wincing = true
	var fade = smoothstep(.08 if f.spirit or f.quiet else .64, 1., u)
	var tint = Color("87dbff") if f.spirit else Color("ffbb64")
	for mat in f.paint:
		mat.set_shader_parameter("farewell", Vector4(tint.r, tint.g, tint.b, fade))
	shadow.scale = Vector3.ONE * (1. - .99 * fade)
	if f.quiet:
		return
	if f.spirit:
		pivot.position.y = .21 * fade
		return
	if figure.rig_id == 32:
		figure.collapse(u)
		return

	# The knees give before the shoulder hits the ground. Roll around the
	# hips, with a short damped rebound and a late follow-through of the hands.
	var stagger = 1. - smoothstep(.04, .48, u)
	var buckle = smoothstep(.02, .44, u)
	var fall = clampf((u - .13) / .54, 0., 1.)
	var drop = fall * fall
	var rebound = sin(PI * smoothstep(.67, .9, u))
	var air = figure.hovering()
	var axis = Vector3.UP.cross(f.direction)
	var angle = .15 * stagger + .29 * buckle + (.66 if air else .99) * drop - .09 * rebound
	var tilt = Basis(axis, angle)
	var size = m.board_scale()
	var hips = Vector3.UP * .29 * size
	pivot.basis = tilt * f.stance
	pivot.position = f.get("kick", Vector3.ZERO) + hips - tilt * hips
	pivot.position += f.direction * (.078 * buckle + .049 * drop) * size
	pivot.position.y += (-.085 * buckle - (.11 if air else .035) * drop + .04 * rebound) * size
	shadow.position = Vector3(0., .005, -.14) + f.direction * (.17 * drop)
	if figure.race >= 0:
		figure.defeat_pose(stagger, buckle, drop)
		if figure.wears_boots():
			for side in [-1, 1]:
				var fold = smoothstep(.04 if side == 1 else .17, .62, u)
				var ankle = Vector3(-side * figure.ankle_socket(), 24, 0)
				var rot = Basis(Vector3.RIGHT, .85 * fold)
				var lift = Vector3(6 * side, 23, -26) * fold
				var step = Transform3D(rot, ankle + lift - rot * ankle)
				figure.pose("leg" + str(side), figure.transform * step * figure.transform.affine_inverse())
	else:
		# Quadrupeds and winged creatures have no humanoid hand rig.
		for side in [-1, 1]:
			figure.turn("wing" + str(side), Vector3.RIGHT, side * .83 * buckle, Vector3.ONE)
			for pair in [-1, 1]:
				figure.turn("hoof%d_%d" % [side, pair], Vector3.BACK, pair * .74 * buckle, Vector3.ONE)
