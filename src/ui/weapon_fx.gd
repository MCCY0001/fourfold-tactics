extends RefCounted

# The color travels from the working end of the weapon to the exact contact cue.
const WEAPONS = {
	0: "aadfff", 1: "b2ef83", 2: "8be8ff", 3: "ffaf4a",
	17: "84ffed", 18: "ff304a", 19: "74bfff", 20: "a49aff",
	33: "ffe479", 34: "ff8935", 35: "7dff93", 36: "ff592d",
	37: "ffba3d", 38: "31fff2", 39: "54cbff", 40: "d188ff",
	99: "e9b578", 104: "d4ecff", 116: "81ffe5", 122: "f04665",
	147: "bafc6c", 159: "dda0ff", 162: "96edff", 164: "7ab1ff", 171: "eebd68", 181: "cde393"
}
const TROOPS = {
	6: "94d6ff", 7: "ffdb82", 8: "82edff", 28: "68d5ff", 30: "ff9b32",
	32: "ffb051", 47: "edac61", 50: "ff8a42", 55: "a4ff58", 58: "e697ff",
	60: "ff4d24", 61: "db3b88", 66: "cbec65", 67: "ff6032", 73: "ffafa5",
	78: "9beeff", 80: "69dfff", 82: "5babff", 84: "ffe683", 87: "c779ff",
	93: "fff0bc", 102: "ffcb56", 107: "ff8429", 108: "ffa634", 145: "ffd99a", 146: "67ebfa", 150: "bed4ee"
}


static func tint(k, w):
	return Color(TROOPS.get(k, WEAPONS.get(w, "ffda89")))


static func mote(h, p, color, radius, energy):
	if energy <= .01:
		return
	var halo = Vector2.ONE * radius * 4.
	h.draw_texture_rect(h.shadow_map, Rect2(p - halo, 2. * halo), false, Color(color, .84 * energy))
	h.draw_circle(p, radius, Color(color.lightened(.52), energy), true, -1., true)


static func windup(h, f, elapsed):
	var aim = minf(1., elapsed / f.release)
	var recover = maxf(0., (elapsed - f.release) / (f.len - f.release))
	var charge = smoothstep(.04, .6, aim) * (1. - smoothstep(0., .74, recover))
	if charge < .01:
		return
	var mesh = f.body.get_child(0).get_child(0)
	var figure = mesh.get_meta("sculpt", null) if mesh.has_meta("sculpt") else null
	var ends = []
	if figure and figure.joints.has("grip"):
		if not figure.joints.grip.visible:
			return
		var tip = figure.weapon_tip()
		ends.append(figure.joints.grip.to_global(tip))
		if figure.joints.has("second"):
			ends.append(figure.joints.second.to_global(tip))
	elif figure and figure.joints.has("palm1"):
		ends.append(figure.joints.palm1.global_position)
	elif f.has("muzzle"):
		ends.append(f.muzzle)
	else:
		ends.append(mesh.global_position + f.dir * .33 + Vector3.UP * .52)
	if f.style=="throw":
		# Glint once on the metal edge. Keep the silhouette clear during release.
		var glint = sin(PI * aim)
		for end in ends:
			var point = h.m.cam.unproject_position(end)
			mote(h,point,f.tint,3.1,glint*.8)
		return
	var size = 1.45 if f.style == "cast" else 1.
	for end in ends:
		var pos = h.m.cam.unproject_position(end)
		mote(h, pos, f.tint, 5. * size, charge * .82)
		# Gather in a spiral, then shed smaller sparks on the follow-through.
		for j in 9:
			var angle = j * 2.4 + aim * 1.6 + recover
			var phase = fposmod(j * .38 + aim * 1.25, 1.)
			var orbit = (1. - phase) * 33. * (1. - .59 * aim) if recover == 0. else 9. + 52. * recover
			var point = pos + Vector2.from_angle(angle) * orbit * size
			mote(h, point, f.tint, 1.3 + j % 3 * .48, charge * (.36 + .59 * phase))


static func projectile(h, f, progress):
	if progress <= 0. or progress >= 1.:
		return
	# Sample the same parabola as the projectile, independent of render FPS.
	# Spells share this path but carry no physical ammunition type.
	var strength = .44 if f.get("type",-1) in [5,6,7] else 1.
	var previous
	var samples = 7 if h.m.tile.x<83 else 12
	for j in samples:
		var t = progress - j * .038
		if t < 0.:
			break
		var world = f.start.lerp(f.end, t) + Vector3.UP * 4. * f.arc * t * (1. - t)
		var pos = h.m.cam.unproject_position(world)
		var power = (1. - float(j)/samples) * strength
		if j > 0:
			h.draw_line(previous, pos, Color(f.tint, power * .77), 4. * power, true)
		var shift = Vector2.from_angle(j * 2.4 + progress) * j * 1.24
		mote(h, pos + shift, f.tint, 1. + 3. * power, power)
		previous = pos


static func contact(h, flash, age):
	var t = clampf(age / flash.duration, 0., 1.)
	if t >= 1.:
		return
	var center = h.m.cam.unproject_position(flash.point)
	var power = 1. - t
	var length = 1. - pow(power, 3.)
	var extent = minf(61. if flash.heavy else 41.,h.m.tile.x*(.61 if flash.heavy else .44))
	var strength = .42 + .29 * h.m.profile.flash
	mote(h, center, flash.tint, 18. if flash.heavy else 12., power * power * strength)
	for j in (13 if flash.heavy else 6):
		var angle = j * 2.39996
		var direction = Vector2.from_angle(angle)
		var reach = extent * length * (.54 + .18 * (j % 5))
		var pos = center + direction * reach + Vector2.DOWN * 16. * t * t
		var tail = pos - direction * reach * .47 * power
		h.draw_line(tail, pos, Color(flash.tint, power), 2.7 * power, true)
		mote(h, pos, flash.tint, 1. + power * 2., power)
	if flash.weapon == 19 and t < .65:
		# Three gold-blue lightning forks at the thunder hammer's point of contact.
		for i in 3:
			var ray = Vector2.from_angle(i * TAU / 3. - 1.2)
			var prev = center
			for j in range(1, 6):
				var end = center + ray * j * 13. + ray.orthogonal() * (6. if j % 2 else -4.)
				h.draw_line(prev, end, Color(flash.tint, power), 5. * power, true)
				h.draw_line(prev, end, Color(Color.WHITE, power), 1.6, true)
				prev = end
