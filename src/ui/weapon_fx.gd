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


# Project both ends every frame so the spray follows camera shake and orbit.
static func axis(cam, flash):
	return cam.unproject_position(flash.point).direction_to(cam.unproject_position(flash.point + flash.dir))


static func spark_count(level):
	return 17 + 4 * level if level else 10


# A short hot streak leads the slower chips. The initial contact sits on the
# near face. Fully absorbed blows glance off that face instead of crossing it.
static func fragment(i, t, level):
	var speed = fposmod(.37 + i * .618034, 1.)
	var fan = sin(i * 2.4) * (.29 + .36 * fposmod(i * .37, 1.))
	var travel = 1. - pow(1. - t, 3.)
	if level == 0:
		return Vector2(-.22 - .21 * speed * travel, fan * .62 * travel)
	var reach = (.88 + .065 * level) * (.56 + .58 * speed)
	return Vector2(-.18 + reach * travel, fan * reach * travel)


static func contact(h, flash, age):
	var t = clampf(age / flash.duration, 0., 1.)
	if t >= 1.:
		return
	var center = h.m.cam.unproject_position(flash.point)
	var dir = axis(h.m.cam, flash)
	var side = dir.orthogonal()
	var scale = clampf(h.m.tile.x, 70., 148.)
	var level = flash.level
	var power = 1. - t
	var strength = .42 + .29 * h.m.profile.flash
	var ink = flash.tint if level else Color("a6e6ff")
	var face = center - dir * scale * .20
	var flare = 1. - smoothstep(.0, .37, t)
	if flare > 0.:
		var core = face + dir * scale * (1. - flare) * (.28 if level else .0)
		var glint = scale * (.09 + .01 * level + (.03 if flash.heavy else .0))
		mote(h, core, ink, glint, flare * strength)
		var tail = core - dir * scale * (.30 if level else .12)
		h.draw_line(tail, core, Color(ink, flare * .53), 7. * flare, true)
		h.draw_line(tail, core, Color(Color.WHITE, flare), 2. * flare, true)
		h.draw_line(core - side * glint, core + side * glint, Color(Color.WHITE, flare), 2., true)
	for i in spark_count(level):
		var ember = i >= 10 + 2 * level
		var chip = i % 3 == 2
		var delay = .08 + .021 * (i % 7) if ember else .016 * (i % 5)
		var u = clampf((t - delay) * (1.19 if ember else (1. if chip else 1.22)), 0., 1.)
		if u <= 0. or u >= 1.: continue
		var p = fragment(i, u, level)
		var fall = Vector2.DOWN * (.34 * u * u - .16 * u) * scale
		var tip = center + (dir * p.x + side * p.y) * scale + fall
		var fade = 1. - smoothstep(.22, 1., u)
		var color = ink if i % 4 or not level else Color("ffbc4e")
		if ember:
			# A delayed trail of finer, cooling flecks keeps the first flash clear.
			tip += (dir * .15 + side * sin(3.73 * i) * .38) * scale * u
			tip.y += scale * u * (.24 * u - .06 * (i % 5))
			mote(h, tip, color, 1.04 + .35 * (i % 4), fade * (.78 + .21 * sin(i + 16.*u)))
		elif chip:
			var size = Vector2.ONE * (2. + i % 4) * fade
			h.draw_rect(Rect2(tip - size * .5, size), Color(color, fade))
			h.draw_rect(Rect2(tip - size * .5, size * .62), Color(Color.WHITE, fade))
		else:
			var past = fragment(i, maxf(0., u - .12 - .023 * (i % 3)), level)
			var start = tip - (dir * (p.x - past.x) + side * (p.y - past.y)) * scale
			var width = (1.6 + .32 * (i % 4)) * fade
			if tip.distance_squared_to(start) > 1.:
				var edge = start.direction_to(tip).orthogonal() * width
				h.draw_colored_polygon(PackedVector2Array([start, tip - edge, tip + edge]), Color(color, .87 * fade))
				h.draw_line(start.lerp(tip, .24), tip, Color(color.lightened(.78), fade), 1.5 * fade, true)
			mote(h, tip, color, width, fade)
	if flash.weapon == 19 and level > 0 and t < .65:
		# Three gold-blue lightning forks at the thunder hammer's point of contact.
		for i in 3:
			var ray = dir.rotated((i - 1) * .70)
			var prev = center
			for j in range(1, 6):
				var end = center + ray * j * 13. + ray.orthogonal() * (6. if j % 2 else -4.)
				h.draw_line(prev, end, Color(flash.tint, power), 5. * power, true)
				h.draw_line(prev, end, Color(Color.WHITE, power), 1.6, true)
				prev = end
