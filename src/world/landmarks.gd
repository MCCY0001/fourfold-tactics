extends RefCounted
## Architecture beyond the playable terrace. Large silhouettes are always
## behind the back rank or beyond the two bridges, never on a legal tile.
const Mason = preload("res://src/world/stonework.gd")
const GOLD = Color("e5a747")
const IRON = Color("343645")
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
	preload("res://src/world/skyline.gd").new().build(self,north)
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
	craft(north)
	finishings()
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
			var p = Vector3(s*(6.24+.42*(j%2)),-1.54,-5.7+j*2.27)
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
			# Leave room for the shallow-draft ferry and its sail.
			if s>0 and i==1: p.x+=1.54
			b.crag(p,Vector3(.83,.75,.72),palette[2])
			b.kind = Mason.GEM
			world.crystal(p+Vector3.UP*.65,.8,.19,palette[6])
			b.kind = 0
	b.slab(pier+Vector3.UP*3.73, Vector3(3.25,.35,1.47),palette[3])
	drum(pier,3.74,1.92,1.09,palette[1],4,.04)
	drum(pier,1.48,.77,1.67,GOLD,16,.63)
	for i in 16:
		var v = Vector3(cos(i*PI/8.),0,sin(i*PI/8.))
		b.beam(pier+v*.78+Vector3.UP*1.69,pier+v*.59+Vector3.UP*2.66,.031,.024,LIGHT,5)
	b.kind = 15
	var pivot = pier+Vector3.UP*1.5
	b.beam(pivot,pivot-Vector3.UP*.54,.055,.055,BARK,6)
	b.crag(pivot-Vector3.UP*.59,Vector3(.156,.16,.156),GOLD)
	b.kind = 0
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
			var p = Vector3(s*(6.21+j%2*1.31),-.86,-6.44+j*1.05)
			var h = 1.18+.43*(j%3)
			b.slab(p+Vector3.UP*h,Vector3(1.26,h,1.19),Color("e2caa2"))
			for k in 4:
				b.slab(p+Vector3.UP*(h+.16*k+.12),Vector3(1.42-.30*k,.17,1.16),Color("9c3a32"))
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
		var p = Vector3(-3.62+j*1.81,-.7,z-j%2)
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
		b.beam(Vector3(x,.45,-6),Vector3(x,.45,.12),.072,.072,iron)
	for i in 15:
		b.slab(Vector3(-6.61,.42,-6.+i*.42),Vector3(1.27,.18,.17),palette[2])
	for i in 3:
		var p = Vector3(-6.61,.5,-5.24+i*1.42)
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
		var hub = Vector3(6.16*s,.53,drive_z(s))
		b.kind = 16
		hoop(hub,.91,Vector3.BACK,palette[3],.14)
		for j in 12:
			var v = Vector3(cos(j*PI/6.),sin(j*PI/6.),0)
			b.beam(hub+v*.91,hub+v*1.16,.127,.126,GOLD,5)
			if j%2==0:
				b.beam(hub,hub+v*.86,.094,.074,iron)
		b.kind = 0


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
	for j in 11:
		var p = Vector3(6.08,-.66,-5.2+j*.46)
		b.beam(p,p+Vector3(.18,2.41+b.noise(.41),0),.26,.048,palette[1],6)
	for i in 3:
		var p = Vector3(-6.52,.32,-4.56+i*1.96)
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
		var p = Vector3(s*6.42,.46,-2.61)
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
			var at = Vector3(s*(5.51+.37*sin(j*1.7)),-.96,-3.52+1.28*j)
			if absf(at.z-1.1)<.86 or (s>0 and at.z>2.): continue
			drum(at,-.62,.22,.62,lacquer)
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


# Details are built after the original seed-driven terrain so a new lantern
# cannot move a tree, a witness or a gameplay object.
func craft(z):
	b.kind=0
	for s in [-1,1]:
		# Support the two approaches; keep the deck and star gate clear.
		for j in [0,1]:
			var anchor=Vector3(s*(5.26+j*.98),-.13,1.1)
			drum(anchor,-2.,.21,1.97,palette[1],8,.84)
			for t in [-1,1]:
				b.beam(anchor+Vector3.DOWN*.62,anchor+Vector3(.54*t,0,0),.085,.065,palette[3])
		match style:
			0:
				# A ladder down to the old watch and a roped walk around its trunk.
				var p=Vector3(6.06*s,.96,-2.14)
				for t in [-1,1]:
					var a=p+Vector3(t*.193,.13,.88)
					b.beam(a,a+Vector3(0,-1.5,.64),.045,.046,BARK)
				for i in 9:
					var q=p+Vector3(0,-i*.16,.94+i*.069)
					b.beam(q-Vector3.RIGHT*.24,q+Vector3.RIGHT*.24,.03,.03,Color("e9b671"))
				for i in 12:
					var a=i*PI/6.
					var radial=Vector3(cos(a),0,sin(a))
					var end=Vector3(cos(a+PI/6.),0,sin(a+PI/6.))
					b.beam(p+radial*.93,p+radial*.93+Vector3.UP*.52,.038,.03,BARK)
					if i not in [2,3]:
						b.beam(p+radial*.93+Vector3.UP*.47,p+end*.93+Vector3.UP*.47,.025,.025,GOLD)
					b.blade(p+radial*.95,p+radial*1.08-Vector3.UP*(.36+.13*(i%3)),.083,palette[5])
			1:
				var p=Vector3(s*5.86,.08,-2.85)
				drum(p,-1.73,.57,1.79,palette[2],10,1.58)
				drum(p,-.08,1.07,.18,SNOW,12)
				for i in 12:
					var dir=Vector3(cos(i*PI/6.),0,sin(i*PI/6.))
					b.beam(p+dir*.95,p+dir*1.04-Vector3.UP*(.27+.11*(i%4)),.096,.006,RUNE,6)
				for i in 8:
					var a=(i+.55)*PI/18.
					var gem=Vector3(s*3.52*cos(a),.15+3.8*sin(a),z+.61)
					b.kind=Mason.GEM
					b.crag(gem,Vector3(.14,.22,.12),RUNE,6)
					b.kind=0
			2:
				var a=Vector3(s*2.18,1.14,z+.08)
				drum(a,-.62,.38,.83,palette[0])
				drum(a,.19,.34,.22,GOLD,8,1.31)
				for i in 7:
					var r=Vector3(sin(i*TAU/7.),0,cos(i*TAU/7.))
					b.kind=Mason.GEM
					b.beam(a+Vector3.UP*.42+r*.21,a+r*.1+Vector3.UP*(.89+.17*(i%3)),.12,.008,Color("ff8615"),5)
					b.kind=0
				for j in 6:
					var u=Vector3(s*(3.53-j*.233),.11+j*.23,z+1.26-j*.32)
					b.slab(u,Vector3(.26,.28,.62),palette[0])
					drum(u,0,.09,.081,Color("f7b446"))
			3:
				# Pilings, a landing for the healers, and the old ship's bell.
				var p=Vector3(-1.58,.24,z)
				for i in 8:
					var q=p+Vector3(s*1.54,-.04,(i-3)*.37)
					b.slab(q,Vector3(.84,.15,.363),BARK.lightened(.03*(i%2)),.015)
					if i%3==0:
						drum(q,-1.88,.094,2.22,palette[0])
						lamp(q+Vector3.UP*.29,Color("77fff4"))
				drum(p+Vector3(s*1.09,0,0),3.73,.28,.19,GOLD)
				b.beam(p+Vector3(s*1.08,2.76,0),p+Vector3(s*.47,3.41,0),.095,.08,GOLD)
				var boat=Vector3(6.15,.22,-2.94) if s>0 else Vector3(-6.46,.07,3.98)
				for t in [-1,1]:
					b.beam(boat+Vector3(0,1.75,0),boat+Vector3(0,.46,t*1.2),.018,.018,LIGHT)
					b.beam(boat+Vector3(.4*t,.06,-.63),boat+Vector3(.4*t,.06,.63),.058,.044,GOLD)
					b.slab(boat+Vector3(.29*t,.24,.27),Vector3(.15,.18,.51),Color("99ffde"))
			4:
				# Guardrails and stone piers set back from the royal avenue.
				for i in 9:
					var p=Vector3(1.31*s,.09*i,z+2.75-i*.36)
					if i<6:
						drum(p,0,.092,.4,SNOW)
						drum(p,.36,.11,.071,GOLD)
						if i%3==0: lamp(p+Vector3.UP*.42,LIGHT)
						b.beam(p+Vector3.UP*.29,p+Vector3(0,.38,-.36),.044,.044,NIGHT)
					drum(p-Vector3.UP*1.85,0,.14,1.84,palette[2])
				for j in 6:
					var q=Vector3(s*(6.21+j%2*1.31),.32+.43*(j%3),-6.44+j*1.05)
					b.slab(q+Vector3(.37,.69,0),Vector3(.21,.77,.24),palette[2])
					b.slab(q+Vector3(.37,.78,0),Vector3(.28,.12,.3),SNOW)
					for t in [-1,1]:
						var window=q+Vector3(t*.29,-.36,.62)
						b.slab(window,Vector3(.15,.23,.022),LIGHT,.004)
						b.beam(window+Vector3(0,-.21,.018),window+Vector3(0,.01,.018),.012,.012,NIGHT,4)
			5:
				for i in 7:
					var q=Vector3(-6.61,-1.69,-5.95+i*.96)
					drum(q+Vector3(s*.43,0,0),0,.088,1.99,IRON)
					b.beam(q+Vector3(.43*s,1.28,0),q+Vector3(-.43*s,1.93,0),.04,.04,GOLD)
				var q=Vector3(s*6.16,.53,drive_z(s))
				b.beam(q+Vector3.FORWARD*.8,q+Vector3.BACK*.16,.15,.14,IRON)
				b.beam(q+Vector3.BACK*.14,q+Vector3.BACK*.24,.19,.19,GOLD)
				for j in 5:
					var p=Vector3(-3.62+j*1.81,-.7,z-j%2)
					var tube=p+Vector3(.41*s,1.33,.87)
					b.beam(tube,tube+Vector3.UP*.79,.061,.061,GOLD)
					b.beam(tube,tube+Vector3.FORWARD*.54,.068,.068,IRON)
			6:
				# Twin signal towers guide travellers to the drums on the west bank.
				var p=Vector3(4.51*s,.76,z+.48)
				for i in [-1,1]:
					for j in [-1,1]:
						var a=p+Vector3(.56*i,0,.56*j)
						drum(a,-2.3,.104,3.41,BARK)
						b.beam(a+Vector3.DOWN*.84,a+Vector3(-i*1.1,.44,0),.046,.041,LIGHT)
				b.slab(p+Vector3.UP*.51,Vector3(1.42,.19,1.42),BARK)
				drum(p,.55,.51,.68,Color("ab3422"),12)
				drum(p,1.24,.54,.065,Color("ffe9c5"),12)
				for j in 8:
					var a=Vector3(cos(j*PI/4.),0,sin(j*PI/4.))
					b.beam(p+Vector3.UP*.6+a*.52,p+Vector3.UP*1.23+a.rotated(Vector3.UP,.71)*.52,.03,.03,GOLD)
				lamp(p+Vector3(s*.56,1.,.56),Color("ff8935"))
			7:
				var p=Vector3(6.42*s,.27,-2.61)
				b.slab(p,Vector3(2.74,.22,1.27),Color("912336"))
				for t in [-1,1]:
					drum(p+Vector3(t*1.1,0,0),-2.08,.17,2.08,NIGHT)
					lamp(p+Vector3(t*1.13,.03,.41),Color("ff9797"))
				for i in 2:
					var q=Vector3(s*(2.35+2.7*i),.03,z-.54*i)
					b.slab(q+Vector3.UP*.29,Vector3(2.56,.29,1.57),BARK)
					for j in range(-4,5):
						var r=q+Vector3(j*.28,2.35+pow(abs(j)/5.,3.)*.31,0)
						drum(r,0,.04,.68,Color("84263a"))
						if j%2==0:
							var drop=r+Vector3(0,-.55,1.03)
							b.beam(r+Vector3.BACK*1.03,drop,.015,.015,GOLD,4)
							b.kind=Mason.GEM
							b.crag(drop,Vector3(.116,.21,.116),Color("ff886b"),7)
							b.kind=0
	for j in 3:
		# Complete the return landing between the bottom step and the dock.
		b.slab(Vector3(0,-.71,world.depth+2.16+j*.045),Vector3(1.24,.22,.06),palette[2],.008)


# Mount the west drive beyond the rail stop. The cart travels 1.66 units.
static func drive_z(s):
	return -6.63 if s<0 else -5.42


# Small-scale craft that is visible from the playing camera. Keep it in
# the same baked surface as the architecture so it adds no extra draws.
func finishings():
	for s in [-1,1]:
		match style:
			0:
				var roof=Vector3(6.06*s,2.03,-2.14)
				for i in 8:
					var dir=Vector3(cos(i*PI/4.),0,sin(i*PI/4.))
					var eave=roof+dir*1.21
					b.beam(eave,roof+Vector3.UP*.94,.047,.022,Color("d6ae55"),5)
					b.beam(eave,eave+dir*.12+Vector3.UP*.11,.056,.012,GOLD,5)
					b.beam(eave,eave-Vector3.UP*.22,.015,.013,BARK,4)
					b.kind=Mason.GEM
					drum(eave,-.37,.035,.16,LIGHT,6,2.1)
					b.kind=0
				for j in 3:
					drum(roof,.82+.071*j,.19-j*.047,.066,GOLD,8,.91)
			1:
				var p=Vector3(s*5.86,.08,-2.85)
				for j in 12:
					var v=Vector3(sin(j*PI/6.),0,cos(j*PI/6.))
					b.beam(p+v*.84,p+v*1.06+Vector3.UP*(.51+.14*(j%3)),.144,.008,Color("b8eafd"),5)
					b.beam(p+v*.99,p+v*1.05+Vector3.DOWN*.26,.061,.003,SNOW,5)
			2:
				for j in 3:
					var p=Vector3(s*(6.24+.42*(j%2)),2.06-j*.43,-5.7+j*2.27)
					for k in 6:
						var v=Vector3(cos(k*PI/3.),0,sin(k*PI/3.))
						var a=p+v*.62
						b.beam(a,a+v*.09+Vector3.UP*.52,.094,.006,IRON)
						b.kind=Mason.GEM
						b.beam(a-Vector3.UP*.1,a+v*.12-Vector3.UP*1.32,.046,.008,Color("ff8a24"),5)
						b.kind=0
			3:
				var p=Vector3(6.15,.22,-2.94) if s>0 else Vector3(-6.46,.07,3.98)
				b.kind=7
				for j in 4:
					var yard=p+Vector3(-.06,1.79-j*.41,.051)
					b.beam(yard,yard+Vector3.RIGHT*.89,.024,.015,GOLD,5)
				var mark=p+Vector3(.4,1.18,.106)
				hoop(mark,.215,Vector3.BACK,SNOW,.029)
				world.crystal(mark-Vector3.UP*.145,.31,.069,LIGHT)
				b.kind=0
			4:
				for j in 6:
					var p=Vector3(s*(6.21+j%2*1.31),.32+.43*(j%3),-6.44+j*1.05)
					for side in [-1,1]:
						var beam=p+Vector3(.71*side,.1,.597)
						b.beam(beam,p+Vector3(0,.65,.597),.042,.037,BARK,5)
						var sill=p+Vector3(.29*side,-.43,.655)
						b.slab(sill,Vector3(.294,.062,.12),palette[2],.01)
					b.slab(p+Vector3(0,.647,0),Vector3(.36,.075,1.23),Color("cc6352"))
					b.slab(p+Vector3(0,-.076,.62),Vector3(1.25,.076,.12),BARK)
			5:
				var p=Vector3(6.62,.93,-2.83)
				var foot=p+Vector3(.79*s,0,0)
				for i in 6: drum(foot,-.38+i*.55,.19,.098,GOLD)
				b.beam(foot+Vector3.UP*2.11,p+Vector3(.21*s,2.81,0),.082,.08,palette[2])
				for j in 3:
					var cart=Vector3(-6.61,.5,-5.24+j*1.42)
					b.kind=9
					b.slab(cart+Vector3(.44*s,.75,0),Vector3(.092,.114,1.24),GOLD)
					for k in [-1,1]:
						b.slab(cart+Vector3(.488*s,.66,.44*k),Vector3(.076,.43,.098),IRON)
					b.kind=0
			6:
				if s>0: continue
				for j in 3:
					var head=Vector3(-6.52,1.35,-4.56+j*1.96)
					for i in 12:
						var v=Vector3(cos(i*PI/6.),0,sin(i*PI/6.))
						var q=v.rotated(Vector3.UP,PI/6.)
						b.beam(head+v*.81,head+q*.81,.036,.036,BARK,5)
						drum(head+v*.87,0,.044,.04,GOLD,6)
						var center=head+Vector3.UP*.008
						b.face(center,center+v*(.64 if i%2 else .28),center+q*(.28 if i%2 else .64),Color("a73823"))
					drum(head,.014,.155,.025,BARK)
			7:
				var center=Vector3(s*6.42,1.39,-2.61)
				for j in 16:
					var a=j*PI/8.
					var r=Vector3(cos(a),sin(a),0.)
					var pin=center+r*1.18+Vector3.BACK*.14
					b.beam(pin,pin+Vector3.BACK*.056,.09,.052,Color("c64355"),6)
					if j%4==0: world.crystal(pin+Vector3(0,-.13,.068),.26,.08,SNOW)
				for j in [-1,1]:
					var p=center+Vector3(j*.84,-.87,0)
					b.slab(p,Vector3(.41,.31,.56),palette[1])
					b.slab(p+Vector3.UP*.034,Vector3(.43,.068,.64),GOLD)
