extends RefCounted

const DURATION = 1.94
const PIECES = 7


# Sample the exact contact pose, even on a frame that skipped the entire hit stop.
# The empty rig inherits both wrists and the attack's final facing. Shards stay
# in board space as the shoulders recoil, independent of the new hand positions.
static func begin(m, task):
	var e = task.event
	var swing = e.swing
	var pivot = swing.body.get_child(0)
	var rig = pivot.get_child(0).get_meta("sculpt")
	m.Motion.animate(m.model, swing, minf(swing.len, m.impact.sample(swing, task.time)))
	var pose = pivot.transform
	var hands = {}
	var debris = []
	for side in [1, -1]:
		hands[side] = rig.joints["palm" + str(side)].transform.scaled_local(Vector3(side, 1, 1))
		var socket = "grip" if side == 1 else "second"
		if rig.joints.has(socket):
			var part = rig.joints[socket].get_child(0)
			debris.append([part.global_transform, part.mesh, part.material_override, side])
			m.burst(part.global_position, swing.tint, 12)
	m.Motion.animate(m.model, swing, swing.len)
	m.sync()
	var body = m.bodies[e.id]
	var f = m.enqueue("disarm", body, task.time - m.tick, DURATION * m.shot_speed,
		{"hands": hands, "start": pose, "rest": body.get_child(0).transform,
		 "parts": [], "dir": swing.dir, "tint": swing.tint.lightened(.45)})
	for source in debris:
		split(f, source, swing.weapon == 20)
	m.sound.fx("fracture", -1., .91 if swing.style in ["axe", "hammer"] else 1.08)


# Seven matching jagged cuts reveal the actual blade, gems, bands and shaft.
# A crossbow breaks along its limbs, perpendicular to the other weapons.
static func split(f, source, across):
	var bounds = source[1].get_aabb().grow(29.)
	var axis = 0 if across else 1
	var step = bounds.size[axis] / PIECES
	for i in PIECES:
		var low = bounds.position[axis] + i * step
		var center = bounds.get_center()
		center[axis] = low + .5 * step
		var chip = MeshInstance3D.new()
		chip.mesh = source[1]
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.material_override = source[2].duplicate()
		chip.material_override.set_shader_parameter("fracture", Vector4(low, low + step, float(across), 1.))
		f.body.add_child(chip)
		var start = source[0] * center
		var angle = i * 2.39996 * source[3]
		var radial = Vector3(cos(angle), 0., sin(angle))
		var velocity = radial * (.74 + .24 * (i % 3)) + f.dir * .46
		velocity.y = .71 + .46 * ((i * 5) % 4)
		var ground = f.body.global_position.y + .074
		var land = (velocity.y + sqrt(velocity.y * velocity.y + 18. * maxf(start.y - ground, 0.))) / 9.
		f.parts.append({"node": chip, "center": center, "start": start, "basis": source[0].basis,
			"v": velocity, "axis": radial.cross(Vector3.UP), "spin": 5. + i * 1.22, "land": land})


static func scatter(f, t):
	for piece in f.parts:
		var elapsed = maxf(0., t - piece.land)
		var flight = minf(t, piece.land)
		var pos = piece.start + piece.v * flight - Vector3.UP * 4.5 * flight * flight
		pos += Vector3(piece.v.x, 0., piece.v.z) * minf(elapsed, .25) * .29
		pos.y += maxf(0., elapsed * (1.16 - 4.5 * elapsed))
		var size = 1. - smoothstep(.045, .35, elapsed)
		var spin = Basis(piece.axis, (flight + elapsed * .23) * piece.spin)
		var basis = (spin * piece.basis).scaled(Vector3.ONE * maxf(.001, size))
		piece.node.global_transform = Transform3D(basis, pos - basis * piece.center)
		piece.node.material_override.set_shader_parameter("spark", Color(f.tint, 1. - smoothstep(.06, .39, t)))
		if size == 0.:
			piece.node.queue_free()
	f.parts = f.parts.filter(func(piece): return not piece.node.is_queued_for_deletion())


static func sample(f, u):
	var t = u * DURATION
	if not f.parts.is_empty():
		scatter(f, t)
	var pivot = f.body.get_child(0)
	var rig = pivot.get_child(0).get_meta("sculpt")
	if u >= 1.:
		pivot.transform = f.rest
		rig.recover()
		return
	rig.hitting = true
	var recoil = smoothstep(0., .107, t) * (1. - smoothstep(.11, .39, t))
	var study = smoothstep(.18, .52, t) * (1. - smoothstep(1.38, 1.87, t))
	var turn = 1. - 2. * smoothstep(.79, 1.09, t)
	var gaze = 1. - 2. * smoothstep(.72, .89, t)
	pivot.transform = f.start.interpolate_with(f.rest, smoothstep(.0, .34, t))
	pivot.position -= f.dir * .147 * recoil
	# Open the stance during the two glances so the near gauntlet doesn't
	# occlude the far one in profile. Recover to the exact attack heading.
	pivot.rotation.y -= .91 * f.dir.x * study
	rig.breathe(Vector3(4. * turn * study, 7. * recoil - 4. * study, -11. * recoil + 6. * study))
	rig.head_pose(.47 * study - .19 * recoil, .54 * turn * study, (.12 * turn - .042) * study)
	rig.emote(maxf(rig.lid(t - .012), rig.lid(t - 1.41)), .13 * study, 0., .33 * recoil, gaze * study)
	for side in [1, -1]:
		var shoulder = rig.FRAME[rig.race]
		var attention = .5 + .5 * side * turn
		var lift = smoothstep(.11, .49, t) * (1. - smoothstep(1.36 + .08 * attention, 1.91, t))
		var hand = rig.hanging(side)
		var raised = Vector3(side * (shoulder[0] - 7.), shoulder[1] - 23. + 31. * attention, 85.)
		hand.origin = hand.origin.lerp(raised, lift) + Vector3(side * 31., 75., 41.) * recoil
		var wrist = Basis.from_euler(Vector3(-1.76 - .39 * attention, -.27 * side, .77 * side))
		hand.basis = hand.basis.slerp(wrist, maxf(.7 * recoil, lift))
		var release = smoothstep(0., .185 if side == 1 else .23, t)
		rig.arm(side, f.hands[side].interpolate_with(hand, release))
		rig.curl_fingers(side, .85 * (1. - smoothstep(0., .11, t)) + .16 * (1. - attention) * lift)
		rig.joints["palm" + str(side)].get_child(0).set_blend_shape_value(2, lift * (.45 + .39 * attention))
