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
		1: fortress(north)
		2: temple(north)
		3: observatory(north)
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


func fortress(z):
	bridge(-5.,z,10.,1.54,Color("496387"))
	for s in [-1,1]:
		keep(Vector3(4.7*s,-.52,z),.86,3.31,s)
		keep(Vector3(2.55*s,-.72,z-1.66),.7,3.56)
		var x = 7.54*s
		for j in 3:
			keep(Vector3(x + s*b.noise(.49),-.79,-4.14+j*1.52),.64,2.06+.54*(j%2),s if j==2 else 0)
		for j in 9:
			var q = Vector3(8.86*s,-.68,-3.1+j*1.4)
			if j == 3: continue
			b.slab(q+Vector3.UP*1.52,Vector3(.91,1.99,1.4),palette[2])
			b.slab(q+Vector3.UP*1.61,Vector3(.99,.14,1.41),SNOW)
			for t in [-1,1]:
				b.slab(q+Vector3(0,1.96,t*.35),Vector3(.86,.39,.36),palette[1])
			if j in [0,2,5,7]:
				keep(q,.74,2.28 + j*.079,s)
		for i in 5:
			world.tree(Vector3(s*(6.6+b.noise(.47)), -.74, 5.6+i*.87),1.62+b.noise(.5),true)
	keep(Vector3(0,-.95,z-2.2),1.22,3.63,1)


func sun_tower(p, h, r):
	drum(p,0.,r*1.17,.28,Color("944529"),4,.94)
	drum(p,.28,r,h-.44,Color("d87c39"),4,.69)
	drum(p,h-.16,.74*r,.13,JADE,4)
	drum(p,h,.77*r,.73,LIGHT,4,.006)
	for j in 5:
		drum(p,h*.26+j*.22,r*(.951-j*.032),.045,JADE if j%2 else GOLD,4)
	b.kind = Mason.GEM
	world.crystal(p+Vector3.UP*h,.63,.28,Color("ffae34"))
	b.kind = 0


func temple(z):
	for s in [-1,1]:
		var x = s*7.8
		for i in 4:
			var q = Vector3(x,-.65,i*1.56-5.34)
			sun_tower(q, 2.58 if i%2 else 1.6,.68)
		for j in 5:
			var platform = Vector3(s*9.42, -.62+.36*j,4.92)
			var w = 4.41 - j*.6
			b.slab(platform,Vector3(w,.39,w),palette[3],.047,.1)
			b.slab(platform-Vector3.UP*.11,Vector3(w+.014,.083,w+.014),JADE if j%3==2 else palette[2])
		world.ruin(Vector3(s*9.42,.79,4.92),1.4)
		sun_tower(Vector3(6.34*s,-.63,6.35),2.27,.54)
		sun_tower(Vector3(4.74*s,-.74,z+.81),3.82,.94)
		for j in 5:
			var q = Vector3((5.92 + j*.94)*s,-.51,z + b.noise(.4))
			world.ruin(q,2.2+b.noise(.42))
	for j in 11:
		var p = Vector3(0.,-.29+j*.34,z-1.36)
		var w = 8.-.59*j
		b.slab(p,Vector3(w,.41,w*.73),palette[3],.065,.14)
		b.slab(p-Vector3.UP*.12,Vector3(w+.028,.096,w*.73+.028),JADE if j%4==3 else palette[1])
	for j in 20:
		var p = Vector3(0.,-.27+j*.167,z+2.04-j*.137)
		b.slab(p,Vector3(1.41,.27,.16),LIGHT,.016)
		for s in [-1,1]:
			b.slab(p+Vector3(s*.73,.13,0),Vector3(.16,.29,.16),JADE,.017)
	for s in [-1,1]:
		sun_tower(Vector3(s*.76,3.1,z-1.23),1.41,.28)
	b.kind = Mason.GEM
	b.beam(Vector3(0,4.,z-1.66),Vector3(0,4.,z-1.),.61,.61,Color("ffdd67"),24)
	b.kind = 0


func observatory(z):
	for s in [-1,1]:
		for i in 8:
			var q = Vector3(s*(7.92+b.noise(.65)),-.2+b.noise(.43),i*1.6-4.3)
			if q.z > -.68 and q.z < 3.7: continue
			drum(q,-1.72,.016,1.7,palette[1],7,47.)
			drum(q,-.08,.78,.14,GOLD,7)
			drum(q,.06,.77,.08,NIGHT,7)
			b.kind = Mason.GEM
			world.crystal(q+Vector3.UP*.12,1.14+b.noise(.43),.24,palette[4+i%2])
			b.kind = 0
			if i%2==0:
				hoop(q+Vector3.UP*.83,.88,Vector3(1.,.4,.5).normalized(),GOLD,.045)
		for j in 3:
			var p = Vector3(s*(3.5+j),-.59,z-.57*j)
			var h = 1.2 + b.noise(.49)
			drum(p,0.,.74,h,NIGHT,6,.68)
			drum(p,h,.54,.14,GOLD,6)
			b.kind = Mason.GEM
			world.crystal(p+Vector3.UP*h,2.13,.45,RUNE if j==1 else palette[5])
			b.kind = 0
			hoop(p+Vector3.UP*(h+.85),.63,Vector3(.4,1.,.26).normalized(),GOLD,.04)
	var axis = Vector3(0,2.,z-.7)
	for j in 4:
		var v = Vector3(cos(j*1.4),.64,sin(j*1.4)).normalized()
		hoop(axis,2.62-.23*j,v,GOLD if j%2 else RUNE,.073)
	b.kind = Mason.GEM
	b.crag(axis-Vector3.UP*1.02,Vector3(1.14,2.,1.14),Color("876dfa"),14,.07)
	b.kind = 0
	bridge(-4.1,z+1.1,8.2,.45,Color("64358b"))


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
	var road = [Color("a46b39"),Color("8095b7"),Color("e9994c"),Color("76519e")][style]
	var beacon = [Color("ffec7c"),Color("ffaf43"),RUNE,Color("d9abff")][style]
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
