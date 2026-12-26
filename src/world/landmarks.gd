extends RefCounted
## Architecture beyond the playable terrace. Large silhouettes are always
## behind the back rank or beyond the two bridges, never on a legal tile.
const Mason = preload("res://src/world/stonework.gd")
const GOLD = Color("e5a747")
const LIGHT = Color("ffdc81")
const NIGHT = Color("183556")
const JADE = Color("117b87")
const SNOW = Color("e0f6fc")
const BARK = Color("653622")
const RUNE = Color("68faff")
var b
var world
var palette
var style


func build(owner):
	world = owner
	style = owner.style
	b = owner.b
	palette = owner.palette
	var north = -owner.depth - 3.2
	# Close the horizon even between peaks at the lowest camera pitch.
	b.kind = 8
	b.slab(Vector3(0,18,north-19.),Vector3(80.,24.,1.),NIGHT)
	b.kind = 0
	for s in [-1,1]:
		for j in 3:
			var at = Vector3(s * (6.9 + b.noise(.54)), -.72, north - j * 2.6)
			peak(at, 3.1 + b.noise(1.2), 2.1, palette[2])
		for j in 6:
			var at = Vector3(s * (11.1 + b.noise(.5)), -1.6, j * 2.8 - 6.)
			peak(at, 2.9 + b.noise(1.4), 2.16, Color("3b664b") if style==0 else palette[2])
		for j in 5:
			var at = Vector3(s * (2.9 + 1.97*j), -1.86, north - 5.8 - b.noise(1.4))
			peak(at, 3.1 + .46*j + b.noise(1.2), 2.45, Color("497979") if style==0 else palette[2])
	match style:
		0: grove(north)
		1: ice_nest(north)
		2: altar(north)
		3: bell_ferry(north)
		4: capital(north)
		5: foundry(north)
		6: war_camp(north)
		7: moon_garden(north)
	roads(owner.depth)
	world = null


func peak(p, h, r, ink):
	var point = p + Vector3(b.noise(r*.4),h,b.noise(r*.4))
	for i in 9:
		var a = i*TAU/9.
		var lo = p + Vector3(cos(a),0,sin(a))*r*.71
		var hi = point.lerp(lo,b.noise(.21)+.28)
		b.beam(lo,hi,r*.56,r*.2,ink.darkened(.06*(i%4)),5)
		b.beam(hi,point,r*.21,.025,SNOW if style == 1 else ink.lightened(.06),5)


func drum(p, y, r, h, dye, sides = 10, taper = 1.):
	var a = p + Vector3.UP*y
	b.beam(a, a + Vector3.UP*h, r, r*taper, dye, sides)


func bridge(a, z, length0, height, stone):
	for i in 7:
		var p = Vector3(a + i * length0/6., height, z)
		b.slab(p,Vector3(length0/6. + .04,.35,.96),stone,.06,.13)
		b.slab(p + Vector3.UP * .05,Vector3(length0/6.,.08,1.),stone.lightened(.24))
		for s in [-1,1]:
			var post = p + Vector3(0,.04,s*.42)
			b.beam(post,post+Vector3.UP*.34,.085,.076,GOLD,5)
			if i < 6:
				var q = post+Vector3.UP*.28
				b.beam(q,q+Vector3.RIGHT*length0/6.,.041,.041,stone,5)
		if i % 2 == 0:
			drum(p,-4.,.26,3.9,stone,8, .89)
			for s in [-1,1]:
				b.beam(p+Vector3.DOWN*1.38,p+Vector3(s*.85,-.21,0),.22,.19,stone,6)


func canopy(p, r, autumn):
	var dyes = ["bc371a","f27017","ffb828","ffd962"] if autumn else ["25613b","48832a","8fc431","cbe64a"]
	b.kind = Mason.LEAF
	b.crag(p - Vector3.UP*r*.31,Vector3(r,r*.77,r),Color(dyes[0]),8,.29)
	for i in 12:
		var a = i*2.4
		var q = p + Vector3(cos(a)*.73,b.noise(.24),sin(a)*.73)*r
		b.crag(q,Vector3(.49,.55,.48)*r,Color(dyes[1 + i%2]),7,.27)
		if i%3:
			b.crag(q+Vector3.UP*r*.34,Vector3(.29,.27,.32)*r,Color(dyes[2+i%2]),5,.26)
	b.kind = 0


func great_tree(p, h, autumn):
	for i in 9:
		var a = i*TAU/9.
		var out = Vector3(cos(a),0,sin(a))
		var root = p + out * h * .35
		var waist = p + out*h*.069 + Vector3.UP*h*.31
		var fork = p + out*h*.136 + Vector3.UP*h*.62
		var tip = p + out*h*(.25+b.noise(.07)) + Vector3.UP*h*(.79 + b.noise(.15))
		var bark = BARK.lightened(.035*(i%3))
		b.beam(root, waist, h*.052,h*.085,bark)
		b.beam(waist, fork, h*.083,h*.056,bark)
		b.beam(fork, tip, h*.062,h*.027,bark)
		canopy(tip, h*.176,autumn if i%4 else not autumn)
		for j in 2:
			var q = tip + out * (.34 + j*.14)
			var end = q - Vector3.UP * (.6+b.rng.randf()*1.61)
			b.beam(q,end,.031,.009,Color("478145"),4)
			for k in 6:
				var l = q.lerp(end,k/6.)
				b.blade(l,l+Vector3(.13 if k%2 else -.13,-.15,.04),.067,Color("9ebb3a"))
			b.kind = Mason.GEM
			world.crystal(end,.16,.067,Color("ffcd62"))
			b.kind = 0
	canopy(p+Vector3.UP*h*.96, h*.27,autumn)


func grove(z):
	for s in [-1,1]:
		var x = -7.9 if s < 0 else 9.62
		var p = Vector3(x,-.71,4.6 if s<0 else 5.53)
		great_tree(p,4.9 if s < 0 else 4.2,s > 0)
		var watch = Vector3(s*6.06,.69,-2.14)
		drum(watch,-2.,.26,2.44,BARK)
		drum(watch,.28,.98,.18,Color("ad7844"))
		for i in 6:
			var foot = watch + Vector3(cos(i*PI/3.),0,sin(i*PI/3.))*.72
			drum(foot,.36,.065,1.07,BARK)
			lamp(foot+Vector3.UP*.46,GOLD)
		drum(watch,1.34,1.17,.92,JADE,8,.04)
		drum(watch,1.31,1.21,.08,GOLD,8)
		world.crystal(watch+Vector3.UP*2.28,.41,.12,RUNE)
		var isle = Vector3(4.85*s,-1.56,z)
		b.crag(isle,Vector3(2.5,2.5,2.2),Color("57714c"))
		great_tree(isle+Vector3.UP*1.93,4.4,s<0)
		for j in 2:
			world.waterfall(isle+Vector3(-s*(1.36-j*.87),2.16,1.42))
		var lip = Vector3(s*6.84,-1.61,-1.38)
		b.crag(lip,Vector3(1.4,2.27,1.64),Color("43553e"))
		b.crag(lip+Vector3.UP*2.,Vector3(1.4,.47,1.45),Color("7b9738"))
		world.waterfall(lip+Vector3(-s*.52,2.36,.94))
		for j in 8:
			world.sprig(lip+Vector3(b.noise(.86),2.37,b.noise(.73)),true)
		for j in 4:
			var q = Vector3(s*(7.5+b.noise(.8)), -.49,j*2.6-5.)
			if j >= 2:
				q.x += 1.63*s
				q.z = 3.1 + 1.2*(j-2)
			world.tree(q, 1.7+b.noise(.3), false)
	bridge(-3.1,z,6.2,1.21,Color("a78d62"))
	for i in 7:
		world.waterfall(Vector3((i-3)*.94,.94,z-.51))
	great_tree(Vector3(-.28,-.56,z-3.28),5.46,false)
	for s in [-1,1]:
		for i in 10:
			var q = Vector3(s*(5.98+b.noise(.53)),-.68,4.97+b.noise(.67))
			var hat = q+Vector3.UP*(.58+b.noise(.26))
			b.beam(q,hat,.058,.064,SNOW)
			b.kind = Mason.GEM
			b.beam(hat,hat+Vector3.UP*.153,.196,.08,Color("ff6e3a") if i%3 else RUNE)
			b.kind = 0


func banner(p, s, ink, height):
	b.beam(p,p+Vector3.UP*height,.04,.028,GOLD,6)
	var top = p + Vector3.UP*height
	b.kind = 7
	for i in 5:
		var a = top + Vector3(i*s*.23, -.13*sin(i*.7), .12*sin(i*1.32))
		var q = top + Vector3((i+1)*s*.23,-.13*sin((i+1)*.7),.12*sin((i+1)*1.32))
		var drop = Vector3.DOWN*.56
		b.face(a,q,a+drop,ink)
		b.face(a+drop,q,q+drop*(1. if i<4 else .41),ink)
		b.beam(a,q,.016,.016,LIGHT,3)
	b.kind = 0
	world.crystal(top,.14,.086,LIGHT)


func keep(p, r, h, banner_side = 0):
	var stone = Color("667b94")
	drum(p,0.,r*1.14,h,stone,10,.84)
	for y in [.16,.59,.87,.98]:
		drum(p,y*h-.14,r*1.13,.13,NIGHT)
		drum(p,y*h,r*1.14,.061,SNOW)
	for j in 10:
		var a = j*TAU/10.
		var dir = Vector3(cos(a),0,sin(a))
		for band in [0,1]:
			var q = p+dir*r*(1.032-.056*band)+Vector3.UP*(.65+.24*band)*h
			b.beam(q,q+Vector3.UP*h*.132,.092,.088,NIGHT,5)
			b.kind = Mason.GEM
			b.beam(q+dir*.055,q+dir*.055+Vector3.UP*h*.105,.046,.04,Color("ffd273"),5)
			b.kind = 0
	var cap = p+Vector3.UP*h
	for i in 4:
		var width = r*(1.36-.33*i)
		drum(cap,.47*i*r,width,r*.62,Color("173771" if i%2 else "2b5090"),10,.61)
		drum(cap,.47*i*r+.03,width*1.01,.058,SNOW,10,.91)
	var spire = cap+Vector3.UP*r*1.94
	if banner_side:
		banner(spire,banner_side,Color("c63037"),.95)
	else:
		world.crystal(spire,.41,.089,LIGHT)


func ice_nest(z):
	# Glacial headlands frame a broken, tooth-lined arch.
	for s in [-1, 1]:
		for i in 6:
			var p = Vector3(s * (6.38 + b.noise(.5)), -1.4, -6.6 + i*1.16)
			var height = 2.2 + b.noise(.58)
			b.crag(p, Vector3(.98,height,.92),palette[2],7)
			b.crag(p + Vector3.UP*(height-.19),Vector3(.91,.33,.87),SNOW)
			world.crystal(p+Vector3.UP*height,.84+b.noise(.31),.27,RUNE)
		for j in 9:
			var a = PI*.5*j/9.
			var c = PI*.5*(j+1)/9.
			var p = Vector3(s*3.52*cos(a),.15+3.8*sin(a),z)
			var end = Vector3(s*3.52*cos(c),.15+3.8*sin(c),z)
			b.beam(p,end,.66,.61,palette[2+j%3],6)
			b.beam(p+Vector3.UP*.46,end+Vector3.UP*.46,.29,.28,SNOW,5)
			b.beam(p,p-Vector3.UP*(.46+b.rng.randf()),.19,.006,RUNE,5)
		var nest = Vector3(5.86*s,.14,-2.85)
		for j in 18:
			var angle = TAU*j/18.
			var v = Vector3(cos(angle),.13,sin(angle))
			b.beam(nest+v*.86, nest+v.rotated(Vector3.UP,.71)+Vector3.UP*.28,.13,.09,palette[0])
		for j in 3:
			b.kind = Mason.GEM
			b.crag(nest+Vector3((j-1)*.37,.18,j%2*.37),Vector3(.26,.66,.26),palette[4+j%2])
			b.kind = 0


func chain(a, end, count):
	for i in count:
		var t = (i+.5)/count
		var p = a.lerp(end,t)-Vector3.UP*(sin(t*PI)*.85)
		var axis = (end-a).normalized()
		var side = axis.cross(Vector3.UP).normalized() if i%2 else Vector3.UP
		for j in 8:
			var u = j*TAU/8.
			var v = (j+1)*TAU/8.
			var long_axis = axis*a.distance_to(end)*.71/count
			b.beam(p+long_axis*cos(u)+side*.14*sin(u),p+long_axis*cos(v)+side*.14*sin(v),.047,.047,palette[0],5)


func altar(z):
	for j in 10:
		var base = Vector3(0,j*.23,z-.22*j)
		b.slab(base,Vector3(7.7-j*.47,.29,4.3-j*.26),palette[1+j%2],.044,.19)
		b.kind = Mason.GEM
		b.slab(base+Vector3(0,.012,1.97-j*.13),Vector3(1.58,.03,.13),palette[6])
		b.kind = 0
	for s in [-1,1]:
		var claw = Vector3(s*1.27,2.12,z-1.72)
		b.beam(claw,claw+Vector3(.81*s,1.44,0),.76,.41,palette[0],6)
		b.beam(claw+Vector3(.81*s,1.44,0),claw+Vector3(-.18*s,2.41,0),.42,.01,palette[2],6)
		for j in 3:
			var p = Vector3(s*(6.24+.42*(j%2)),-1.54,-5.7+j*2.42)
			var top = p + Vector3.UP*(3.6-j*.43)
			b.beam(p,top,.93,.57,palette[0],6)
			for k in 3:
				drum(top,-.29*k,.64,.09,palette[3],6)
			b.kind = Mason.GEM
			world.crystal(top,1.01,.42,palette[6])
			b.kind = 0
			if j == 0:
				chain(claw+Vector3.UP*.82,top,13)
			else:
				chain(top,top+Vector3(.42*s,-1.13,1.42),6)
		for i in 8:
			var ridge = Vector3(5.26*s,-1.14,-4.6+i*1.25)
			b.kind = Mason.GEM
			b.beam(ridge,ridge+Vector3(s*.64,.05,.48),.13,.026,palette[5],5)
			b.kind = 0
	b.kind = Mason.GEM
	world.crystal(Vector3(0,2.6,z-1.6),1.64,.67,Color("ff5234"))
	b.kind = 0


func bell_ferry(z):
	var pier = Vector3(-1.58,.24,z)
	b.crag(pier-Vector3.UP*2.16,Vector3(2.77,2.4,1.87),palette[1])
	for s in [-1,1]:
		drum(pier+Vector3(s*1.09,0,0),0,.26,3.51,palette[2],6)
		for i in 4:
			var p = Vector3((5.87+.77*(i%2))*s, -.95+i*.36, -1.35-1.75*i)
			b.crag(p,Vector3(.83,.75,.72),palette[2])
			b.kind = Mason.GEM
			world.crystal(p+Vector3.UP*.65,.8,.19,palette[6])
			b.kind = 0
	b.slab(pier+Vector3.UP*3.73, Vector3(3.25,.35,1.47),palette[3])
	drum(pier,3.74,1.92,1.09,palette[1],4,.04)
	drum(pier,1.48,.77,1.67,GOLD,12,.63)
	for h in [1.4,1.62,2.7]:
		drum(pier,h,.87 if h < 2. else .59,.12,palette[0],12)
	b.kind = Mason.GEM
	world.crystal(pier+Vector3.UP*.58,.98,.16,palette[6])
	b.kind = 0
	for i in 3:
		var p = [Vector3(6.15,.22,-2.94),Vector3(-6.46,.07,3.98),Vector3(2.18,.62,z+.57)][i]
		for j in range(-3,4):
			b.slab(p+Vector3(0,.06*j*j,j*.42), Vector3(.98-.19*abs(j),.38,.45),palette[3])
		drum(p,0,.051,1.83,palette[1])
		b.kind = 7
		b.slab(p+Vector3(.39,1.79,0),Vector3(.78,1.26,.084),Color("80dccf"))
		b.kind = 0
		lamp(p+Vector3(0,.46,1.23),palette[6])


func capital(z):
	# A broad sunlit avenue leads through the gate to the keep.
	for i in 14:
		b.slab(Vector3(0,.09*i,z+2.75-i*.36),Vector3(3.,.29,.38),palette[3])
		b.slab(Vector3(0,.09*i+.016,z+2.75-i*.36),Vector3(1.07,.03,.38),Color("af3437"))
	for s in [-1,1]:
		keep(Vector3(s*1.64,.31,z),.82,3.04,s)
		keep(Vector3(s*3.7,-.25,z-2.27),1.12,4.3,s)
		for j in 6:
			var p = Vector3(s*(6.18+j%2*.91),-.86,-6.32+j*1.03)
			var h = 1.18+.43*(j%3)
			b.slab(p+Vector3.UP*h,Vector3(1.26,h,1.19),Color("e2caa2"))
			for k in 4:
				b.slab(p+Vector3.UP*(h+.16*k+.12),Vector3(1.52-.32*k,.17,1.26),Color("9c3a32"))
			for k in [-1,1]:
				b.slab(p+Vector3(k*.29,h-.31,.61),Vector3(.21,.38,.035),Color("49312c"))
		keep(Vector3(s*6.36,-1.,4.26),.68,2.53,-s)
		banner(Vector3(s*5.28,.06,-1.24),s,Color("ce3237"),1.72)
	b.slab(Vector3(0,3.25,z),Vector3(3.61,.92,1.1),palette[2])
	for i in 7:
		b.slab(Vector3((i-3)*.43,3.68,z),Vector3(.26,.49,1.03),palette[3])
	hoop(Vector3(0,2.88,z+.65),.43,Vector3.BACK,GOLD,.084)
	keep(Vector3(0,.86,z-3.26),1.08,4.44)


func foundry(z):
	var iron = Color("343645")
	for j in 5:
		var p = Vector3(-3.32+j*1.55,-.7,z-j%2)
		var h = 2.28+(j%3)*.92
		drum(p,0,.94,h,palette[2],10,.76)
		for k in 5:
			drum(p,.5*k+.32,.94-.043*k,.14,iron)
		drum(p,h,.59,1.03,iron,8,.77)
		drum(p,h+.93,.67,.22,GOLD)
		b.kind = Mason.GEM
		drum(p,h+1.16,.46,.13,palette[6])
		b.slab(p+Vector3(0,1.51,.83),Vector3(.65,.86,.14),palette[6])
		b.kind = 0
	for x in [-6.96,-6.25]:
		b.beam(Vector3(x,.45,-6),Vector3(x,.45,5),.072,.072,iron)
	for i in 26:
		b.slab(Vector3(-6.61,.42,-6.+i*.42),Vector3(1.27,.18,.17),palette[2])
	for i in 3:
		var p = Vector3(-6.61,.54,-4.64+i*1.42)
		b.kind = 9
		b.slab(p+Vector3.UP*.71,Vector3(.97,.62,1.22),palette[3])
		for s in [-1,1]:
			for t in [-1,1]:
				var hub = p+Vector3(s*.38,.14,t*.39)
				b.beam(hub,hub+Vector3(s*.16,0,0),.19,.19,iron,10)
		for j in 4:
			b.crag(p+Vector3(b.noise(.22),.65,b.noise(.34)),Vector3(.22,.31,.24),iron,6)
		b.kind = 0
	var pivot = Vector3(6.62,.93,-2.83)
	for s in [-1,1]:
		drum(pivot+Vector3(s*.79,0,0),-2.4,.16,5.36,iron)
		b.beam(pivot+Vector3(s*.49,2.74,0),pivot+Vector3(s*.49,.37,0),.035,.035,GOLD)
	b.slab(pivot+Vector3.UP*3.01,Vector3(2.24,.25,.83),palette[3])
	b.kind = 10
	b.slab(pivot+Vector3.UP*.38,Vector3(1.38,.23,1.49),iron)
	b.slab(pivot+Vector3.UP*.94,Vector3(.86,.56,.85),palette[3])
	b.kind = 0
	for s in [-1,1]:
		var hub = Vector3(6.16*s,.53,-5.42)
		hoop(hub,.91,Vector3.BACK,palette[3],.14)
		for j in 12:
			var v = Vector3(cos(j*PI/6.),sin(j*PI/6.),0)
			b.beam(hub+v*.91,hub+v*1.16,.127,.126,GOLD,5)
			if j%2==0:
				b.beam(hub,hub+v*.86,.094,.074,iron)


func war_camp(z):
	var bone = Color("e6d09b")
	for j in range(-6,7):
		var p = Vector3(sin(j*.211)*6.51,-.28,z+2.58*(1.-cos(j*.211)))
		for tier in 3:
			b.slab(p+Vector3(0,tier*.52,-tier*.68),Vector3(1.61,.86,1.08),palette[1+tier],.02,.05,-j*.12)
		var tip = p + Vector3(-sign(j)*.33,2.61+.34*(j%2),-1.17)
		b.beam(p,tip,.24,.045,bone)
		if j%3==0:
			banner(tip,1,Color("ba271c"),1.22)
	for j in 12:
		var p = Vector3(6.08,-.66,-5.2+j*.46)
		b.beam(p,p+Vector3(.18,2.41+b.noise(.41),0),.26,.048,palette[1],6)
	for i in 3:
		var p = Vector3(-6.31,.32,-3.1+i*1.91)
		drum(p,-1.,.9,1.9,palette[4],12)
		for h in [-.6,.82]:
			drum(p,h,.98,.14,palette[0],12)
		drum(p,.96,.92,.07,bone,12)
		for j in 10:
			var dir = Vector3(cos(j*TAU/10.),0,sin(j*TAU/10.))*.94
			b.beam(p+dir-Vector3.UP*.61,p+dir.rotated(Vector3.UP,.62)+Vector3.UP*.82,.028,.028,bone)
	for s in [-1,1]:
		var p = Vector3(2.89*s,.06,z+1.18)
		b.beam(p,p+Vector3(-.49*s,2.24,0),.48,.19,bone)
		b.beam(p+Vector3(-.49*s,2.24,0),p+Vector3(-1.51*s,3.08,0),.2,.005,bone)


func moon_garden(z):
	var lacquer = Color("9c2735")
	for s in [-1,1]:
		var p = Vector3(s*6.37,.46,-2.61)
		hoop(p+Vector3.UP*.93,1.19,Vector3.BACK,GOLD,.15)
		b.kind = Mason.GEM
		hoop(p+Vector3.UP*.93,1.04,Vector3.BACK,palette[6],.045)
		b.kind = 0
		for i in 2:
			var q = Vector3(s*(2.35+2.7*i),.03,z-.54*i)
			for k in [-1,1]:
				drum(q+Vector3(.91*k,0,0),-.85,.11,3.2,lacquer)
				lamp(q+Vector3(.78*k,.61,.45),palette[6])
			for tier in 2:
				for k in range(-5,6):
					var rise = pow(abs(k)/5.,3.)*.31
					var at = q+Vector3(k*.28,2.34+tier*.79+rise,0)
					b.slab(at,Vector3(.3,.19,2.31-.62*tier),palette[0])
					b.slab(at-Vector3.UP*.18,Vector3(.3,.071,2.34-.62*tier),GOLD)
			world.tree(q+Vector3(.62*s,0.,1.42),2.48,false)
		for j in 7:
			var at = Vector3(s*(5.43+.48*sin(j*1.7)),-.96,-3.52+1.28*j)
			lamp(at, Color("ff9977"))
	bridge(-2.34,z+.3,4.68,.28,lacquer)
	hoop(Vector3(0,2.27,z-.37),1.58,Vector3.BACK,GOLD,.093)


func hoop(at,r,normal,dye,width):
	var x = normal.cross(Vector3.UP).normalized()
	var y = normal.cross(x)
	for j in 40:
		var a = j * TAU / 40.
		var c = (j+1)*TAU/40.
		var p = at + (x*cos(a)+y*sin(a))*r
		var q = at + (x*cos(c)+y*sin(c))*r
		b.beam(p,q,width,width,dye,5)



# Reserve a continuous walkable strip before adding lamps or railings.
# Each side bridge climbs through a gate cut into the rock. The front
# stairs meet a quay with a dogleg that leads out of the camera frustum.
func roads(depth):
	var road = [Color("a46b39"),Color("8095b7"),Color("e9994c"),Color("76519e"),Color("b49566"),Color("9a582d"),BARK,Color("a8394a")][style]
	var beacon = [Color("ffec7c"),Color("ffaf43"),Color("ff7742"),Color("d9abff"),LIGHT,GOLD,Color("ff7d46"),Color("ffb3c9")][style]
	for s in [-1,1]:
		for i in 16:
			var at = Vector3(s*(6.99+i*.209),-.081+.042*mini(i,7),1.1)
			b.slab(at,Vector3(.22,.6,1.16),road if i%2 else road.lightened(.12),.017)
			for j in [-1,1]:
				if j==1 and s==1 and i<3: continue
				var edge = at + Vector3(0,.082,j*.59)
				b.slab(edge,Vector3(.219,.23,.152),palette[1],.016)
				if i in [2,12]:
					lamp(edge,beacon)
		# Through the side arches into shadow. The gate opening spans the road.
		var door = Vector3(s*8.86,.21,1.1)
		for j in [-1,1]:
			var foot = door+Vector3(0,0,.75*j)
			drum(foot,-1.64,.28,2.82,palette[2],8,.83)
			drum(foot,1.01,.27,.093,GOLD,8)
		for i in 12:
			var a = i*PI/12.
			var c = (i+1)*PI/12.
			var p = door+Vector3(0,1.12+.75*sin(a),.75*cos(a))
			var q = door+Vector3(0,1.12+.75*sin(c),.75*cos(c))
			b.beam(p,q,.224,.225,palette[3] if i%2 else palette[2],8)
		b.kind = Mason.GEM
		world.crystal(door+Vector3(0,1.92,0),.38,.147,beacon)
		b.kind = 0
	for i in 5:
		var p = Vector3(6.91,-.077+i*.093,1.67+.174*i)
		b.slab(p,Vector3(.91,.36,.177),road)
	var dock = Vector3(0,-.714,depth+2.9)
	b.slab(dock,Vector3(1.79,.95,1.45),palette[1])
	for i in 7:
		b.slab(dock+Vector3(0,.027,(i-3)*.20),Vector3(1.76,.061,.199),road,.008)
	for j in [-1,1]:
		lamp(dock+Vector3(.79,.04,.59*j),beacon)
	for i in 19:
		var p = dock + Vector3(-.988-i*.214,.028+.026*mini(i,12),.36*smoothstep(3.,14.,i))
		b.slab(p,Vector3(.222,.23,.986),road,.013)
		for j in [-1,1]:
			var rail = p+Vector3(0,.055,.51*j)
			b.slab(rail,Vector3(.223,.124,.104),palette[2],.012)
			if i%6==0:
				drum(rail,-1.52,.108,1.53,palette[1],6)
				lamp(rail,beacon)
	for i in 20:
		var p = dock + Vector3(-4.95-.51*smoothstep(1.,9.,i),.343,.961+i*.25)
		b.slab(p,Vector3(1.12,.39,.27),road)
		if i%4==0:
			for s in [-1,1]:
				lamp(p+Vector3(s*.57,0,0),beacon)


func lamp(p, ink):
	drum(p,0.,.073,.36,palette[0],6)
	drum(p,.29,.108,.06,GOLD,6)
	b.kind = Mason.GEM
	drum(p,.35,.089,.172,ink,6,.77)
	b.kind = 0
	drum(p,.52,.131,.124,palette[2],6,.08)
