extends RefCounted
## Per-actor damped angular chain. Only the final displayed pose is sampled,
## never the intermediate poses used for ballistic paths and AI previews.
var paints = []
var previous = Transform3D.IDENTITY
var palm = Vector3.ZERO
var velocity = Vector3.ZERO
var bends = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var rates = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var active = false
var wind = FastNoiseLite.new()
var age = 0.


func bind(part, label, race, rigid = false):
	var tail = label == "tail"
	var paint = part.material_override.duplicate()
	part.material_override = paint
	var belt = Vector3(0., 96., -33.) if race == 5 else Vector3(0., 151., -92.)
	var origin = belt if tail else Vector3(0., 159., -42.)
	if label == "charm":
		origin = Vector3(27.,104.,39.) if race==0 else Vector3(20.,104.,34.)
	var mode = 0. if rigid else 3. if label=="charm" else 1. if tail else 2.
	paint.set_shader_parameter("anchor", Vector4(origin.x, origin.y, origin.z, mode))
	part.extra_cull_margin = 120.
	paints.append(paint)


func apply():
	for material in paints:
		material.set_shader_parameter("root_bend", bends[0])
		material.set_shader_parameter("mid_bend", bends[1])
		material.set_shader_parameter("tip_bend", bends[2])


func update(actor, dt, enabled, offset = Vector3.ZERO):
	if paints.is_empty() or dt <= 0.:
		return
	var now = actor.global_transform
	now.basis = now.basis.orthonormalized()
	now.origin += offset
	var hand = actor.joints.palm1.position if actor.race >= 0 else Vector3.ZERO
	var delta = now.origin - previous.origin
	if not enabled or not active or delta.length() > 1.1 or dt > .25:
		velocity = Vector3.ZERO
		previous = now
		palm = hand
		if active:
			bends.fill(Vector3.ZERO)
			rates.fill(Vector3.ZERO)
			apply()
		active = enabled
		if enabled:
			wind.seed = int(actor.get_instance_id() % 10007)
			wind.frequency = 1.
		return
	age += dt
	var basis = now.basis.transposed()
	var travel = (delta / dt).limit_length(6.)
	var local = basis * travel
	var accel = (basis * (travel - velocity) / dt).limit_length(45.)
	var forward = basis * previous.basis.z
	var spin = clampf(-atan2(forward.x, forward.z) / dt, -12., 12.)
	var wrist = ((hand - palm) * actor.SCALE / dt).limit_length(3.5)
	var gust = wind.get_noise_1d(age * 1.65)
	var flutter = wind.get_noise_1d(age * 4.3 + 13.)
	var speed = minf(1., travel.length() * .36)
	var lift = .048 + .094 * absf(local.z) + .084 * local.y + .035 * wrist.y + .048 * wrist.z
	var yaw = -.053 * spin + local.x * .29 + accel.x * .008 + wrist.x * .16
	var roll = .023 * spin + local.x * .095 + .10 * wrist.z
	var impulse = Vector3(lift + .005 * accel.z, yaw, roll)
	impulse += Vector3(gust * (.057 + speed * .21), flutter * (.09 + speed * .33), gust * .1)
	impulse = impulse.clamp(Vector3(-.09, -.67, -.37), Vector3(.82, .67, .37))
	# Substep fast turns and low frame rates. Each link follows its moving
	# predecessor, retaining velocity through a stop, reversal or recovery.
	var steps = ceili(dt * 120.)
	var step = dt / steps
	for i in steps:
		for j in 3:
			var goal = impulse if j == 0 else bends[j - 1]
			var omega = [26., 21., 17.][j] * (.88 if actor.race == 5 else 1.)
			rates[j] += ((goal - bends[j]) * omega - 1.29 * rates[j]) * (omega * step)
			bends[j] += rates[j] * step
	previous = now
	velocity = travel
	palm = hand
	apply()
