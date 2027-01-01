extends RefCounted
## Positions in the figure's +Z forward frame. A hand is the origin of its
## prop, with local Y along the handle. All poses are absolute samples.

const SCOPE_SUPPORT = Vector3(-22,0,16)
const EYEPIECE = Vector3(0,27,-31)
const MOUTHPIECE = Vector3(0,16,-32)
const MAP = 96
const LANTERN = 158
const PAIRED = [94,125,155,157]
const SPECIAL = [94,MAP,125,134,137,140,146,153,155,157,LANTERN,160,163]


static func pose(x,y,z,pitch=0.,yaw=0.,roll=0.):
	return Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)),Vector3(x,y,z))


static func guard(f):
	match f.motion_id:
		94:
			f.rest = pose(93,120,58,-.21)
			f.free = pose(-84,159,71,.12)
		MAP:
			f.rest = pose(34,112,76,-.34,-.16,.05)
		125:
			f.rest = pose(108,97,50,-.48,-.33)
			f.free = pose(-108,98,50,-.48,.33)
		134:
			f.rest = pose(86,113,60,-.25,.19,-.24)
		137:
			f.rest = pose(78,101,64,.34,-.16,-.53)
			f.free = pose(-48,115,75,0.,-.21)
		140:
			f.rest = pose(92,103,42,1.92,.12,-.33)
			f.free = pose(-45,133,76,-.08,-.12)
		146:
			f.rest = pose(16,109,66,.34,-.65,.02)
		153:
			f.rest = pose(67,109,63,-.25,.2,-.18)
		155:
			f.rest = pose(74,98,57,.97,.42,-.28)
			f.free = pose(-68,133,74,.45,-.36,.42)
		157:
			f.rest = pose(79,109,58,.28,.19)
			f.free = pose(-75,87,56,.51,-.38)
		LANTERN:
			f.rest = pose(80,151,76,-.1,.12)
		160:
			f.rest = pose(53,107,57,.22,-.33,1.08)
		163:
			f.rest = pose(38,91,39,1.42,-1.16,.16)


static func support(k, a):
	if k == 146:
		return a.translated_local(SCOPE_SUPPORT)
	return a.translated_local(Vector3.UP * (108. if k==89 else 83.))


static func walk(f, swing, follow, weight):
	var sway = Vector3(3.*swing,3.*weight+4.*absf(swing),6.*swing)
	if f.motion_id in PAIRED:
		sway.z *= 2.
	var a = f.rest.translated(sway)
	var b = f.free.translated(Vector3(-sway.x,sway.y,-sway.z))
	a.basis = Basis(Vector3.RIGHT,.14*follow) * a.basis
	b.basis = Basis(Vector3.RIGHT,-.17*follow) * b.basis
	if f.motion_id == LANTERN:
		# A suspended load stays clear of the hip as the opposite leg advances.
		a.origin += Vector3(9,3,8)*weight
	return [a,b]


static func suspend_lamp(f, a, lag):
	var rot = Basis.from_euler(Vector3(.29*lag,0.,.11*lag))
	f.joints.lamp.transform = Transform3D(rot,a.origin)


static func attack(f, wind, cut, follow, face, sample, reverse):
	var a = f.rest
	var b = f.free
	var weight = clampf(wind+cut,0.,1.)
	var arc = cut/maxf(.001,weight)
	var shift = Vector3(5.*wind-6.*cut, -7.*wind+2.*cut, 9.*cut)
	var pitch = -.09*wind+.09*cut
	var yaw = .16*wind-.11*cut
	var lift = face
	match f.motion_id:
		94:
			a = a.interpolate_with(pose(115,189,17,-.45).interpolate_with(pose(46,137,104,.51),arc),weight)
			b = b.interpolate_with(pose(-103,115,50).interpolate_with(pose(-44,166,103,.33),arc),weight)
		MAP:
			# Tuck the map in before the courier sidesteps past the target.
			a = a.interpolate_with(pose(41,128,62,-.05,-.43),face)
			b = f.swing_hand(-1,.76*cut-.24*wind,.48*wind,38.*cut)
		125:
			a = a.interpolate_with(pose(113,208,26).interpolate_with(pose(58,97,100,1.06),arc),weight)
			b = b.interpolate_with(pose(-113,208,26).interpolate_with(pose(-58,97,100,1.06),arc),weight)
			shift.y = 13.*wind-11.*cut
		137,140:
			# The squire darts from behind a raised guard. The knight steps
			# into a descending cut and shifts the heavy shield to one side.
			var knight = f.motion_id==140
			var ready = pose(107,204,18,-.31,.16,-.35) if knight else pose(95,124,19,1.25,-.19)
			var edge = pose(25-17*follow,111,105,1.62+.42*follow,-.48) if knight else pose(53,131,114,1.55,-.27)
			a = a.interpolate_with(ready.interpolate_with(edge,arc),weight)
			b = b.translated(Vector3(14,16,26)*wind+Vector3(-29,-5,-19)*cut)
			shift.y += (13*wind-11*cut) if knight else -8*wind
		134,146:
			# Solve from the moving head. Positioning relative to the neutral
			# head makes the mouthpiece / eye separate during the weight shift.
			var scout = f.motion_id==146
			pitch = (.155 if scout else .095)*lift
			yaw = (.05 if scout else -.13)*lift
			if not sample:
				f.breathe(shift)
				f.head_pose(pitch,yaw)
			var skull = f.joints.skull.transform
			var contact = skull * (Vector3(19,229,55) if scout else Vector3(6,202,69))
			var aim = Basis.from_euler(Vector3(-.05 if scout else -.17,.0 if scout else .12,0.))
			var socket = EYEPIECE if scout else MOUTHPIECE
			a = a.interpolate_with(Transform3D(aim,contact-aim*socket),lift)
			if not scout:
				b = b.translated(Vector3(-16.,19.,-14.)*lift)
		153:
			a = a.interpolate_with(pose(84,162,59).interpolate_with(pose(24,127,98,.77,-.27),arc),weight)
		155,157:
			var hook = f.motion_id==155
			# A high leading hook followed by a guard, versus low raking claws.
			var high = pose(105,176,35,.56,.56,-.25) if hook else pose(104,106,32,.35,.6)
			var end = pose(19-32.*follow,120-20.*follow,99,1.46+.32*follow,-.46) if hook else pose(13-22.*follow,158,98,-.29,-.5)
			var counter = pose(-88,98,38,.93,-.44) if hook else pose(-105,133,39,.22,-.3)
			a = a.interpolate_with(high.interpolate_with(end,arc),weight)
			b = b.interpolate_with(counter,weight)
			if reverse:
				var mirror = Basis.from_scale(Vector3(-1,1,1))
				var off = Transform3D(mirror*a.basis*mirror,mirror*a.origin)
				a = f.rest.interpolate_with(Transform3D(mirror*counter.basis*mirror,mirror*counter.origin),weight)
				b = f.free.interpolate_with(off,weight)
				shift.x *= -1.
				yaw *= -1.
			shift.y = -12.*wind - 5.*cut
		LANTERN:
			a = a.interpolate_with(pose(109,158,36).interpolate_with(pose(58,171,97),arc),weight)
			b = f.swing_hand(-1,.6*face,-.26*face,43.*face)
		160:
			var draw = pose(59,142,53,.54,-.24,1.44)
			a = a.interpolate_with(draw.interpolate_with(pose(28,107,74,.31,.25,.92),arc),weight)
			pitch = -.12*wind+.17*cut
		163:
			var thrust = pose(29,148,65,1.51,-.63,.08)
			a = a.interpolate_with(pose(77,108,15,1.21,-.94).interpolate_with(thrust,arc),weight)
			shift.z += 12.*cut
	if sample:
		var tip = f.weapon_tip()
		if reverse and f.motion_id in [155,157]:
			tip.x *= -1.
			return f.to_global(b * tip)
		return f.to_global(a * tip)
	f.hitting = true
	if not f.wincing and f.motion_id not in [134,146]:
		f.breathe(shift)
		f.head_pose(pitch,yaw)
	f.emote(0.,wind,cut)
	f.curl_fingers(-1,face)
	f.set_hands(a,b)
	if f.motion_id == LANTERN:
		suspend_lamp(f,a,wind-cut+.65*follow)
	if f.motion_id==146:
		return f.to_global(a * Vector3(0,124,70))
	return Vector3.ZERO
