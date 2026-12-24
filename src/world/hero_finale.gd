extends RefCounted

# Personal last gestures. The only state that survives the impact is visual.
const Fox = preload("res://src/world/fox_form.gd")
const TINT = ["ffcf68", "ff9735", "b2f862", "ff4026", "ffc063", "6ff4e4", "73dcff", "d586ff"]
const CONTACT = [.61, .38, .24, .23, .49, .29, .56, .16]
const DISSOLVE = [.8, .68, .3, .23, .74, .16, .56, .12]
const GONE = [1., .93, .89, .87, .97, .34, .76, .85]


static func prepare(f, figure):
	# The live army shares materials. Copy each distinct finish only once.
	var private_paint = {}
	for part in figure.find_children("*", "MeshInstance3D", true, false):
		var original = part.material_override
		if original is ShaderMaterial:
			if not private_paint.has(original):
				private_paint[original] = original.duplicate()
			part.material_override = private_paint[original]
	f.paint = private_paint.values()
	# Independent visual randomness, chosen once per film. Never consume
	# the battle's deck RNG or reroll when scrubbing a pose.
	if not f.has("variant"):
		f.variant = RandomNumberGenerator.new().randi_range(0, 2)
	if f.race == 5:
		f.fox = Fox.new()
		f.body.add_child(f.fox)


static func sample(m, f, u):
	var body = f.body
	var pivot = body.get_child(0)
	var figure = pivot.get_child(0).get_meta("sculpt")
	var race = f.race
	var side = 1. if f.side == 0 else -1.
	if not f.has("paint"):
		prepare(f, figure)
	var shock = sin(PI * smoothstep(.0, .32, u))
	var buckle = smoothstep(.13, .48, u)
	var drop = smoothstep(.37, .7, u)
	var fade = smoothstep(DISSOLVE[race], GONE[race], u)
	var light = Color(TINT[race])
	var variation = float(f.variant - 1)
	var stagger = sin(PI * smoothstep(.09, .59, u))
	figure.defeat_pose(shock, buckle, drop, variation * stagger)
	pivot.position = Vector3.ZERO
	pivot.rotation = Vector3(-.205, 0., side * .18 * shock)
	match race:
		0:
			knight(figure, pivot, side, u, f.variant, shock)
		1: # The smith drops to his knees and bows over his hands.
			var kneel = smoothstep(.16, .41, u)
			pivot.position.y = -.24 * kneel + .045 * sin(PI * drop)
			pivot.rotation.z -= side * (.26 * kneel + .46 * drop)
			pivot.rotation.x -= .34 * drop
		2: # The wind lifts the ranger into a swirl of leaves.
			pivot.position.y = -.09 * shock + .67 * fade
			pivot.rotation.y = side * (1.39 * fade + .22 * buckle)
			pivot.rotation.z -= .14 * side * buckle
		3: # A column of flame pulls the demon into the ground.
			pivot.position.y = .12 * shock - .65 * fade
			pivot.rotation.y = -side * 2.3 * fade
			pivot.rotation.x += .35 * buckle
		4: # The warlord slams both fists down, then slumps forward.
			var slam = smoothstep(.31, .51, u)
			pivot.rotation.z += side * (.32 * shock - 1.14 * slam)
			pivot.position = Vector3(.0, -.14 * slam + .15 * drop, 0.)
			pivot.position.x = -side * .34 * slam
		5: # A small fox emerges and bolts out of the shot.
			pivot.scale = Vector3.ONE * m.board_scale() * (1. - .89 * fade)
			f.fox.escape(u, side)
		6: # Frost locks the dragon in place before the ice shatters.
			pivot.rotation.z = side * (.19 * buckle + .019 * sin(103. * u) * drop)
			pivot.rotation.x -= .18 * buckle
		7: # The empty robe unwinds into ascending violet wisps.
			pivot.position.y = .43 * fade
			pivot.rotation.y = side * .87 * fade
			pivot.scale = Vector3(1. - .54 * fade, 1. + .52 * fade, 1. - .54 * fade) * m.board_scale()
	if race != 0 and race != 5:
		pivot.rotation.y += .29 * variation * buckle
		pivot.rotation.x += .16 * variation * stagger
		pivot.position.z += .09 * variation * drop
	pivot.visible = fade < 1.
	var shadow = body.get_child(1)
	shadow.scale = Vector3.ONE * (1. - .99 * fade)
	for mat in f.paint:
		mat.set_shader_parameter("farewell", Vector4(light.r, light.g, light.b, fade))
		if race == 6:
			mat.set_shader_parameter("crystallize", smoothstep(.1, .45, u))
	if u >= CONTACT[race] and not f.landed:
		f.landed = true
		m.sound.fx("end" + str(race))
		m.burst(body.position + Vector3.UP * .23, TINT[race], 24)
	if u >= 1.:
		m.retired.erase(body)
		body.queue_free()


static func knight(figure, pivot, side, u, variant, shock):
	var kneel = smoothstep(.13, .365, u)
	var drop = pow(smoothstep(.395 if variant == 0 else .29, .64, u), 1.5)
	var bounce = sin(PI * smoothstep(.64, .765, u))
	var brace = smoothstep(.3, .57, u) * (1. - smoothstep(.64, .82, u))
	var floor_y = .235 * pivot.scale.y
	pivot.rotation.y = side * (.29 + .2 * variant) * kneel
	match variant:
		0: # One knee, hands forward to catch the fall, chest settles last.
			pivot.rotation.z += side * (-.24 * kneel - 1.28 * drop + .084 * bounce)
			pivot.position.x = side * (.08 * kneel - .43 * drop)
			pivot.position.y = -.217 * kneel * (1. - drop) + floor_y * drop
		1: # Recoil opens the arms, hips give way, heels kick up on impact.
			pivot.rotation.z += side * (.21 * kneel + 1.28 * drop - .09 * bounce)
			pivot.position.x = side * (-.19 * kneel + .42 * drop)
			pivot.position.y = -.095 * kneel * (1. - drop) + floor_y * drop
		2: # Stumble sideways, land on the shoulder and roll onto the back.
			pivot.rotation.x += -.28 * kneel - .87 * drop + .1 * bounce
			pivot.rotation.z += side * (.28 * kneel + .61 * drop)
			pivot.position.z = -.15 * kneel + .45 * drop
			pivot.position.y = -.132 * kneel * (1. - drop) + floor_y * drop
	pivot.position.y += bounce * .033
	figure.knight_fall(variant, kneel, brace, drop, shock, bounce)


static func particles(h, race, u, center):
	var t = clampf((u - CONTACT[race]) / (1.12 - CONTACT[race]), 0., 1.)
	if t <= 0. or t >= 1.:
		return
	var glow = Color(TINT[race])
	var alpha = sin(PI * pow(t, .61))
	if race in [1, 4, 5]:
		var foot = center + Vector2.DOWN * 71.
		h.draw_set_transform(foot, 0., Vector2(1., .52))
		h.draw_arc(Vector2.ZERO, 25. + 173. * sqrt(t), 0., TAU, 64, Color(glow, 1. - t), 6. * (1. - t), true)
		h.draw_set_transform(Vector2.ZERO)
	for j in 46:
		var phase = j * 2.39996
		var dir = Vector2.from_angle(phase)
		var p = center + dir * (36. + 14. * (j % 7)) * t
		var radius = 3. + j % 5
		var tint = glow.lerp(h.CREAM, .17 * (j % 5))
		match race:
			0:
				p += Vector2(22 * dir.x, 46. - t * (47 + j % 6 * 14))
			1, 4:
				p += Vector2(dir.x * 126 * t, 65 - sin(t * PI) * (68. + j % 5 * 18))
			2:
				p = center + Vector2(139. * sin(phase + t * 5.7), 83 + 53 * dir.y - 269 * t)
				radius += 3.
			3:
				p = center + Vector2(dir.x * (88 - 53 * t), 99 - t * (190 + j % 9 * 24))
				radius += 6.
			5:
				p += dir * 54.
			6:
				p = center + dir * (44. + (112. + j % 6 * 19.) * t) + Vector2.DOWN * 128 * t * t
				radius += 7.
			7:
				p += Vector2(48 * sin(phase + 6.2 * t), 50 - t * (109 + j % 7 * 29))
				h.draw_line(p, p + Vector2(8 * cos(phase + 6.2 * t), 39), Color(tint, .45 * alpha), 2., true)
		var rect = Rect2(p - Vector2.ONE * radius * 3., Vector2.ONE * radius * 6.)
		h.draw_texture_rect(h.shadow_map, rect, false, Color(glow, alpha * .74))
		if race in [2, 3, 6]:
			var ray = (Vector2.UP if race == 3 else dir.rotated(4. * t)) * radius
			var v = ray.orthogonal() * .44
			h.draw_colored_polygon(PackedVector2Array([p + ray * 1.55, p + v, p - ray, p - v]), Color(tint, alpha))
		else:
			h.jewel(p, radius, Color(tint, alpha))
