extends RefCounted

# The rules have settled before a shot is drawn. All visual changes use its landing cue.
const D = preload("res://data/cards.gd")
const THRESHOLD = 6
# The existing heavy impact sound also plays on the penultimate camera tier.
const HEAVY_SOUND = 5
# Seconds at normal speed. Index 0 is contact without damage. A light
# hit must still move the camera visibly on a soldier or a building.
const HIT_STOP = [0., .050, .072, .100, .135, .170, .205]
const STRIKE_STOP = [.054, .077, .100, .136, .176, .220, .255]
const HEAVY_STOP = [.083, .106, .133, .174, .225, .275, .300]
const KICK = [0., .26, .40, .56, .75, .98, 1.24]
const LEVEL = [0., .41, 1.]
const SHAKE_TIME = .25
# Peak slide in tile widths, independent of the model's size or camera zoom.
const RECOIL = [0., .060, .084, .110, .138, .168, .200]
var shake_at = -1.
var shake_gain = 0.
var damage_shake = false
var flash_at = -1.
var flash_gain = 0.
var warning = 0.
var stop_until = -1.
var edge_texture
var rings = []
const WeaponFX = preload("res://src/ui/weapon_fx.gd")
var contacts = []
const Finale = preload("res://src/world/hero_finale.gd")
const FALL = 3.85
const FREEZE = .29
const RESULT_DELAY = .33
var final_at = -1.
var focus = Vector3.ZERO
var vignette


func reset():
	final_at = -1.
	shake_at = -1.
	flash_at = -1.
	shake_gain = 0.
	damage_shake = false
	flash_gain = 0.
	warning = 0.
	stop_until = -1.
	rings.clear()
	contacts.clear()


func tier(e):
	if e.t != "hit" or e.get("source","") in ["血契","献祭","消散"]:
		return 0
	# Use the damage number after mitigation, including overkill on troops.
	var amount = e.dmg if e.unit.k in D.BUILDINGS else e.get("force",e.dmg)
	return clampi(amount,0,THRESHOLD)


func strength(e):
	var level = tier(e)
	if not level:
		return 0.
	var weight = 1. if e.unit.k == 12 else (.86 if e.unit.k in D.BUILDINGS else .90)
	return KICK[level] * weight


func hit_pause(level, style, reduced):
	if reduced:
		return minf(HIT_STOP[level],.034)
	if style == "":
		return HIT_STOP[level]
	return HEAVY_STOP[level] if style in ["axe","hammer","scythe","siege"] else STRIKE_STOP[level]


# Group simultaneous hits before touching animation time. This keeps splash damage
# from summing across targets and keeps subsequent breaks, pushes and traps in order.
func schedule(m, first_cue, first_film, speed):
	var beats = {}
	var gains = {}
	var lethal = {}
	var strikes = {}
	for i in range(first_cue, m.cues.size()):
		var task = m.cues[i]
		var e = task.event
		if e.t == "hit" and e.dead and e.unit.k == 12:
			lethal[task.time] = task
		if e.has("strike"):
			strikes[task.time] = e.strike
		var level = tier(e)
		if level > 0 or lethal.has(task.time) or strikes.has(task.time):
			beats[task.time] = maxi(level,beats.get(task.time,0))
			gains[task.time] = maxf(strength(e),gains.get(task.time,0.))
	var times = beats.keys()
	times.sort()
	var shift = 0.
	for moment in times:
		var at = moment + shift
		var span = hit_pause(beats[moment],strikes.get(moment,""),m.profile.reduced_motion) * speed
		if lethal.has(moment):
			var last = lethal[moment]
			span = FREEZE
			last.hold = span
			final_at = at + span - FREEZE
			focus = m.point(last.event.z) + Vector3.UP * .42
			m.wait = maxf(m.wait, moment - m.tick + FALL + RESULT_DELAY)
		var sent = false
		for i in range(first_cue, m.cues.size()):
			var task = m.cues[i]
			if task.time > at + .00001:
				task.time += span
			elif absf(task.time - at) < .00001:
				if strikes.has(moment):
					task.strike = strikes[moment]
					task.hold = span
				if tier(task.event) > 0:
					task.hold = span
					if not sent and strength(task.event) == gains[moment]:
						task.shake = gains[moment]
						task.heavy = beats[moment] >= HEAVY_SOUND and task.event.get("source","") != "疲劳"
						sent = true
		for i in range(first_film, m.films.size()):
			var f = m.films[i]
			if f.at > at + .00001:
				f.at += span
			elif f.kind in ["swing", "cast", "move", "deploy", "structure"] and sample(f,at) <= f.len + .00001:
				if not f.has("stops"):
					f.stops = []
				f.stops.append(Vector2(at, span))
		shift += span
	m.wait += shift


func sample(f, now):
	var elapsed = now - f.at
	if f.has("stops"):
		for stop in f.stops:
			elapsed -= clampf(now - stop.x, 0., stop.y)
	return maxf(0., elapsed)


# The public swing or projectile supplies the origin before a push can move
# the victim. Splash travels outward from the struck cell, not the attacker.
func bind_spray(task, incoming):
	var z = task.event.z
	if z == incoming.z:
		incoming.level = tier(task.event)
		task.origin = incoming.origin
	elif z != incoming.origin:
		task.origin = incoming.z
		task.splash = {"origin": incoming.z, "level": tier(task.event), "tint": incoming.tint}


func recoil(m, task, body):
	var e = task.event
	# Leave actual moves and knockback in charge of their transforms. Only
	# the rig slides, never its tile or the root's position.
	if m.profile.reduced_motion or not task.has("origin") or e.unit.z != e.z:
		return Vector3.ZERO
	for f in m.films:
		if f.body == body and f.kind in ["move", "blink", "swing", "deploy"]:
			return Vector3.ZERO
	var size = RECOIL[tier(e)] * m.spacing.x
	if e.unit.k in D.BUILDINGS:
		size *= .30
	return m.point(task.origin).direction_to(m.point(e.z)) * size


# A quick compression into hit stop, followed by one small overshoot.
func recoil_pose(f, now):
	var u = clampf((now - f.at) / f.len, 0., 1.)
	var press = clampf((now - f.at + f.hold) / minf(f.hold, f.len * .34), 0., 1.)
	var force = 1. - .78 * pow(1. - press, 3.)
	if not f.dead:
		force -= 1.11 * smoothstep(0., .69, u)
		force += .11 * smoothstep(.69, 1., u)
	var offset = f.kick * (0. if u >= 1. else force)
	var pivot = f.body.get_child(0)
	pivot.position.x = offset.x
	pivot.position.z = offset.z
	f.body.rotation.z = -offset.x * .54
	f.body.rotation.x = offset.z * .54


func spray(m, z, source):
	if m.profile.reduced_motion:
		return
	var point = m.point(z)
	var level = source.get("level", 0)
	contacts.append({
		"point": point + Vector3.UP * .56, "dir": m.point(source.origin).direction_to(point),
		"tint": Color(source.tint), "weapon": source.get("weapon", -1), "level": level,
		"heavy": source.get("strike", "") in ["axe", "hammer", "scythe", "siege"],
		"at": m.tick, "duration": (.21 if not level else .31 + .02 * level) * m.shot_speed
	})


func strike(m, task):
	stop_until = task.time + task.hold
	var style = task.strike
	var e = task.event
	if e.get("defended",false):
		if e.get("guard",false):
			m.sound.fx("guard",-4.,1.,e.z)
		return
	if e.actor == 12 and e.get("weapon_id", -1) in D.WEAPONS:
		m.sound.weapon(e.weapon_id, "contact", m.shot_speed,e.z)
	elif style in ["axe", "hammer", "siege", "bash"]:
		m.sound.fx("chop", -2., .87 if style == "hammer" else 1.,e.z)
	elif style in ["sword", "twin", "scythe", "lance"]:
		m.sound.fx("slash", -7., .82 if style == "scythe" else 1.12,e.z)
	else:
		m.sound.fx("hit",0.,1.,e.z)


func contact(m, task):
	var e = task.event
	var now = task.time
	if e.dead and e.unit.k == 12:
		stop_until = now + task.hold
	if task.has("shake"):
		# The cue can fall between frames. Start at full amplitude on the
		# frame that actually displays the hit, keeping the original hit stop.
		shake_at = m.tick
		shake_gain = task.shake
		damage_shake = true
		stop_until = now + task.hold
	if tier(e) == 0 or e.get("source","") == "疲劳":
		return
	var hero = e.unit.k == 12
	var cap = m.g.maxhp(e.unit)
	var risk = 1. - clampf(e.after / float(cap), 0., 1.)
	if hero and e.unit.s == 0:
		flash_at = now
		flash_gain = clampf(.44 + .39 * risk + e.dmg * .04, .4, 1.)
	if task.has("splash"):
		spray(m, e.z, task.splash)
		return
	if task.has("origin") or not m.animals:
		return
	var gain = strength(e)
	var hard = tier(e) == THRESHOLD
	if hero or hard:
		var n = roundi(5. + 8. * gain + (risk * risk * 15. if hero else 0.))
		m.burst(m.point(e.z) + Vector3.UP * .52, "ff5e38" if hero else "ffaf46", n)
		if hard:
			m.burst(m.point(e.z) + Vector3.UP * .49, "ffe288", 19)
			rings.append([m.point(e.z) + Vector3.UP * .52, now, maxf(.67, gain), m.shot_speed])


func spotlight(h):
	var age = h.m.tick - final_at
	var amount = smoothstep(0., .46, age)
	if not vignette:
		var grad = Gradient.new()
		grad.offsets = PackedFloat32Array([0., .27, .58, 1.])
		grad.colors = PackedColorArray([Color("090c1f00"), Color("090c1f00"), Color("090c1f84"), Color("030411e4")])
		vignette = GradientTexture2D.new()
		vignette.gradient = grad
		vignette.fill = GradientTexture2D.FILL_RADIAL
		vignette.fill_from = Vector2(.5, .5)
		vignette.fill_to = Vector2(1., .5)
		vignette.width = 256
		vignette.height = 256
	h.draw_texture_rect(vignette, Rect2(0, 0, 1600, 900), false, Color(Color.WHITE, amount))
	if not h.m.animals:
		return
	var loser = h.g.fallen_hero()
	Finale.particles(h, loser.race, (age - FREEZE) / FALL, h.m.cam.unproject_position(focus))


func update(m, delta):
	var hero = m.g.heroes[0]
	var hp = m.hud.visible_life(hero)
	var danger = hp > 0 and hp * 4 <= m.g.maxhp(hero)
	warning = move_toward(warning, 1. if danger else 0., delta * (5. if danger else 3.))
	while not contacts.is_empty() and m.tick - contacts[0].at > contacts[0].duration:
		contacts.pop_front()
	while not rings.is_empty() and m.tick - rings[0][1] > .34:
		rings.pop_front()


func spell_impact(now, gain):
	if damage_shake and shake_at == now: return
	shake_at = now
	shake_gain = gain
	damage_shake = false


# Displacement in the 1600 x 900 game viewport, independent of camera zoom.
func offset(now, level):
	var age = now - shake_at
	if age < 0 or age >= SHAKE_TIME or not level or shake_gain <= 0.:
		return Vector2.ZERO
	if not damage_shake:
		# Keep the lighter landing impulse for spells without damage.
		var landing = 4.75 * shake_gain * LEVEL[level] * pow(maxf(0.,1. - age / .186), 2.)
		return Vector2(cos(age * 132.), .66 * sin(age * 103. + .81)) * landing
	var peak = (2. + 12.5 * shake_gain) * LEVEL[level]
	var decay = pow(1. - age / SHAKE_TIME, 1.65)
	return Vector2(cos(age * 76.), .56 * cos(age * 97. + .65)) * peak * decay


func trails(h):
	if not h.m.animals:
		return
	for f in h.m.films:
		if f.kind not in ["swing", "shot"] or h.m.tick < f.at:
			continue
		var elapsed = sample(f, h.m.tick)
		if f.kind == "shot":
			WeaponFX.projectile(h, f, elapsed / f.len)
			continue
		WeaponFX.windup(h, f, elapsed)
		if not f.has("path_points"):
			continue
		var path = f.path_points
		var amount = clampf((elapsed / f.release - .55) / .45, 0., 1.) * 9.
		var fade = 1. - smoothstep(.0, .113 * h.m.shot_speed, elapsed - f.release)
		if amount <= 0. or fade <= 0.:
			continue
		var hot = f.style in ["axe", "hammer", "scythe"]
		var color = f.tint
		var last = h.m.cam.unproject_position(path[0])
		for j in range(1, ceili(amount) + 1):
			var point = path[j - 1].lerp(path[j], minf(1., amount - j + 1))
			var tip = h.m.cam.unproject_position(point)
			var power = fade * clampf(1. - (amount - j) * .14, 0., 1.)
			if power > .02 and tip.distance_squared_to(last) > .04:
				h.draw_line(last, tip, Color(color, power * .44), power * (18. if hot else 8.), true)
				h.draw_line(last, tip, Color(color.lightened(.73), power * .82), maxf(1., power * 2.8), true)
				var wisp = Vector2.from_angle(j * 2.4) * (5. + 13. * (1. - power))
				WeaponFX.mote(h, tip + wisp, color, 2.4, power)
			last = tip


func sparks(h):
	if h.m.profile.reduced_motion:
		return
	trails(h)
	for flash in contacts:
		WeaponFX.contact(h, flash, h.m.tick - flash.at)
	for ring in rings:
		var t = clampf((h.m.tick - ring[1]) / (.264 * ring[3]), 0., 1.)
		if t >= 1.:
			continue
		var center = h.m.cam.unproject_position(ring[0])
		var size = (1. - pow(1. - t, 3.)) * (30. + ring[2] * 27.)
		var alpha = 1. - t
		h.draw_texture_rect(
			h.shadow_map,
			Rect2(center - Vector2.ONE * 54, Vector2.ONE * 108),
			false,
			Color(Color("ffbf59"), .87 * alpha * alpha)
		)
		for n in 9:
			var d = Vector2.from_angle(.51 + TAU * n / 9.)
			var tip = d * size * (.8 + .22 * (n % 3))
			h.draw_line(
				center + tip * (.16 + t * .84),
				center + tip,
				Color(1., .91, .61, alpha),
				1. + 3. * alpha,
				true
			)


func edges(h):
	var m = h.m
	var level = LEVEL[m.profile.flash]
	if level == 0. or m.scenic or m.confirm or (m.g.winner >= 0 and m.wait <= 0):
		return
	var hit = flash_gain * (1. - smoothstep(.012, .28, m.tick - flash_at))
	var pulse = warning * (.29 + .17 * sin((m.tick * .82) * TAU))
	if m.profile.reduced_motion:
		hit = 0.
		pulse = warning*.24
	var alpha = minf(.81, .68 * hit + pulse) * level
	if alpha <= .001:
		return
	if not edge_texture:
		var grad = Gradient.new()
		grad.offsets = PackedFloat32Array([0., .14, .5, 1.])
		grad.colors = PackedColorArray(
			[Color("ff1b18"), Color("e21013b8"), Color("d10a1235"), Color("bf000000")]
		)
		edge_texture = GradientTexture2D.new()
		edge_texture.gradient = grad
		edge_texture.fill_to = Vector2.DOWN
		edge_texture.width = 4
		edge_texture.height = 128
	if hit > 0.:
		h.draw_rect(Rect2(0, 0, 1600, 900), Color(.93, .016, .025, hit * .13 * level))
	var depth = 98. + 56. * hit
	for i in 4:
		h.draw_set_transform(
			[Vector2.ZERO, Vector2(1600, 0), Vector2(1600, 900), Vector2(0, 900)][i], i * PI * .5
		)
		h.draw_texture_rect(
			edge_texture, Rect2(0, 0, 1600 if i % 2 == 0 else 900, depth), false, Color(1., 1., 1., alpha)
		)
	h.draw_set_transform(Vector2.ZERO)
