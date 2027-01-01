extends RefCounted

# Explicit visual weapons for troops. They have no player equipment slot.
const ARMAMENT = {
	4: 0,
	5: 1,
	30: 3,
	31: 0,
	42: 0,
	46: 33,
	47: 34,
	55: 1,
	58: 35,
	60: 0,
	66: -1,
	67: 2,
	73: 0,
	76: 38,
	78: -1,
	84: -1,
	87: -1
}
# Contact (or release), then recovery, in seconds. Gameplay still resolves once.
const BEATS = {
	"throw": Vector2(.48, .53),
	"falcon": Vector2(.41, .52),
	"gun": Vector2(.37, .32),
	"ram": Vector2(.4, .38),
	"sword": Vector2(.394, .365),
	"axe": Vector2(.478, .354),
	"hammer": Vector2(.79, .51),
	"bow": Vector2(.46, .327),
	"crossbow": Vector2(.348, .415),
	"twin": Vector2(.341, .342),
	"lance": Vector2(.44, .396),
	"scythe": Vector2(.546, .493),
	"cast": Vector2(.303, .273),
	"bash": Vector2(.224, .24),
	"siege": Vector2(.31, .248),
	"tower": Vector2(.191, .24),
	"dive": Vector2(.28, .273)
}


# Card identity outranks the donor skeleton. A longer reach alone never adds an arrow.
const STYLES = {
	169:"bash",174:"cast",177:"dive",178:"gun",179:"ram",183:"cast",184:"sword",
	185:"bash",187:"lance",188:"hammer",192:"throw",193:"dive",194:"sword",
	195:"sword",197:"axe",199:"axe",201:"twin",203:"lance",205:"cast",206:"hammer",
	90:"dive", 91:"ram", 93:"throw", 96:"dive", 97:"dive", 102:"tower",
	107:"gun", 109:"ram", 111:"ram", 112:"hammer", 123:"dive", 125:"lance",
	129:"axe", 130:"ram", 133:"lance", 138:"lance", 139:"cast",
	145:"falcon", 146:"falcon", 148:"bow", 149:"dive", 150:"throw",
	151:"dive", 152:"dive", 161:"cast", 163:"lance", 165:"dive"
}


static func style_for(card, rig, w):
	return STYLES.get(card,family(rig,w))


static func missile(card, style, reach):
	if card in [174,183]:return 3
	if card==178:return 2
	if card==192:return 6
	if card == 10: return 4
	if card == 102: return 3
	if card in [49,106,108,107]: return 2
	if card == 93: return 6
	if card == 150: return 7
	if style == "falcon": return 5
	if style == "siege": return 2
	if style == "bow": return 0
	if style == "crossbow": return 3
	if reach > 1 and (style == "cast" or card in [28,80,112]): return 1
	return -1


static func family(k, w):
	match k:
		32:
			return "siege"
		4, 50, 66, 78, 12:
			if w < 0:
				return "bash"
		6, 31:
			return "lance"
		8, 82, 87:
			return "cast"
		84:
			return "hammer"
		7, 61:
			return "dive"
	match w:
		1, 35:
			return "bow"
		20:
			return "crossbow"
		3, 37:
			return "axe"
		19, 34:
			return "hammer"
		2, 38:
			return "twin"
		17, 39:
			return "lance"
		18, 36:
			return "scythe"
		40:
			return "cast"
		0, 33:
			return "sword"
	return "tower"


# Times follow the live pose. A ranged weapon releases its shaft at
# flight start. A melee swing cuts air on the accelerating downstroke.
static func weapon_beats(f):
	var lift = .16 if f.style == "bow" else .08
	var sweep = {"axe": .56, "hammer": .64, "lance": .62, "scythe": .53, "twin": .49}.get(f.style, .57)
	return [["wind", lift * f.release], ["release", f.release if f.ranged else sweep * f.release]]


# Shared by the combat clock and the generated catalogue. Dedicated styles
# have their own timing even when their parent rig carries another weapon.
static func strike_beats(card, style, w):
	var beats = timing(style, -1 if card in STYLES else w)
	if card==10: beats.x = .34
	return beats


static func troop_release(moment, ranged):
	return moment * (1. if ranged else .58)


static func timing(style, w):
	# Small differences within a family give each weapon its own windup and recovery.
	match w:
		3: return Vector2(.463, .335)
		33: return Vector2(.435, .378)
		34: return Vector2(.76, .50)
		35: return Vector2(.482, .334)
		36: return Vector2(.498, .451)
		38: return Vector2(.317, .336)
		39: return Vector2(.504, .442)
	return BEATS[style]


static func pose_group(mesh, joint, rot, shift):
	var center = joint[0]
	var xf = Transform3D(rot, center + shift - rot * center)
	for piece in joint[1]:
		mesh.multimesh.set_instance_transform(piece[0], xf * piece[1])
	return xf


static func line_between(mesh, index, a, b, width):
	var along = (b - a).normalized()
	var right = along.cross(Vector3.FORWARD).normalized()
	if right.length_squared() < .001:
		right = Vector3.RIGHT
	var basis = Basis(right * width, b - a, right.cross(along) * width)
	mesh.multimesh.set_instance_transform(index, Transform3D(basis, (b + a) * .5))


static func reach_hand(mesh, joint, palm):
	var elbow = joint[0]
	var link = joint[1]
	line_between(mesh, link[0][0], elbow, palm, .117)
	line_between(mesh, link[1][0], elbow.lerp(palm, .53), elbow.lerp(palm, .76), .146)


static func bowstring(mesh, rig, xf, style, draw, after):
	var crossbow = style == "crossbow"
	var knot = rig.string[0]
	var snap = sin(maxf(after, 0.) * PI * 5.) * exp(-after * 6.)
	var offset = .217 * sin(PI * pow(maxf(0., after), .44)) if crossbow else -.249 * draw + .112 * snap
	var nock = knot + Vector3.RIGHT * offset
	for i in 2:
		var limb = rig.string[1][i]
		var out = float(i * 2 - 1)
		var tip = limb[1].origin + Vector3.UP * (out * .199)
		if crossbow:
			tip = knot + Vector3(.206, 0, .38 * out)
		line_between(mesh, limb[0], xf * tip, xf * nock, .021)
	var hand = rig.string[1][2]
	var release = sin(PI * maxf(after, 0.))
	var grab = nock if crossbow else knot - Vector3.RIGHT * (.249 * draw + .16 * release)
	mesh.multimesh.set_instance_transform(hand[0], xf * Transform3D(hand[1].basis, grab))
	if rig.has("draw_hand"):
		pose_group(mesh, rig.draw_hand, xf.basis, xf * grab - knot)
		reach_hand(mesh, rig.off_arm, xf * grab)
	# The loaded shaft disappears on release. A new one slides in during recovery.
	var visible = smoothstep(.64, .94, after) if after >= 0. else 1.
	for part in rig.ammo[1]:
		var local = part[1]
		local.origin += Vector3(offset, (1. - visible) * .126, 0)
		local.basis = local.basis.scaled(Vector3.ONE * maxf(.001, visible))
		mesh.multimesh.set_instance_transform(part[0], xf * local)
	return mesh.to_global(xf * rig.ammo[0])


# Trace actual blade tips independent of render FPS. Sample only the transforms,
# leaving the rest pose and MultiMesh buffers unchanged.
static func blade_path(model, f):
	if f.style not in ["sword", "axe", "hammer", "twin", "scythe", "lance"]:
		return
	var pivot = f.body.get_child(0)
	var mesh = pivot.get_child(0)
	if not mesh.get_meta("parts").has("grip"):
		if not mesh.has_meta("sculpt"): return
		var figure=mesh.get_meta("sculpt")
		if figure.race<0 and figure.rig_id!=6: return
	var rest = pivot.transform
	var positions = PackedVector3Array()
	for j in 10:
		positions.append(animate(model, f, lerpf(.55, 1., j / 9.) * f.release, true))
	pivot.transform = rest
	f.path_points = positions


# Store a heading at command time so a teleport cannot flip the gesture
# halfway through. A self-cast stays in guard orientation.
static func order_angle(body, direction):
	if direction.is_zero_approx():
		return 0.
	var forward = body.get_child(0).get_child(0).global_basis.x
	return wrapf(atan2(-direction.z, direction.x) - atan2(-forward.z, forward.x), -PI, PI)


static func signal_order(body, angle, spell, self_target, u, skill = -1, release = .42):
	var mesh = body.get_child(0).get_child(0)
	var turn = smoothstep(0., .38, u)
	body.rotation.y = angle * turn
	if u >= 1.:
		body.get_child(0).rotation.y += angle
		body.rotation.y = 0.
	if mesh.has_meta("sculpt"):
		var lead = sin(TAU * u) * clampf(angle, -.29, .29) * mesh.get_meta("side_sign")
		mesh.get_meta("sculpt").cast(u, spell, self_target, lead, skill, release)


static func animate(model, f, elapsed, tip_only = false):
	var pivot = f.body.get_child(0)
	var mesh = pivot.get_child(0)
	var rig = mesh.get_meta("parts")
	var style = f.style
	var side = mesh.get_meta("side_sign")
	var aim = clampf(elapsed / f.release, 0., 1.)
	var after = clampf((elapsed - f.release) / (f.len - f.release), 0., 1.)
	var face = smoothstep(.0, .62, aim) * (1. - smoothstep(.23, 1., after))
	var wind = smoothstep(.0, .61, aim) * (1. - smoothstep(.61, 1., aim))
	var cut = smoothstep(.6, 1., aim) * (1. - smoothstep(.11, 1., after))
	var settle = sin(PI * after)
	# Carry through contact before returning to guard. Avoid a second swing
	# on recovery by keeping the shoulders and blade on the same side.
	var follow = smoothstep(0., .32, after) * (1. - smoothstep(.32, 1., after))
	if style in ["sword", "twin", "lance", "scythe"]:
		var drive = pow(smoothstep(.54, 1., aim), 1.16)
		wind = smoothstep(.0, .48, aim) * (1. - drive)
		cut = drive * (1. - smoothstep(.14, 1., after))
	var recoil = sin(PI * minf(1., after * 2.6))
	var figure = mesh.get_meta("sculpt") if mesh.has_meta("sculpt") else null
	var rest_angle = (.51 if f.k == 32 else .78) if figure != null else .26
	var aim_y = wrapf(atan2(-f.dir.z * side, f.dir.x * side) + side * rest_angle, -PI, PI)
	var start = f.get("heading", 0.)
	var heading = lerp_angle(start, aim_y, smoothstep(0., .53, aim)) if f.has("heading") else aim_y * face
	var angle = 0.
	var twist = 0.
	var reach = 0.
	var lift = 0.
	var draw = 0.
	var wrist = Vector3.ZERO
	var lean = 0.
	var roll = 0.
	var stride = 0.
	match style:
		"throw":
			twist = -.45 * wind + .10 * follow
			reach = -.12 * wind + .18 * cut + .05 * follow
			stride = .52 * cut - .24 * wind
			lift = -.039 * wind + .026 * cut
			lean = .09 * wind - .11 * follow
		"falcon", "gun":
			lift = -.046 * wind + .038 * cut
			twist = .17 * wind
			reach = -.076 * wind + .12 * cut - .10 * recoil
		"ram":
			reach = -.18 * wind + .55 * cut
			lift = .032 * wind
			lean = .074 * wind
		"sword":
			twist = .39 * wind - .12 * cut - .28 * follow
			angle = .86 * wind - 1.05 * cut - .21 * recoil
			roll = -.56 * cut
			wrist = Vector3(-.126 * wind, .128 * wind - .031 * cut, .064 * wind)
			reach = .272 * cut - .093 * wind
			lift = .043 * cut
			stride = .51 * cut - .13 * wind
		"axe", "hammer":
			# Lock the two hands to the shaft throughout the raise, pause and
			# accelerating downswing. Don't blend back through guard mid-arc.
			var mallet = style == "hammer"
			var plunge = pow(smoothstep(.61 if mallet else .51, 1., aim), 1.27)
			wind = smoothstep(.14 if mallet else .01, .52 if mallet else .44, aim) * (1. - plunge)
			cut = plunge * (1. - smoothstep(.14, 1., after))
			angle = (1.36 if mallet else 1.62) * wind - (.94 if mallet else 1.11) * cut - .19 * recoil
			twist = (-.085 if mallet else -.34) * wind - (.03 if mallet else .26) * cut
			wrist = Vector3(-.14 * wind + .04 * cut, .299 * wind - .061 * cut, .062 * wind)
			reach = (.126 if mallet else .205) * cut - .062 * wind
			lift = .023 * wind - .054 * cut + .022 * settle
			stride = .48 * cut - .13 * wind
			lean = .061 * wind - .101 * cut
			if mallet:
				if figure != null and figure.study:
					# The head clears the outside shoulder before the hips drive
					# the flat of the hammer back onto the line to the target.
					twist = .55*wind-(.53 if figure.race==1 else .36)*cut
					if figure.race==1:
						lean += .074*cut
						lift += .032*cut
				var brace = sin(PI * minf(1., aim / .32))
				lift -= .049 * brace + .038 * recoil
				lean -= .046 * brace + .049 * recoil
		"bow":
			draw = smoothstep(.18, .82, aim) * (1. - smoothstep(0., .075, after))
			angle = .104 * face + .114 * recoil
			wrist = Vector3(.103 * draw + .04 * recoil, .146 * face, 0.)
			twist = -.24 * draw
			reach = -.053 * draw + .057 * recoil
			stride = .18 * face
		"crossbow":
			angle = -.052 * face + .169 * recoil - .31 * settle
			wrist = Vector3(.051 * face - .151 * recoil, .104 * face - .044 * settle, 0.)
			reach = .038 * face - .096 * recoil
			twist = .175 * settle
			lean = .131 * recoil
			stride = .12 * face
		"lance":
			angle = (-.51 if f.k == 6 else -1.01) * face
			wrist = Vector3(-.137 * wind + .082 * cut, .035 * face, 0.)
			reach = f.travel * cut - .146 * wind
			lift = .04 * cut
			stride = .47 * cut
			if f.k == 12:
				# Set the rear foot, align the prongs, then push with the hip.
				var plant = smoothstep(.42, .88, aim) * (1. - smoothstep(.26, .94, after))
				var lunge = clampf(f.travel, .09, 1.14)
				reach = lunge * (.28 * plant + .72 * cut) - .10 * wind - .058 * follow
				twist = -.58 * wind - .46 * cut
				lift = -.044 * wind - .039 * cut + .026 * sin(plant * PI)
				stride = .76 * plant - .21 * wind
		"twin":
			angle = .701 * wind - .93 * cut + .31 * settle
			twist = -.38 * wind + .18 * cut + .32 * follow
			wrist = Vector3(.073 * cut, .102 * wind, .12 * cut)
			roll = -.62 * cut
			reach = .311 * cut - .079 * wind + .105 * settle
			stride = .48 * cut
		"scythe":
			# Outside shoulder leads, hips turn through the target, elbows
			# fold as the crescent pulls across the far side.
			twist = .54 * wind - .26 * cut - .56 * follow
			stride = .62 * cut - .17 * wind + .13 * follow
			angle = .52 * wind - 1.44 * cut
			roll = 1.16 * cut
			var lunge = .32
			if f.get("weapon_id", -1) == 116:
				# Step in with the leading foot on a long hook, then retract
				# with the haft. The actual board cell never changes.
				lunge = maxf(lunge, f.travel)
				stride += (lunge - .32) * .35 * cut
			reach = lunge * cut - .087 * wind - .069 * follow
			lift = .046 * wind - .036 * cut - .018 * follow
		"cast":
			angle = .522 * wind - .41 * cut
			wrist.y = .157 * face
			lift = .12 * face
			reach = .112 * cut
		"dive":
			lift = .257 * wind - .12 * cut
			reach = .49 * cut - .116 * wind
			lean = .254 * wind - .34 * cut
		"bash":
			reach = .36 * cut - .157 * wind
			wrist = Vector3(.127 * cut, .04 * cut, 0.)
			angle = .22 * wind - .168 * cut
			stride = .44 * cut
			twist = .24 * cut
	if figure != null and figure.motion_id in [97,165]:
		# A flight pass stays above ground. The guardian stays over the egg.
		var guard = figure.motion_id==165
		lift = (.012 if guard else .12)*wind
		reach = (.13 if guard else .39)*cut-.065*wind
		lean = .11*wind+.065*cut
	elif figure != null and figure.motion_id == 96:
		# Keep the original short dash timing, now with a planted push-off.
		lift = .04 * wind
		lean = .06 * wind - .12 * cut
		twist = -.28 * wind + .32 * cut
		stride = .32 * cut
	elif figure != null and figure.motion_id in [134,146,158]:
		twist *= .32
		lean *= .44
		reach *= .56
	elif figure != null and figure.motion_id == 157:
		twist = -.37 * wind + .48 * cut
		lean = -.18 * cut
		stride = .58 * cut
	if figure != null and style == "bow":
		# Shoulders turn under the head. Keep the shaft on the firing line
		# even during the last frame before the string starts to recoil.
		twist = 0.
		lean = .28 * minf(reach,.39)
	if elapsed >= f.len:
		if figure != null:
			figure.recover()
		pivot.position = Vector3.ZERO
		pivot.rotation.y = heading if f.has("heading") else 0.
		pivot.rotation.z = 0.
		for joint in ["grip", "forearm", "support", "draw_hand", "second", "off_arm", "leg-1", "leg1"]:
			model.turn(mesh, joint, Vector3.UP, 0.)
		return Vector3.ZERO
	pivot.position = f.dir * reach + Vector3.UP * lift
	pivot.rotation.y = heading + side * twist
	pivot.rotation.z = side * (lean - .28 * minf(reach, .39))
	if style == "ram":
		pivot.rotation.z = side * lean
		figure.joints.arm.position.z = 42.*cut - 14.*wind
		return Vector3.ZERO
	if rig.has("support"):
		# Bring the haft forward and outside the cheek while winding up.
		wrist += Vector3(.328, .018, .062) * wind
		angle += (.66 if style == "axe" else .31) * cut - .97 * wind
		roll += .44 * wind
	var rot = Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, angle)
	var shot = Vector3.ZERO
	if figure != null and (figure.race >= 0 or f.k in [6, 7, 50, 61, 82]):
		shot = figure.action(rot, wrist, wind, cut, settle, draw, after if elapsed >= f.release else -1., face, tip_only, f.get("reverse",false))
		if tip_only:
			return shot
	if tip_only:
		var tip = Vector3(.51, .638, .003)
		match style:
			"axe":
				tip = Vector3(.453, .174, .031)
			"hammer":
				tip = Vector3(.42, .291, 0.)
			"twin":
				tip = Vector3(.421, .448, .03)
			"lance":
				tip = Vector3(.46, .267, 0.) if f.k == 6 else Vector3(.439, .69, 0.)
			"scythe":
				tip = Vector3(.518, .05, 0.)
		if rig.grip.size() > 2:
			tip = rig.grip[2]
		return mesh.to_global(rig.grip[0] + wrist + rot * tip)
	if figure == null or not figure.wears_boots() or style == "cast":
		for i in [-1, 1]:
			model.turn(mesh, "leg" + str(i), Vector3.BACK, i * stride)
	elif style == "lance" and f.k == 12 and not figure.study:
		# Stagger the footfalls on a long thrust. Plant the advancing boot
		# early, let the back foot catch up, reverse the sequence on retreat.
		var load_step = smoothstep(.42, .91, aim)
		var retreat = smoothstep(.15, .93, after)
		var opening = load_step * (1. - retreat)
		var frame = pivot.transform * mesh.transform * figure.transform
		var level = Basis(Quaternion(frame.basis.y.normalized(),Vector3.UP)) * frame.basis
		for foot in [-1, 1]:
			var lead = .145 * opening * foot
			var contact = load_step if foot > 0 else smoothstep(.67, 1., aim)
			if after > 0.:
				contact = retreat if foot > 0 else smoothstep(.09, .69, after)
			figure.Character.plant(figure,frame,level,foot,lead,.083*sin(contact*PI))
	else:
		figure.Character.brace(figure,mesh,wind,cut,follow,after if elapsed >= f.release else -1.,style in ["bow","crossbow"],stride)
	if figure != null:
		# The visible sculpt has solved its own limbs. Do not run the donor’s
		# legacy bowstring or off-hand pass over the new sockets.
		return shot
	if not rig.has("grip"):
		return Vector3.ZERO
	var xf = pose_group(mesh, rig.grip, rot, wrist)
	if rig.has("forearm"):
		reach_hand(mesh, rig.forearm, rig.grip[0] + wrist)
	if rig.has("support"):
		reach_hand(mesh, rig.support, xf * rig.support[2])
	if rig.has("second"):
		var backhand = Basis(Vector3.BACK, -.51 * wind + 1.58 * settle)
		var swing = pose_group(mesh, rig.second, backhand, Vector3(.036 * cut, .103 * settle, -.19 * face))
		if rig.has("off_arm"):
			reach_hand(mesh, rig.off_arm, swing * rig.second[0])
	if rig.has("string"):
		var legacy = bowstring(mesh, rig, xf, style, draw, after if elapsed >= f.release else -1.)
		return shot if figure != null else legacy
	return Vector3.ZERO
