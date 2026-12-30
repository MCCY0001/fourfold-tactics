extends RefCounted
## Pose library for the six prototypes. All inputs are sampled from the
## existing visual clock. No timers, gameplay events, or mutable pose caches.
const HEROES = [0, 1, 2, 5]
const SUBJECTS = [4, 32]
const HEAD = [235.,217.,234.,224.,222.,221.,222.,234.]
const ARROW_REST = Vector3(0.,24.,12.)
const STEP_SIZE = [122.,111.,125.,118.,116.,128.,113.,115.]
const WATCH = [Vector2(.084,.212),Vector2(.096,.242),Vector2(.082,.217),Vector2.ZERO,Vector2.ZERO,Vector2(.056,.164)]
const STANCE = .308
# Pins on both the hunting and blood crossbows sit at x = +/-33, z = -5.
const CROSSBOW_SUPPORT = Vector3(-33,7,-5)
const CROSSBOW_LEVEL = [141.,77.,104.,0.,0.,123.]


static func included(rig, race, variant):
	return variant < 0 and ((rig == 12 and race in HEROES) or rig in SUBJECTS)


static func catch_height(race, weapon):
	# Preview and actual landing must agree even when the card is dragged.
	return 10. if weapon==20 and race in HEROES else 44.


static func ready_pose(f):
	# Fit each guard to the shoulders and the space below the beard or
	# braids. Weapon IDs here describe grip families, not card artwork.
	var a = f.rest
	var b = f.free
	var r = f.race
	var w = f.weapon
	var h = f.FRAME[r][1]
	var span = f.FRAME[r][0]
	if f.rig_id == 12 and r == 5 and w < 0:
		# Relax the near wrist in front of the sash. Keep the opposite
		# hand low, clear of the charms, and preserve all weapon sockets.
		a.origin = Vector3(span+5.,h-40.,47.)
		a.basis = Basis.from_euler(Vector3(-.54,-.42,-.37))
		b.origin = Vector3(-span-18.,h-66.,16.)
		b.basis = Basis.from_euler(Vector3(-.18,.29,.16))
	elif f.rig_id == 4:
		a.origin = Vector3(span+5.,h-26.,62.)
		a.basis = Basis.from_euler(Vector3(.17,-.18,-.16))
		b.origin = Vector3(-span+16.,108.,76.)
		b.basis = Basis(Vector3.UP,-.13)
	elif w in f.BOW:
		a.origin = Vector3(span+43.,h+13.,83.)
		a.basis = Basis.from_euler(Vector3(.13,.076,-.11))
		if r == 2:
			a.origin += Vector3(3.,9.,4.)
			a.basis = Basis.from_euler(Vector3(.127,.052,-.17))
	elif w in [19,34]:
		# Leave daylight between the head of the hammer and the temple.
		a.origin = Vector3(42.,h-14.,78.)
		a.basis = Basis.from_euler(Vector3(.12,-.24,-.93))
		if r==1:
			a.origin = Vector3(32.,h-9.,110.)
			a.basis = Basis.from_euler(Vector3(.016,-.04,-1.056))
		elif r==2:
			a.origin = Vector3(31.,h-17.,106.)
			a.basis = Basis.from_euler(Vector3(.14,-.21,-1.025))
	elif w in f.TWIN:
		# High outside guard and low return. Keep both edges outside
		# the beard as the hands come together.
		if r in [1,2]:
			a.origin = Vector3(span+28.,h-17.,86.)
			b.origin = Vector3(-span-26.,h-35.,83.)
			a.basis = Basis.from_euler(Vector3(.15,-.29,-.53))
			b.basis = Basis.from_euler(Vector3(.12,-.28,.58))
		else:
			a.origin = Vector3(span+6.,h+(4. if r==5 else -10.),75.)
			b.origin = Vector3(-span-17.,h-(35. if r==5 else 41.),64.)
			a.basis = Basis.from_euler(Vector3(.076,-.76,-.33))
			b.basis = Basis.from_euler(Vector3(-.09,-.62,.47))
	elif w in [0,33]:
		if r==0:
			a.origin += Vector3(-11.,12.,-6.)
			a.basis = Basis.from_euler(Vector3(.064,-.46,-.223))
		else:
			a.origin = Vector3(span+22.,h-26.,91. if r in [1,2] else 82.)
			a.basis = Basis.from_euler(Vector3(.13,.34,-.31))
	elif w in [3,37] or w in f.POLES:
		# Carry the haft about its midpoint. Turn the scythe's inner
		# edge away from the temple, including the reverse-bladed variant.
		var depth = 109. if r==1 else 102. if r==2 else 90.
		var roll = -1.01 if w in f.POLES else -.94
		var axes = Basis(Vector3.BACK,roll) * Basis(Vector3.RIGHT,.13) * Basis(Vector3.UP,.46 if w==18 else -.32)
		var mid = Vector3(1.,h-32.,depth)
		a = Transform3D(axes,mid+axes.y*f.support*.5)
	elif w==20:
		# Brace below the beard. A high cheek weld would hide the sight.
		var drop = 69. if r==1 else 53. if r==2 else 47.
		a.origin = Vector3(18.,h-drop,88. if r==1 else 101.)
		a.basis = Basis.from_euler(Vector3(-.125,-.18,-.01))
	elif w==40:
		a.origin = Vector3(span+28.,h-12.,75.)
		a.basis = Basis.from_euler(Vector3(.12,-.13,-.44))
	f.rest = a
	f.free = b


static func crossbow(f, aim, wind, recoil):
	var r = f.race
	var angle = Basis.from_euler(Vector3(-.22 if r==1 else -.12,-.03,0.))
	var level = Transform3D(angle,Vector3(19.,CROSSBOW_LEVEL[r],88. if r==1 else 105.))
	var a = f.rest.interpolate_with(level,aim)
	a.origin += Vector3(0.,2.*wind-6.*recoil,-9.*recoil)
	a.basis = Basis(Vector3.RIGHT,-.09*recoil) * a.basis
	return a


static func carry_crossbow(f, weight, lag, beat):
	var a = f.rest
	a.origin += Vector3(5.,-3.+3.*beat,-4.+3.*lag)*weight
	a.basis = Basis.from_euler(Vector3(.053*beat,-.12,.075*lag)*weight) * a.basis
	return a


static func staff(f, wind, cut, follow):
	var extent = f.FRAME[f.race][0]
	var h = f.FRAME[f.race][1]
	var high = Vector3(extent+39.,h+33.,68.)
	var project = Vector3(extent*.79,h+3.,111.)
	var active = clampf(wind+cut,0.,1.)
	var arc = cut/maxf(.001,active)
	var axis = Basis.from_euler(Vector3(-.19,-.12,-.58)).slerp(Basis.from_euler(Vector3(1.13,-.33,-.16)),arc)
	var p = high.lerp(project,arc)+Vector3(14.,8.,14.)*sin(PI*arc)
	p += Vector3(-4.,-14.,-8.)*follow
	return f.rest.interpolate_with(Transform3D(axis,p),active)


# Move the shoulder girdle about the belt. A rigid torso carries its
# pauldrons and mementos, a separate skirt allows the legs to stride.
static func torso(f, shift, turn, roll = 0., pitch = 0.):
	var waist = Vector3(0,98,0)
	var centre = Vector3(0,f.FRAME[f.race][1],0)
	var rot = Basis.from_euler(Vector3(pitch,turn,roll))
	var pose = Transform3D(rot, waist - rot * waist + shift)
	f.joints.torso.transform = pose
	f.shoulder_shift = pose * centre - centre
	if f.joints.has("cape"):
		f.joints.cape.transform = pose
	if f.joints.has("charm"):
		f.joints.charm.transform = pose
	if f.joints.has("carry"):
		f.joints.carry.transform = pose


# Each piece hinges on the medial end, under the collar. Lifting the
# humerus opens the outer lip, keeping the inner edge under the harness.
static func pauldron(f, side, shoulder, elbow):
	var joint = f.joints.get("pauldron"+str(side))
	if not joint: return
	var parent = f.joints.torso.transform
	var humerus = parent.basis.transposed()*(elbow-shoulder).normalized()
	var elevation = smoothstep(-.79,.62,humerus.y)
	var outward = maxf(0.,humerus.x*side)
	var swing = clampf(humerus.z,-.54,.88)
	var rigid = f.race in [0,1]
	var lift = elevation*(.17 if rigid else .23)+.095*outward
	var pitch = -swing*(.26 if rigid else .42)
	var turn = Basis.from_euler(Vector3(pitch,-.09*swing*side,lift*side))
	var frame = f.FRAME[f.race]
	var pin = Vector3((frame[0]-14.)*side,frame[1]+9.,0.)
	var glide = parent.basis.transposed()*(shoulder-socket(f,side))
	joint.transform = parent * Transform3D(turn,pin-turn*pin+glide*.41)


static func idle(f, phase, wave, drift, a, b):
	var clock = phase / 3.
	var t = fposmod(clock + f.race * 1.48 + f.team * .71, 11.8)
	var gesture = smoothstep(2.1,3.1,t) * (1.-smoothstep(3.27,4.44,t))
	var high = gesture * (1. if f.race == 2 else .65)
	var y = [1.75,2.14,1.45,0.,0.,1.65][f.race]
	var tilt = [.009,.016,.012,0.,0.,.024][f.race]
	torso(f,Vector3(1.42*drift,y*wave,.64*wave),.016*drift + tilt*high,tilt*wave)
	if f.rig_id == 4:
		b.origin += Vector3(5.,8.,4.) * gesture
		b.basis = Basis(Vector3.UP,.14 * gesture) * b.basis
	elif f.race == 0:
		# Watch the line, check the sword guard.
		a.origin += Vector3(-3.,7.,4.) * gesture
		a.basis = Basis(Vector3.RIGHT,-.11*gesture) * a.basis
	elif f.race == 1:
		a.origin += Vector3(-3.,7.,2.) * gesture
		a.basis = Basis(Vector3.BACK,.087*gesture) * a.basis
	elif f.race == 2:
		a.origin += Vector3(-6.,8.,6.) * high
		b.origin += Vector3(1.,6.,10.) * high
	else:
		a.origin += Vector3(2.,5.,3.) * gesture
		b.origin += Vector3(-3.,3.,-4.) * gesture
		b.basis = Basis(Vector3.RIGHT,-.16*gesture) * b.basis
	f.set_hands(a,b)


static func socket(f, side):
	var frame = f.FRAME[f.race]
	return f.joints.torso.transform * Vector3(frame[0]*side,frame[1],0.)


# Keep a little elbow bend at full extension. Allow scapular glide underneath
# the pauldron before stretching a link. The palm always owns the contact.
static func shoulder(f, side, target):
	var base = socket(f,side)
	var frame = f.FRAME[f.race]
	var stretch = target-base
	var overshoot = stretch.length()-frame[2]-frame[3]+1.5
	return base + stretch.normalized()*clampf(overshoot,0.,18.)


static func elbow_pole(f, side, loose, dir):
	var pole = Vector3(.52*side,-1.,-.41)
	if loose:
		var extended = smoothstep(.19,.72,absf(dir.z))
		pole = Vector3(.092*side,-.1,-1.).lerp(Vector3(.71*side,-1.,-.32),extended)
	if f.weapon in f.BOW:
		var drawing = smoothstep(.28,.76,-f.joints.torso.basis.z.x)
		pole = pole.lerp(Vector3(-.88,.15,-1.) if side < 0 else Vector3(.63,-.32,-.4),drawing)
	return pole


# Baked upper and lower trousers have their own rigid rest transforms. The
# boot remains rigid. Solve the knee in the forward/outward anatomical plane.
static func align_segment(a, b, start, end):
	var axis = (b-a).normalized()
	var stretch = (end-start).length() / (b-a).length() - 1.
	var direction = (end-start).normalized()
	var dot = axis.dot(direction)
	var rot: Basis
	if dot > .99999:
		# Near parallel the engine's shortest-arc constructor can round
		# to identity. Keep the small swing as the first foot lifts.
		var cross = axis.cross(direction)
		rot = Basis(Quaternion(cross.x, cross.y, cross.z, 1. + dot).normalized())
	else:
		rot = Basis(Quaternion(axis, direction))
	var along = Basis.IDENTITY
	along.x += axis * axis.x * stretch
	along.y += axis * axis.y * stretch
	along.z += axis * axis.z * stretch
	rot *= along
	return Transform3D(rot,start-rot*a)


static func knee_socket(f, side):
	var x = -side * f.FRAME[f.race][4]
	if f.rig_id == 4:
		# The shield's merged stance and its two articulated LODs share this bind pose.
		var y = 86. + f.HIP_LIFT[f.race]
		x = lerpf(x*.68,-side*f.ankle_socket(),(y-56.)/(y-24.))
	else:
		x *= .93
	return Vector3(x,56.,13.)


static func knee(f, side, local, compression = 0.):
	var id = str(side)
	if f.rig_id == 4 and compression == 0. and local.is_equal_approx(Transform3D.IDENTITY):
		# Match the merged guard exactly, including the frame after release.
		f.joints["thigh"+id].transform = Transform3D.IDENTITY
		f.joints["shin"+id].transform = Transform3D.IDENTITY
		return
	var x = -side * f.FRAME[f.race][4]
	var hip = Vector3(x*.68,86.+f.HIP_LIFT[f.race],0.)
	var fold = knee_socket(f,side)
	var ankle = Vector3(-side*f.ankle_socket(),24.,0.)
	var at = local * ankle
	var socket_pos = hip - Vector3.UP*compression
	var ray = at-socket_pos
	var d = maxf(1.,ray.length())
	var a = hip.distance_to(fold)
	var b = fold.distance_to(ankle)
	var dir = ray.normalized()
	# The pelvis can follow the supporting side inside the skirt. Its
	# socket has 10 units of travel before the fabric would leave the belt.
	var shift = clampf(d-a-b+1.,0.,10.)
	var start = socket_pos + dir*shift
	d -= shift
	# Keep the bend in the forward plane even in a narrow stance.
	var bend = Vector3.BACK.slide(dir).normalized()
	var along = (a*a-b*b+d*d)/(2.*d)
	if d > a+b:
		along = d*a/(a+b)
	var k = start + dir*along + bend*sqrt(maxf(0.,a*a-along*along))
	f.joints["thigh"+id].transform = align_segment(hip,fold,start,k)
	f.joints["shin"+id].transform = align_segment(fold,ankle,k,at)


# Plan contacts along the *real* polyline once. Mid-stride soles remain at
# a stored world point even while the pelvis eases, leans and changes heading.
static func contacts(f, segments, size):
	var route = []
	var length = 0.
	for segment in segments:
		length += absf(segment.length)
	var reach = 116. if f.rig_id == 4 else STEP_SIZE[f.race]
	var count = maxi(2, ceili(length / (size * f.SCALE * reach)))
	var step = length / count
	var index = 0
	for i in count+1:
		var distance = step*i
		while index+1 < segments.size() and distance > segments[index+1].offset:
			index += 1
		var segment = segments[index]
		var point = segment.start + segment.dir * (distance-segment.offset)
		var dir = segment.dir
		var at = (distance-segment.offset)/maxf(.001,segment.length)
		if at<.23 and index>0:
			dir = segments[index-1].dir.slerp(dir,smoothstep(-.23,.23,at))
		elif at>.77 and index<segments.size()-1:
			dir = dir.slerp(segments[index+1].dir,smoothstep(.77,1.23,at))
		route.append([point,dir])
	# The throwers mirror the sculpt itself. Scale and reflect the footprints
	# exactly once so each boot stays on its own side of the stride.
	var side_scale = size * f.team * f.basis.x.z
	var width = f.stance_half_width()
	var track = minf(width, f.FRAME[f.race][4]*.76)
	return {"step":step, "route":route, "scale":size*f.SCALE,
		"edge":side_scale*width, "track":side_scale*track, "passing":track}


static func footprint(plan, index, side):
	var contact = plan.route[index]
	var edge = index == 0 or index == plan.route.size()-1
	var width = plan.edge if edge else plan.track
	return contact[0] + contact[1].cross(Vector3.UP) * (side * width)


static func stride(f, mesh, film, distance, clearance):
	var plan = film.contacts
	var n = plan.route.size()-1
	var q = clampf(distance / plan.step, 0., float(n))
	var base = mesh.get_parent().transform * mesh.transform * f.transform
	var inv = base.affine_inverse()
	var level = Basis(Quaternion(base.basis.y.normalized(),Vector3.UP)) * base.basis
	for side in [-1,1]:
		var parity = 1 if side > 0 else 0
		var i = floori((q-parity+STANCE)*.5)*2+parity
		var first = maxi(0,i)
		var last = mini(n,i+2)
		var start = 0. if i<0 else i+STANCE
		var end = n if i+2>n else i+2.-STANCE
		var t = clampf((q-start)/maxf(.01,end-start),0.,1.)
		var lift = sin(PI*t)
		var pos = footprint(plan,first,side).lerp(footprint(plan,last,side),smoothstep(0.,1.,t))
		var dir = plan.route[first][1].slerp(plan.route[last][1],smoothstep(0.,1.,t))
		# A straight chord between two landings can cross the standing leg
		# on an inside corner. Carry the lifted foot through its own hip.
		var corner = plan.route[first][1].distance_to(plan.route[last][1])
		var clearance_width = maxf(14., 47.-plan.passing)
		var passing = film.body.position - level.x*side*(plan.passing + clearance_width*corner*lift*lift)
		pos = pos.lerp(passing,pow(maxf(0.,lift),1.17))
		# In a corner the two airborne toes can point across each other.
		# Guide each one back to its lane without moving a planted sole.
		var airborne = smoothstep(0.,.33,lift)
		var inward = level.x.normalized()*side
		pos -= inward*maxf(0.,(pos-passing).dot(inward))*airborne
		dir = dir.slerp(level.z.normalized(),airborne)
		var yaw = Vector3(level.z.x,0.,level.z.z).normalized().signed_angle_to(dir,Vector3.UP)
		var roll = .24*lift*cos(PI*t)
		var basis = base.basis.inverse()*Basis(Vector3.UP,yaw)*level*Basis(Vector3.RIGHT,roll)
		var rise = minf(clearance,(31. if f.study else 22.)*plan.scale)
		pos += Vector3.UP * (rise*lift*lift + absf(roll)*plan.scale*32.)
		var sole = Vector3(-side*f.stance_half_width(),0.,0.)
		var target = Transform3D(basis,inv*(pos-film.body.position)-basis*sole)
		f.pose("leg"+str(side), f.transform*target*f.transform.affine_inverse())


# At full draw the string is against the cheek and the near shoulder
# advances. Compensate for the arrow rest's lateral offset so the shaft,
# not the middle of the bow, faces the target.
static func bow(f, aim, draw, after):
	var release = smoothstep(0.,.38,after) if after >= 0. else 0.
	var arch = maxf(draw, 1.-release) if after>=0. else draw
	var distance = 62. + (41. if f.weapon == 35 else 36.) * arch
	var offset = atan(ARROW_REST.z/distance)
	var peak = Vector3(-40. if f.race==5 else -45.,HEAD[f.race]-39.-ARROW_REST.y,(78. if f.race==5 else 81.)+distance)
	peak += Vector3(10.,-5.,-9.) * release
	var target = Transform3D(Basis(Vector3.UP,-PI*.5+offset),peak)
	var ready = Transform3D(Basis(Vector3.UP,-.558),Vector3(-2.,f.FRAME[f.race][1]+1.,133.))
	return f.rest.interpolate_with(ready,aim).interpolate_with(target,arch*aim)


static func bow_string(f, a, b, draw, after, aim):
	var stretch = 41. if f.weapon==35 else 36.
	var release = smoothstep(0.,.38,after) if after>=0. else 0.
	var arch = maxf(draw,1.-release) if after>=0. else draw
	var hook = a * Vector3(-62.-stretch*arch,ARROW_REST.y,0.)
	var follow = sin(PI*clampf(after/.71,0.,1.))
	var weight = smoothstep(.02,.43,aim) * (1.-smoothstep(.24,.78,after))
	var recoil = Vector3(-37.,4.,-23.) * follow
	if after >= 0.:
		var distance = 62.+stretch
		var depth = distance*(1.-cos(atan(ARROW_REST.z/distance)))
		hook = Vector3(-40. if f.race==5 else -45.,HEAD[f.race]-39.,78. if f.race==5 else 81.)
		hook += Vector3(-ARROW_REST.z,0.,depth)
	var hand = Transform3D(Basis.from_euler(Vector3(-1.09,.35+.35*follow,.25)),hook+recoil)
	var held = b.interpolate_with(hand,weight)
	held.origin.z += 46.*sin(PI*weight)
	return held


static func clear_string(f, draw):
	# The drawing elbow stays back. The cheek comes above and beside
	# the nock instead of letting the arrow pass through the braid.
	f.joints.skull.position += Vector3(16.,3.,-14.)*draw


static func clear_beard(f, weight):
	if f.race==1:
		# Tuck the chin as the shoulder girdle advances behind the haft.
		f.joints.skull.position += Vector3(-4.,2.,-17.)*clampf(weight,0.,1.)


static func blades(f, wind, cut, follow, reverse):
	var pair = []
	for s in [1,-1]:
		var lead = (s==1) != reverse
		var hand = f.rest if s==1 else f.free
		var load = Vector3(s*(f.FRAME[f.race][0]+30.),f.FRAME[f.race][1]+(18. if lead else -5.),48.)
		var finish = Vector3(s*(11. if lead else 26.),f.FRAME[f.race][1]+(1. if lead else -27.),104. if lead else 91.)
		if f.race in [1,2]:
			load.x += s*14.
			load.z += 17.
			finish.z += 17.
			# Let the long pommel pass below the beard even on the alternate swing.
			finish.y -= 45. if f.race==1 else 39.
		var pull = Basis.from_euler(Vector3(-.46,s*.56,-s*.65))
		var slash = Basis(Vector3.UP,-s*(.24 if lead else .56)-s*.36*follow)
		slash *= Basis(Vector3.RIGHT,(1.56 if lead else 1.25)+follow*.32)
		slash *= Basis(Vector3.UP,s*.29)
		var attack = cut if lead else pow(cut,1.64)
		var t = clampf(wind+cut,0.,1.)
		var arc = attack/maxf(.0001,t)
		var p = load.lerp(finish,arc) + Vector3(s*12.,12.,6.)*sin(arc*PI)
		p += Vector3(-s*17.,-9.,-12.)*follow
		pair.append(hand.interpolate_with(Transform3D(pull.slerp(slash,arc),p),t))
	return pair


static func attack(f, wind, cut, follow, aim, draw, after, reverse):
	var low = f.race == 1 or f.rig_id == 4
	var turn = .15*wind-.16*cut-.09*follow
	var lean = -.031*wind+.082*cut
	var roll = .03*wind-.039*cut
	var shift = Vector3(2.*wind-2.*cut,-3.*wind-4.*cut,11.*cut)
	if f.weapon in f.BOW:
		var brace = draw if after < 0. else 1.-smoothstep(0.,.56,after)
		turn = -.29*aim-.79*brace
		lean = -.051*brace
		roll = .027*draw
		shift = Vector3(-11.,6.,21.)*brace
	elif f.weapon in [34,19,3,37]:
		shift = Vector3(0.,12.*wind-7.*cut,10.*wind+14.*cut)
		turn = .083*wind-.066*cut
		lean = -.025*wind+.118*cut
	elif f.weapon in f.TWIN:
		turn *= (-1. if reverse else 1.)*1.52
		shift.z = 16.*cut
	elif f.weapon in f.HEAVY:
		shift.z += 5.*wind
		turn *= .33
	if low: roll *= .56
	torso(f,shift,turn,roll,lean)
	var line = -.68*turn
	if f.weapon in f.BOW:
		line = -.11*aim
	f.head_pose(.055*wind+(.125 if low else .064)*cut,line,roll*.58,wind+cut+.4*follow)
	if f.weapon in f.BOW:
		clear_string(f,maxf(draw,aim*.89) if after<0. else 1.-smoothstep(.04,.79,after))
	elif f.weapon in f.HEAVY or f.weapon in f.TWIN:
		clear_beard(f,wind+cut)
	f.emote(0.,wind,cut)
	f.flow(3.1*wind+1.8*cut,.41*wind+.55*cut+.19*follow)


# Plant in the body's current forward direction, including when the chest
# twists during a thrust. The heel stays level as the pivot rolls.
static func plant(f, frame, level, side, advance, height):
	var sole = Vector3(-side*f.stance_half_width(),0,0)
	var target = frame*sole + level.z.normalized()*advance
	target.y = height
	var basis = frame.basis.inverse()*level
	var local = Transform3D(basis,frame.affine_inverse()*target-basis*sole)
	f.pose("leg"+str(side),f.transform*local*f.transform.affine_inverse())


static func brace(f, mesh, load, cut, follow, after, ranged, stride = 0.):
	var xf = mesh.get_parent().transform * mesh.transform * f.transform
	var level = Basis(Quaternion(xf.basis.y.normalized(),Vector3.UP)) * xf.basis
	var step = (sin(PI*cut) if after<0. else sin(PI*smoothstep(.21,.95,after)))
	var forward = stride*46.
	if f.study:
		forward = (20. if ranged else 41.)*cut - 11.*load
	var advance = (forward+8.*follow)*level.z.length()
	for side in [-1,1]:
		var height = (.035 if ranged else .059)*maxf(0.,step) if side < 0 else 0.
		plant(f,xf,level,side,advance*side,height)


# Pure hand targets are shared by the visible pose and a skipped-frame
# emitter sample. 'skill' is the hero index only for a real hero ability.
static func gesture(f, u, spell, self_target, skill, release):
	var charge = smoothstep(0.,minf(.37,release),u)*(1.-smoothstep(maxf(.56,release),1.,u))
	var flare = smoothstep(.12,release,u)*(1.-smoothstep(release,.94,u))
	var sweep = sin(PI*smoothstep(.0,.98,u))
	var sign_hand = 1 if f.weapon<0 else -1
	var free = f.relaxed[sign_hand]
	var h = f.FRAME[f.race][1]
	var span = f.FRAME[f.race][0]
	var a = f.rest
	var b = f.free
	var draw = 0.
	var archer = skill==2 and f.weapon in f.BOW
	if archer:
		draw = smoothstep(.07,release,u)*(1.-smoothstep(release,release+.12,u))
		a = bow(f,charge,draw,-1. if u<=release else (u-release)/(1.-release))
		if u>release:
			draw = 1.-smoothstep(0.,.38,(u-release)/(1.-release))
	elif free:
		# The armed wrist folds out of the way; the free hand conducts.
		if f.weapon>=0:
			a.origin += Vector3(15.,-14.,-8.)*charge
			a.basis = Basis.from_euler(Vector3(-.12,0.,-.22)*charge) * a.basis
		else:
			b.origin += Vector3(-3.,14.,13.)*sweep
		var hand = a if sign_hand==1 else b
		var point = Vector3(sign_hand*.7*span,h+(11. if spell else -8.),100.)
		var pitch = -2.14 if spell else -1.44
		match skill:
			0: # Lift the standard, spread the fingers above the guard.
				point = Vector3(sign_hand*span,h+43.,87.)
				pitch = -2.52
			1: # Hammer a keystone into the wall.
				point = Vector3(sign_hand*.8*span,h-22.,109.)
				pitch = -1.03
			2: # Two fingers loose an arrow of light.
				point = Vector3(sign_hand*.77*span,h+32.,103.)
				pitch = -1.58
			5: # Sweep across the body, gather the shadow inwards.
				point = Vector3(sign_hand*9.,h+16.,104.)
				pitch = -1.87
		if self_target:
			point = Vector3(sign_hand*.45*span,h+4.,62.)
		var up = Vector3(sign_hand*(span+16.),h+(44. if skill==1 else -7.),82.)
		hand.origin = hand.origin.lerp(up,charge).lerp(point,flare)
		var focus = Basis.from_euler(Vector3(pitch,-.31*sign_hand,sign_hand*.19))
		hand.basis = hand.basis.slerp(focus,charge)
		if sign_hand==1: a = hand
		else: b = hand
	elif f.weapon in f.TWIN:
		var twist = 1. if skill==5 else .67
		for s in [1,-1]:
			var hand = a if s==1 else b
			hand.origin += Vector3(s*20.,15.+s*10.,19.)*charge
			var outward = Basis.from_euler(Vector3(.57*flare,-s*.29*flare,-s*.28*charge*twist))
			hand.basis = outward*hand.basis
			if s==1: a = hand
			else: b = hand
	elif f.weapon == 20:
		a.origin += Vector3(-1.,-2. if f.race==1 else 4.,1.)*charge
		a.basis = Basis.from_euler(Vector3(-.062*flare,-.092*charge,0.))*f.rest.basis
	elif f.weapon in [3,37,19,34]:
		a = f.overhead(charge*(1.-flare),flare,0.,charge,true)
	else:
		if f.weapon in f.BOW:
			a.origin += Vector3(5.,8.,6.)*charge
			a.basis = Basis(Vector3.RIGHT,.19*flare)*f.rest.basis
		else:
			a.origin += Vector3(6.,12.,6.)*charge
			a.basis = Basis(Vector3.RIGHT,.47*flare-.04*charge)*f.rest.basis
	# Magic launches beside the resting arrow, never from the origin of a
	# different weapon or from the centre of a concealed actor's grid cell.
	var socket = a * f.weapon_tip()
	if archer:
		socket = a * ARROW_REST
	elif free:
		socket = (a if sign_hand==1 else b) * Vector3(0.,-14.,5.)
	elif f.weapon in f.TWIN:
		socket = (a.origin+b.origin)*.5 + Vector3.BACK*18.
	return {"a":a, "b":b, "hand":sign_hand, "draw":draw, "archer":archer,
		"charge":charge, "flare":flare, "socket":socket}


static func cast(f, u, spell, self_target, lead, skill, release):
	var pose = gesture(f,u,spell,self_target,skill,release)
	var charge = pose.charge
	var flare = pose.flare
	var twist = .13*charge
	var roll = .044*charge
	var dip = Vector3(0.,4.,5.)*charge
	var nod = (.18 if self_target else .05)*charge
	match skill:
		0:
			nod -= .13*flare
			twist = -.19*charge
		1:
			dip += Vector3(0.,12.*charge-24.*flare,13.*charge)
			nod += .32*flare-.19*charge
			twist *= .43
		2:
			twist = -.29*charge-.79*pose.draw
			dip = Vector3(-11.,6.,21.)*pose.draw
			nod = .03*charge
		5:
			twist = .49*charge-.62*flare
			roll = .19*charge
			dip += Vector3(8.,-15.,6.)*charge
	torso(f,dip,twist,roll,.065*flare)
	f.head_pose(nod,lead-.24*twist,roll,charge)
	if pose.archer: clear_string(f,maxf(pose.draw,charge*.89))
	elif f.weapon in f.HEAVY: clear_beard(f,charge+flare)
	f.emote(0.,charge,(.89 if spell else .26)*maxf(flare,charge*.78))
	f.flow(3.5*u,.47*charge)
	for s in [-1,1]: f.curl_fingers(s,0.)
	if f.relaxed[pose.hand] and not pose.archer:
		var palm = f.joints["palm"+str(pose.hand)].get_child(0)
		palm.set_blend_shape_value(2 if spell and skill!=2 else 1,charge)
	if pose.archer:
		f.curl_fingers(-1,.57*pose.draw)
		f.set_hands(pose.a,pose.b,pose.draw,-1. if u<=release else (u-release)/(1.-release),charge)
		f.joints.ammo.hide()
	else:
		f.set_hands(pose.a,pose.b)


static func land(f, u):
	var drop = 1.-smoothstep(.31,.68,u)
	var load = sin(PI*smoothstep(.68,.96,u))
	# Keep the shield bearer's soles still after touchdown. Slide the
	# pelvis inside the split coat, bending both articulated legs.
	if f.rig_id==4:
		var bend = 9.*load if u>.68 and u<.96 and not f.hitting and not f.wincing else 0.
		if f.standing and f.standing.visible != (bend==0.):
			f.set_planted(bend==0.)
		for side in [-1,1]:
			knee(f,side,Transform3D.IDENTITY,bend)
		if f.joints.has("skirt"): f.joints.skirt.position.y = -bend
	if f.hitting or f.wincing: return
	f.motion_state = &"Spawn" if u<1. else &"Idle"
	if f.rig_id==32:
		f.turn("arm",Vector3.BACK,.16*drop-.14*load,Vector3.ONE)
		f.turn("stone",Vector3.BACK,.16*drop-.14*load,Vector3.ONE)
		return
	torso(f,Vector3(0.,3.*drop-13.*load,7.*load),-.17*drop,.035*load,.092*load)
	f.head_pose(-.096*drop+.18*load)
	f.flow(u*5.,load*.65)
	var a = f.rest.translated(Vector3(4.*drop,20.*drop-13.*load,-6.*drop))
	var b = f.free.translated(Vector3(-5.*drop,16.*drop-7.*load,13.*load))
	f.set_hands(a,b)


static func guard(f, power, defence, dead):
	var shield = f.rig_id==4
	var block = 1. if defence else .64
	var weight = power*block
	var c = f.free.translated(Vector3(16.,22.,12.)*weight)
	c.basis = Basis.from_euler(Vector3(-.21*weight,.21*weight,0.))*c.basis
	var a = f.rest.translated(Vector3(1.,12.,-12.)*weight)
	if f.weapon==20:
		a.origin += Vector3(-2.,-14.,5.)*weight
	elif f.weapon in [3,37] or f.weapon in f.POLES:
		a.origin.z += (2. if f.race==1 else 15.)*weight
	if f.weapon in f.BOW or f.weapon in [19,34]:
		a.origin.z += 17.*weight
	if f.weapon in [19,34] and f.race==1:
		a.origin.z -= 15.*weight
	if not shield: c = f.free.translated(Vector3(-6.,11.,13.)*weight)
	if dead>0.:
		c.origin += Vector3(-17.,-55.,-12.)*dead
		c.basis = Basis(Vector3.RIGHT,-.91*dead)*c.basis
		a.origin += Vector3(8.,-36.,-20.)*dead
		a.basis = Basis(Vector3.RIGHT,1.1*dead)*a.basis
		f.motion_state = &"Death"
	torso(f,Vector3(0.,-4.*weight-15.*dead,-9.*weight),-.16*weight,.068*weight,-.17*weight)
	f.head_pose(-.17*weight+.34*dead,.16*weight)
	f.curl_fingers(1,.53*weight)
	f.curl_fingers(-1,.53*weight)
	f.set_hands(a,c)
