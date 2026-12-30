extends RefCounted
## Sample in continuous route time, independent of frame rate. Each segment
## has equal cost; wheels integrate world distance instead of animation time.
const Devices = preload("res://src/world/board_devices.gd")
# Playback is measured in seconds per traversed cell, including diagonal
# steps. Keep this data out of battle.gd so it cannot affect movement cost.
const HERO_SECONDS = [.405, .46, .37, .41, .435, .345, .47, .31]
const ARMY_SECONDS = {
	4: .32,
	5: .26,
	6: .20,
	7: .21,
	8: .29,
	30: .25,
	31: .30,
	32: .40,
	42: .33,
	46: .30,
	47: .32,
	50: .39,
	55: .23,
	58: .25,
	60: .31,
	61: .18,
	66: .35,
	67: .29,
	73: .21,
	76: .22,
	78: .37,
	82: .27,
	84: .32,
	87: .25,
}
const PHANTOM_SECONDS = .23
const DISPLACEMENT_SECONDS = .186
const SIDES = [-1, 1]
# Each profile describes how a footfall transfers weight. Channels are
# contact sharpness, rise, compression, lean, hip turn, foot clearance.
const MARCH = [1.18, .054, .014, -.041, .052, .105]
const TRUDGE = [1.93, .052, .019, -.071, .094, .093]
const GLIDE = [.85, .041, .007, -.101, .039, .086]
const FIEND = [.82, .081, .012, -.085, .087, .135]
const CHARGE = [1.36, .078, .029, -.143, .15, .132]
const BOUND = [.62, .112, .008, -.097, .073, .16]
const DRAKE = [1.7, .06, .024, -.035, .047, .112]
const FLOAT = [1., 0., 0., 0., 0., 0.]
const ARMOR = [2.3, .052, .026, -.019, .054, .137]
const HERO_GAITS = [MARCH, TRUDGE, GLIDE, FIEND, CHARGE, BOUND, DRAKE, FLOAT]
const FOOT_GAITS = {
	4: ARMOR,
	5: GLIDE,
	8: MARCH,
	30: CHARGE,
	31: MARCH,
	42: ARMOR,
	46: MARCH,
	47: TRUDGE,
	50: ARMOR,
	55: GLIDE,
	58: GLIDE,
	60: FIEND,
	66: CHARGE,
	67: CHARGE,
	73: BOUND,
	76: BOUND,
	78: DRAKE,
	84: TRUDGE,
	87: FLOAT
}


static func seconds_per_tile(mesh):
	if mesh.has_meta("phantom"):
		return PHANTOM_SECONDS
	if mesh.has_meta("race"):
		return HERO_SECONDS[mesh.get_meta("race")]
	if mesh.get_meta("card_id",-1)==96:
		return ARMY_SECONDS[6] # Original courier cadence with a biped gait.
	var k = mesh.get_meta("kind")
	return ARMY_SECONDS[k] + (.11 if k in FOOT_GAITS and k != 87 else 0.)


static func wings(artist, mesh, phase, amount, bias = 0.):
	var count = 3 if mesh.get_meta("kind") == 61 else 1
	for j in count:
		var flap = bias + amount * sin(phase + j * 1.187)
		for s in SIDES:
			artist.turn(mesh, "wing" + str(s * (j + 1)), Vector3.RIGHT, s * flap)


static func route(body, points):
	var mesh = body.get_child(0).get_child(0)
	var side = mesh.get_meta("side_sign")
	var wheel = mesh.get_meta("kind") == 32
	var hero = mesh.has_meta("race")
	var last = body.get_child(0).rotation.y
	var distance = 0.
	var segments = []
	var a = body.position
	for b in points:
		var dir = a.direction_to(b)
		var backwards = not hero and wheel and dir.x * side < -.8 and points.size() == 1
		var angle = atan2(-dir.z * side, dir.x * side)
		if backwards:
			angle = 0.
		var rest = mesh.basis.x * side
		var target = angle - atan2(-rest.z, rest.x)
		var heading = last + wrapf(target - last, -PI, PI)
		var length = a.distance_to(b) * (-1 if backwards else 1)
		segments.append(
			{"start": a, "end": b, "dir": dir, "yaw": heading, "offset": distance, "length": length}
		)
		distance += length
		a = b
		last = heading
	return segments


# Turn before pushing off. Plant both feet on arrival, then turn back to
# guard. These short bookends never consume movement points or speed up steps.
static func prepare(film, points, rate = 1.):
	var mesh = film.body.get_child(0).get_child(0)
	film.start_yaw = film.body.get_child(0).rotation.y
	film.segments = route(film.body, points)
	var actor = mesh.get_meta("sculpt") if mesh.has_meta("sculpt") else null
	if actor != null and actor.study and actor.race >= 0:
		var size = absf(mesh.scale.z) * film.body.get_child(0).scale.z
		film.contacts = actor.Character.contacts(actor,film.segments,size)
	film.travel_time = seconds_per_tile(mesh) * rate * points.size()
	film.len = film.travel_time
	film.arrival = film.len
	if not mesh.has_meta("race") and mesh.get_meta("kind") not in FOOT_GAITS:
		return
	var first = absf(film.segments.front().yaw - film.start_yaw)
	var last = absf(wrapf(film.segments.back().yaw, -PI, PI))
	film.wind_time = rate * (.026 + .066 * first)
	film.arrival += film.wind_time
	film.plant_time = rate * .072
	film.len = film.arrival + film.plant_time + rate * (.055 + .067 * last)


static func heading(segments, idx, t, planted = false):
	var current = segments[idx].yaw
	if not planted and idx == 0 and t < .23:
		return current * smoothstep(0., .23, t)
	if idx > 0 and t < .23:
		return lerpf(segments[idx - 1].yaw, current, smoothstep(-.23, .23, t))
	if t > .77:
		if idx == segments.size() - 1:
			if planted:
				return current
			return current + wrapf(-current, -PI, PI) * smoothstep(.77, 1., t)
		return lerpf(current, segments[idx + 1].yaw, smoothstep(.77, 1.23, t))
	return current


static func sample(artist, film, u):
	var body = film.body
	var pivot = body.get_child(0)
	var mesh = pivot.get_child(0)
	var segments = film.segments
	var wheeled = mesh.get_meta("kind") == 32
	var kind = mesh.get_meta("kind")
	var race = mesh.get_meta("race", -1)
	var turning = film.has("wind_time")
	var time = u * film.len if turning else 0.
	var walk = clampf((time - film.wind_time) / film.travel_time, 0., 1.) if turning else u
	var stride = walk * segments.size()
	var index = mini(floori(stride), segments.size() - 1)
	var t = stride - index
	var seg = segments[index]
	var yaw = heading(segments, index, t, turning)
	var pivot_step = 0.
	if turning and time < film.wind_time:
		var turn = time / film.wind_time
		pivot_step = sin(PI * turn) * yaw
		yaw = lerp_angle(film.start_yaw, yaw, smoothstep(0., 1., turn))
	elif turning and time >= film.arrival:
		var start = film.arrival + film.plant_time
		var turn = clampf((time - start) / (film.len - start), 0., 1.)
		var back = wrapf(-yaw, -PI, PI)
		pivot_step = sin(PI * turn) * back
		yaw += back * smoothstep(0., 1., turn)
	var advance = t
	# Accelerate only at the start, brake once at the end.
	if index == 0:
		advance -= .15 * sin(PI * t) * (1. - t)
	if index == segments.size() - 1:
		advance += .15 * sin(PI * t) * t
	body.position = seg.start.lerp(seg.end, advance)
	if u >= 1.:
		body.position = seg.end
	pivot.rotation.y = yaw if u < 1. else 0.
	var weight = smoothstep(0., .16, stride) * smoothstep(0., .16, segments.size() - stride)
	var lift = 0.
	var shift = Vector3.ZERO
	if wheeled:
		# Angular displacement of the inside and outside wheels differs
		# through a bend. Preserve the final roll into the next command.
		var size = maxf(.001, absf(mesh.scale.z) * pivot.scale.z)
		var signed_distance = seg.offset + advance * seg.length
		var roll = -signed_distance / (size * Devices.RADIUS)
		var phases = film.initial_roll
		for s in SIDES:
			var index_s = int(s > 0)
			var twist = (
				phases[index_s]
				+ roll
				- s * yaw * mesh.get_meta("side_sign") * Devices.WHEEL_Z / Devices.RADIUS
			)
			phases[index_s] = wrapf(twist, -PI, PI)
			for j in SIDES:
				artist.turn(mesh, "wheel%d_%d" % [j, s], Vector3.BACK, twist)
		if u >= 1.:
			mesh.set_meta("roll", phases)
		var bump = sin(roll * 6.) * weight
		lift = .008 * absf(bump)
		pivot.rotation.z = .012 * bump
		var rock = .019 * bump + .06 * weight * cos(u * PI)
		artist.turn(mesh, "arm", Vector3.BACK, rock)
		artist.turn(mesh, "stone", Vector3.BACK, rock)
	elif kind in [7, 61, 82]:
		# One take-off and one landing per flight, not one per tile.
		var flaps = [1.12, 1.83, .78][[7, 61, 82].find(kind)]
		var pulse = sin(stride * TAU * flaps)
		lift = sin(PI * u) * (.344 + .043 * pulse)
		wings(artist, mesh, stride * TAU * flaps, .61 * weight, .21 * weight)
		artist.turn(mesh, "tail", Vector3.UP, weight * .27 * cos(stride * TAU))
		artist.turn(mesh, "skull", Vector3.BACK, -weight * .13 * pulse)
		pivot.rotation.z = seg.dir.x * weight * (.15 * cos(PI * u) - .065 * pulse)
	elif kind == 6:
		var animal = mesh.get_meta("card_id",kind)
		var cadence = {90:1.85,149:1.61,151:1.26,152:.92}.get(animal,1.)
		var spring = {90:.048,149:.115,151:.042,152:.065}.get(animal,.106)
		var gallop = stride * TAU * signf(seg.length) * cadence
		lift = spring * weight * pow(.5 - .5 * cos(gallop), 1.4)
		for i in SIDES:
			for s in SIDES:
				var beat = gallop + (1.57 if animal in [151,152] else .48) * s + (.88 * PI if i < 0 else 0.)
				artist.turn(mesh, "hoof%d_%d" % [i, s], Vector3.BACK, .79 * weight * sin(beat))
		artist.turn(mesh, "tail", Vector3.BACK, -.51 * weight)
		artist.turn(mesh, "skull", Vector3.BACK, .165 * weight * sin(gallop - .4))
		artist.turn(mesh, "carry", Vector3.BACK, -.17 * weight)
		pivot.rotation.z = .083 * weight * sin(gallop) * mesh.get_meta("side_sign")
	elif race == 7 or kind == 87 or mesh.has_meta("phantom"):
		var ripple = stride * PI
		lift = weight * (.073 + .038 * sin(ripple))
		pivot.rotation.z = seg.dir.x * weight * (-.103 + .067 * cos(ripple))
		artist.turn(mesh, "wisps", Vector3.UP, weight * (ripple + .49))
		artist.turn(mesh, "tail", Vector3.BACK, weight * (.23 + .161 * sin(ripple - .79)))
		artist.turn(mesh, "cape", Vector3.BACK, -weight * (.21 + .087 * sin(ripple)))
		artist.turn(mesh, "carry", Vector3.BACK, -.14 * weight * cos(ripple))
		if mesh.has_meta("sculpt"):
			mesh.get_meta("sculpt").stride_pose(ripple, weight, -.14 * weight * cos(ripple))
		artist.turn(mesh, "skull", Vector3.UP, .14 * weight * sin(ripple))
	else:
		var style = HERO_GAITS[race] if race >= 0 else FOOT_GAITS[kind]
		var heavy = style in [DRAKE, TRUDGE, CHARGE, ARMOR]
		var phase = stride * TAU + (PI if seg.length < 0 else 0.)
		var travelled = seg.offset + advance * seg.length
		if film.has("contacts"):
			phase = travelled / film.contacts.step * PI
		# Both halves of the stride use the same curve. Keep the authored
		# display tilt out of the walk: it puts one boot below the other.
		phase += .072 * sin(phase * 2.)
		var sway = sin(phase) * weight
		var beat = .5 - .5 * cos(phase * 2.)
		lift = weight * (.68 * style[1] * pow(beat, .5 * style[0]) - .68 * style[2])
		if film.has("contacts"):
			# Pelvis is lowest at the widest split and highest at passing.
			lift = weight * (.009 - .071 * beat)
		var lean = style[3] * weight * .69 + .012 * weight * cos(phase * 2.)
		pivot.rotation.x = 0. if film.has("contacts") else -.205 * (1. - weight)
		pivot.rotation.z = lean * mesh.get_meta("side_sign")
		pivot.rotation.y += style[4] * .58 * weight * cos(phase)
		shift = (pivot.basis * mesh.basis.z if film.has("contacts") else mesh.global_basis.z).normalized() * (-.023 * sway)
		shift.y = 0.
		# Convert this path tangent back into the model's local coordinates.
		var tangent = seg.dir
		if index > 0 and t < .23:
			tangent = segments[index - 1].dir.slerp(seg.dir, smoothstep(-.23, .23, t))
		elif index + 1 < segments.size() and t > .77:
			tangent = seg.dir.slerp(segments[index + 1].dir, smoothstep(.77, 1.23, t))
		var direction = mesh.global_basis.inverse() * tangent
		direction.y = 0.
		direction = direction.normalized()
		for s in SIDES:
			step_foot(mesh, s, direction, phase, weight, lift, style, lean)
			artist.turn(mesh, "hand" + str(s), Vector3.BACK, s * sway * (.32 if heavy else .46))
			if kind == 50:
				artist.turn(mesh, "piston" + str(s), Vector3.BACK, s * sway * .29)
		artist.turn(mesh, "skirt", Vector3.BACK, weight * (-.072 + .09 * sin(phase - .72)))
		var carry = .069 * sway + .035 * weight * cos(phase * 2.)
		artist.turn(mesh, "carry", Vector3.BACK, carry)
		if mesh.has_meta("sculpt"):
			var f = mesh.get_meta("sculpt")
			# A contact falls at a half-turn, with the opposite wrist still
			# travelling forward for the first part of the weight transfer.
			f.stride_pose(phase + (1.38 if film.has("contacts") else 0.), weight, carry)
			if film.has("contacts"):
				pivot.position = Vector3.UP * lift + shift
				if time >= film.wind_time and time <= film.arrival:
					f.Character.stride(f, mesh, film, travelled, style[5])
				else:
					for s in SIDES:
						f.pose("leg"+str(s), Transform3D.IDENTITY)
		artist.turn(mesh, "tail", Vector3.UP, (-.24 if style == BOUND else -.25) * sway)
		artist.turn(
			mesh,
			"cape",
			Vector3.BACK,
			weight * ((-.04 if heavy else -.19) + (.04 if heavy else .121) * cos(phase - .54))
		)
		artist.turn(mesh, "skull", Vector3.BACK, weight * (.053 * cos(phase * 2. - .53) - lean))
	if mesh.has_meta("sculpt"):
		var motion = maxf(weight, minf(.45, absf(pivot_step) * .29))
		var figure = mesh.get_meta("sculpt")
		figure.flow(stride * TAU + pivot_step, motion)
	if turning and absf(pivot_step) > .0001 and mesh.has_meta("sculpt"):
		var twist = clampf(pivot_step * .56, -1., 1.)
		var figure = mesh.get_meta("sculpt")
		if not figure.wincing and not figure.hitting:
			figure.turn_step(twist)
			lift += .016 * absf(twist)
	pivot.position = Vector3.UP * lift + shift
	body.get_child(1).scale = Vector3.ONE * (1. - lift * .59)
	if u >= 1.:
		mesh.remove_meta("walking")
		pivot.position = Vector3.ZERO
		pivot.rotation.z = 0.
		pivot.rotation.y = 0.


static func step_foot(mesh, side, direction, phase, weight, lift, style, lean):
	var group = mesh.get_meta("parts")["leg" + str(side)]
	var heavy = style in [DRAKE, ARMOR, TRUDGE]
	var foot = group[1]
	var swing = phase + (PI if side < 0 else 0.)
	var rise = pow(maxf(0., sin(swing)), 1.4) * weight
	# A nearly linear stance phase cancels forward travel under the
	# supporting sole. The other foot passes it on a curved swing.
	var cycle = fposmod(swing, TAU) / PI
	var travel = (2. * smoothstep(0., 1., cycle) - 1. if cycle < 1. else 3. - 2. * cycle) * weight
	# Pair the feet under the hips as the wide combat stance opens
	# into a stride. Keep the loaded foot over its contact patch.
	var reach = clampf(.245 / mesh.global_basis.x.length(), .176, .249)
	var stride = direction * travel * reach
	stride.x += -weight * group[1][0][1].origin.x * absf(direction.x)
	# Limit inward travel on a sidestep so the planted feet do not cross.
	stride.z = clampf(stride.z, -.069, .069)
	var angle = rise * direction.x * (.27 if heavy else .38) * cos(swing)
	var heel = Vector3(foot[1][1].origin.x, .09, foot[1][1].origin.z)
	var floor_offset = lift / mesh.global_basis.y.length() + lean * (heel.x + stride.x)
	var shift = stride + Vector3.UP * (rise * style[5] - floor_offset)
	var rot = Basis(Vector3.BACK, angle)
	var xf = Transform3D(rot, heel + shift - rot * heel)
	if mesh.has_meta("sculpt"):
		var figure = mesh.get_meta("sculpt")
		# Visible boots are symmetrical in sculpt space. The legacy boxes
		# are staggered; applying their correction made one leg drag.
		var ankle = Vector3(0., .096, side * .004 * figure.FRAME[figure.race][4]) if figure.race >= 0 else heel
		var offset = direction * travel * reach
		offset.z = clampf(offset.z, -.055, .055) - side * weight * .018
		var scale_y = mesh.global_basis.y.length()
		var height = (mesh.global_basis * (ankle + offset)).y
		offset.y = (ankle.y * scale_y - height - lift) * weight / scale_y + rise * style[5]
		if not figure.study:
			figure.pose("leg" + str(side), Transform3D(rot, ankle + offset - rot * ankle))
	for i in range(1, foot.size()):
		mesh.multimesh.set_instance_transform(foot[i][0], xf * foot[i][1])
	# Only the shin bridges the changing distance. The boot/hoof plates,
	# toes and sole are rigidly attached to the same ankle.
	var shin = foot[0][1]
	var leg = shin.basis.y
	# Transfer the hip over the supporting foot. Leaving both hips in
	# their staggered fighting stance makes the shins cross at toe-off.
	var socket = shin.origin + leg * .5
	var hip = Vector3(-socket.x * .95 * weight, 0., 0.)
	var aim = leg + hip - shift
	if weight > 0 and aim.length_squared() > .00001:
		shin.origin += .5 * (shift + hip)
		shin.basis = Basis(Quaternion(leg.normalized(), aim.normalized())) * shin.basis
		shin.basis.y = aim
	mesh.multimesh.set_instance_transform(foot[0][0], shin)
