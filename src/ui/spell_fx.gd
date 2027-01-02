extends RefCounted

# Launch times are measured from the gesture. The same contact cue drives
# the splash, life bars, terrain, knockback and sound, including in fast play.
const SPARK = preload("res://src/ui/weapon_fx.gd")
const Models = preload("res://src/world/spell_models.gd")
const TELEPORT = [22, 71, 75]
const FLYING = [15, 16, 24, 57, 79, 85, 100, 101, 154]
# Keep the hand gesture and the projectile on the same clock. The game
# applies its normal/fast playback rate once, when the order is issued.
const CAST_SCALE = 1.45
const BLINK_TIME = .56
const TRAP_OPEN = .42
const PULSE_TIME = .91
const LAUNCH = .237
const SKILLS = [43, 48, 57, 59, 65, 71, 16, 85]
const COLORS = {
	170:"86dcfc",172:"ffe7bd",175:"ffd066",176:"ffae32",182:"ffb443",186:"ffe58e",189:"dfeef4",
	191:"93eecf",196:"ff802d",198:"bbe458",202:"b5e8d1",204:"9be9ff",207:"53e1c4",208:"97ffe5",
	13: "ffb567", 14: "51ffac", 15: "ff6324", 16: "72eeff", 21: "a2ff4f",
	22: "469aff", 23: "ffd261", 24: "ff9532", 41: "80abff", 43: "fff392",
	48: "ffab45", 52: "ffe266", 53: "a7ff4b", 57: "56bfff", 59: "ff4923",
	64: "47ff9e", 65: "ff7c36", 70: "ff3d24", 71: "a9dfff", 75: "5cffe8",
	77: "68eaff", 79: "c0dfff", 85: "5bffe8", 88: "c88cff", 100:"eac7a0",101:"ff672b",103:"dbe9ff",119:"76ffd9",131:"f24635",144:"ffe1a0",154:"be95ff",156:"ffe1c7"
}
const QUAKE = {15: .82, 16: .31, 24: 1.17, 48: .33, 52: .51, 59: .32, 65: .42, 77: .65, 79: .35, 88: .48}


static func duration(k, distance = 1):
	if k in [13, 14, 175]:
		return TRAP_OPEN * .65
	if k in TELEPORT:
		return BLINK_TIME * CAST_SCALE
	if k in FLYING:
		var base = .71 if k in [15, 24] else .61
		return (base + .098 * clampi(distance, 1, 4)) * CAST_SCALE
	return (.72 if k in [77, 88] else .6) * CAST_SCALE


static func emitter(order, u):
	var body = order.body
	var figure = body.get_child(0).get_child(0).get_meta("sculpt")
	var pose = figure.Character.gesture(figure,u,true,order.self_target,order.skill,order.release)
	# Strip the current facing before sampling. This is deterministic even
	# when the spell film is visited before the cast film or the frame skips.
	var local = body.to_local(figure.to_global(pose.socket))
	return body.get_parent().to_global(body.position + Basis(Vector3.UP,order.turn*smoothstep(.0,.38,u))*local)


static func summon(m, k, z, span, order = {}):
	var o = m.deployment.miniature(m, k)
	m.world.add_child(o)
	var target = m.point(z)
	var end = target + Vector3.UP * .62
	var caster = m.bodies[m.g.heroes[m.g.side].id].position
	var start = caster + Vector3.UP * .84 + caster.direction_to(target) * .43
	if m.g.hidden_at(m.g.heroes[m.g.side].z,0): start = target+Vector3.UP*1.6
	var arc = .66 if k == 15 else .146
	if k == 24:
		start.y += .45
		arc = .84
	elif k == 100:
		arc = .39
	elif k == 77:
		start = target
		end = target + Vector3.UP * .4
	elif k not in FLYING:
		start = target + Vector3.UP * (2.21 if k in [48, 65, 88] else 1.56)
		end = target + Vector3.UP * .88
	var film = m.enqueue("spell", o, 0., span, {
		"k": k, "z": z, "start": start, "end": end, "arc": arc,
		"tint": Color(COLORS[k]), "size": minf(1.18, m.spacing.x * .91)
	})
	if k in FLYING and not order.is_empty() and order.body.visible and not m.g.hidden_at(m.g.heroes[m.g.side].z,0):
		var figure = order.body.get_child(0).get_child(0).get_meta("sculpt")
		if figure.study:
			film.order = order
			film.start = emitter(order,LAUNCH*span/order.len)
	if k == 100:
		# The trajectory begins at the stone in the pouch, not the hand.
		film.hand = film.start
		film.sign_x = -1. if m.cam.unproject_position(end).x < m.cam.unproject_position(film.hand).x else 1.
		film.start += m.cam.basis * sling_arm(film, 1.)


static func sling_arm(f, wind):
	var reach = Models.STONE.distance_to(Models.LOOP) * f.size * .85
	var theta = .58 + (1. - wind) * 2.76
	return Vector3(cos(theta) * f.sign_x, sin(theta), 0.) * reach


static func sling_sample(m, f, u, t):
	var prop = f.body
	if u < LAUNCH:
		var wind = smoothstep(0., LAUNCH, u)
		var hand = f.hand
		if f.has("order") and is_instance_valid(f.order.body) and f.order.body.visible:
			hand = emitter(f.order, u*f.len/f.order.len)
		var dir = sling_arm(f, wind)
		var delta = Models.STONE - Models.LOOP
		var angle = atan2(dir.y, dir.x) - atan2(delta.y, delta.x)
		var size = f.size * .85 * smoothstep(-.034, .083, u)
		prop.basis = m.cam.basis * Basis(Vector3.BACK, angle).scaled(Vector3.ONE*size)
		prop.position = hand - prop.basis * Models.LOOP
	else:
		prop.multimesh.visible_instance_count = Models.ROCK_COUNT
		prop.basis = m.cam.basis * Basis(Vector3.BACK, t*TAU*f.sign_x).scaled(Vector3.ONE*f.size*.85)
		var center = f.start.lerp(f.end, t) + Vector3.UP * 4. * f.arc * t * (1. - t)
		prop.position = center - prop.basis * Models.STONE
	if u >= 1.:
		prop.queue_free()


static func transit(m, k, mover, dest, span):
	var end = m.point(dest)
	m.enqueue("blink", mover, 0., span, {"end": end, "start": mover.position})
	for source in [true, false]:
		var o = m.deployment.miniature(m, k)
		m.world.add_child(o)
		var at = mover.position if source else end
		var p = at + Vector3.UP * .73
		m.enqueue("spell", o, 0., span, {
			"k": k, "z": dest, "start": p, "end": p, "arc": 0., "source": source,
			"tint": Color(COLORS[k]), "size": 1.42 if k == 22 else .97
		})


static func blink(f, u):
	var width = 1. - smoothstep(.21, .49, u) + smoothstep(.6, .96, u)
	f.body.position = f.start if u < .54 else f.end
	f.body.visible = width > .015
	f.body.scale = Vector3(maxf(.01, width), .23 + .77 * width, maxf(.01, width))


static func flight(u):
	return clampf((u - LAUNCH) / (1.-LAUNCH), 0., 1.)


static func sample(m, f, u):
	var o = f.body
	var k = f.k
	var t = flight(u)
	var size = smoothstep(.01, .27, u) * f.size
	var rot = Vector3(-.51,m.current_pan.x,.14*sin(TAU*u))
	if m.profile.reduced_motion:
		# Retain the destination, timing and sound, with no cross-board spin.
		o.position = f.end
		o.rotation = Vector3(-.51,m.current_pan.x,0.)
		o.scale = Vector3.ONE*f.size*.63
		if u>=1.:
			o.queue_free()
		return
	if k == 100:
		sling_sample(m, f, u, t)
		return
	if k in TELEPORT:
		var phase = u if f.source else 1. - u
		size *= 1. - smoothstep(.43, .68, phase)
		rot.z = .21 * sin(phase * TAU)
		o.position = f.start
		if k != 22:
			o.position += Vector3.UP * (.16 + .39 * sin(PI * phase)) + m.cam.basis.z * .43
	elif k in FLYING:
		o.position = f.start.lerp(f.end, t) + Vector3.UP * 4. * f.arc * t * (1. - t)
		if u<LAUNCH and f.has("order") and is_instance_valid(f.order.body) and f.order.body.visible:
			o.position = emitter(f.order,u*f.len/f.order.len)
		size *= .69 if k in [15, 24] else .91
		if k in [15,101]:
			rot.z = -.24 - TAU * t * .74
		elif k == 154:
			rot.z = TAU * t * 1.38
		elif k in [16, 24, 57]:
			# Aim at the projected tangent even for casts straight up/down a file.
			var v = f.end - f.start + Vector3.UP * 4. * f.arc * (1. - 2. * t)
			var a = m.cam.unproject_position(o.position)
			var b = m.cam.unproject_position(o.position + v)
			rot = Vector3(0., 0., -(b - a).angle() - o.get_meta("tilt"))
			o.basis = m.cam.basis * Basis(Vector3.BACK, rot.z)
		elif k == 79:
			rot.y += TAU * t
	else:
		var down = smoothstep(.47, 1., t)
		size *= 1. - .65 * down
		if k == 77:
			size = smoothstep(.05, .81, u) * f.size * 1.32
		o.position = f.start.lerp(f.end, down) + Vector3.UP * .128 * sin(t * PI)
		if k in [48, 65, 88]:
			rot.z = -.42 * (1. - down)
	if k not in [16, 24, 57]:
		o.rotation = rot
	o.scale = Vector3.ONE * maxf(.002, size)
	if u >= 1.:
		o.queue_free()


static func halo(h, p, r, c, a):
	var extent = Vector2.ONE * r
	h.draw_texture_rect(h.shadow_map, Rect2(p - extent, extent * 2.), false, Color(c, a))


static func star(h, p, r, ink, a):
	if r < .62:
		return
	h.draw_set_transform(p)
	var points = PackedVector2Array()
	for j in 8:
		points.append(Vector2.from_angle(j * PI / 4.) * r * (.26 if j % 2 else 1.))
	h.draw_colored_polygon(points, Color(ink, a))
	h.draw_set_transform(Vector2.ZERO)


static func aura(h, k, p, size, tint, phase, power):
	# Embers, drifting ice chips and portal sparks follow the preview as well.
	var radius = size * (.324 if k == 15 else .384)
	for j in 10:
		var t = fposmod(j * .383 + phase, 1.)
		var angle = j * 2.4 + phase * (2.3 if k in TELEPORT else .49)
		var dir = Vector2.from_angle(angle)
		var pos = p + dir * radius * (1. + t * .57)
		if k in [15, 24, 59, 64]:
			pos = p + Vector2(dir.x * .94, .23 - t * 1.66) * radius
		var energy = sin(t * PI) * power
		SPARK.mote(h, pos, tint, 1. + size * .014 * energy, energy * .84)
		if j % 3 == 0:
			star(h, pos, size * .058 * energy + .1, Color.WHITE, energy)
	if k == 22:
		oval(h, p, size * .321, 1.31, tint, power, phase)
	if k in [59, 64]:
		for i in 10:
			var t = fposmod(phase * 2. + i * .31, 1.)
			var tip = p + Vector2(.27 if i % 2 else -.27, .28 - t * .64) * size
			halo(h, tip, .17 * size, tint, power * .82 * sin(PI * t))


static func draw(h, ghost, cell):
	var m = h.m
	if not m.animals:
		return
	if cell >= 0 and ghost and ghost.visible and m.chosen >= 0:
		var k = m.g.players[0].hand[m.chosen]
		if k in COLORS and k not in [100,175]:
			var p = m.cam.unproject_position(ghost.position)
			aura(h, k, p, m.tile.x * .96, Color(COLORS[k]), m.tick * .77, .89)
	for f in m.films:
		if f.kind != "spell":
			continue
		var u = clampf((m.tick - f.at) / f.len, 0., 1.)
		var p = m.cam.unproject_position(f.body.position)
		if f.k == 100:
			stream(h, f, flight(u))
			continue
		if f.k in FLYING:
			SPARK.projectile(h, f, flight(u))
			stream(h, f, flight(u))
		var width = minf(m.tile.x*1.06,m.tile.x*f.body.scale.x/m.spacing.x)
		if width > 4.:
			aura(h, f.k, p, width, f.tint, u, minf(1., width / 48.))


static func oval(h, p, r, ratio, color, power, phase = 0.):
	h.draw_set_transform(p, 0., Vector2(1., ratio))
	h.draw_circle(Vector2.ZERO, r, Color(color, power * .77), false, maxf(1., 4. * power), true)
	for j in 3:
		var a = j * TAU / 3. + phase * 4.
		h.draw_arc(Vector2.ZERO, r + 4., a, a + 1.35, 18, Color(color.lightened(.63), power), 2., true)
	h.draw_set_transform(Vector2.ZERO)


static func explode(h, p, r, t, rock):
	var a = 1. - t
	var rush = 1. - pow(a, 5.)
	# White ignition, a scalloped front of hot gas, then carbon and sparks.
	if rock:
		for s in [-1, 1]:
			for j in 4:
				var pos = p + Vector2(s * (.071 + .145 * j), .18) * r * rush
				var rise = Vector2(.15 * s, -.84 + .154 * j) * r * rush * a
				var w = Vector2(.112, .026 * s) * r * rush
				if w.x > .5 and absf(rise.y) > .35:
					h.draw_colored_polygon(PackedVector2Array([pos - w, pos + rise, pos + w]), Color("744037", a))
					h.draw_line(pos - w, pos + rise, Color("ffa942", a), 3., true)
	for i in 10:
		var v = Vector2.from_angle(i * 2.4)
		var center = p + v * r * rush * (.23 + .068 * (i % 4)) - Vector2(0, t * r * .41)
		var radius = r * (.18 + .047 * (i % 3)) * rush
		h.draw_circle(center, radius, Color("472538", .64 * a), true, -1., true)
		h.draw_circle(center, radius * a * 1.13, Color("915338" if rock else "ef3611", a), true, -1., true)
		halo(h, center, radius * 2.3, Color("ffba65" if rock else "ff750c"), a)
		h.draw_circle(center, radius * a * .77, Color("ffd281" if rock else "ffb317", a), true, -1., true)
	halo(h, p, r * (.84 + t), Color("ff5f13"), a)
	star(h, p, r * .87 * rush, Color("ffdf50"), a * a)
	SPARK.mote(h, p, Color("ffe44d"), r * (.175 if rock else .247) * a, a * a)
	oval(h, p, r * rush, .69, Color("ffb829"), a)
	for i in 28:
		var d = Vector2.from_angle(i * 2.4)
		var q = p + d * rush * r * (.47 + .137 * (i % 6)) + Vector2.DOWN * r * t * t * .67
		if i % 4 == 0 or rock and i % 2 == 0:
			var w = r * a * (.044 if not rock else .082)
			h.draw_set_transform(q, i + 6. * t, Vector2.ONE)
			h.draw_rect(Rect2(-w, -w, w * 2., w * 1.6), Color("422136", a))
			h.draw_line(Vector2(-w, -w), Vector2(w, -w), Color("ff9909", a), 2.)
			h.draw_set_transform(Vector2.ZERO)
		else:
			h.draw_line(q - d * r * .267 * a, q, Color("ffef72", a), 3. * a, true)
			SPARK.mote(h, q, Color("ff9315"), 3.4 * a, a)


static func splinters(h, p, r, t, mirror):
	var a = 1. - t
	var surge = 1. - pow(a, 3.4)
	halo(h, p, r, Color("3bbfff"), a * .95)
	oval(h, p, r * surge * .78, .6, Color("76efff"), a)
	for j in 19:
		var v = Vector2.from_angle(j * 2.4)
		var d = v.rotated(t * (1.25 if mirror else .17))
		var tip = p + v * surge * r * (.57 + .148 * (j % 5)) + Vector2.DOWN * r * .48 * t * t
		var base = tip - d * r * surge * (.24 + .087 * (j % 3)) * a
		var cross = d.orthogonal() * r * (.12 if mirror else .056) * a * surge
		if cross.length_squared() < .16:
			continue
		var left = PackedVector2Array([base, base - cross, tip])
		var right = PackedVector2Array([base, base + cross, tip])
		h.draw_colored_polygon(left, Color("10b3bc" if mirror else "2672ed", a))
		h.draw_colored_polygon(right, Color("9cfff4" if mirror else "91f8ff", a))
		h.draw_line(tip, base + cross, Color("ffd564" if mirror else "ffffff", a), 2., true)
		if j % 3 == 1:
			star(h, tip, r * .078 * a, Color.WHITE, a)


static func pulse(h, fx, t):
	var k = fx.k
	var m = h.m
	var foot = m.board_c[fx.z]
	var p = m.cam.unproject_position(m.point(fx.z) + Vector3.UP * .58)
	var r = m.tile.x * (.82 if m.deployment.pulses.size()>2 else 1.)
	var c = fx.color
	var a = 1. - t
	var rise = 1. - pow(a, 3.)
	match k:
		15, 24, 101:
			explode(h, p, r * (1.07 if k == 15 else .87), t, k == 24)
		16, 75, 154, 182:
			splinters(h, p, r * (.68 if k==182 else .89), t, k!=16)
		100, 103:
			# The sling sheds small stone chips. An avalanche has the same
			# gravity but throws much larger, snow-capped rocks.
			var radius = r * (.44 if k==100 else 1.15)
			for i in (9 if k==100 else 24):
				var v = Vector2.from_angle(i*2.4)
				var pos = p + v*Vector2(1.,.52)*radius*rise*(.42+(i%4)*.15)
				pos.y += radius * (.52*t - (.27+.114*(i%3))*sin(t*PI))
				var half = radius * (.045 + .011*(i%4)) * a
				# A fading chip can round to a line in canvas coordinates.
				if half < .48:
					continue
				var x = Vector2.from_angle(t*6. + i)*half
				var y = x.orthogonal()*.72
				h.draw_colored_polygon(PackedVector2Array([pos+x,pos+y,pos-x,pos-y]),Color("625151",a))
				h.draw_line(pos-x,pos-y,Color(c,a),maxf(1.,half*.51),true)
		175:
			for s in [-1,1]:
				var anchor = foot + Vector2.RIGHT * r*.32*s
				h.draw_line(anchor,foot+Vector2.UP*.19*r*sin(t*PI),Color(c,a),2.,true)
				star(h,anchor,.059*r*a,Color.WHITE,a)
		13, 14:
			oval(h, foot, r * (.2 + .22 * rise), .63, c, a)
			for i in 10:
				var v = Vector2.from_angle(i * TAU / 10.)
				var tip = foot + v * Vector2(1., .63) * .36 * r
				h.draw_line(tip, tip + Vector2.UP * r * .21 * a, Color(c, a), 2.8, true)
				if k == 14:
					star(h, tip - Vector2(0, t * r * .47), r * .054 * a, c, a)
		21, 43, 41, 172, 186, 198, 208:
			oval(h, foot, r * .46 * rise, .6, c, a)
			halo(h, p, r * .83, c, .62 * a)
			if k == 41:
				h.draw_arc(foot, r * .67 * rise, PI, TAU, 48, Color("ffdf95", a), 4., true)
				star(h, p, r * .36 * a, Color("fff291"), a)
			for i in 9:
				var u = fposmod(t + i * .31, 1.)
				var at = foot + Vector2(cos(i * 2.4 + t * 2.) * .42, -.91 * u) * r
				if k in [43,186,208]:
					h.draw_line(at, at - Vector2(0, r * 1.16), Color(c, a * .42), 5., true)
				if k in [21,172,198]:
					h.draw_line(at - Vector2.UP * 6., at + Vector2.UP * 6., Color(c, a), 4., true)
					h.draw_line(at - Vector2.RIGHT * 6., at + Vector2.RIGHT * 6., Color(c, a), 4., true)
				else:
					star(h, at, .086 * r * a, Color.WHITE, a)
		22, 71, 23, 144, 170, 202:
			for i in 3:
				var u = clampf((t - .101 * i) * 1.35, 0., 1.)
				if u <= 0. or u >= 1.:
					continue
				var radius = r * (.21 + .59 * u)
				if k in [23,144,170]:
					for s in [-1, 1]:
						var angle = 0 if s > 0 else PI
						h.draw_arc(p, radius, angle - .76, angle + .76, 18, Color(c, 1. - u), 5. - 4. * u, true)
				else:
					oval(h, p if k == 22 else foot, radius, 1.14 if k == 22 else .31, c, 1. - u, u)
		48, 52:
			if k == 52:
				for i in 3:
					var last = p + Vector2(i - 1, -1.13) * r
					for j in 7:
						var q = last.lerp(p, 1. / (7. - j))
						if j < 6:
							q.x += sin(j * 2.98 + i + floor(t * 9.)) * r * .102
						h.draw_line(last, q, Color(c, a), 6. * a, true)
						h.draw_line(last, q, Color(Color.WHITE, a), 2. * a, true)
						last = q
			else:
				oval(h, foot, .48 * r, .65, Color("86caff"), a)
			star(h, p, r * .57 * a, c, a)
			for i in 13:
				var v = Vector2.from_angle(i * 2.4)
				var end = p + v * rise * r * (.26 + .118 * (i % 5))
				h.draw_line(end, end - v * r * .19 * a, Color(c, a), 2.6, true)
		53, 57, 191:
			for i in 4:
				var v = Vector2.from_angle(i * PI * .5)
				var radius = r * (.27 + .49 * (a * a if k == 53 else rise))
				h.draw_line(p + v * radius * .5, p + v * radius * 1.1, Color(c, a), 3.7, true)
				h.draw_arc(p, radius * .81, v.angle() + .14, v.angle() + 1.43, 18, Color(c, a), 2.4, true)
			if k == 57:
				star(h, p, r * .48 * a, Color.WHITE, a)
		59, 64, 131, 176, 196:
			halo(h, p, r, c, .64 * a)
			for i in 18:
				var u = fposmod(t + .31 * i, 1.)
				var pos = foot + Vector2(.37 * cos(i + u * 2.), -.83 * u) * r
				var tip = pos + Vector2(.071 * sin(u * TAU + i), -.39) * r * a
				var w = Vector2.RIGHT * .098 * r * a
				if w.x > .27:
					h.draw_colored_polygon(PackedVector2Array([pos - w, pos + w, tip]), Color(c, a * .74))
				SPARK.mote(h, pos, c, .044 * r, a)
			if k == 64:
				oval(h, p, r * .31, 1., c, a, t)
				star(h, p, r * .4 * a, c, a)
		156:
			for s in [-1,1]:
				var d=Vector2(1.,s*.8)*r
				var at=p+d*(rise-.61)
				h.draw_line(at,at+d*.28,Color(c,a),7.*a,true)
				h.draw_line(at,at+d*.28,Color(Color.WHITE,a),2.*a,true)
			star(h,p,r*.29*sin(PI*t),c,a)
		65, 70:
			oval(h, foot, r * .68 * rise, .58, c, a)
			var axis = Vector2.UP if k == 65 else Vector2.RIGHT * (1 if fx.side == 0 else -1)
			for i in 3:
				var peak = p + axis * (rise - .22 * i) * r * .61
				for s in [-1, 1]:
					var edge = peak - (axis + axis.orthogonal() * s) * r * .18
					h.draw_line(peak, edge, Color(c, a), 9. * a, true)
					h.draw_line(peak, edge, Color("ffe277", a), 3. * a, true)
		77:
			for z in fx.cells:
				var origin = m.board_c[z]
				var height = sin(PI * t) * r
				oval(h, origin, .41 * r * rise, .59, c, a)
				for j in range(-2, 3):
					var at = origin + Vector2.RIGHT * j * r * .131
					var tip = at + Vector2(.09, -.65 + abs(j) * .151) * height
					if height > 1.:
						h.draw_colored_polygon(PackedVector2Array([at - Vector2(.087 * r, 0), at, tip]), Color("168cea", a))
						h.draw_colored_polygon(PackedVector2Array([at, at + Vector2(.077 * r, 0), tip]), Color(c, a))
						h.draw_line(at, tip, Color(Color.WHITE, a), 2., true)
		79, 85, 88, 119, 189, 204, 207:
			for i in 5:
				if k in [79,204,189]:
					var center = foot - Vector2.DOWN * (i * .145 + .21 * t) * r
					oval(h, center, (.16 + .106 * i) * r * rise, .31, c, a, t * 2.)
				else:
					var last = foot + Vector2(.17 * (i - 2), 0) * r
					for j in 13:
						var u = j / 12.
						var pos = last + Vector2(.057 * sin(i + 7. * t + u * 8.), -.089) * r * rise
						h.draw_line(last, pos, Color(c, a * (1. - u)), 7. * (1. - u) + 1., true)
						last = pos
					SPARK.mote(h, last, c, 5., a)
			if k in [88,207]:
				h.draw_line(p - Vector2.UP * .28 * r, p + Vector2.UP * 1.42 * r, Color(c, a), 11. * a, true)
				star(h, p, .52 * r * a, Color("ffe6ff"), a)


static func scatter(m, mesh, k, z, rate):
	var pieces = []
	for j in mesh.multimesh.instance_count:
		var angle = 2.39996 * j
		var axis = Vector3(cos(angle), .29 + .21 * (j % 5), sin(angle)).normalized()
		var speed = 1.84 + .41 * (j % 4)
		var rest = mesh.multimesh.get_instance_transform(j)
		pieces.append([axis * speed, Basis(Quaternion(Vector3.UP, axis)) * rest.basis])
	m.world.add_child(mesh)
	mesh.position = m.point(z) + Vector3.UP * .52
	m.enqueue("fragments", mesh, 0., .76 * rate, {"pieces": pieces, "k": k})


static func shatter(f, u):
	var mm = f.body.multimesh
	for i in f.pieces.size():
		var part = f.pieces[i]
		var p = part[0] * u * (.56 - .15 * u) - Vector3.UP * 1.52 * u * u
		var size = maxf(.001, 1. - smoothstep(.33, 1., u)) if p.y > -.47 else .001
		var spin = (.73 if f.k == 16 else 5.) * u * (-1 if i % 2 else 1)
		var basis = part[1].rotated(Vector3.BACK, spin).scaled(Vector3.ONE * size)
		mm.set_instance_transform(i, Transform3D(basis, p))
	if u >= 1.:
		f.body.queue_free()


# Wide afterglow and secondary streamers follow the same arc as the flying
# model. Offset them perpendicular to the screen-space tangent, not the grid.
static func stream(h, f, progress):
	var previous
	var width = h.m.tile.x * (.21 if f.k in [15, 24] else (.045 if f.k==100 else .14))
	for j in 18:
		var t = progress - j * .026
		if t <= 0. or (f.k == 100 and j > 6):
			break
		var world = f.start.lerp(f.end, t) + Vector3.UP * 4. * f.arc * t * (1. - t)
		var p = h.m.cam.unproject_position(world)
		var a = 1. - j / 18.
		if j:
			var perp = p.direction_to(previous).orthogonal()
			h.draw_line(previous, p, Color(f.tint, a * .39), width * a, true)
			for side in [-1, 1]:
				var offset = perp * side * width * (.41 + .21 * cos(j * .68 + progress * 13.))
				if f.k in [16, 57, 85]:
					h.draw_line(previous + offset, p + offset, Color(f.tint.lightened(.36), a * .9), 2.5 * a, true)
				elif f.k == 24:
					halo(h, p + offset, width * a, Color("ff5d00"), a * .69)
				elif f.k == 79:
					h.draw_arc(p + offset, width * a, 1., 3.6, 10, Color(f.tint, a), 1.7, true)
			if j % 3 == 1 and f.k != 100:
				star(h, p + perp * sin(j * 3.52) * width * .89, width * .28 * a, Color.WHITE, a)
		previous = p
